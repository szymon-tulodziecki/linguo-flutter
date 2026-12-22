alter table public.profiles
  add column reminder_time time not null default '18:00',
  add column set_size smallint not null default 20
    check (set_size in (5, 10, 15, 20, 30, 50));

update public.profiles p
set set_size = chosen.size
from (
  select user_id, mode() within group (order by set_size) as size
  from public.collections
  where set_size in (5, 10, 15, 20, 30, 50)
  group by user_id
) chosen
where chosen.user_id = p.user_id;

alter table public.collections drop column set_size;

create or replace function public.ensure_collection(
  owner uuid,
  book uuid,
  source text,
  target text
)
returns uuid
language sql
set search_path = ''
as $$
  insert into public.collections as c (
    user_id, book_id, source_language, target_language
  )
  values (owner, book, source, target)
  on conflict (user_id, book_id, source_language, target_language)
    do update set custom_layout = c.custom_layout
  returning id;
$$;

alter table public.study_sets
  add column learned boolean not null default false;

alter table public.profiles
  add column current_set_id uuid
    references public.study_sets (id) on delete set null;
create index profiles_current_set_id on public.profiles (current_set_id);

create table public.reading_days (
  book_id uuid not null references public.books (id) on delete cascade,
  day date not null,
  primary key (book_id, day)
);

insert into public.reading_days (book_id, day)
select book_id, (opened_at at time zone 'UTC')::date
from public.reading_progress
where opened_at is not null;

alter table public.reading_days enable row level security;
revoke all on public.reading_days from public, anon, authenticated;
grant select on public.reading_days to authenticated;
create policy read_own_reading_days on public.reading_days
  for select to authenticated using (
    exists (
      select 1 from public.books b
      where b.id = book_id and b.user_id = (select auth.uid())
    )
  );

create view public.collection_keys with (security_invoker = true) as
select
  c.id,
  c.user_id,
  coalesce(b.book_key, 'unassigned') || '|' || c.source_language
    || '|' || c.target_language as collection_key
from public.collections c
left join public.books b on b.id = c.book_id;

revoke all on public.collection_keys from public, anon, authenticated;

create or replace function public.store_sets(
  owner uuid,
  collection uuid,
  sets jsonb,
  legacy boolean
)
returns void
language plpgsql
set search_path = ''
as $$
declare
  item jsonb;
  place bigint;
  saved uuid;
begin
  if jsonb_typeof(sets) is distinct from 'array' then
    return;
  end if;
  for item, place in
    select value, ordinality from jsonb_array_elements(sets) with ordinality
  loop
    insert into public.study_sets (
      collection_id, set_key, title, automatic, learned, legacy_copy, position
    )
    values (
      collection,
      coalesce(item->>'id', 'set-' || place),
      coalesce(item->>'title', ''),
      public.flag(
        item->'automatic',
        coalesce(
          item->>'id' ~ '^batch-[0-9]+$'
            and item->>'title' = 'Set ' || substring(item->>'id' from 7),
          false
        )
      ),
      public.flag(item->'learned', false),
      legacy,
      place
    )
    on conflict do nothing
    returning id into saved;
    continue when saved is null or jsonb_typeof(item->'words') <> 'array';
    insert into public.set_words (set_id, word_id, position)
    select saved, i.id, min(listed.position)
    from jsonb_array_elements_text(item->'words')
      with ordinality as listed (identity, position)
    join public.word_identities i
      on i.user_id = owner and i.identity = listed.identity
    group by i.id;
  end loop;
end;
$$;

create or replace function public.set_json(set_ref uuid)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'id', s.set_key,
    'title', s.title,
    'automatic', s.automatic,
    'words', coalesce((
      select jsonb_agg(i.identity order by sw.position)
      from public.set_words sw
      join public.word_identities i on i.id = sw.word_id
      where sw.set_id = s.id
    ), '[]'::jsonb)
  ) || case when s.learned then '{"learned": true}'::jsonb else '{}'::jsonb end
  from public.study_sets s
  where s.id = set_ref;
$$;

