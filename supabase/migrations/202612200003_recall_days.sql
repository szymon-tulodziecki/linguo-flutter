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
    'recalled_at', coalesce((
      select jsonb_agg(r.reviewed_at order by r.reviewed_at)
      from public.reviews r
      where r.word_id = w.id and r.rating >= 3
    ), '[]'::jsonb),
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
