# Learning guidelines

These are product behavior rules for learning flows. Data persistence follows
[`CODING_STANDARDS.md`](../CODING_STANDARDS.md); reader interactions are in
[`interaction-guidelines.md`](interaction-guidelines.md).

## Practice

- Typing shows the translation and asks for the source word, never its source
  sentence. Match case-insensitively after trimming whitespace, but require
  correct spelling and accents. Edit ambiguous translations under
  **Sets → Vocabulary**.
- A correct answer leaves the session queue; a miss returns to its end.
  Continue until every included word has been recalled correctly. Exclude words
  without translations and collapse duplicate identities.
- Incorrect answers show a readable correction and require acknowledgment
  (optionally after retyping it). Copying a shown answer is not a successful
  recall. A failed save leaves the question retryable.
- Typing and Quiz end on the same summary: the result, the missed words with
  the answers given, the next review dates, and **Practise these again** for
  the missed words only. That extra practice is graded like any other session.
  The session never closes by itself.
- Correct typing and quiz answers grade **Good**; incorrect answers grade
  **Again**. Flashcard browsing is ungraded. The in-session retry queue is
  independent of review due dates; FSRS targets 0.90 desired retention, not a
  guarantee of recall.

## Collections, sets and cards

- Removing a word from a set keeps the editor open, even for the last word.
  Its row offers **Undo** until the editor is closed.
- Learning starts with a mode choice. Expand a book in the searchable cover
  catalog and select a set to practise; the catalog shares its rows with Sets.
  Sets contains book collections and the vocabulary editor, with sorting by due
  count, recent additions or title.
- A collection represents a book and source/target language pair. Sets group
  word references; a duplicate in the same language shares the words and
  review history. A duplicate or move into another target language creates
  new cards with their own review history, reusing existing translations for
  that pair. Changing automatic set size regroups only automatic sets;
  renamed, merged and duplicated sets keep their words.
- Normalize source words, translations and typed answers to lowercase and
  strip surrounding punctuation while preserving accents, combining marks,
  apostrophes and compound-word hyphens.
  Same-language pairs cannot be practised.
- Keep missing or unchanged machine translations open for manual editing;
  do not treat them as ready translations.
- Flashcards include every translated word in the selected set, whether due or
  not. Flip with tap/Space and move between cards with swipe or arrow keys;
  each new page starts on the word face.
