alter table public.profiles
  add column review_algorithm text not null default 'fsrs'
    check (review_algorithm in ('fsrs', 'sm2'));

alter table public.words
  add column sm2_ease double precision not null default 2.5
    check (sm2_ease >= 1.3),
  add column sm2_interval integer not null default 0
    check (sm2_interval >= 0),
  add column sm2_repetitions integer not null default 0
    check (sm2_repetitions >= 0),
  add column sm2_due timestamptz;

alter table public.reviews rename column due_before to fsrs_due_before;
alter table public.reviews rename column due_after to fsrs_due_after;
alter table public.reviews
  add column algorithm text not null default 'fsrs'
    check (algorithm in ('fsrs', 'sm2')),
  add column sm2_interval_before integer,
  add column sm2_interval_after integer,
  add column sm2_due_before timestamptz,
  add column sm2_due_after timestamptz;
alter table public.reviews alter column algorithm drop default;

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
begin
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
  set set_size = 20, custom_layout = false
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
    set set_size = case
        when entry.value->>'size' in ('5', '10', '15', '20', '30', '50')
          then (entry.value->>'size')::integer
        else 20
      end,
      custom_layout = jsonb_typeof(entry.value->'layout') = 'array'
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

  delete from public.collections c
  where c.user_id = owner
    and c.set_size = 20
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
            jsonb_build_object('size', c.set_size, 'copies', coalesce((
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
              c.set_size <> 20
              or c.custom_layout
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

create or replace function public.word_json(word_ref uuid)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'id', w.id,
    'identity', i.identity,
    'version', w.version,
    'word', w.word,
    'translation', w.translation,
    'translation_source', w.translation_source,
    'lemma', w.lemma,
    'sentence', w.sentence,
    'study_sentence', w.study_sentence,
    'sentence_translation', w.sentence_translation,
    'part_of_speech', w.part_of_speech,
    'book_id', b.book_key,
    'book_title', b.title,
    'reader_occurrence', w.reader_occurrence,
    'auto_batch', w.auto_batch,
    'source_language', c.source_language,
    'target_language', c.target_language,
    'added_at', w.added_at,
    'due', w.due,
    'fsrs_state', w.fsrs_state,
    'step', w.step,
    'stability', w.stability,
    'difficulty', w.difficulty,
    'last_review', w.last_review,
    'reps', w.reps,
    'lapses', w.lapses,
    'sm2_ease', w.sm2_ease,
    'sm2_interval', w.sm2_interval,
    'sm2_repetitions', w.sm2_repetitions,
    'sm2_due', w.sm2_due,
    'updated_at', w.updated_at
  )
  from public.words w
  join public.collections c on c.id = w.collection_id
  left join public.books b on b.id = c.book_id
  join public.word_identities i on i.id = w.id
  where w.id = word_ref;
$$;

create or replace function public.save_study_edit(
  expected_revision bigint,
  new_preferences jsonb,
  upserts jsonb,
  deletes text[]
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  saved_revision bigint;
  versions jsonb;
  ids jsonb;
begin
  if caller is null then
    raise exception 'sign in to save study data' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(caller::text, 0));

  if new_preferences is not null then
    if expected_revision = 0 then
      insert into public.profiles (user_id, revision)
      values (caller, 1)
      on conflict (user_id) do nothing;
    else
      update public.profiles
      set revision = expected_revision + 1
      where user_id = caller and revision = expected_revision;
    end if;
    if not found then
      raise exception 'study data changed on another device'
        using errcode = '40001';
    end if;
  end if;

  drop table if exists pg_temp.incoming;
  create temporary table incoming on commit drop as
  select
    w.*,
    coalesce(w.book_id, w.book_title) as book_key,
    null::uuid as collection_id,
    item ? 'translation_source' as knows_context,
    item ? 'sm2_ease' as knows_sm2,
    coalesce(w.book_id, w.book_title, 'unassigned') || '|' || w.source_language
      || '|' || w.target_language || '|' || w.word as identity
  from jsonb_array_elements(coalesce(upserts, '[]'::jsonb)) as item,
    jsonb_to_record(item) as w (
      word text, translation text, translation_source text, lemma text,
      sentence text, study_sentence text, sentence_translation text,
      part_of_speech text, book_id text, book_title text,
      reader_occurrence text, auto_batch boolean, source_language text,
      target_language text, added_at timestamptz, due timestamptz,
      fsrs_state smallint, step integer, stability double precision,
      difficulty double precision, last_review timestamptz, reps integer,
      lapses integer, version integer, review_mode text,
      sm2_ease double precision, sm2_interval integer,
      sm2_repetitions integer, sm2_due timestamptz
    );

  if exists (
    select 1
    from pg_temp.incoming i
    left join public.word_identities s
      on s.user_id = caller and s.identity = i.identity
    left join public.words w on w.id = s.id
    where (i.version is null and s.id is not null)
      or (i.version is not null and w.version is distinct from i.version)
  ) then
    raise exception 'study data changed on another device'
      using errcode = '40001';
  end if;

  insert into public.books as b (user_id, book_key, title)
  select distinct on (book_key) caller, book_key, book_title
  from pg_temp.incoming
  where book_key is not null
  order by book_key, (book_title is null)
  on conflict (user_id, book_key)
    do update set title = coalesce(excluded.title, b.title);

  insert into public.collections (
    user_id, book_id, source_language, target_language
  )
  select distinct caller, b.id, i.source_language, i.target_language
  from pg_temp.incoming i
  left join public.books b on b.user_id = caller and b.book_key = i.book_key
  on conflict (user_id, book_id, source_language, target_language)
    do nothing;

  update pg_temp.incoming i
  set collection_id = c.id
  from public.collections c
  left join public.books b on b.id = c.book_id
  where c.user_id = caller
    and b.book_key is not distinct from i.book_key
    and c.source_language = i.source_language
    and c.target_language = i.target_language;

  update pg_temp.incoming i
  set translation_source = w.translation_source,
    lemma = w.lemma,
    study_sentence = w.study_sentence,
    sentence_translation = w.sentence_translation
  from public.words w
  where not i.knows_context
    and w.collection_id = i.collection_id
    and w.word = i.word
    and w.translation is not distinct from i.translation;

  update pg_temp.incoming i
  set sm2_ease = w.sm2_ease,
    sm2_interval = w.sm2_interval,
    sm2_repetitions = w.sm2_repetitions,
    sm2_due = w.sm2_due
  from public.words w
  where not i.knows_sm2
    and w.collection_id = i.collection_id
    and w.word = i.word;

  delete from public.words w
  using public.word_identities i
  where i.id = w.id and i.user_id = caller and i.identity = any (deletes);

  insert into public.reviews (
    word_id, reviewed_at, rating, mode, algorithm, state_before, state_after,
    stability_before, stability_after, difficulty_before, difficulty_after,
    fsrs_due_before, fsrs_due_after, sm2_interval_before, sm2_interval_after,
    sm2_due_before, sm2_due_after
  )
  select
    w.id,
    coalesce(i.last_review, now()),
    case when coalesce(i.lapses, 0) > w.lapses then 1 else 3 end,
    i.review_mode,
    case when i.knows_sm2 then coalesce((
      select p.review_algorithm from public.profiles p where p.user_id = caller
    ), 'fsrs') else 'fsrs' end,
    w.fsrs_state,
    coalesce(i.fsrs_state, 1),
    w.stability,
    i.stability,
    w.difficulty,
    i.difficulty,
    w.due,
    i.due,
    case when w.sm2_due is not null then w.sm2_interval end,
    coalesce(i.sm2_interval, w.sm2_interval),
    w.sm2_due,
    i.sm2_due
  from pg_temp.incoming i
  join public.words w
    on w.collection_id = i.collection_id and w.word = i.word
  where coalesce(i.reps, 0) = w.reps + 1;

  insert into public.words as w (
    collection_id, word, translation, translation_source, lemma, sentence,
    study_sentence, sentence_translation, part_of_speech, reader_occurrence,
    auto_batch, added_at, due, fsrs_state, step, stability, difficulty,
    last_review, reps, lapses, sm2_ease, sm2_interval, sm2_repetitions,
    sm2_due
  )
  select
    collection_id, word, translation, translation_source, lemma,
    coalesce(sentence, ''), study_sentence, sentence_translation,
    part_of_speech, reader_occurrence, coalesce(auto_batch, true), added_at,
    due, coalesce(fsrs_state, 1), coalesce(step, 0), stability, difficulty,
    last_review, coalesce(reps, 0), coalesce(lapses, 0),
    coalesce(sm2_ease, 2.5), coalesce(sm2_interval, 0),
    coalesce(sm2_repetitions, 0), sm2_due
  from pg_temp.incoming
  on conflict (collection_id, word) do update set
    translation = excluded.translation,
    translation_source = excluded.translation_source,
    lemma = excluded.lemma,
    sentence = excluded.sentence,
    study_sentence = excluded.study_sentence,
    sentence_translation = excluded.sentence_translation,
    part_of_speech = excluded.part_of_speech,
    reader_occurrence = excluded.reader_occurrence,
    auto_batch = excluded.auto_batch,
    added_at = excluded.added_at,
    due = excluded.due,
    fsrs_state = excluded.fsrs_state,
    step = excluded.step,
    stability = excluded.stability,
    difficulty = excluded.difficulty,
    last_review = excluded.last_review,
    reps = excluded.reps,
    lapses = excluded.lapses,
    sm2_ease = excluded.sm2_ease,
    sm2_interval = excluded.sm2_interval,
    sm2_repetitions = excluded.sm2_repetitions,
    sm2_due = excluded.sm2_due,
    version = w.version + 1,
    updated_at = now();

  if (
    select count(*) from public.words w
    join public.collections c on c.id = w.collection_id
    where c.user_id = caller
  ) > 20000 then
    raise exception 'an account holds at most 20000 words'
      using errcode = '54000';
  end if;

  if new_preferences is not null then
    perform public.apply_preferences(caller, new_preferences);
  end if;

  select
    coalesce(jsonb_object_agg(i.identity, w.version), '{}'::jsonb),
    coalesce(jsonb_object_agg(i.identity, w.id), '{}'::jsonb)
  into versions, ids
  from pg_temp.incoming i
  join public.words w
    on w.collection_id = i.collection_id and w.word = i.word;

  select revision into saved_revision
  from public.profiles where user_id = caller;

  return jsonb_build_object(
    'revision', coalesce(saved_revision, 0),
    'versions', versions,
    'ids', ids
  );
end;
$$;
