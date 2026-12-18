alter table public.reviews
  add column mode text check (mode in ('typing', 'quiz', 'flashcards'));

drop trigger words_record_review on public.words;
drop function public.record_review();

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
      lapses integer, version integer, review_mode text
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

  delete from public.words w
  using public.word_identities i
  where i.id = w.id and i.user_id = caller and i.identity = any (deletes);

  insert into public.reviews (
    word_id, reviewed_at, rating, mode, state_before, state_after,
    stability_before, stability_after, difficulty_before, difficulty_after,
    due_before, due_after
  )
  select
    w.id,
    coalesce(i.last_review, now()),
    case when coalesce(i.lapses, 0) > w.lapses then 1 else 3 end,
    i.review_mode,
    w.fsrs_state,
    coalesce(i.fsrs_state, 1),
    w.stability,
    i.stability,
    w.difficulty,
    i.difficulty,
    w.due,
    i.due
  from pg_temp.incoming i
  join public.words w
    on w.collection_id = i.collection_id and w.word = i.word
  where coalesce(i.reps, 0) = w.reps + 1;

  insert into public.words as w (
    collection_id, word, translation, translation_source, lemma, sentence,
    study_sentence, sentence_translation, part_of_speech, reader_occurrence,
    auto_batch, added_at, due, fsrs_state, step, stability, difficulty,
    last_review, reps, lapses
  )
  select
    collection_id, word, translation, translation_source, lemma,
    coalesce(sentence, ''), study_sentence, sentence_translation,
    part_of_speech, reader_occurrence, coalesce(auto_batch, true), added_at,
    due, coalesce(fsrs_state, 1), coalesce(step, 0), stability, difficulty,
    last_review, coalesce(reps, 0), coalesce(lapses, 0)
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