create or replace function public.apply_preferences(owner uuid, preferences jsonb)
returns void
language plpgsql
set search_path = ''
as $$
declare
  chosen jsonb := coalesce(preferences->'languages', '{}'::jsonb);
  book_languages jsonb := case
    when jsonb_typeof(chosen->'books') = 'object' then chosen->'books'
    else '{}'::jsonb
  end;
  collection_options jsonb := case
    when jsonb_typeof(preferences->'collections') = 'object'
      then preferences->'collections'
    else '{}'::jsonb
  end;
  entry record;
  parts text[];
  book uuid;
  collection uuid;
  chosen_set jsonb := preferences->'currentSet';
  kept_learned jsonb := '[]'::jsonb;
begin
  if not preferences ? 'currentSet' then
    select coalesce(jsonb_agg(
      jsonb_build_object('collection', k.collection_key, 'set', s.set_key)
    ), '[]'::jsonb)
    into kept_learned
    from public.study_sets s
    join public.collection_keys k on k.id = s.collection_id
    where k.user_id = owner and s.learned;

    select jsonb_build_object('collection', k.collection_key, 'set', s.set_key)
    into chosen_set
    from public.profiles p
    join public.study_sets s on s.id = p.current_set_id
    join public.collection_keys k on k.id = s.collection_id
    where p.user_id = owner;
  end if;

  update public.profiles set
    card_design = case preferences->>'cardDesign'
      when 'celestial' then 'celestial'
      else 'botanical'
    end,
    retype_mistakes = public.flag(preferences->'retypeMistakes', true),
    quiz_in_context = public.flag(preferences->'quizInContext', true),
    eink_mode = public.flag(preferences->'einkMode', false),
    compact_interface = public.flag(preferences->'compactInterface', false),
    review_algorithm = case
      when not preferences ? 'reviewAlgorithm' then review_algorithm
      when preferences->>'reviewAlgorithm' = 'sm2' then 'sm2'
      else 'fsrs'
    end,
    reminder_time = case
      when preferences->>'reminderTime' ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
        then (preferences->>'reminderTime')::time
      else reminder_time
    end,
    set_size = case
      when preferences->>'wordsPerSet' in ('5', '10', '15', '20', '30', '50')
        then (preferences->>'wordsPerSet')::smallint
      else set_size
    end,
    source_language = (
      select code from public.languages where code = chosen->>'source'
    ),
    native_language = coalesce(
      (select code from public.languages where code = chosen->>'target'),
      'pl'
    )
  where user_id = owner;

  update public.books
  set source_language = null, detect_language = false
  where user_id = owner and (source_language is not null or detect_language);

  for entry in
    select key, value from jsonb_each_text(book_languages)
    where value = 'auto'
      or value in (select code from public.languages)
  loop
    book := public.ensure_book(owner, entry.key, null);
    update public.books
    set source_language = nullif(entry.value, 'auto'),
      detect_language = entry.value = 'auto'
    where id = book;
  end loop;

  delete from public.study_sets s
  using public.collections c
  where s.collection_id = c.id and c.user_id = owner;

  update public.collections
  set custom_layout = false
  where user_id = owner;

  update public.words w
  set detached = false
  from public.collections c
  where w.collection_id = c.id and c.user_id = owner and w.detached;

  for entry in select key, value from jsonb_each(collection_options) loop
    parts := regexp_match(entry.key, '^(.*)\|([^|]+)\|([^|]+)$');
    continue when parts is null
      or jsonb_typeof(entry.value) <> 'object'
      or not exists (select 1 from public.languages where code = parts[2])
      or not exists (select 1 from public.languages where code = parts[3]);
    book := case
      when parts[1] = 'unassigned' then null
      else public.ensure_book(owner, parts[1], null)
    end;
    collection := public.ensure_collection(owner, book, parts[2], parts[3]);
    update public.collections
    set custom_layout = jsonb_typeof(entry.value->'layout') is not distinct from 'array'
    where id = collection;
    perform public.store_sets(owner, collection, entry.value->'layout', false);
    perform public.store_sets(owner, collection, entry.value->'copies', true);
    if jsonb_typeof(entry.value->'detached') = 'array' then
      update public.words w
      set detached = true
      from public.word_identities i
      where i.id = w.id
        and i.collection_id = collection
        and i.identity in (
          select jsonb_array_elements_text(entry.value->'detached')
        );
    end if;
  end loop;

  update public.study_sets s
  set learned = true
  from public.collection_keys k
  where k.id = s.collection_id
    and k.user_id = owner
    and kept_learned @> jsonb_build_array(
      jsonb_build_object('collection', k.collection_key, 'set', s.set_key)
    );

  update public.profiles
  set current_set_id = (
    select s.id
    from public.study_sets s
    join public.collection_keys k on k.id = s.collection_id
    where k.user_id = owner
      and k.collection_key = chosen_set->>'collection'
      and s.set_key = chosen_set->>'set'
    order by s.legacy_copy
    limit 1
  )
  where user_id = owner;

  delete from public.collections c
  where c.user_id = owner
    and not c.custom_layout
    and not exists (select 1 from public.words w where w.collection_id = c.id)
    and not exists (
      select 1 from public.study_sets s where s.collection_id = c.id
    );
