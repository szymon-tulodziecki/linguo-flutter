begin;
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000f1', true),
  ('00000000-0000-0000-0000-0000000000f2', true);
create function pg_temp.check_true(ok boolean, label text)
returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception '%', label; end if;
end;
$$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f1';
select public.save_study_edit(0, '{}', '[{
  "word": "apple", "translation": "x", "book_id": "book",
  "source_language": "en", "target_language": "pl",
  "added_at": "2026-11-01T00:00:00Z", "due": "2026-12-30T00:00:00Z"
}]', '{}');
select pg_temp.check_true(
  public.load_study()->'preferences' @> '{"sessionEvery": 2, "newWords": 10}',
  'a new profile has the default rhythm');
select public.save_study_edit(1, '{"sessionEvery": 3, "newWords": 20}', '[]', '{}');
select public.save_study_edit(2, '{"sessionEvery": 9}', '[]', '{}');
select pg_temp.check_true(
  public.load_study()->'preferences' @> '{"sessionEvery": 3, "newWords": 20}',
  'missing or invalid rhythm settings keep the stored ones');

create temporary table before_practice as select public.load_study() as study;
select public.save_practice_answer('book|en|pl|apple', '2026-12-03T10:00:00Z', false, 'typing');
select public.save_practice_answer('book|en|pl|apple', '2026-12-03T11:00:00Z', null, 'flashcards');
select pg_temp.check_true(
  public.load_study() = study, 'free practice leaves the study data unchanged')
from before_practice;
select pg_temp.check_true(
  public.load_activity('2026-12-03', array['2026-12-03T00:00:00Z', '2026-12-04T00:00:00Z']::timestamptz[])
    ->'practised' = '{"2026-12-03": 1}',
  'free practice marks the day and counts each word once');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f2';
select pg_temp.check_true(
  (select count(*) from public.practice_answers) = 0,
  'practice answers are private');
do $$
begin
  perform public.save_practice_answer('book|en|pl|apple', now(), true, 'quiz');
  raise exception 'another account saved an answer' using errcode = 'XX000';
exception when no_data_found then null;
end;
$$;
rollback;
