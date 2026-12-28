# Learning guidelines

These are product behavior rules for learning flows. Data persistence follows
[`CODING_STANDARDS.md`](../CODING_STANDARDS.md); reader interactions are in
[`interaction-guidelines.md`](interaction-guidelines.md). How reading, sets, the
calendar and the two algorithms work together, and why, is in
[`decisions/learning-path.md`](decisions/learning-path.md).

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
  correct. Edit ambiguous translations under **Sets → ⋯ → Words**.
- Typing asks only for words that fit the learner's own keyboard: Latin letters,
  or the alphabet of the language they are translated into. Others, such as
  Cyrillic or Japanese words for a Polish reader, are left out, and a set with
  nothing to type says **Needs another keyboard**. They are practised with Quiz
  and Flashcards. When such a set is too small for Quiz, the wrong options come
  from the learner's other words.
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
  the missed words only. That extra practice, like any other answer to a word
  already answered that day, moves no review date. Flashcards show how many cards
  were turned over instead.
  The session never closes by itself.
- In a **Scheduled** session correct typing and quiz answers grade **Good** and
  incorrect answers grade **Again**. Flashcards never grade. The in-session retry
  queue is independent of review due dates; FSRS targets 0.90 desired retention,
  not a guarantee of recall.
- Practice started from a set is **free**: its answers are stored and mark the day
  as practised, but never change FSRS or SM-2 state, the plan or the knowledge
  shown.

- **Listen** reads the word in its own language with the Android text-to-speech
  voice: on the word side of a flashcard, and in Typing and Quiz only after the
  answer, since hearing the word would give it away. It stands beside the word it
  reads: in the corner of the card, on the correct option or next to the answer.
  It never plays by itself.
  When the device has no voice for the language or cannot speak, the app says so.

## Scheduling

- Settings choose the algorithm that plans reviews: FSRS (the default) or
  classic SM-2. One choice applies to every scheduled session, because a
  word has one review date.
- The first graded answer to a word on a day advances both algorithms' card
  state, and the chosen one sets the review date. Later answers that day are
  practice only, so the plan stays as the day's first session left it. Switching therefore loses no history: due words,
  counts and the word's learning state follow the chosen algorithm at once,
  and other devices follow when they next reload the account.
- SM-2 uses quality 4 for **Good** and 1 for **Again**. With only these two
  grades its ease factor stays at 2.5: intervals are 1 day, 6 days, then the
  previous interval times 2.5, at most 100 years. **Again** restarts the card
  with a 1-day interval. A correct answer before the SM-2 review day keeps the
  interval: SM-2 assumes spaced reviews.
- A word reviewed before SM-2 state existed continues from its FSRS schedule:
  its review date, and the interval between its last review and that date.
- No word is ever "learned". It stays with the algorithm and comes back ever less
  often. A book and a set show **knowledge** instead, the mean over their
  translated words of the chance of recall today times how lasting the memory
  is: FSRS stability divided by 30 days, at most 1. One right answer is worth
  about 11%, and a word reaches 100% once its memory lasts a month. A word not
  started counts as 0. It is worked out on the device, whichever algorithm plans, falls
  when reviews are skipped and grows with scheduled answers.

## Collections, sets and cards

- Removing a word from a set keeps the editor open, even for the last word.
  The word goes to the trash, unless another set holds it: then it only leaves
  this set. Its row offers **Undo** until the editor is closed.
- Learning starts with a mode choice. Expand a book in the searchable cover
  catalog and select a set to practise; the catalog shares its rows with Sets.
  Sets contains book collections and the vocabulary editor, with sorting by due
  count, recent additions or title.
- A collection represents a book and source/target language pair. Sets group
  word references; a duplicate in the same language shares the words and
  review history. A duplicate or move into another target language creates
  new cards with their own review history, reusing existing translations for
  that pair. Changing **Words per set** regroups only automatic sets;
  renamed, merged and duplicated sets keep their words.
- Normalize source words, translations and typed answers to lowercase and
  strip surrounding punctuation while preserving accents, combining marks,
  apostrophes and compound-word hyphens.
  Same-language pairs cannot be practised.
- A captured word is translated in its sentence 1.5 seconds after the last
  capture. Words captured one after another, or while a translation is running,
  go together in one request, at most ten at a time, to save the daily quota.
  Waiting words are also translated on leaving the reader or the app, on
  returning to it and on opening a learning mode. When that service fails or its free daily quota is used, the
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
- Flashcards are a preview. Turning a card over marks the day as practised, once
  per card in a session, and changes no review date. There is nothing to grade.
- **Finish** on the last card ends the session on the shared summary: how many
  cards were turned over.

## Trash