end;
$$;

create or replace function public.load_study()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  profile public.profiles;
begin
  if caller is null then
    raise exception 'sign in to load study data' using errcode = '42501';
  end if;
  select * into profile from public.profiles where user_id = caller;
  return jsonb_build_object(
    'revision', coalesce(profile.revision, 0),
    'preferences', case when profile.user_id is null then '{}'::jsonb else
      jsonb_build_object(
        'cardDesign', profile.card_design,
        'retypeMistakes', profile.retype_mistakes,
        'quizInContext', profile.quiz_in_context,
        'einkMode', profile.eink_mode,
        'compactInterface', profile.compact_interface,
        'reviewAlgorithm', profile.review_algorithm,
        'reminderTime', to_char(profile.reminder_time, 'HH24:MI'),
        'wordsPerSet', profile.set_size,
        'currentSet', (
          select jsonb_build_object(
            'collection', k.collection_key, 'set', s.set_key
          )
          from public.study_sets s
          join public.collection_keys k on k.id = s.collection_id
          where s.id = profile.current_set_id
        ),
        'languages', jsonb_build_object(
          'source', coalesce(profile.source_language, 'auto'),
          'target', profile.native_language,
          'books', coalesce((
            select jsonb_object_agg(
              b.book_key, coalesce(b.source_language, 'auto')
            )
            from public.books b
            where b.user_id = caller
              and (b.detect_language or b.source_language is not null)
          ), '{}'::jsonb)
        ),
        'collections', coalesce((
          select jsonb_object_agg(
            coalesce(b.book_key, 'unassigned') || '|' || c.source_language
              || '|' || c.target_language,
            jsonb_build_object('size', profile.set_size, 'copies', coalesce((
                select jsonb_agg(public.set_json(s.id) order by s.position)
                from public.study_sets s
                where s.collection_id = c.id and s.legacy_copy
              ), '[]'::jsonb))
            || case when not c.custom_layout then '{}'::jsonb else
              jsonb_build_object('layout', coalesce((
                select jsonb_agg(public.set_json(s.id) order by s.position)
                from public.study_sets s
                where s.collection_id = c.id and not s.legacy_copy
              ), '[]'::jsonb))
            end
            || coalesce((
              select jsonb_build_object(
                'detached', jsonb_agg(i.identity order by w.added_at, i.identity)
              )
              from public.words w
              join public.word_identities i on i.id = w.id
              where w.collection_id = c.id and w.detached
              having count(*) > 0
            ), '{}'::jsonb)
          )
          from public.collections c
          left join public.books b on b.id = c.book_id
          where c.user_id = caller
            and (
              c.custom_layout
              or exists (
                select 1 from public.study_sets s where s.collection_id = c.id
              )
              or exists (
                select 1 from public.words w
                where w.collection_id = c.id and w.detached
              )
            )
        ), '{}'::jsonb)
      )
    end,
    'words', coalesce((
      select jsonb_agg(public.word_json(w.id) order by w.added_at, i.identity)
      from public.words w
      join public.word_identities i on i.id = w.id
      where i.user_id = caller
    ), '[]'::jsonb),
    'progress', coalesce((
      select jsonb_agg(jsonb_build_object(
        'book_id', p.book_id,
        'book_key', b.book_key,
        'chapter', p.chapter,
        'chapter_offset', p.chapter_offset,
        'progress', p.progress,
        'chapter_count', p.chapter_count,
        'opened_at', p.opened_at
      ) order by b.book_key)
      from public.reading_progress p
      join public.books b on b.id = p.book_id
      where b.user_id = caller
    ), '[]'::jsonb)
  );
