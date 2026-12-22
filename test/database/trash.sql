begin;
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000e1', true);
create function pg_temp.check_true(ok boolean, label text)
returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception '%', label; end if;
end;
$$;
create function pg_temp.word(spelling text, version integer, removed text)
returns jsonb language sql as $$
  select jsonb_build_object(
    'word', spelling, 'translation', 'x', 'book_id', 'book',
    'source_language', 'en', 'target_language', 'pl',
    'added_at', '2026-11-01T00:00:00Z', 'due', '2026-12-30T00:00:00Z',
    'version', version, 'removed_at', removed);
$$;
create function pg_temp.sets(trashed text)
returns jsonb language sql as $$
  select jsonb_build_object('collections', jsonb_build_object('book|en|pl',
    jsonb_build_object(
      'copies', '[]'::jsonb,
      'layout', '[{"id": "batch-2", "title": "Set 2", "words": ["book|en|pl|pear"]}]'::jsonb,
      'trash', jsonb_build_array(jsonb_build_object(
        'id', 'batch-1', 'title', 'Set 1', 'removedAt', trashed,
        'words', jsonb_build_array('book|en|pl|apple'))))));
$$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
select public.save_study_edit(0, pg_temp.sets(now()::text), jsonb_build_array(
  pg_temp.word('apple', null, null), pg_temp.word('pear', null, null)), '{}');
select pg_temp.check_true(
  study #> '{preferences,collections,book|en|pl,layout}' @> '[{"id": "batch-2"}]'
    and jsonb_array_length(study #> '{preferences,collections,book|en|pl,layout}') = 1
    and study #> '{preferences,collections,book|en|pl,trash}'
      @> '[{"id": "batch-1", "words": ["book|en|pl|apple"]}]',
  'a set in the trash is kept apart from the sets')
from public.load_study() study;

select public.save_study_edit(1, null, jsonb_build_array(
  pg_temp.word('apple', 1, now()::text)), '{}');
select pg_temp.check_true(
  jsonb_array_length(study->'words') = 1
    and study->'removedWords' @> '[{"word": "apple"}]',
  'a word in the trash is kept apart from the words')
from public.load_study() study;

select public.save_study_edit(1, null, jsonb_build_array(
  pg_temp.word('apple', 2, null) - 'removed_at'), '{}');
select pg_temp.check_true(
  public.load_study()->'removedWords' @> '[{"word": "apple"}]',
  'a client that knows no trash leaves the word in it');
select public.save_study_edit(1, null, jsonb_build_array(
  pg_temp.word('apple', 3, null)), '{}');
select pg_temp.check_true(
  jsonb_array_length(public.load_study()->'words') = 2, 'a word is restored');

select public.save_study_edit(1, null, jsonb_build_array(
  pg_temp.word('apple', 4, (now() - interval '8 days')::text)), '{}');
select pg_temp.check_true(
  public.load_study()->'removedWords' = '[]', 'an expired word is not listed');
select public.save_study_edit(1, null, jsonb_build_array(
  pg_temp.word('apple', null, null)), '{}');
select pg_temp.check_true(
  (select version from public.words where word = 'apple') = 1,
  'an expired word is gone for good and can be saved anew');

select public.save_study_edit(
  1, pg_temp.sets((now() - interval '8 days')::text), '[]', '{}');
select pg_temp.check_true(
  not public.load_study() #> '{preferences,collections,book|en|pl}' ? 'trash'
    and (select count(*) from public.study_sets) = 1,
  'an expired set is gone for good');

do $$
begin
  perform public.empty_trash('00000000-0000-0000-0000-0000000000e1');
  raise exception 'a client emptied a trash' using errcode = 'XX000';
exception when insufficient_privilege then null;
end;
$$;
rollback;
