alter table public.study_words
  add column translation_source text
    check (translation_source in ('context', 'word', 'manual')),
  add column lemma text check (char_length(lemma) <= 200),
  add column study_sentence text check (char_length(study_sentence) <= 4000),
  add column sentence_translation text
    check (char_length(sentence_translation) <= 4000);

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
begin
  if caller is null then
    raise exception 'sign in to save study data' using errcode = '42501';
  end if;

  if new_preferences is not null then
    if expected_revision = 0 then
      insert into public.study_accounts (user_id, revision, preferences)
      values (caller, 1, new_preferences)
      on conflict (user_id) do nothing;
    else
      update public.study_accounts
      set revision = expected_revision + 1, preferences = new_preferences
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
    item ? 'translation_source' as knows_context,
    coalesce(w.book_id, w.book_title, 'unassigned') || '|' || w.source_language
      || '|' || w.target_language || '|' || w.word as identity
  from jsonb_array_elements(upserts) as item,
    jsonb_to_record(item) as w (
    word text, translation text, translation_source text, lemma text,
    sentence text, study_sentence text, sentence_translation text,
    part_of_speech text,
    book_id text, book_title text, reader_occurrence text, auto_batch boolean,
    source_language text, target_language text, added_at timestamptz,
    due timestamptz, fsrs_state smallint, step integer,
    stability double precision, difficulty double precision,
    last_review timestamptz, reps integer, lapses integer, version integer
  );

  if exists (
    select 1
    from pg_temp.incoming i
    left join public.study_words s
      on s.user_id = caller and s.identity = i.identity
    where (i.version is null and s.identity is not null)
      or (i.version is not null and s.version is distinct from i.version)
  ) then
    raise exception 'study data changed on another device'
      using errcode = '40001';
  end if;

  update pg_temp.incoming i
  set translation_source = s.translation_source,
    lemma = s.lemma,
    study_sentence = s.study_sentence,
    sentence_translation = s.sentence_translation
  from public.study_words s
  where not i.knows_context
    and s.user_id = caller
    and s.identity = i.identity
    and s.translation is not distinct from i.translation;

  delete from public.study_words
  where user_id = caller and identity = any (deletes);

  insert into public.study_words (
    user_id, word, translation, translation_source, lemma, sentence,
    study_sentence, sentence_translation, part_of_speech, book_id, book_title,
    reader_occurrence, auto_batch, source_language, target_language, added_at,
    due, fsrs_state, step, stability, difficulty, last_review, reps, lapses
  )
  select
    caller, word, translation, translation_source, lemma, sentence,
    study_sentence, sentence_translation, part_of_speech, book_id, book_title,
    reader_occurrence, auto_batch, source_language, target_language, added_at,
    due, fsrs_state, step, stability, difficulty, last_review, reps, lapses
  from pg_temp.incoming
  on conflict (user_id, identity) do update set
    translation = excluded.translation,
    translation_source = excluded.translation_source,
    lemma = excluded.lemma,
    sentence = excluded.sentence,
    study_sentence = excluded.study_sentence,
    sentence_translation = excluded.sentence_translation,
    part_of_speech = excluded.part_of_speech,
    book_title = excluded.book_title,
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
    version = public.study_words.version + 1,
    updated_at = now();

  if (select count(*) from public.study_words where user_id = caller) > 20000
  then
    raise exception 'an account holds at most 20000 words'
      using errcode = '54000';
  end if;

  select coalesce(jsonb_object_agg(s.identity, s.version), '{}'::jsonb)
  into versions
  from public.study_words s
  join pg_temp.incoming i on i.identity = s.identity
  where s.user_id = caller;

  select revision into saved_revision
  from public.study_accounts where user_id = caller;

  return jsonb_build_object(
    'revision', coalesce(saved_revision, 0),
    'versions', versions
  );
end;
$$;
