alter table public.profiles
  add column session_every smallint not null default 2
    check (session_every in (1, 2, 3)),
  add column new_words smallint not null default 10
    check (new_words in (5, 10, 15, 20, 30));

create table public.practice_answers (
  id bigint generated always as identity primary key,
  word_id uuid not null references public.words (id) on delete cascade,
  answered_at timestamptz not null,
  correct boolean,
  mode text not null check (mode in ('typing', 'quiz', 'flashcards')),
  check ((mode = 'flashcards') = (correct is null))
);
create index practice_answers_word_id
  on public.practice_answers (word_id, answered_at);

alter table public.practice_answers enable row level security;
revoke all on public.practice_answers from public, anon, authenticated;
grant select on public.practice_answers to authenticated;
create policy read_own_practice_answers on public.practice_answers
  for select to authenticated using (
    exists (
      select 1 from public.words w
      join public.collections c on c.id = w.collection_id
      where w.id = word_id and c.user_id = (select auth.uid())
    )
  );

create view public.practised_words with (security_invoker = true) as
select c.user_id, p.word_id, p.practised_at
from (
  select word_id, reviewed_at as practised_at from public.reviews
  union all
  select word_id, answered_at from public.practice_answers
) p
join public.words w on w.id = p.word_id
join public.collections c on c.id = w.collection_id;

revoke all on public.practised_words from public, anon, authenticated;

create function public.save_practice_answer(
  word_identity text,
  answered_at timestamptz,
  correct boolean,
  mode text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  practised uuid;
begin
  if caller is null then
    raise exception 'sign in to save practice' using errcode = '42501';
  end if;
  select i.id into practised
  from public.word_identities i
  where i.user_id = caller and i.identity = word_identity;
  if practised is null then
    raise exception 'the word is not saved' using errcode = 'P0002';
  end if;
  insert into public.practice_answers (word_id, answered_at, correct, mode)
  values (
    practised,
    save_practice_answer.answered_at,
    save_practice_answer.correct,
    save_practice_answer.mode
  );
end;
$$;

revoke all on function public.save_practice_answer(
  text, timestamptz, boolean, text
) from public, anon;
grant execute on function public.save_practice_answer(
  text, timestamptz, boolean, text
) to authenticated;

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
    session_every = case
      when preferences->>'sessionEvery' in ('1', '2', '3')
        then (preferences->>'sessionEvery')::smallint
      else session_every
    end,
    new_words = case
      when preferences->>'newWords' in ('5', '10', '15', '20', '30')
        then (preferences->>'newWords')::smallint
      else new_words
    end,
    set_size = case
      when preferences->>'wordsPerSet' in ('5', '10', '15', '20', '30', '50')
        then (preferences->>'wordsPerSet')::smallint
      else set_size
    end,
    native_language = coalesce(
      (select code from public.languages where code = chosen->>'target'),
      'pl'
    )
  where user_id = owner;

  update public.books
  set source_language = null
  where user_id = owner and source_language is not null;

  for entry in
    select key, value from jsonb_each_text(book_languages)
    where value in (select code from public.languages)
  loop
    book := public.ensure_book(owner, entry.key, null);
    update public.books set source_language = entry.value where id = book;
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
        'sessionEvery', profile.session_every,
        'newWords', profile.new_words,
        'currentSet', (
          select jsonb_build_object(
            'collection', k.collection_key, 'set', s.set_key
          )
          from public.study_sets s
          join public.collection_keys k on k.id = s.collection_id
          where s.id = profile.current_set_id
        ),
        'languages', jsonb_build_object(
          'target', profile.native_language,
          'books', coalesce((
            select jsonb_object_agg(b.book_key, b.source_language)
            from public.books b
            where b.user_id = caller and b.source_language is not null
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

create or replace function public.load_activity(first_day date, day_starts timestamptz[])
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
          first_day + width_bucket(p.practised_at, day_starts) - 1 as day,
          count(distinct p.word_id) as words
        from public.practised_words p
        where p.user_id = caller
          and p.practised_at >= day_starts[1]
          and p.practised_at < day_starts[days + 1]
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
      select min(p.practised_at)
      from public.practised_words p
      where p.user_id = caller
    )
  );
end;
$$;
