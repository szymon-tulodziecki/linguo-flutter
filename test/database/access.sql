begin;
insert into public.users (email) values ('reader@example.com');
insert into auth.users (id, email, is_anonymous) values
  ('00000000-0000-0000-0000-000000000001', null, true),
  ('00000000-0000-0000-0000-000000000002', 'reader@example.com', false),
  ('00000000-0000-0000-0000-000000000003', null, true);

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
create function pg_temp.fails(command text, state text)
returns void language plpgsql as $$
begin
  begin
    execute command;
  exception when others then
    if sqlstate = state then return; end if;
    raise;
  end;
  raise exception 'Expected SQLSTATE %: %', state, command;
end;
$$;

set local role authenticated;
do $$
declare
  member uuid;
begin
  foreach member in array array[
    '00000000-0000-0000-0000-000000000001',
    '00000000-0000-0000-0000-000000000002',
    '00000000-0000-0000-0000-000000000003'
  ]::uuid[] loop
    perform set_config('request.jwt.claim.sub', member::text, true);
    perform public.save_study_edit(0, '{"collections": {"book|en|pl": {"size": 5, "copies": [], "layout": [{"id": "own", "title": "Own", "words": ["book|en|pl|apple"], "automatic": false}]}}}',
      '[{"word": "apple", "translation": "jabłko", "book_id": "book", "source_language": "en", "target_language": "pl", "added_at": "2026-12-01T00:00:00Z", "due": "2026-12-01T00:00:00Z"}]',
      '{}');
    perform public.save_reading_progress('{"book_key": "book", "chapter": 1}');
  end loop;
end;
$$;

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001';
select pg_temp.check_true(count(*) = 1, 'own profile only') from public.profiles;
select pg_temp.check_true(count(*) = 1, 'own books only') from public.books;
select pg_temp.check_true(count(*) = 1, 'own collections only') from public.collections;
select pg_temp.check_true(count(*) = 1, 'own words only') from public.words;
select pg_temp.check_true(count(*) = 1, 'own sets only') from public.study_sets;
select pg_temp.check_true(count(*) = 1, 'own set words only') from public.study_set_words;
select pg_temp.check_true(count(*) = 1, 'own progress only') from public.reading_progress;
select pg_temp.check_true(count(*) = 9, 'languages are public') from public.languages;
select pg_temp.check_true(jsonb_array_length(public.load_study()->'words') = 1, 'RPC reads own words only');
select pg_temp.denied('select * from public.word_identities');
select pg_temp.denied('select * from public.collection_keys');
select pg_temp.denied('delete from public.reading_days');
select pg_temp.denied($q$insert into public.profiles (user_id, revision)
  values ('00000000-0000-0000-0000-000000000001', 1)$q$);
select pg_temp.denied($q$insert into public.books (user_id, book_key)
  values ('00000000-0000-0000-0000-000000000001', 'own')$q$);
select pg_temp.denied('update public.words set translation = $$intruder$$');
select pg_temp.denied('delete from public.words');
select pg_temp.denied('update public.reading_progress set chapter = 99');
select pg_temp.denied('delete from public.study_sets');
select pg_temp.denied('insert into public.languages values ($$xx$$, $$X$$)');
select pg_temp.denied($q$select public.apply_preferences('00000000-0000-0000-0000-000000000002', '{}')$q$);
select pg_temp.denied($q$select public.ensure_book('00000000-0000-0000-0000-000000000002', 'x', null)$q$);

select pg_temp.fails($q$select public.save_study_edit(0, '{}', '[]', '{}')$q$, '40001');
select pg_temp.fails($q$select public.save_study_edit(1, null,
  '[{"word": "apple", "book_id": "book", "source_language": "en", "target_language": "pl", "added_at": "2026-12-01T00:00:00Z", "due": "2026-12-01T00:00:00Z"}]', '{}')$q$, '40001');
