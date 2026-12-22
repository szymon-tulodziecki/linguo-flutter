create table public.languages (
  code text primary key check (code ~ '^[a-z]{2,8}$'),
  name text not null check (char_length(name) between 1 and 64)
);

insert into public.languages (code, name) values
  ('en', 'English'),
  ('pl', 'Polski'),
  ('de', 'Deutsch'),
  ('es', 'Español'),
  ('fr', 'Français'),
  ('it', 'Italiano'),
  ('pt', 'Português'),
  ('uk', 'Українська'),
  ('ja', '日本語');

insert into public.languages (code, name)
select distinct code, code
from public.study_words,
  lateral (values (source_language), (target_language)) as used (code)
where code ~ '^[a-z]{2,8}$'
on conflict (code) do nothing;

create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  revision bigint not null check (revision > 0),
  native_language text not null default 'pl'
    references public.languages (code),
  source_language text references public.languages (code),
  card_design text not null default 'botanical'
    check (card_design in ('botanical', 'celestial')),
  retype_mistakes boolean not null default true,
  quiz_in_context boolean not null default true,
  eink_mode boolean not null default false,
  compact_interface boolean not null default false
);

create table public.books (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  book_key text not null check (char_length(book_key) between 1 and 512),
  title text check (char_length(title) <= 512),
  source_language text references public.languages (code),
  detect_language boolean not null default false,
  unique (user_id, book_key),
  unique (id, user_id),
  check (not (detect_language and source_language is not null))
);

create table public.collections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  book_id uuid,
  source_language text not null references public.languages (code),
  target_language text not null references public.languages (code),
  set_size integer not null default 20 check (set_size between 1 and 100),
  custom_layout boolean not null default false,
  foreign key (book_id, user_id) references public.books (id, user_id)
    on delete cascade,
  unique nulls not distinct (user_id, book_id, source_language, target_language)
);

create index collections_book_id on public.collections (book_id);

create table public.words (
  id uuid primary key default gen_random_uuid(),
  collection_id uuid not null references public.collections (id)
    on delete cascade,
  word text not null check (char_length(word) between 1 and 200),
  lemma text check (char_length(lemma) <= 200),
  part_of_speech text check (char_length(part_of_speech) <= 64),
  translation text check (char_length(translation) <= 2000),
  translation_source text
    check (translation_source in ('context', 'word', 'manual')),
  sentence text not null default '' check (char_length(sentence) <= 4000),
  study_sentence text check (char_length(study_sentence) <= 4000),
  sentence_translation text
    check (char_length(sentence_translation) <= 4000),
  reader_occurrence text check (char_length(reader_occurrence) <= 64),
  auto_batch boolean not null default true,
  detached boolean not null default false,
  added_at timestamptz not null,
  due timestamptz not null,
  fsrs_state smallint not null default 1 check (fsrs_state between 0 and 3),
  step integer not null default 0 check (step >= 0),
  stability double precision,
  difficulty double precision,
  last_review timestamptz,
  reps integer not null default 0 check (reps >= 0),
  lapses integer not null default 0 check (lapses >= 0),
  version integer not null default 1 check (version > 0),
  updated_at timestamptz not null default now(),
  unique (collection_id, word)
);

create table public.study_sets (
  id uuid primary key default gen_random_uuid(),
  collection_id uuid not null references public.collections (id)
    on delete cascade,
  set_key text not null check (char_length(set_key) between 1 and 64),
  title text not null check (char_length(title) <= 500),
  automatic boolean not null default false,
  legacy_copy boolean not null default false,
  position integer not null check (position > 0),
  unique (collection_id, legacy_copy, set_key),
  unique (collection_id, legacy_copy, position)
);

create table public.set_words (
  set_id uuid not null references public.study_sets (id) on delete cascade,
  word_id uuid not null references public.words (id) on delete cascade,
  position integer not null check (position > 0),
  primary key (set_id, word_id),
  unique (set_id, position)
);

create index set_words_word_id on public.set_words (word_id);

create table public.reviews (
  id bigint generated always as identity primary key,
  word_id uuid not null references public.words (id) on delete cascade,
  reviewed_at timestamptz not null,
  rating smallint not null check (rating between 1 and 4),
  state_before smallint not null,
  state_after smallint not null,
  stability_before double precision,
  stability_after double precision,
  difficulty_before double precision,
  difficulty_after double precision,
  due_before timestamptz not null,
  due_after timestamptz not null
);

