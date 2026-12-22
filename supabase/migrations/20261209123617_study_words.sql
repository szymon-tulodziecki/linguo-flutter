create table public.study_words (
  user_id uuid not null default auth.uid()
    references auth.users(id) on delete cascade,
  identity text generated always as (
    coalesce(book_id, book_title, 'unassigned') || '|' || source_language
      || '|' || target_language || '|' || word
  ) stored,
  word text not null check (char_length(word) between 1 and 200),
  translation text check (char_length(translation) <= 2000),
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
  version integer not null default 1,
  updated_at timestamptz not null default now(),
  primary key (user_id, identity)
);

alter table public.study_words enable row level security;
revoke all on public.study_words from public, anon, authenticated;
grant select on public.study_words to authenticated;
create policy read_own_words on public.study_words for select to authenticated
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

create function public.load_study()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'revision', coalesce(
      (select revision from public.study_accounts
       where user_id = (select auth.uid())), 0),
    'preferences', coalesce(
      (select preferences from public.study_accounts
       where user_id = (select auth.uid())), '{}'::jsonb),
    'words', coalesce(
      (select jsonb_agg(to_jsonb(w) - 'user_id' order by w.added_at, w.identity)
       from public.study_words w
       where w.user_id = (select auth.uid())), '[]'::jsonb)
  );
$$;

create function public.save_study_edit(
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
    coalesce(w.book_id, w.book_title, 'unassigned') || '|' || w.source_language
      || '|' || w.target_language || '|' || w.word as identity
  from jsonb_to_recordset(upserts) as w (
    word text, translation text, sentence text, part_of_speech text,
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

  delete from public.study_words
  where user_id = caller and identity = any (deletes);

  insert into public.study_words (
    user_id, word, translation, sentence, part_of_speech, book_id, book_title,
    reader_occurrence, auto_batch, source_language, target_language, added_at,
    due, fsrs_state, step, stability, difficulty, last_review, reps, lapses
  )
  select
    caller, word, translation, sentence, part_of_speech, book_id, book_title,
    reader_occurrence, auto_batch, source_language, target_language, added_at,
    due, fsrs_state, step, stability, difficulty, last_review, reps, lapses
  from pg_temp.incoming
  on conflict (user_id, identity) do update set
    translation = excluded.translation,
    sentence = excluded.sentence,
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

revoke all on function public.load_study() from public, anon;
grant execute on function public.load_study() to authenticated;
revoke all on function public.save_study_edit(bigint, jsonb, jsonb, text[])
  from public, anon;
grant execute on function public.save_study_edit(bigint, jsonb, jsonb, text[])
  to authenticated;