- Deleting a set, or a word in **Words** or in a set, moves it to the trash, opened with
  **Sets → ⋯ → Trash**. It waits there for 7 days and is then deleted for good.
- A word in the trash is gone from its sets, **Words**, **Scheduled** and the
  reader's highlights. **Restore** brings it back to its place in its sets with its
  history. Saving the same word again while reading restores it too, with the new
  sentence, and it is translated again for it unless the translation was edited.
- A set in the trash leaves its words in **Words**, but they are not planned
  unless another set holds them. **Restore** puts the set back in its place.
- No place is kept in **Scheduled**: other words are planned meanwhile.
- Days practised with a word stay in the calendar until the word is deleted for
  good.
- Undoing a capture deletes the word at once, unless it was already practised.
  Deleting a collection is final and says so.

## Daily plan

One plan decides what to practise and when. The calendar, the study reminders
and today's practice all read it, so they always agree. Its words are shown as
one set, **Scheduled**, which the learner does not edit or choose.

- **Reading is not studying.** Opening a book is a reading day, answering a
  card is a practice day. Reading never completes a planned session.
- Practice comes in **sessions**, every day, every 2 days (the default) or every 3
  days, chosen in Settings and counted from the last day a planned word was
  answered. A session that was missed waits: the next day becomes its day.
- A session takes the started words that are due by its day, the longest waiting
  first, and then new words. It holds at most 50 words, reviews included. Reviews
  that do not fit wait for the next session, and new words come only if there is
  room.
- Settings also choose how many new words a session brings: 5, 10 (the default),
  15, 20 or 30. They are the next translated words of the chosen book, in the order
  they were saved.
- A session already begun keeps the day until its words are done. **Practise
  early** offers the next session before its day, without the words answered today.
- **Reading and saving words have no limit.** They only make the queue of new words
  longer.
- Only words that belong to a set of their book are planned.
- The chosen algorithm alone sets the review dates the plan uses. A word is
  planned on the first session on or after its review date, never earlier. Both
  algorithms learn from every scheduled answer, so switching moves the whole plan at
  once and switching back restores it.
- A word returns at the earliest the day after it was practised. Days are
  calendar days of the device, not 24-hour periods.
- Later days are a forecast that assumes correct answers and leaves out the
  random spread FSRS adds to real intervals. It is computed again after every
  answer, so a mistake moves the plan.

## The chosen book

- The learner chooses the book that new words come from, with **Change book** on
  the **Scheduled** card at the top of Sets. Until then it is the book whose words
  were saved first. Reading and saving words never change it.
- Changing the book changes only the new words. Words already started stay in their
  reviews, whichever book they come from.
- Only words of the chosen book's language pair are planned. Started words of
  another pair wait and continue when a book of that pair is chosen.
- When the chosen book has no translated words left, new words come from the
  earliest saved book that has some.
- The card shows the book, how much of it is known, how many words were started and
  the next session. Typing and Quiz offer that session above all sets; Flashcards do
  not, because they cannot complete it.
- A book's sets are plain groups for free practice. A word can be in **Set 1** and in
  **Scheduled**; practising it in the set has no consequences.
- Sets marked as learned in older versions stay as they were: they take no new
  captures. The mark is no longer shown.

## Calendar

- Home shows a whole month. Swipe it, or use the arrows, to see earlier months,
  back to the first day with activity, and up to three months ahead.
- When past days cannot be loaded, the calendar says so and still shows today's
  plan. An account that started today has no past days, so it shows no error.
- The calendar follows the date: after midnight it moves on when the app returns
  or the words change.
- A book marks a day with reading, cards mark a day with practice, and a
  graduation cap marks a day with planned practice. Reminders come on the days
  with a cap, and once on the day after a missed one.
- Days are not opened. The **Scheduled** card in Sets shows how many reviews and
  new words the next session has, and starts it.
- Past days come from the stored reviews, free practice and reading days. A word
  deleted for good takes its answers along, so days practised only with it disappear.

## Study reminders

- On Android, ask for notification permission once vocabulary is available.
- When the app goes into the background, schedule a reminder for each of the
  next 14 planned days within 90 days, at the time chosen in Settings (18:00 by
  default). A time that has passed today is skipped. Returning to the app
  cancels them, and leaving schedules them again from the current plan.
- When the first of these days is missed, one more reminder comes the next day,
  unless that day has its own. Practising before it comes cancels it. It is not
  repeated every day.
- A reminder counts the reviews and new words that will be planned that day if
  nothing is practised before it.
- Tapping a reminder opens today's session: Quiz when the words give enough
  answers, otherwise Typing, or Flashcards when the words cannot be typed
  either. Flashcards leave such words in the plan until Quiz or Typing can ask them. Signing out clears the reminders and pending
  navigation.
