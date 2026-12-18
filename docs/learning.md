# Learning guidelines

These are product behavior rules for learning flows. Data persistence follows
[`CODING_STANDARDS.md`](../CODING_STANDARDS.md); reader interactions are in
[`interaction-guidelines.md`](interaction-guidelines.md).

## Languages

- **Settings → Native language** is the one target language for new captures.
  Existing sets keep their language.
- A book only chooses the language it is read in, from **Reader options →
  Book language**; it is stored per book.
- **Set options → Change language…** asks for the language, then whether to
  create a new set in it (the original stays, the words get their own review
  history) or convert this set. **Duplicate set** copies the set in the same
  language.

## Practice

- Typing shows only the word's translation, chosen for its sentence in the
  book, and a field for the answer in the language being learned. It shows no
  sentence, since the sentence or its translation can give the answer away.
- Match typed answers case-insensitively after trimming whitespace, but require
  correct spelling and accents. The dictionary form (`go` for `went`) is also
  correct. Edit ambiguous translations under **Sets → Vocabulary**.
- Quiz shows the source sentence with the word replaced by its translated form
  (`They poszli home`) and asks which word fits. Without a
  sentence it shows the translation alone. The options are words in the source
  language, as captured; after the answer the original sentence is shown.
  Wrong options come from the learner's words, first those with the same part
  of speech, never another word with the same translation. Another form of the
  asked word is offered only when there is nothing else.
- Quiz uses the book's sentence when it is complete, makes sense and has at most
  20 words (40 characters in Japanese), otherwise a shorter generated example
  marked as not from the book. Without either it shows the word alone.
- **Settings → Answers** turns context on or off for Quiz. Off means single
  words only. It is on by default.
- A correct answer leaves the session queue; a miss returns to its end,
  unless retyping is on and the shown answer was copied.
  Continue until every included word has been answered. Exclude words
  without translations and collapse duplicate identities.
- Incorrect answers show a readable correction and require acknowledgment
  (optionally after retyping it). Copying a shown answer is not a successful
  recall: the word stays missed and graded **Again**. A failed save leaves the question retryable.
- Typing, Quiz and Flashcards end on the same summary: the result, the missed words with
  the answers given, and **Practise these again** for
  the missed words only. That extra practice is graded like any other session.
  The session never closes by itself.
- Correct typing and quiz answers grade **Good**; incorrect answers grade
  **Again**. A flashcard marked **Didn't know** grades **Again**; **Knew it**
  does not change review dates. The in-session retry queue is independent of review
  due dates; FSRS targets 0.90 desired retention, not a
  guarantee of recall.

## Scheduling

- Settings choose the algorithm that plans reviews: FSRS (the default) or
  classic SM-2. One choice applies to Typing, Quiz and Flashcards, because a
  word has one review date.
- Every graded answer advances both algorithms' card state, and the chosen one
  sets the review date. Switching therefore loses no history: due words,
  counts and the word's learning state follow the chosen algorithm at once,
  and other devices follow when they next reload the account. The study
  reminder is recalculated the next time the app goes into the background.
- SM-2 uses quality 4 for **Good** and 1 for **Again**. With only these two
  grades its ease factor stays at 2.5: intervals are 1 day, 6 days, then the
  previous interval times 2.5, at most 100 years. **Again** restarts the card
  with a 1-day interval. A correct answer before the SM-2 review date, such
  as a repeat in the same session, keeps the interval: SM-2 assumes spaced
  reviews.
- A word reviewed before SM-2 state existed continues from its FSRS schedule:
  its review date, and the interval between its last review and that date.
  A word counts as known once its interval reaches 21 days (FSRS: its
  stability).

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
- Captured words are translated in their sentence, ten at a time: when ten are
  waiting, on leaving the reader or the app, on returning to it and on opening
  a learning mode. When that service fails or its free daily quota is used, the
  word is translated alone and translated again in context later. **Translate
  automatically** in the word editor falls back the same way. A manual
  translation is never replaced, and a new translation keeps the review history.
- Strip numbers, codes, links and bracketed notes from machine translations
  (`pola nd1` becomes `pola`); a result with nothing left or over five words
  counts as missing. Translation failures never interrupt reading: Learning
  shows how many words are waiting and offers **Try again**.
- Keep missing or unchanged machine translations open for manual editing;
  do not treat them as ready translations.
- Flashcards show single words without sentences and include every translated
  word in the selected set, whether due or not. Flip with tap/Space and move between cards with swipe or arrow keys;
  each new page starts on the word face.
- After flipping, **Knew it** (Y) and **Didn't know** (N) record a self-check
  and move to the next card. Admitting a card was not known is reliable, so
  **Didn't know** grades the card **Again**, once per card in a session; a
  failed save keeps the card so the user can retry. Recognising a card is
  weaker evidence than typing or choosing the answer, so **Knew it** is kept
  for the session only and does not change review dates. Previous and Next
  browse without grading.
- Grading the last card, or **Finish** on it, ends the session on the shared
  summary: how many cards were known, not known and not checked, the unknown
  words with their translations, and **Practise these again** for them. It
  shows no review dates.

## Study reminders

- On Android, ask for notification permission once vocabulary is available.
- When the app goes into the background, schedule one reminder for the next
  day, pointing to the set with the most translated words due at that time.
  If none are due, do not schedule a reminder. Returning to the app cancels it.
- Tapping the reminder opens practice for that set. A removed set is ignored;
  signing out clears the scheduled reminder and pending navigation.
