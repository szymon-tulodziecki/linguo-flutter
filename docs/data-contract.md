# Study data contract

Mobile and the planned web client read and write the same Supabase rows.
Both must follow this document; the Dart models are one implementation of it.

## `study_accounts`

One row per user. Clients read the row, apply an edit and update it with
`revision = read + 1`, filtered on the revision they read. A trigger refuses
any other revision, so a stale client must reload and retry.

`words` is an array of words:

| Field | Type | Meaning |
|---|---|---|
| `word` | string | Lowercase source word, surrounding punctuation stripped |
| `translation` | string? | Missing or unconfirmed translations stay null |
| `sentence` | string | Context sentence from the book |
| `bookId` | string? | Book key, see below |
| `bookTitle` | string? | Title at capture time |
| `sourceLanguage`, `targetLanguage` | string | ISO 639-1 codes |
| `readerOccurrence` | string? | `chapter:word` position of the capture |
| `autoBatch` | bool | Written only when `false`: the word stays out of automatic sets |
| `addedAt`, `due`, `lastReview` | ISO 8601 | Scheduling times |
| `fsrsState`, `step`, `stability`, `difficulty`, `reps`, `lapses` | number | FSRS card state |

A word's identity is `bookId|sourceLanguage|targetLanguage|word`; its
collection is the identity without the word.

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
