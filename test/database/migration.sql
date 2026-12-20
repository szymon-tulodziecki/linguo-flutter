begin;
create function pg_temp.check_true(ok boolean, label text)
returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception '%', label; end if;
end;
$$;

set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
create temporary table study as select public.load_study() as data;
select pg_temp.check_true((data->>'revision')::int = 7, 'revision kept') from study;
select pg_temp.check_true(data->'preferences' @> '{
  "cardDesign": "celestial", "retypeMistakes": false, "einkMode": true,
  "languages": {"target": "de", "books": {"epub:dune": "en"}}
}' and not data#>'{preferences,languages}' ? 'source', 'native and book languages kept, Auto is the default') from study;
select pg_temp.check_true(data->'preferences'->'wordsPerSet' = '10', 'the most used set size becomes the global one') from study;
select pg_temp.check_true(
  data#>'{preferences,collections,epub:dune|en|de}' = '{
    "size": 10,
    "layout": [
      {"id": "batch-1", "title": "Set 1", "words": ["epub:dune|en|de|spice"], "automatic": true},
      {"id": "own", "title": "Favourites", "words": ["epub:dune|en|de|worm", "epub:dune|en|de|spice"], "automatic": false}
    ],
    "detached": ["epub:dune|en|de|sand"],
    "copies": [{"id": "batch-2", "title": "Set 2", "words": ["epub:dune|en|de|worm"], "automatic": true}]
  }', 'sets kept, unknown words dropped') from study;
select pg_temp.check_true(
  (select array_agg(w.value->>'identity' order by w.place) from jsonb_array_elements(data->'words') with ordinality as w (value, place))
    = array['epub:dune|en|de|spice', 'epub:dune|en|de|worm', 'epub:dune|en|de|sand', 'Solaris|en|de|ocean'],
  'words and identities kept in order') from study;
select pg_temp.check_true(data->'words'->0 @> '{"book_id": "epub:dune", "book_title": "Dune", "translation": "Gewürz", "version": 3, "reps": 2}',
  'word fields kept, title normalised to the book') from study;
select pg_temp.check_true(data->'progress' @> '[{"book_key": "epub:dune", "chapter": 4, "progress": 0.25}]'
  and jsonb_array_length(data->'progress') = 1, 'progress kept') from study;
select pg_temp.check_true(count(*) = 2, 'one collection per book and pair') from public.collections;

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000102';
select pg_temp.check_true(public.load_study() @> '{"revision": 0, "preferences": {}}'
  and public.load_study()->'words'->0->>'identity' = 'unassigned|pl|en|kot'
  and public.load_study()->'progress'->0->>'book_key' = 'epub:empty', 'account without settings kept');

set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000101';
select public.save_study_edit(7, (select data->'preferences' from study),
  jsonb_build_array((select data->'words'->0 from study)
    || '{"reps": 3, "lapses": 1, "fsrs_state": 3, "stability": 1.5, "last_review": "2026-12-18T10:00:00Z", "review_mode": "flashcards"}'),
  '{}');
select pg_temp.check_true(count(*) = 1 and bool_and(rating = 1 and mode = 'flashcards'
  and reviewed_at = '2026-12-18T10:00:00Z' and state_before = 1 and state_after = 3
  and stability_after = 1.5), 'review recorded with its mode') from public.reviews;
select pg_temp.check_true(public.load_study()#>'{preferences,collections,epub:dune|en|de}'
  = (select data#>'{preferences,collections,epub:dune|en|de}' from study), 'settings round trip');

select public.save_study_edit(8, (select data->'preferences' from study) || '{"collections": {}}', '[]', '{}');
select pg_temp.check_true(public.load_study()->'preferences'->'collections' = '{}'
  and (select count(*) from public.study_sets) = 0, 'cleared sets removed');

select public.save_study_edit(9, null, '[]', array['epub:dune|en|de|worm']);
select pg_temp.check_true(jsonb_array_length(public.load_study()->'words') = 3, 'word deleted by identity');

select pg_temp.check_true(bool_and(algorithm = 'fsrs' and sm2_interval_after = 0), 'older clients keep SM-2 state')
  from public.reviews;
select public.save_study_edit(9, (select data->'preferences' from study) || '{"reviewAlgorithm": "sm2"}',
  jsonb_build_array((select w from jsonb_array_elements(public.load_study()->'words') w where w->>'word' = 'sand')
    || '{"reps": 1, "sm2_ease": 2.5, "sm2_interval": 1, "sm2_repetitions": 1, "sm2_due": "2026-12-19T10:00:00Z", "review_mode": "typing"}'),
  '{}');
select pg_temp.check_true(public.load_study()->'preferences'->>'reviewAlgorithm' = 'sm2', 'algorithm saved');
select pg_temp.check_true(count(*) = 1, 'SM-2 review recorded') from public.reviews
  where algorithm = 'fsrs' and mode = 'typing' and sm2_interval_before is null and sm2_interval_after = 1
    and sm2_due_after = '2026-12-19T10:00:00Z';
select pg_temp.check_true((select w->>'sm2_due' from jsonb_array_elements(public.load_study()->'words') w
  where w->>'word' = 'sand')::timestamptz = '2026-12-19T10:00:00Z', 'SM-2 state loaded');
select public.save_study_edit(10, (select data->'preferences' from study) - 'reviewAlgorithm',
  jsonb_build_array((select w from jsonb_array_elements(public.load_study()->'words') w where w->>'word' = 'sand')
    - 'sm2_ease' - 'sm2_interval' - 'sm2_repetitions' - 'sm2_due' || '{"reps": 2}'),
  '{}');
select pg_temp.check_true(public.load_study()->'preferences'->>'reviewAlgorithm' = 'sm2',
  'settings without the algorithm keep it');
select pg_temp.check_true(count(*) = 1, 'a review without SM-2 state is logged as FSRS') from public.reviews
  where algorithm = 'fsrs' and sm2_interval_before = 1 and sm2_interval_after = 1
    and reviewed_at > '2026-12-18T10:00:00Z';
select public.save_study_edit(11, null,
  jsonb_build_array((select w from jsonb_array_elements(public.load_study()->'words') w where w->>'word' = 'sand')
    || '{"reps": 3, "sm2_ease": 2.5, "sm2_interval": 6, "sm2_repetitions": 2, "sm2_due": "2026-12-25T10:00:00Z"}'),
  '{}');
select pg_temp.check_true(count(*) = 1, 'a review with SM-2 state is logged as SM-2') from public.reviews
  where algorithm = 'sm2' and sm2_interval_after = 6;
create temporary table saved as
  select public.save_reading_progress('{"book_key": "epub:new", "chapter": 2}') as book;
select pg_temp.check_true(book = (select id from public.books where book_key = 'epub:new')
  and (select chapter from public.reading_progress where book_id = book) = 2, 'progress creates its book')
  from saved;
reset role;
select pg_temp.check_true(
  count(*) = 1 and bool_and(email = 'earlier@example.com' and user_id = '00000000-0000-0000-0000-000000000103'),
  'accounts with an address are listed') from public.users;
rollback;
delete from auth.users
  where id in ('00000000-0000-0000-0000-000000000101', '00000000-0000-0000-0000-000000000102',
    '00000000-0000-0000-0000-000000000103');
