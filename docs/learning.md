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
  correct. Edit ambiguous translations under **Sets → Vocabulary**.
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
  already answered that day, moves no review date.
  The session never closes by itself.
- Correct typing and quiz answers grade **Good**; incorrect answers grade
  **Again**. A flashcard marked **Didn't know** grades **Again**; **Knew it**
  changes review dates only for a word that neither Typing nor Quiz can ask. The in-session retry queue is independent of review
  due dates; FSRS targets 0.90 desired retention, not a
  guarantee of recall.

## Scheduling

- Settings choose the algorithm that plans reviews: FSRS (the default) or
  classic SM-2. One choice applies to Typing, Quiz and Flashcards, because a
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
  that pair. Changing **Words per set** regroups only automatic sets;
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
  for the session only and does not change review dates. A word that cannot be
  typed and has no other word for a quiz would then stay in the plan for ever, so
  for that word **Knew it** grades **Good**. Previous and Next
  browse without grading.
- Grading the last card, or **Finish** on it, ends the session on the shared
  summary: how many cards were known, not known and not checked, the unknown
  words with their translations, and **Practise these again** for them. It
  shows no review dates.

## Daily plan

One plan decides what to practise and when. The calendar, the study reminders
and today's practice all read it, so they always agree.

- **Reading is not studying.** Opening a book is a reading day, answering a
  card is a practice day. Reading never completes a planned practice day.
- A planned day without practice moves its words to the next day, ahead of the
  others. The missed day then shows only what was done on it, for example
  reading.
- **Reading and saving words have no limit.** The plan holds only the words of
  the current set, so a day is never larger than one set, and **Words per set**
  in Settings sets the pace. It is one choice for every book. A merged set of
  more than 50 words is spread over several days.
- Words to relearn from other sets come on top, at most 10 at a time. They go
  first, then the missed words of the set, then its other reviews, the most
  overdue first, then new words.
- The plan is not a block. Any set can be practised at any time; that leaves
  the plan of the current set as it is.
- The chosen algorithm alone sets the review dates the plan uses. A word is
  planned on its review date or, when the day is full, later, never earlier.
  The algorithm's own date does not change. Both algorithms learn from every
  answer, so switching moves the whole plan at once and switching back restores
  it.
- A word returns at the earliest the day after it was practised. Days are
  calendar days of the device, not 24-hour periods.
- Later days are a forecast that assumes correct answers and leaves out the
  random spread FSRS adds to real intervals. It is computed again after every
  answer, so a mistake moves the plan.

## The set being learned

Reading can leave dozens of sets. The user follows one, the **current set**,
and the calendar, the reminders and today's practice use only that one. What is
not learned yet comes along, so old sets never have to be searched for hard
words.

- The current set is shown at the top of Sets, with its progress and the set
  that follows. Tapping it, or **Learning** on its row, starts its practice.
- Every Learning mode suggests the current set first, as **Continue** or
  **Start**. All sets stay below it in both places.
- Only the user changes it: with **Learn** in the catalog, with **Learn this
  set** in the set's options, or by marking it as learned. Reading, saving words
  and practising other sets never do. Until the first choice it is the first set
  of the book whose words were saved first.
- Every set keeps its review dates while another one is current. Switching back
  continues from them, the overdue words first.
- **Mark as learned** closes a set and makes the next one current: first the
  following sets of the same book, then its earlier ones, then the other books,
  without the learned ones. Deleting the current set moves on in the same order.
  **Undo** in the message in Sets, or **Learn again** later, brings the set back
  as the current one with its history.
- A set can be marked as learned only when each of its translated words was
  answered right on 3 different days, in a row or not. More
  answers on one day count once, and wrong answers never count. Until then the
  action is disabled and says why. A set that is not needed can be left by
  choosing another one, or deleted.
- Practising every word does not close a set by itself: its reviews are still
  planned until the user marks it as learned.
- **Words to relearn** from other sets join the current set. A word needs
  relearning from a wrong answer, or **Didn't know** on a flashcard, until it is
  answered right on a later day. At most 10 words of
  the same language pair join at a time, the longest waiting first, and others
  follow as these are learned.
- Words that were never practised do not join. They stay in their own sets.
- Joining changes neither the sets nor the review dates: it is worked out from
  the answers, so it is the same on every device.
- Learned sets are folded under **Learned sets** in the catalogs of Sets and
  Learning. A search still finds them. New captures never join a learned set,
  and a resize keeps it.
- A set shows how many words were practised, **known** when the algorithm counts
  every word as known, or **learned** when the user said so.
- Words outside every set are not planned.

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
- Selecting a day shows what was done or is planned, how many words are reviews
  and new, and which algorithm planned it. Today also names the current set and
  starts the planned practice.
- Past days come from the stored reviews and reading days. Deleting words
  deletes their reviews, so those practice days disappear.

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
- Tapping a reminder opens today's plan: Quiz when the words give enough
  answers, otherwise Typing, or Flashcards when the words cannot be typed
  either. Signing out clears the reminders and pending
  navigation.
