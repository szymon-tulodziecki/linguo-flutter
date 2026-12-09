create table public.study_words (
  user_id uuid not null default auth.uid()
    references auth.users(id) on delete cascade,
  identity text generated always as (
    coalesce(book_id, book_title, 'unassigned') || '|' || source_language
      || '|' || target_language || '|' || word
  ) stored,
  word text not null check (char_length(word) between 1 and 200),
  translation text check (char_length(translation) <= 500),
  sentence text not null default '' check (char_length(sentence) <= 4000),
  part_of_speech text check (char_length(part_of_speech) <= 64),
  book_id text check (char_length(book_id) <= 512),
  book_title text check (char_length(book_title) <= 512),
  reader_occurrence text check (char_length(reader_occurrence) <= 64),
  auto_batch boolean not null default true,
  source_language text not null check (char_length(source_language) between 2 and 8),
  target_language text not null check (char_length(target_language) between 2 and 8),
  added_at timestamptz not null,
  due timestamptz not null,
  fsrs_state smallint not null default 1,
  step integer not null default 0,
  stability double precision,
  difficulty double precision,
  last_review timestamptz,
  reps integer not null default 0 check (reps >= 0),
  lapses integer not null default 0 check (lapses >= 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, identity)
);

alter table public.study_words enable row level security;
revoke all on public.study_words from public, anon, authenticated;
grant select, insert, update, delete on public.study_words to authenticated;
create policy read_own_words on public.study_words for select to authenticated
  using (user_id = (select auth.uid()));
create policy insert_own_words on public.study_words for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy update_own_words on public.study_words for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy delete_own_words on public.study_words for delete to authenticated
  using (user_id = (select auth.uid()));

insert into public.study_words (
  user_id, word, translation, sentence, part_of_speech, book_id, book_title,
  reader_occurrence, auto_batch, source_language, target_language, added_at,
  due, fsrs_state, step, stability, difficulty, last_review, reps, lapses
)
select distinct on (
  account.user_id,
  coalesce(w->>'bookId', w->>'bookTitle', 'unassigned') || '|'
    || coalesce(w->>'sourceLanguage', 'en') || '|'
    || coalesce(w->>'targetLanguage', 'pl') || '|' || (w->>'word')
)
  account.user_id,
  w->>'word',
  w->>'translation',
  coalesce(w->>'sentence', ''),
  w->>'partOfSpeech',
  w->>'bookId',
  w->>'bookTitle',
  w->>'readerOccurrence',
  coalesce((w->>'autoBatch')::boolean, true),
  coalesce(w->>'sourceLanguage', 'en'),
  coalesce(w->>'targetLanguage', 'pl'),
  coalesce((w->>'addedAt')::timestamptz, now()),
  coalesce((w->>'due')::timestamptz, now()),
  coalesce((w->>'fsrsState')::smallint, 1),
  coalesce((w->>'step')::integer, 0),
  (w->>'stability')::double precision,
  (w->>'difficulty')::double precision,
  (w->>'lastReview')::timestamptz,
  coalesce((w->>'reps')::integer, 0),
  coalesce((w->>'lapses')::integer, 0)
from public.study_accounts account,
  jsonb_array_elements(account.words) as w
where char_length(coalesce(w->>'word', '')) > 0;

alter table public.study_accounts
  drop constraint study_accounts_words_size,
  drop column words;

create function public.save_study_edit(
  expected_revision bigint,
  new_preferences jsonb,
  upserts jsonb,
  deletes text[]
)
returns bigint
language plpgsql
security invoker
set search_path = ''
as $$
declare
  saved_revision bigint := expected_revision;
begin
  if new_preferences is not null then
    if expected_revision = 0 then
      insert into public.study_accounts (user_id, revision, preferences)
      values ((select auth.uid()), 1, new_preferences);
      saved_revision := 1;
    else
      update public.study_accounts
      set revision = expected_revision + 1, preferences = new_preferences
      where user_id = (select auth.uid()) and revision = expected_revision
      returning revision into saved_revision;
      if saved_revision is null then
        raise exception 'study data changed on another device'
          using errcode = '40001';
      end if;
    end if;
  end if;

  delete from public.study_words
  where user_id = (select auth.uid()) and identity = any (deletes);

  insert into public.study_words (
    user_id, word, translation, sentence, part_of_speech, book_id, book_title,
    reader_occurrence, auto_batch, source_language, target_language, added_at,
    due, fsrs_state, step, stability, difficulty, last_review, reps, lapses
  )
  select
    (select auth.uid()), w.word, w.translation, w.sentence, w.part_of_speech,
    w.book_id, w.book_title, w.reader_occurrence, w.auto_batch,
    w.source_language, w.target_language, w.added_at, w.due, w.fsrs_state,
    w.step, w.stability, w.difficulty, w.last_review, w.reps, w.lapses
  from jsonb_to_recordset(upserts) as w (
    word text, translation text, sentence text, part_of_speech text,
    book_id text, book_title text, reader_occurrence text, auto_batch boolean,
    source_language text, target_language text, added_at timestamptz,
    due timestamptz, fsrs_state smallint, step integer,
    stability double precision, difficulty double precision,
    last_review timestamptz, reps integer, lapses integer
  )
  on conflict (user_id, identity) do update set
    translation = excluded.translation,
    sentence = excluded.sentence,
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
    updated_at = now();

  return saved_revision;
end;
$$;

revoke all on function public.save_study_edit(bigint, jsonb, jsonb, text[])
  from public, anon;
grant execute on function public.save_study_edit(bigint, jsonb, jsonb, text[])
  to authenticated;