select pg_temp.fails($q$select public.save_study_edit(1, null,
  '[{"word": "pear", "source_language": "en", "target_language": "xx", "added_at": "2026-12-01T00:00:00Z", "due": "2026-12-01T00:00:00Z"}]', '{}')$q$, '23503');
select pg_temp.fails($q$select public.save_study_edit(1, null,
  '[{"word": "apple", "book_id": "book", "source_language": "en", "target_language": "pl", "added_at": "2026-12-01T00:00:00Z", "due": "2026-12-02T00:00:00Z", "reps": 1, "version": 1, "review_mode": "guess"}]', '{}')$q$, '23514');
select public.save_study_edit(1, null,
  '[{"word": "apple", "book_id": "book", "source_language": "en", "target_language": "pl", "added_at": "2026-12-01T00:00:00Z", "due": "2026-12-02T00:00:00Z", "reps": 1, "version": 1}]', '{}');
select pg_temp.check_true(count(*) = 1 and bool_and(mode is null and rating = 3), 'review from a client without modes')
  from public.reviews;
select public.save_study_edit(1, '{"own":true}', '[]', array['book|en|pl|apple']);
select pg_temp.check_true(count(*) = 0, 'own word deleted') from public.words;

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000002';
select pg_temp.check_true(count(*) = 1 and bool_and(revision = 1 and words_per_set = 20), 'other profile unchanged')
  from public.profiles join public.collections using (user_id);
select pg_temp.check_true(count(*) = 1, 'RPC did not delete another user word') from public.words;
select pg_temp.check_true(count(*) = 1, 'other sets unchanged') from public.study_set_words;
select pg_temp.check_true(jsonb_array_length(public.load_study()->'words') = 1, 'other user reads own word');
select pg_temp.denied('select public.delete_anonymous_account()');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000003';
select public.save_study_edit(1, '{"wordsPerSet": 50, "collections": {"book|en|pl": {"copies": []}}}', '[]', '{}');
select pg_temp.check_true(count(*) = 1 and bool_and(words_per_set = 50 and not custom_layout), 'every set resized')
  from public.profiles join public.collections using (user_id);
select pg_temp.check_true(public.load_study()->'preferences' @> '{"wordsPerSet": 50, "collections": {}}'
  and not public.load_study()->'preferences'->'collections' ? 'book|en|pl',
  'resized automatic sets stay automatic');

set local request.jwt.claim.sub = '';
select pg_temp.denied('select public.delete_anonymous_account()');
select pg_temp.fails('select public.load_study()', '42501');
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001';
select public.delete_anonymous_account();
reset role;
select pg_temp.check_true(count(*) = 2 and bool_and(id <> '00000000-0000-0000-0000-000000000001'),
  'only the anonymous caller deleted') from auth.users;
select pg_temp.check_true(count(*) = 2 and bool_and(user_id <> '00000000-0000-0000-0000-000000000001'),
  'anonymous profile deleted') from public.profiles;
select pg_temp.check_true(count(*) = 2 and bool_and(user_id <> '00000000-0000-0000-0000-000000000001'),
  'anonymous books deleted') from public.books;
select pg_temp.check_true(count(*) = 2, 'anonymous words deleted') from public.words;
select pg_temp.check_true(count(*) = 2, 'anonymous progress deleted') from public.reading_progress;

set local role anon;
set local request.jwt.claim.sub = '';
select pg_temp.check_true(count(*) = 9, 'anon reads languages') from public.languages;
select pg_temp.denied('select * from public.profiles');
select pg_temp.denied('select * from public.words');
select pg_temp.denied('select * from public.reading_progress');
select pg_temp.denied('select public.load_study()');
select pg_temp.denied('select * from public.reading_days');
select pg_temp.denied($q$select public.load_activity('2026-12-01', array[now(), now()])$q$);
select pg_temp.denied($q$select public.save_study_edit(0, '{}', '[]', '{}')$q$);
select pg_temp.denied($q$select public.save_reading_progress('{}')$q$);
select pg_temp.denied('select public.delete_anonymous_account()');
rollback;
