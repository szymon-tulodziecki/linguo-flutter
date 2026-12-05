# Learning guidelines

These are product behavior rules for learning flows. Data persistence follows
[`CODING_STANDARDS.md`](../CODING_STANDARDS.md); reader interactions are in
[`interaction-guidelines.md`](interaction-guidelines.md).

## Practice

- Typing shows the translation and asks for the source word; never show the
  source sentence as a clue. Match case-insensitively after trimming whitespace,
  but require correct spelling and accents.
- A correct answer leaves the session queue; a miss returns to its end.
  Continue until every included word has been recalled correctly. Exclude words
  without translations and collapse duplicate identities.
- Incorrect answers show a readable correction and require acknowledgment
  (optionally after retyping it); copying a shown answer is not a successful
  recall.
- Correct typing and quiz answers grade **Good**; incorrect answers grade
  **Again**. Flashcard flips and browsing are ungraded and never affect review
  scheduling. The in-session retry queue is independent of due dates.
- Keep FSRS scheduling behavior consistent across typing and quiz. It targets
  0.90 desired retention; this is not a guarantee of recall.

## Words, collections and sets

- Normalize source words to lowercase and strip surrounding punctuation while
  preserving accents, combining marks, apostrophes and compound-word hyphens.
- A collection represents a book and source/target language pair. Sets group
  word references; duplicating a set copies those references, not the words or
  their review history. Changing automatic set size does not alter duplicates.
- Keep missing or unchanged machine translations open for manual editing;
  do not treat them as ready translations. Same-language pairs cannot be
  practised.
- Learning offers typing, flashcards and quiz for each set. Flashcards include
  all translated words in the selected set, whether due or not. Flip with
  tap/Space and move between cards with swipe or arrow keys; new pages start
  on the word face.

See the focused tests under [`test/`](../test/) for additional verified
behavior and edge cases.
