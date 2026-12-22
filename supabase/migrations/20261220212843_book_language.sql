alter table public.profiles drop column source_language;
alter table public.books drop column detect_language;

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

create or replace function public.rename_book(old_key text, new_key text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  old_book public.books;
  new_book uuid;
begin
  if caller is null then
    raise exception 'sign in to rename a book' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(caller::text, 0));

  select * into old_book from public.books
  where user_id = caller and book_key = old_key;
  if old_book.id is null or old_key = new_key then
    return;
  end if;
  select id into new_book from public.books
  where user_id = caller and book_key = new_key;

  if new_book is null then
    update public.books set book_key = new_key where id = old_book.id;
  else
    update public.collections c
    set book_id = new_book
    where c.book_id = old_book.id
      and not exists (
        select 1 from public.collections kept
        where kept.book_id = new_book
          and kept.source_language = c.source_language
          and kept.target_language = c.target_language
      );

    delete from public.words duplicate
    using public.collections kept, public.collections c, public.words w
    where kept.book_id = new_book
      and c.book_id = old_book.id
      and kept.source_language = c.source_language
      and kept.target_language = c.target_language
      and duplicate.collection_id = kept.id
      and w.collection_id = c.id
      and w.word = duplicate.word
      and w.reps > duplicate.reps;

    update public.words w
    set collection_id = kept.id
    from public.collections c
    join public.collections kept
      on kept.book_id = new_book
      and kept.source_language = c.source_language
      and kept.target_language = c.target_language
    where c.book_id = old_book.id
      and w.collection_id = c.id
      and not exists (
        select 1 from public.words duplicate
        where duplicate.collection_id = kept.id and duplicate.word = w.word
      );

    update public.reading_progress
    set book_id = new_book
    where book_id = old_book.id
      and not exists (
        select 1 from public.reading_progress where book_id = new_book
      );

    insert into public.reading_days (book_id, day)
    select new_book, day from public.reading_days where book_id = old_book.id
    on conflict do nothing;

    update public.books
    set title = coalesce(title, old_book.title)
    where id = new_book;

    update public.books
    set source_language = old_book.source_language
    where id = new_book and source_language is null;

    delete from public.books where id = old_book.id;
  end if;

  update public.profiles set revision = revision + 1 where user_id = caller;
end;
$$;
