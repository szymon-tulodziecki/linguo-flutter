begin;
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000c1', true),
  ('00000000-0000-0000-0000-0000000000c2', true);
create function pg_temp.check_true(ok boolean, label text)
returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception '%', label; end if;
end;
$$;
create function pg_temp.december() returns timestamptz[] language sql as $$
  select array_agg(day::timestamp at time zone 'Europe/Warsaw' order by day)
  from generate_series('2026-12-01'::date, '2027-01-01'::date, '1 day') as day;
$$;
create function pg_temp.review(spelling text, at timestamptz, count integer)
returns jsonb language sql as $$
  select jsonb_build_array(jsonb_build_object(
    'word', spelling, 'translation', 'x', 'book_id', 'book',
    'source_language', 'en', 'target_language', 'pl',
    'added_at', '2026-11-01T00:00:00Z', 'due', '2026-12-30T00:00:00Z',
    'last_review', at, 'reps', count, 'version', nullif(count, 0)
  ));
$$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
select public.save_study_edit(0, '{}', pg_temp.review('apple', null, 0), '{}');
select pg_temp.check_true(
  public.load_study()->'preferences' @> '{"reminderTime": "18:00", "wordsPerSet": 20}',
  'a new profile has the default plan settings');
select public.save_study_edit(1, '{"reminderTime": "07:30", "wordsPerSet": 30}', pg_temp.review('pear', null, 0), '{}');
select public.save_study_edit(2, '{"reminderTime": "25:00", "wordsPerSet": 7}', '[]', '{}');
select public.save_study_edit(3, '{}', '[]', '{}');
select pg_temp.check_true(
  public.load_study()->'preferences' @> '{"reminderTime": "07:30", "wordsPerSet": 30}',
  'missing or invalid plan settings keep the stored ones');

select public.save_study_edit(4, null, pg_temp.review('apple', '2026-12-02T23:30:00Z', 1), '{}');
select public.save_study_edit(4, null, pg_temp.review('apple', '2026-12-03T10:00:00Z', 2), '{}');
select public.save_study_edit(4, null, pg_temp.review('pear', '2026-12-03T11:00:00Z', 1), '{}');
select public.save_study_edit(4, null, pg_temp.review('pear', '2026-12-31T23:30:00Z', 2), '{}');
select public.save_reading_progress('{"book_key": "book", "opened_at": "2026-12-05T10:00:00Z", "read_on": ["2026-12-04", "2026-12-05", "2026-11-30"]}');
select public.save_reading_progress('{"book_key": "book", "opened_at": "2026-12-05T12:00:00Z", "read_on": ["2026-12-05"]}');
select public.save_reading_progress('{"book_key": "other", "opened_at": "2026-12-06T10:00:00Z"}');
select public.save_reading_progress('{"book_key": "unopened"}');
select pg_temp.check_true(
  public.load_activity('2026-12-01', pg_temp.december()) - 'firstRead' - 'firstPractised'
    = '{"practised": {"2026-12-03": 2}, "read": ["2026-12-04", "2026-12-05", "2026-12-06"]}',
  'activity follows the local days of the month');
select pg_temp.check_true(
  activity->>'firstRead' = '2026-11-30'
    and (activity->>'firstPractised')::timestamptz = '2026-12-02T23:30:00Z',
  'activity says when it began')
from public.load_activity('2026-12-01', pg_temp.december()) as activity;

select public.save_study_edit(4, null, jsonb_build_array(
  pg_temp.review('apple', '2026-12-08T10:00:00Z', 3)->0 || '{"lapses": 1}'
), '{}');
select public.save_study_edit(4, null, pg_temp.review('plum', null, 0), '{}');
select pg_temp.check_true(
  array_agg(recalled::timestamptz order by recalled::timestamptz)
    = array['2026-12-02T23:30:00Z', '2026-12-03T10:00:00Z']::timestamptz[],
  'a word lists the times of its right answers only')
from jsonb_array_elements(public.load_study()->'words') as word,
  jsonb_array_elements_text(word->'recalled_at') as recalled
where word->>'word' = 'apple';
select pg_temp.check_true(
  word->'recalled_at' = '[]',
  'a word without answers has an empty list')
from jsonb_array_elements(public.load_study()->'words') as word
where word->>'word' = 'plum';

select public.save_study_edit(4, '{
  "currentSet": {"collection": "book|en|pl", "set": "batch-2"},
  "collections": {"book|en|pl": {"copies": [], "layout": [
    {"id": "batch-1", "title": "Set 1", "automatic": true, "learned": true, "words": ["book|en|pl|apple"]},
    {"id": "batch-2", "title": "Set 2", "automatic": true, "words": ["book|en|pl|pear"]}
  ]}}
}', '[]', '{}');
create temporary table stored_sets as
  select public.load_study()->'preferences' as preferences;
select pg_temp.check_true(
  preferences->'currentSet' = '{"collection": "book|en|pl", "set": "batch-2"}'
    and preferences #> '{collections,book|en|pl,layout,0,learned}' = 'true'
    and not preferences #> '{collections,book|en|pl,layout,1}' ? 'learned',
  'the current set and learned sets are stored') from stored_sets;
select public.save_study_edit(5, (preferences - 'currentSet')
  #- '{collections,book|en|pl,layout,0,learned}', '[]', '{}') from stored_sets;
select pg_temp.check_true(
  public.load_study()->'preferences' = preferences,
  'an older client keeps the current set and learned sets') from stored_sets;
select public.save_study_edit(6, jsonb_set(preferences, '{currentSet}', '{"collection": "book|en|pl", "set": "gone"}'), '[]', '{}') from stored_sets;
select pg_temp.check_true(
  public.load_study()->'preferences'->'currentSet' = 'null',
  'a missing set is not current');
select public.save_study_edit(7, preferences, '[]', '{}') from stored_sets;
select public.save_study_edit(8, preferences #- '{collections,book|en|pl}', '[]', '{}') from stored_sets;
select pg_temp.check_true(
  public.load_study()->'preferences'->'currentSet' = 'null',
  'removing a collection clears its current set');
drop table stored_sets;

set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c2';
select public.save_study_edit(0, '{"currentSet": {"collection": "book|en|pl", "set": "batch-2"}}', '[]', '{}');
select pg_temp.check_true(
  public.load_study()->'preferences'->'currentSet' = 'null',
  'a set of another user cannot be chosen');
select pg_temp.check_true(
  public.load_activity('2026-12-01', pg_temp.december())
    = '{"practised": {}, "read": [], "firstRead": null, "firstPractised": null}',
  'activity of another user is hidden');
select pg_temp.check_true(count(*) = 0, 'reading days of another user are hidden') from public.reading_days;
rollback;