create index reviews_word_id on public.reviews (word_id, reviewed_at);

alter table public.reading_progress rename to legacy_reading_progress;

create table public.reading_progress (
  book_id uuid primary key references public.books (id) on delete cascade,
  chapter integer not null default 0 check (chapter >= 0),
  chapter_offset integer not null default 0 check (chapter_offset >= 0),
  progress double precision check (progress between 0 and 1),
  chapter_count integer check (chapter_count >= 0),
  opened_at timestamptz
);

create view public.word_identities with (security_invoker = true) as
select
  w.id,
  c.user_id,
  w.collection_id,
  coalesce(b.book_key, 'unassigned') || '|' || c.source_language || '|'
    || c.target_language as collection_key,
  coalesce(b.book_key, 'unassigned') || '|' || c.source_language || '|'
    || c.target_language || '|' || w.word as identity
from public.words w
join public.collections c on c.id = w.collection_id
left join public.books b on b.id = c.book_id;

create function public.flag(value jsonb, fallback boolean)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case jsonb_typeof(value)
    when 'boolean' then value::text::boolean
    else fallback
  end;
$$;

create function public.ensure_book(owner uuid, key text, book_title text)
returns uuid
language sql
set search_path = ''
as $$
  insert into public.books as b (user_id, book_key, title)
  values (owner, key, book_title)
  on conflict (user_id, book_key)
    do update set title = coalesce(excluded.title, b.title)
  returning id;
$$;

create function public.ensure_collection(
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
    do update set set_size = c.set_size
  returning id;
$$;

create function public.store_sets(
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
      collection_id, set_key, title, automatic, legacy_copy, position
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

create function public.apply_preferences(owner uuid, preferences jsonb)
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

create function public.record_review()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  insert into public.reviews (
    word_id, reviewed_at, rating, state_before, state_after,
    stability_before, stability_after, difficulty_before, difficulty_after,
    due_before, due_after
  )
  values (
    new.id,
    coalesce(new.last_review, now()),
    case when new.lapses > old.lapses then 1 else 3 end,
    old.fsrs_state,
    new.fsrs_state,
    old.stability,
    new.stability,
    old.difficulty,
    new.difficulty,
    old.due,
    new.due
  );
  return new;
end;
$$;

create trigger words_record_review
  after update of reps on public.words
  for each row when (new.reps = old.reps + 1)
  execute function public.record_review();

insert into public.books (user_id, book_key, title)
select distinct on (user_id, coalesce(book_id, book_title))
  user_id, coalesce(book_id, book_title), book_title
from public.study_words
where coalesce(book_id, book_title) is not null
order by user_id, coalesce(book_id, book_title), (book_title is null),
  updated_at desc;

insert into public.books (user_id, book_key)
select user_id, book_key from public.legacy_reading_progress
on conflict (user_id, book_key) do nothing;

insert into public.collections (
  user_id, book_id, source_language, target_language
)
select distinct s.user_id, b.id, s.source_language, s.target_language
from public.study_words s
left join public.books b
  on b.user_id = s.user_id
  and b.book_key = coalesce(s.book_id, s.book_title);

insert into public.words (
  collection_id, word, lemma, part_of_speech, translation, translation_source,
  sentence, study_sentence, sentence_translation, reader_occurrence,
  auto_batch, added_at, due, fsrs_state, step, stability, difficulty,
  last_review, reps, lapses, version, updated_at
)
select
  c.id, s.word, s.lemma, s.part_of_speech, s.translation, s.translation_source,
  s.sentence, s.study_sentence, s.sentence_translation, s.reader_occurrence,
  s.auto_batch, s.added_at, s.due, s.fsrs_state, s.step, s.stability,
  s.difficulty, s.last_review, s.reps, s.lapses, s.version, s.updated_at
from public.study_words s
left join public.books b
  on b.user_id = s.user_id
  and b.book_key = coalesce(s.book_id, s.book_title)
join public.collections c
  on c.user_id = s.user_id
  and c.book_id is not distinct from b.id
  and c.source_language = s.source_language
  and c.target_language = s.target_language;

insert into public.reading_progress (
  book_id, chapter, chapter_offset, progress, chapter_count, opened_at
)
select b.id, p.chapter, p.chapter_offset, p.progress, p.chapter_count,
  p.opened_at
from public.legacy_reading_progress p
join public.books b on b.user_id = p.user_id and b.book_key = p.book_key;

insert into public.profiles (user_id, revision)
select user_id, revision from public.study_accounts;

select public.apply_preferences(user_id, preferences)
from public.study_accounts;

drop function public.save_study_edit(bigint, jsonb, jsonb, text[]);
drop function public.load_study();
drop table public.study_words;
drop table public.legacy_reading_progress;
drop table public.study_accounts;
drop function public.study_accounts_next_revision();

create function public.profiles_next_revision()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.revision <> old.revision + 1 then
    raise exception 'study data changed on another device'
      using errcode = '40001';
  end if;
  return new;
end;
$$;

create trigger profiles_next_revision
  before update of revision on public.profiles
  for each row execute function public.profiles_next_revision();

create function public.load_study()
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

create function public.set_json(set_ref uuid)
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
  )
  from public.study_sets s
  where s.id = set_ref;
$$;

create function public.word_json(word_ref uuid)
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
    'updated_at', w.updated_at
  )
  from public.words w
  join public.collections c on c.id = w.collection_id
  left join public.books b on b.id = c.book_id
  join public.word_identities i on i.id = w.id
  where w.id = word_ref;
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
      lapses integer, version integer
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

