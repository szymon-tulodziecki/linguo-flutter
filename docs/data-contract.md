# Study data contract

Mobile and the planned web client read and write the same Supabase rows.
Both must follow this document; the Dart models are one implementation of it.

## Schema

```mermaid
erDiagram
  languages ||--o{ profiles : "native, source"
  languages ||--o{ books : source
  languages ||--o{ collections : "source, target"
  users |o--o| "auth.users" : "account of"
  profiles |o--|| "auth.users" : ""
  "auth.users" ||--o{ books : owns
  "auth.users" ||--o{ collections : owns
  books |o--o{ collections : "words from"
  books ||--o| reading_progress : ""
  books ||--o{ reading_days : "read on"
  collections ||--o{ words : holds
  collections ||--o{ study_sets : groups
  study_sets ||--o{ study_set_words : lists
  words ||--o{ study_set_words : "listed in"
  words ||--o{ reviews : "reviewed in"
  words ||--o{ practice_answers : "practised in"
  study_sets |o--o| profiles : "chosen book"
```

| Table | Key | Holds |
|---|---|---|
| `languages` | `code` | ISO 639-1 code and name of every supported language |
| `users` | `email`; `user_id` unique | An address that may have an account, in lowercase, and the `auth.users` account that has it; `user_id` is null until the account is created. Guests are not listed |
| `profiles` | `user_id` | `revision` and the settings: `native_language`, `card_design`, `retype_mistakes`, `quiz_in_context`, `eink_mode`, `compact_interface`, `review_algorithm` (`fsrs` or `sm2`), `words_per_set` (words per set, for every book), `reminder_time` (local time of the device), `days_between_sessions` (days between sessions: 1, 2 or 3), `new_words_per_session` (new words per session) and `current_set_id`, any set of the book that new words come from, null until one is chosen |
| `books` | `id`; `(user_id, book_key)` unique | `book_key`, `title` and `source_language`, the language the user chose for the book; null takes it from the EPUB |
| `collections` | `id`; `(user_id, book_id, source_language, target_language)` unique | The words of one book and language pair; `book_id` is null for words without a book. `custom_layout` says whether its sets were edited |
| `words` | `id`; `(collection_id, word)` unique | One captured word: the columns below |
| `study_sets` | `id`; `(collection_id, legacy_copy, set_key)` unique | An edited set: `set_key` (the client's id), `title`, `automatic`, `learned` (marked as learned in an older version; no longer set), `position`, `removed_at` (when it went to the trash, null outside it); `legacy_copy` marks sets saved before layouts existed |
| `study_set_words` | `(set_id, word_id)` | A word's `position` in a set |
| `reviews` | `id` | One review: `reviewed_at`, `rating` (FSRS: 1 forgotten, 3 remembered), the learning `mode` (`typing`, `quiz` or `flashcards`; null from older clients), the `algorithm` chosen at the time (`fsrs` when the client sent no SM-2 state), and the FSRS state, stability, difficulty and due date and the SM-2 interval and due date before and after |
| `practice_answers` | `id` | One answer outside the plan: `answered_at`, `mode` and `correct`, null for a flashcard turned over. It changes no word |
| `reading_progress` | `book_id` | `chapter`, `chapter_offset`, `progress` (0–1), `chapter_count`, `opened_at` |
| `reading_days` | `(book_id, day)` | A calendar day, on the reader's device, on which the book was opened |

Every row belongs to one user through `profiles`, `books` or `collections`.
Clients can read only their own rows and cannot write any table: they use
the functions below. `users` is closed to clients: only the service role
reads and writes it. Creating an account, or giving one an address, fails
unless the address is listed and free; the database then fills in `user_id`.
`save_study_edit` adds a `reviews` row whenever an
upsert raises a word's `reps` by one. Deleting a user deletes all of their rows.

## Word rows

Functions exchange words as rows with these fields. `book_id`, `book_title`,
`source_language` and `target_language` come from the word's collection and
book. Each row read also carries its `id` and `identity`; clients name words
by `identity` in `deletes`, but never write either. A row read also lists
`recalled_at`, the times of the word's right answers from `reviews`, oldest
first. Clients turn them into days of the device; it is never written.

| Column | Type | Meaning |
|---|---|---|
| `word` | text | Lowercase source word, surrounding punctuation stripped |
| `translation` | text? | Missing or unconfirmed translations stay null; at most 2000 characters |
| `translation_source` | text? | `context`, `word` (translated without its sentence) or `manual`; null when unknown |
| `lemma` | text? | Dictionary form of the word in its sentence |
| `study_sentence` | text? | Sentence to practise with: a copy of `sentence` or a generated example; null means show the word alone |
| `sentence_translation` | text? | `study_sentence` in the target language, with the translated word between `*` marks; Quiz uses its marked form |
| `sentence` | text | Context sentence from the book; clients clip it to 4000 characters |
| `part_of_speech` | text? | Optional |
| `book_id` | text? | Book key, see below (not the `books.id`) |
| `book_title` | text? | The book's title |
| `source_language`, `target_language` | text | ISO 639-1 codes |
| `reader_occurrence` | text? | `chapter:word` position of the capture |
| `auto_batch` | bool | `false` keeps the word out of automatic sets |
| `added_at`, `due`, `last_review` | timestamptz | Scheduling times, sent in UTC |
| `fsrs_state`, `step`, `stability`, `difficulty`, `reps`, `lapses` | number | FSRS card state; `due` is the FSRS review date |
| `sm2_ease`, `sm2_interval`, `sm2_repetitions`, `sm2_due` | number, timestamptz? | SM-2 card state; `sm2_due` is null until the first review graded with SM-2 state; until then clients continue SM-2 from the FSRS `due` and the interval since `last_review`. A row without `sm2_ease` keeps the stored SM-2 state |
| `removed_at` | timestamptz? | When the word went to the trash; null outside it. A row without the field keeps the stored value |
| `version` | integer | Starts at 1 and grows with every saved change |
| `updated_at` | timestamptz | Time of the last saved change |

In the `words` table `due`, `last_review` and `sm2_due` are the columns `due_at`,
`last_reviewed_at` and `sm2_due_at`; the rows keep the shorter names, which every
client version reads and writes.

`identity` is `book_id|source_language|target_language|word`, with
`book_title`, then `unassigned`, standing in for a missing `book_id`. A word
saved with only a `book_title` belongs to a book keyed by that title. A word's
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

`load_study()` returns `{revision, preferences, words, removedWords, progress}` from one
snapshot: the profile's revision (0 before the first settings change), the
preferences built from the tables, every word row in order, each with `id`,
`identity` and `version`, the same for words in the trash, and the reading progress of every book with its
`book_id` and `book_key`.

## Activity

`load_activity(first_day, day_starts)` returns the practice and reading days of
1 to 366 days. `day_starts` lists the local midnights of those days as
timestamps, and the midnight after the last one, so a day may have 23 or 25
hours. The result is `{practised: {"YYYY-MM-DD": words}, read: ["YYYY-MM-DD"],
firstRead: "YYYY-MM-DD" | null, firstPractised: timestamp | null}`: the number of different words
practised on a day, from `reviews` and `practice_answers`, and the days
in `reading_days`. Days without activity are left out. The last two say when the
account's activity began, whatever days were asked for.

## Live updates

`profiles`, `words` and `reading_progress` are in the `supabase_realtime`
publication. A running client subscribes to inserts and updates of its
profile (`user_id=eq.<user id>`) and of words and progress, which RLS limits
to its own. Every settings change advances the profile's revision, so it
also covers books, collections and sets. A row it has not seen yet, such as a
newer revision, an unknown word `id` or `version`, or different progress for
a `book_id`, reloads the account once, a second after the last change, after any edit in
progress. Deletes are not subscribed: with RLS, Realtime cannot check who may
see a deleted row, so another device's deletions are picked up by the reload
when the app returns to the foreground.

A reload can bring a review from another device while a session still holds
the older card. A review is applied only when it is one review newer than the
stored word (`reps`); otherwise the stored review stays and the stale answer
is dropped.

## Saving

Clients write only through
`save_study_edit(expected_revision, new_preferences, upserts, deletes)`,
which runs in a single transaction:

- `new_preferences`, when not null, replaces the preferences and advances
  `expected_revision` by one. With `expected_revision = 0` it creates the
  profile. The preferences are stored in `profiles`, `books`, `collections`,
  `study_sets`, `study_set_words` and `words.detached`; set words that name no
  saved word are dropped.
- Each row in `upserts` carries the columns above and the `version` the
  client loaded, or null for a new word. A graded word also carries
  `review_mode`: `typing`, `quiz` or `flashcards`.
- `deletes` lists identities to remove.
- It returns `{revision, versions, ids}`: the profile's current revision and
  the new version and `id` of every upserted word.

`rename_book(old_key, new_key)` gives a book its EPUB key when it was saved
under an id made by an old app version. The words stay the same rows, so their
answers, sets and reading days stay too. When both keys exist, the two copies
join: of a word saved twice, the one practised more stays, then the one under
the new key. It advances the settings revision.

Saves of one user run one at a time. Any stale state fails the whole edit with SQLSTATE `40001`: a settings
revision that moved on, a profile that already exists, a word whose
version changed, or a new word that already exists. The client then reloads
and the user retries. Send only the words an edit changed: edits to
different words never conflict.

## Preferences

Functions exchange the preferences as one object:

| Field | Type |
|---|---|
| `cardDesign` | `botanical` or `celestial` |
| `reviewAlgorithm` | `fsrs` (default) or `sm2`; leaving it out keeps the stored choice |
| `wordsPerSet` | 5, 10, 15, 20 (default), 30 or 50; another value or leaving it out keeps the stored one |
| `reminderTime` | `HH:MM`, `18:00` by default; an invalid value or leaving it out keeps the stored one |
| `sessionEvery` | 1, 2 (default) or 3; another value or leaving it out keeps the stored one |
| `newWords` | 5, 10 (default), 15, 20 or 30; another value or leaving it out keeps the stored one |
| `currentSet` | `{collection, set}`, a collection id and a set id, or null; a set that is not stored becomes null. Only the collection is read: it is the chosen book |
| `quizInContext` | bool, true when missing |
| `retypeMistakes`, `einkMode`, `compactInterface` | bool |
| `languages` | `{target, books: {bookKey: source}}`; a book left out, or sent as `auto`, takes its language from the EPUB. A `source` sent by older clients is ignored |
| `collections` | `{collectionId: {layout?, detached?, copies, trash?}}`; `load_study` also repeats `wordsPerSet` as `size` for older clients, and a `size` sent by them is ignored |

A collection without `layout` shows automatic sets: its `autoBatch` words in
order, `wordsPerSet` per set, ids `batch-N`, titles `Set N`. Once edited, `layout`
lists every set as `{id, title, words, automatic, learned?}`, where `words` are
word identities and `learned` is present only when true. New captures fill the
last set only while it is `automatic` and not learned, and a resize regroups
only such sets. Choosing a book stores the
`layout`. A client that leaves out `currentSet` is older than both: its save
keeps the stored current set and learned marks. `detached` lists identities kept out
of automatic sets. `copies` holds sets saved before layouts existed.

`trash` lists deleted sets like `layout`, each with `removedAt`. Their ids are not
reused. A client that leaves it out does not know the trash: the stored sets in it
are kept, under a new id when the client uses theirs. An empty list empties it.

## Trash

A word with `removed_at` and a set with `removedAt` are in the trash. They are listed
for 7 days and then no longer returned; the next `save_study_edit` of the user deletes
them for good, a word with its answers. Until then a word keeps its row, sets and
answers, so clearing `removed_at` restores it. A capture of a word in the trash
restores it instead of adding a new one, also when a client that does not know the
trash saves it without a `version`. `deletes` skips the trash.

## Free practice

`save_practice_answer(word_identity, answered_at, correct, mode)` stores one answer
given outside the plan. `correct` is null exactly when `mode` is `flashcards`. An
unknown word fails with SQLSTATE `P0002`.

## Reading progress

`save_reading_progress(bookmark)` takes `{book_key, chapter, chapter_offset,
progress, chapter_count, opened_at, read_on}`, replaces the book's progress,
creating the book if needed, adds the local dates in `read_on` (`YYYY-MM-DD`)
to `reading_days`, and returns the book's `id`. Without `read_on`, from an older
client, the UTC date of `opened_at` is used.

## Device outbox

When a capture or a reading-progress save fails for any reason other than
the server refusing it (SQLSTATE class 22, 23 or 54), the mobile client keeps it in
a JSON file in the app support folder, `outbox/<user id>.json`:
`{"words": [<word row>], "progress": [<bookmark>]}`, with
one word per identity and one progress row per book. A newer progress row keeps
the `read_on` dates of the one it replaces. It survives a restart.

When the app starts or returns, before translating, the client loads the
account if needed and saves every queued word in one `save_study_edit`. Words
already in the account are skipped, so each word is saved once. Queued
progress is upserted unless the account has a later `opened_at` for that book.
Saved entries are then removed from the file; on failure everything stays for
the next attempt. When the server refuses a word for good, the others are
saved one by one, the refused word is dropped and Learning says how many were
left out. A refused reading position is dropped and reported the same way, so it
does not hold back other books. Undoing a queued word removes it from the file,
and from the account if a sync had already taken it. An unreadable file is
renamed to `<user id>.json.unreadable` and not overwritten. Nothing else is
stored on the device.

## Book keys

A book key is `epub:` followed by the EPUB's first `dc:identifier`, or
`title:` followed by the lowercase `title/author` when it has none. `|` is
replaced by `/` and the key of a newly imported book is cut to 512 characters.
Books imported before keys existed had numeric ids; the mobile client refiles
their words under the key on first load.