end;
$$;

create or replace function public.save_reading_progress(bookmark jsonb)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  book uuid;
begin
  if caller is null then
    raise exception 'sign in to save reading progress' using errcode = '42501';
  end if;
  book := public.ensure_book(caller, bookmark->>'book_key', null);
  insert into public.reading_progress (
    book_id, chapter, chapter_offset, progress, chapter_count, opened_at
  )
  values (
    book,
    coalesce((bookmark->>'chapter')::integer, 0),
    coalesce((bookmark->>'chapter_offset')::integer, 0),
    (bookmark->>'progress')::double precision,
    (bookmark->>'chapter_count')::integer,
    (bookmark->>'opened_at')::timestamptz
  )
  on conflict (book_id) do update set
    chapter = excluded.chapter,
    chapter_offset = excluded.chapter_offset,
    progress = excluded.progress,
    chapter_count = excluded.chapter_count,
    opened_at = excluded.opened_at;
  insert into public.reading_days (book_id, day)
  select distinct book, read_on::date
  from jsonb_array_elements_text(
    case
      when jsonb_typeof(bookmark->'read_on') = 'array' then bookmark->'read_on'
      when bookmark->>'opened_at' is null then '[]'::jsonb
      else jsonb_build_array(
        ((bookmark->>'opened_at')::timestamptz at time zone 'UTC')::date
      )
    end
  ) as read_on
  on conflict do nothing;
  return book;
end;
$$;

create function public.load_activity(first_day date, day_starts timestamptz[])
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  days integer := cardinality(day_starts) - 1;
begin
  if caller is null then
    raise exception 'sign in to load activity' using errcode = '42501';
  end if;
  if days is null or days not between 1 and 366 then
    raise exception 'activity covers 1 to 366 days' using errcode = '22023';
  end if;
  return jsonb_build_object(
    'practised', coalesce((
      select jsonb_object_agg(to_char(p.day, 'YYYY-MM-DD'), p.words)
      from (
        select
          first_day + width_bucket(r.reviewed_at, day_starts) - 1 as day,
          count(distinct r.word_id) as words
        from public.reviews r
        join public.words w on w.id = r.word_id
        join public.collections c on c.id = w.collection_id
        where c.user_id = caller
          and r.reviewed_at >= day_starts[1]
          and r.reviewed_at < day_starts[days + 1]
        group by 1
      ) p
    ), '{}'::jsonb),
    'read', coalesce((
      select jsonb_agg(distinct to_char(d.day, 'YYYY-MM-DD'))
      from public.reading_days d
      join public.books b on b.id = d.book_id
      where b.user_id = caller
        and d.day >= first_day
        and d.day < first_day + days
    ), '[]'::jsonb),
    'firstRead', (
      select min(d.day)
      from public.reading_days d
      join public.books b on b.id = d.book_id
      where b.user_id = caller
    ),
    'firstPractised', (
      select min(r.reviewed_at)
      from public.reviews r
      join public.words w on w.id = r.word_id
      join public.collections c on c.id = w.collection_id
      where c.user_id = caller
    )
  );
end;
$$;

revoke all on function public.load_activity(date, timestamptz[])
  from public, anon;
grant execute on function public.load_activity(date, timestamptz[])
  to authenticated;