create function public.save_reading_progress(bookmark jsonb)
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
  return book;
end;
$$;

alter table public.languages enable row level security;
alter table public.profiles enable row level security;
alter table public.books enable row level security;
alter table public.collections enable row level security;
alter table public.words enable row level security;
alter table public.study_sets enable row level security;
alter table public.set_words enable row level security;
alter table public.reviews enable row level security;
alter table public.reading_progress enable row level security;

revoke all on public.languages, public.profiles, public.books,
  public.collections, public.words, public.study_sets, public.set_words,
  public.reviews, public.reading_progress, public.word_identities
  from public, anon, authenticated;
grant select on public.languages to anon, authenticated;
grant select on public.profiles, public.books, public.collections,
  public.words, public.study_sets, public.set_words, public.reviews,
  public.reading_progress
  to authenticated;

create policy read_languages on public.languages
  for select to anon, authenticated using (true);
create policy read_own_profile on public.profiles
  for select to authenticated using (user_id = (select auth.uid()));
create policy read_own_books on public.books
  for select to authenticated using (user_id = (select auth.uid()));
create policy read_own_collections on public.collections
  for select to authenticated using (user_id = (select auth.uid()));
create policy read_own_words on public.words
  for select to authenticated using (
    exists (
      select 1 from public.collections c
      where c.id = collection_id and c.user_id = (select auth.uid())
    )
  );
create policy read_own_sets on public.study_sets
  for select to authenticated using (
    exists (
      select 1 from public.collections c
      where c.id = collection_id and c.user_id = (select auth.uid())
    )
  );
create policy read_own_set_words on public.set_words
  for select to authenticated using (
    exists (
      select 1 from public.study_sets s
      join public.collections c on c.id = s.collection_id
      where s.id = set_id and c.user_id = (select auth.uid())
    )
  );
create policy read_own_reviews on public.reviews
  for select to authenticated using (
    exists (
      select 1 from public.words w
      join public.collections c on c.id = w.collection_id
      where w.id = word_id and c.user_id = (select auth.uid())
    )
  );
create policy read_own_progress on public.reading_progress
  for select to authenticated using (
    exists (
      select 1 from public.books b
      where b.id = book_id and b.user_id = (select auth.uid())
    )
  );

revoke all on function public.flag(jsonb, boolean),
  public.ensure_book(uuid, text, text),
  public.ensure_collection(uuid, uuid, text, text),
  public.store_sets(uuid, uuid, jsonb, boolean),
  public.apply_preferences(uuid, jsonb),
  public.set_json(uuid),
  public.word_json(uuid)
  from public, anon, authenticated;
revoke all on function public.load_study() from public, anon;
grant execute on function public.load_study() to authenticated;
revoke all on function public.save_study_edit(bigint, jsonb, jsonb, text[])
  from public, anon;
grant execute on function public.save_study_edit(bigint, jsonb, jsonb, text[])
  to authenticated;
revoke all on function public.save_reading_progress(jsonb) from public, anon;
grant execute on function public.save_reading_progress(jsonb)
  to authenticated;

alter publication supabase_realtime
  add table public.profiles, public.words, public.reading_progress;
