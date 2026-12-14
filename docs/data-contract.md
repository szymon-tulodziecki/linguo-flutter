# Study data contract

Mobile and the planned web client read and write the same Supabase rows.
Both must follow this document; the Dart models are one implementation of it.

## `study_accounts`

One row per user: `revision` and `preferences`. A settings change advances
the revision the client read; a trigger refuses any other revision, so a
stale client must reload and retry.

## `study_words`

One row per word and user, keyed by `identity`, which the database derives
from the other columns. Clients read it to name words in `deletes`, but never
write it.

| Column | Type | Meaning |
|---|---|---|
| `word` | text | Lowercase source word, surrounding punctuation stripped |
| `translation` | text? | Missing or unconfirmed translations stay null; at most 2000 characters |
| `translation_source` | text? | `context`, `word` (translated without its sentence) or `manual`; null when unknown |
| `lemma` | text? | Dictionary form of the word in its sentence |
| `study_sentence` | text? | Sentence to practise with: a copy of `sentence` or a generated example; null means show the word alone |
| `sentence_translation` | text? | `study_sentence` in the target language, with the translated word between `*` marks; Typing and Quiz use its marked form |
| `sentence` | text | Context sentence from the book; clients clip it to 4000 characters |
| `part_of_speech` | text? | Optional |
| `book_id` | text? | Book key, see below |
| `book_title` | text? | Title at capture time |
| `source_language`, `target_language` | text | ISO 639-1 codes |
| `reader_occurrence` | text? | `chapter:word` position of the capture |
| `auto_batch` | bool | `false` keeps the word out of automatic sets |
| `added_at`, `due`, `last_review` | timestamptz | Scheduling times, sent in UTC |
| `fsrs_state`, `step`, `stability`, `difficulty`, `reps`, `lapses` | number | FSRS card state |
| `version` | integer | Starts at 1 and grows with every saved change |
| `updated_at` | timestamptz | Time of the last saved change |

`identity` is `book_id|source_language|target_language|word`, with
`book_title`, then `unassigned`, standing in for a missing `book_id`. A word's
collection is the identity without the word.

Words are ordered by `added_at`, then `identity`. Automatic sets follow this
order, so every client must use it. An account holds at most 20,000 words.

A word waits for a context translation while `translation` is null or
`translation_source` is `word`. There is no separate queue. Clients replace
only such words, so manual and older translations stay. When an upsert from
an older client lacks `translation_source`, the stored source, lemma, study
sentence and its translation stay as long as the translation is unchanged.

## Translating in context

`POST /functions/v1/translate-words` with the user's session takes
`{source, target, words: [{word, sentence, rewrite}]}`: one language pair, at
most 10 words, sentences up to 1000 characters. `rewrite` asks for an example
in place of a cut, long or missing sentence. It returns `{cards: [{id, lemma,
partOfSpeech, translation, useSentence, example, sentenceTranslation}]}`,
where `id` is the word's index; a word may be missing. `429` with `code: quota_used` carries `retryAt`;
`503` means try later. Both fall back to translating the word alone.

## Loading

`load_study()` returns `{revision, preferences, words}` from one snapshot:
the account's revision (0 before the first settings change), its preferences
and every word row in order, each with `identity` and `version`.

## Live updates

`study_accounts`, `study_words` and `reading_progress` are in the
`supabase_realtime` publication. A running client subscribes to inserts and
updates of its own rows (`user_id=eq.<user id>`). A row it has not seen yet,
such as a newer revision, an unknown word version or different progress,
reloads the account once, a second after the last change, after any edit in
progress. Deletes are not subscribed: with RLS, Realtime cannot check who may
see a deleted row, so another device's deletions are picked up by the reload
when the app returns to the foreground.

A reload can bring a review from another device while a session still holds
the older card. A review is applied only when it is one review newer than the
stored word (`reps`); otherwise the stored review stays and the stale answer
is dropped. A word's identity is computed on the client from the row, because
Realtime payloads may leave out the generated `identity` column.

## Saving

Clients write only through
`save_study_edit(expected_revision, new_preferences, upserts, deletes)`,
which runs in a single transaction:

- `new_preferences`, when not null, replaces the preferences and advances
  `expected_revision` by one. With `expected_revision = 0` it creates the
  account row.
- Each row in `upserts` carries the columns above and the `version` the
  client loaded, or null for a new word.
- `deletes` lists identities to remove.
- It returns `{revision, versions}`: the account's current revision and the
  new version of every upserted word.

Any stale state fails the whole edit with SQLSTATE `40001`: a settings
revision that moved on, an account row that already exists, a word whose
version changed, or a new word that already exists. The client then reloads
and the user retries. Send only the words an edit changed: edits to
different words never conflict.

## Preferences

`preferences` is an object:

| Field | Type |
|---|---|
| `cardDesign` | `botanical` or `celestial` |
| `quizInContext`, `typingInContext` | bool, true when missing |
| `retypeMistakes`, `einkMode`, `compactInterface` | bool |
| `languages` | `{source, target, books: {bookKey: source}}`; `source` may be `auto` |
| `collections` | `{collectionId: {size, layout?, detached?, copies}}` |

A collection without `layout` shows automatic sets: its `autoBatch` words in
order, `size` per set, ids `batch-N`, titles `Set N`. Once edited, `layout`
lists every set as `{id, title, words, automatic}`, where `words` are word
identities. New captures fill the last set only while it is `automatic`, and
a resize regroups only automatic sets. `detached` lists identities kept out
of automatic sets. `copies` holds sets saved before layouts existed.

## `reading_progress`

One row per user and book: `book_key`, `chapter`, `chapter_offset`,
`progress` (0–1), `chapter_count`, `opened_at`.

## Device outbox

When a capture or a reading-progress save fails for any reason other than
the server refusing it (SQLSTATE class 22, 23 or 54), the mobile client keeps it in
a JSON file in the app support folder, `outbox/<user id>.json`:
`{"words": [<study_words row>], "progress": [<reading_progress row>]}`, with
one word per identity and one progress row per book. It survives a restart.

When the app starts or returns, before translating, the client loads the
account if needed and saves every queued word in one `save_study_edit`. Words
already in the account are skipped, so each word is saved once. Queued
progress is upserted unless the account has a later `opened_at` for that book.
Saved entries are then removed from the file; on failure everything stays for
the next attempt. When the server refuses a word for good, the others are
saved one by one, the refused word is dropped and Learning says how many were
left out. Undoing a queued word removes it from the file, and from the account
if a sync had already taken it. An unreadable file is renamed to
`<user id>.json.unreadable` and not overwritten. Nothing else is stored on the
device.

## Book keys

A book key is `epub:` followed by the EPUB's first `dc:identifier`, or
`title:` followed by the lowercase `title/author` when it has none. `|` is
replaced by `/`. Books imported before keys existed had numeric ids; the
mobile client refiles their words under the key on first load.
