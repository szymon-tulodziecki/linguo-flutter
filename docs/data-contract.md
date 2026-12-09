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

## Loading

`load_study()` returns `{revision, preferences, words}` from one snapshot:
the account's revision (0 before the first settings change), its preferences
and every word row in order, each with `identity` and `version`.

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

## Book keys

A book key is `epub:` followed by the EPUB's first `dc:identifier`, or
`title:` followed by the lowercase `title/author` when it has none. `|` is
replaced by `/`. Books imported before keys existed had numeric ids; the
mobile client refiles their words under the key on first load.
