insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-000000000101', null),
  ('00000000-0000-0000-0000-000000000102', null),
  ('00000000-0000-0000-0000-000000000103', 'Earlier@example.com');
insert into public.study_accounts (user_id, revision, preferences) values (
  '00000000-0000-0000-0000-000000000101', 7,
  '{
    "cardDesign": "celestial",
    "retypeMistakes": false,
    "quizInContext": true,
    "einkMode": true,
    "compactInterface": false,
    "languages": {"source": "auto", "target": "de", "books": {"epub:dune": "en", "epub:solaris": "auto"}},
    "collections": {
      "epub:dune|en|de": {
        "size": 10,
        "layout": [
          {"id": "batch-1", "title": "Set 1", "words": ["epub:dune|en|de|spice", "epub:dune|en|de|gone"], "automatic": true},
          {"id": "own", "title": "Favourites", "words": ["epub:dune|en|de|worm", "epub:dune|en|de|spice"], "automatic": false}
        ],
        "detached": ["epub:dune|en|de|sand"],
        "copies": [{"id": "batch-2", "title": "Set 2", "words": ["epub:dune|en|de|worm"]}]
      }
    }
  }'
);
insert into public.study_words (
  user_id, word, translation, book_id, book_title, source_language,
  target_language, added_at, due, reps, lapses, version
) values
  ('00000000-0000-0000-0000-000000000101', 'spice', 'Gewürz', 'epub:dune', null, 'en', 'de', '2026-12-01', '2026-12-20', 2, 0, 3),
  ('00000000-0000-0000-0000-000000000101', 'worm', 'Wurm', 'epub:dune', 'Dune', 'en', 'de', '2026-12-02', '2026-12-20', 0, 0, 1),
  ('00000000-0000-0000-0000-000000000101', 'sand', 'Sand', 'epub:dune', 'Dune', 'en', 'de', '2026-12-03', '2026-12-20', 0, 0, 1),
  ('00000000-0000-0000-0000-000000000101', 'ocean', null, null, 'Solaris', 'en', 'de', '2026-12-04', '2026-12-20', 0, 0, 1),
  ('00000000-0000-0000-0000-000000000102', 'kot', 'cat', null, null, 'pl', 'en', '2026-12-05', '2026-12-20', 0, 0, 1);
insert into public.reading_progress (user_id, book_key, chapter, progress) values
  ('00000000-0000-0000-0000-000000000101', 'epub:dune', 4, 0.25),
  ('00000000-0000-0000-0000-000000000102', 'epub:empty', 1, null);
