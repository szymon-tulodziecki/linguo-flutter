begin;
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000d1', true),
  ('00000000-0000-0000-0000-0000000000d2', true);
create function pg_temp.check_true(ok boolean, label text)
returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception '%', label; end if;
end;
$$;
create function pg_temp.answer(book text, spelling text, days integer, revision integer default 1)
returns void language plpgsql as $$
begin
  for day in 0..days loop
    perform public.save_study_edit(revision, null, jsonb_build_array(jsonb_build_object(
      'word', spelling, 'translation', book, 'book_id', book,
      'source_language', 'en', 'target_language', 'pl',
      'added_at', '2026-11-01T00:00:00Z', 'due', '2026-12-30T00:00:00Z',
      'last_review', '2026-12-01T10:00:00Z'::timestamptz + day * interval '1 day',
      'reps', day, 'version', nullif(day, 0)
    )), '{}');
  end loop;
end;
$$;
create function pg_temp.words() returns jsonb language sql as $$
  select jsonb_object_agg(
    word->>'identity',
    jsonb_build_array(word->'translation', jsonb_array_length(word->'recalled_at'))
  )
  from jsonb_array_elements(public.load_study()->'words') as word;
$$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d2';
select public.save_study_edit(0, '{}', '[]', '{}');
select pg_temp.answer('old', 'apple', 1);
create temporary table neighbour as select public.load_study() as study;

set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d1';
select public.save_study_edit(0, '{}', '[]', '{}');
select pg_temp.answer('old', 'apple', 3);
select pg_temp.answer('old', 'pear', 0);
select public.save_reading_progress('{"book_key": "old", "chapter": 4, "opened_at": "2026-12-05T10:00:00Z", "read_on": ["2026-12-05"]}');
select public.save_study_edit(1, '{
  "languages": {"target": "pl", "books": {"old": "en"}},
  "currentSet": {"collection": "old|en|pl", "set": "batch-2"},
  "collections": {"old|en|pl": {"copies": [], "layout": [
    {"id": "batch-1", "title": "Set 1", "automatic": true, "learned": true, "words": ["old|en|pl|apple"]},
    {"id": "batch-2", "title": "Mine", "words": ["old|en|pl|pear"]}
  ]}}
}', '[]', '{}');
create temporary table before_rename as select public.load_study() as study;

select public.rename_book('old', 'old');
select public.rename_book('missing', 'new');
select pg_temp.check_true(
  public.load_study() = study, 'nothing to rename changes nothing'
) from before_rename;

select public.rename_book('old', 'new');
select pg_temp.check_true(
  public.load_study() = jsonb_set(
    replace(replace(study::text, '"old|', '"new|'), '"old": "en"', '"new": "en"')::jsonb,
    '{revision}', '3'
  ) #- '{words}' #- '{progress}'
    || jsonb_build_object(
      'words', public.load_study()->'words',
      'progress', public.load_study()->'progress'
    ),
  'a renamed book keeps its language, sets and current set'
) from before_rename;
select pg_temp.check_true(
  pg_temp.words() = '{"new|en|pl|apple": ["old", 3], "new|en|pl|pear": ["old", 0]}',
  'a renamed book keeps its words with every right answer');
select pg_temp.check_true(
  (select jsonb_agg(word->'id' order by word->>'word')
    from jsonb_array_elements(public.load_study()->'words') as word)
  = (select jsonb_agg(word->'id' order by word->>'word')
    from jsonb_array_elements(study->'words') as word),
  'renamed words are the same rows') from before_rename;
select pg_temp.check_true(
  public.load_study() #>> '{progress,0,book_key}' = 'new'
    and public.load_study() #>> '{progress,0,chapter}' = '4'
    and (select count(*) = 1 from public.reading_days),
  'a renamed book keeps its progress and reading days');

select public.save_study_edit(3, public.load_study()->'preferences', '[]', '{}');
select pg_temp.answer('legacy', 'apple', 1, 4);
select pg_temp.answer('legacy', 'pear', 2, 4);
select pg_temp.answer('legacy', 'plum', 2, 4);
select public.save_study_edit(4, null, '[{
  "word": "kot", "translation": "cat", "book_id": "legacy",
  "source_language": "pl", "target_language": "en",
  "added_at": "2026-11-01T00:00:00Z", "due": "2026-12-30T00:00:00Z"
}]', '{}');
select public.save_reading_progress('{"book_key": "legacy", "chapter": 1, "opened_at": "2026-12-06T10:00:00Z", "read_on": ["2026-12-05", "2026-12-06"]}');
select public.rename_book('legacy', 'new');
select pg_temp.check_true(
  pg_temp.words() = '{
    "new|en|pl|apple": ["old", 3],
    "new|en|pl|pear": ["legacy", 2],
    "new|en|pl|plum": ["legacy", 2],
    "new|pl|en|kot": ["cat", 0]
  }',
  'two copies of a book join and keep the word practised more');
select pg_temp.check_true(
  public.load_study()->'preferences'->'currentSet'
    = '{"collection": "new|en|pl", "set": "batch-2"}',
  'joining a copy keeps the current set');
select pg_temp.check_true(
  jsonb_array_length(public.load_study()->'progress') = 1
    and public.load_study() #>> '{progress,0,chapter}' = '4'
    and (select count(*) = 2 from public.reading_days)
    and (select count(*) = 1 from public.books),
  'joining a copy keeps the newer key''s progress and every reading day');

select pg_temp.answer('copy', 'plum', 0, 4);
select pg_temp.answer('copy', 'apple', 5, 4);
select public.save_study_edit(4, null, (
  select jsonb_agg(word - 'id' - 'identity' - 'recalled_at'
    || jsonb_build_object('removed_at', now()))
  from jsonb_array_elements(public.load_study()->'words') as word
  where word->>'identity' in ('new|en|pl|plum', 'copy|en|pl|apple')
), '{}');
select public.rename_book('copy', 'new');
select pg_temp.check_true(
  pg_temp.words() @> '{
    "new|en|pl|apple": ["old", 3],
    "new|en|pl|plum": ["copy", 0]
  }',
  'a word outside the trash wins over its copy in it');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d2';
select pg_temp.check_true(
  public.load_study() = study, 'a book of another user is untouched'
) from neighbour;
set local request.jwt.claim.sub = '';
do $$
begin
  perform public.rename_book('old', 'new');
  raise exception 'renaming without an account passed';
exception when insufficient_privilege then null;
end;
$$;
reset role;
select pg_temp.check_true(
  not has_function_privilege('anon', 'public.rename_book(text, text)', 'execute'),
  'only signed-in users rename books');
rollback;
