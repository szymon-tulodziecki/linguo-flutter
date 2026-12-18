begin;
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-000000000001', true),
  ('00000000-0000-0000-0000-000000000002', false),
  ('00000000-0000-0000-0000-000000000003', true);
insert into public.study_accounts (user_id, revision, preferences)
  select id, 1, '{}' from auth.users;
insert into public.study_words (
  user_id, word, translation, source_language, target_language, added_at, due
) select id, 'apple', 'jabłko', 'en', 'pl', now(), now() from auth.users;
insert into public.reading_progress (user_id, book_key, chapter)
  select id, 'book', 1 from auth.users;

create function pg_temp.check_true(ok boolean, label text)
returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception '%', label; end if;
end;
$$;
create function pg_temp.denied(command text)
returns void language plpgsql as $$
begin
  begin
    execute command;
  exception when insufficient_privilege then return;
  end;
  raise exception 'Expected access denial: %', command;
end;
$$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001';
select pg_temp.check_true(count(*) = 1, 'own account only') from public.study_accounts;
select pg_temp.check_true(count(*) = 1, 'own words only') from public.study_words;
select pg_temp.check_true(count(*) = 1, 'own progress only') from public.reading_progress;
select pg_temp.check_true(jsonb_array_length(public.load_study()->'words') = 1, 'RPC reads own words only');
select pg_temp.check_true(count(*) = 0, 'foreign account hidden') from public.study_accounts
  where user_id = '00000000-0000-0000-0000-000000000002';
select pg_temp.check_true(count(*) = 0, 'foreign words hidden') from public.study_words
  where user_id = '00000000-0000-0000-0000-000000000002';
select pg_temp.check_true(count(*) = 0, 'foreign progress hidden') from public.reading_progress
  where user_id = '00000000-0000-0000-0000-000000000002';
select pg_temp.denied($q$insert into public.study_accounts (user_id, revision, preferences)
  values ('00000000-0000-0000-0000-000000000002', 1, '{}')$q$);
select pg_temp.denied($q$insert into public.reading_progress (user_id, book_key)
  values ('00000000-0000-0000-0000-000000000002', 'intruder')$q$);
select pg_temp.denied($q$update public.reading_progress
  set user_id = '00000000-0000-0000-0000-000000000002' where book_key = 'book'$q$);
select pg_temp.denied($q$update public.study_accounts
  set user_id = '00000000-0000-0000-0000-000000000002', revision = 2$q$);
select pg_temp.denied($q$update public.study_words set translation = 'intruder'$q$);
select pg_temp.denied($q$delete from public.study_words$q$);
select pg_temp.denied($q$insert into public.study_words (
  user_id, word, source_language, target_language, added_at, due
) values ('00000000-0000-0000-0000-000000000002', 'intruder', 'en', 'pl', now(), now())$q$);
update public.study_accounts set revision = 2, preferences = '{"intruder":true}'
  where user_id = '00000000-0000-0000-0000-000000000002';
update public.reading_progress set chapter = 99
  where user_id = '00000000-0000-0000-0000-000000000002';
delete from public.reading_progress
  where user_id = '00000000-0000-0000-0000-000000000002';
select public.save_study_edit(1, '{"own":true}', '[]', array['unassigned|en|pl|apple']);
insert into public.reading_progress (book_key, chapter) values ('own', 2);

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000002';
select pg_temp.check_true(count(*) = 1 and bool_and(revision = 1 and preferences = '{}'::jsonb), 'other account unchanged')
  from public.study_accounts;
select pg_temp.check_true(count(*) = 1, 'RPC did not delete another user word') from public.study_words;
select pg_temp.check_true(count(*) = 1 and min(chapter) = 1, 'other progress unchanged')
  from public.reading_progress;
select pg_temp.check_true(jsonb_array_length(public.load_study()->'words') = 1, 'other user reads own word');
select pg_temp.denied('select public.delete_anonymous_account()');

reset role;
insert into public.study_words (
  user_id, word, translation, source_language, target_language, added_at, due
) values ('00000000-0000-0000-0000-000000000001', 'pear', 'gruszka', 'en', 'pl', now(), now());
set local role authenticated;
set local request.jwt.claim.sub = '';
select pg_temp.denied('select public.delete_anonymous_account()');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001';
select public.delete_anonymous_account();
reset role;
select pg_temp.check_true(count(*) = 2 and bool_and(id <> '00000000-0000-0000-0000-000000000001'),
  'only the anonymous caller deleted') from auth.users;
select pg_temp.check_true(count(*) = 2 and bool_and(user_id <> '00000000-0000-0000-0000-000000000001'),
  'anonymous account rows deleted') from public.study_accounts;
select pg_temp.check_true(count(*) = 2 and bool_and(user_id <> '00000000-0000-0000-0000-000000000001'),
  'anonymous words deleted') from public.study_words;
select pg_temp.check_true(count(*) = 2 and bool_and(user_id <> '00000000-0000-0000-0000-000000000001'),
  'anonymous progress deleted') from public.reading_progress;

set local role anon;
set local request.jwt.claim.sub = '';
select pg_temp.denied('select * from public.study_accounts');
select pg_temp.denied('select * from public.study_words');
select pg_temp.denied('select * from public.reading_progress');
select pg_temp.denied('select public.load_study()');
select pg_temp.denied($q$select public.save_study_edit(0, '{}', '[]', '{}')$q$);
select pg_temp.denied('select public.delete_anonymous_account()');
rollback;
