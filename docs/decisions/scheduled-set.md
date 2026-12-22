```markdown
# Proposal: one scheduled set instead of a chosen set

Status: proposed on 21 December 2026, implemented on 22 December 2026. The rules in
force are in [`learning.md`](../learning.md) and
[`learning-path.md`](learning-path.md); this document keeps the reasoning.

## Problem

The learner chooses one set, and the plan follows the review date of every word
in it. Because every word has its own date, nearly every day gets something to
practise, so the calendar says little. Switching sets moves the whole plan, and
**Mark as learned** with its three-day rule adds a second notion of progress next
to the algorithm's.

## Decisions taken

1. **One scheduled set.** The algorithm keeps a single set, shown as
   **Scheduled**. Each word in it keeps its own SM-2 or FSRS state. The learner
   does not pick a set.
2. **Nothing is ever "learned".** As in FSRS itself, a started word stays with
   the algorithm for good and comes back ever less often. The pace is set by the
   new words a session brings: the next translated words of the chosen book, in
   reading order. Settings choose how many new words a session brings.
3. **The calendar shows sessions, not word dates.** Settings choose how often a
   session comes: every day, every 2 days or every 3 days. A session takes the
   started words of the language pair that are due by that day, then the new words.
   A session holds at most 50 words, reviews included. The longest waiting
   reviews go first, the rest wait for the next session, and new words come only
   if there is room, so a long break does not end in one huge session. The
   forecast still assumes right answers.
   If a session is skipped, the next day becomes the session day.
4. **The learner chooses a book, not a set.** Changing the book changes only
   where new words come from. Words already started stay in their reviews, so the
   plan does not jump. Started words of another language pair wait and continue
   when a book of that pair is chosen again.
5. **Free practice everywhere else.** Every set row in Sets, and every set in
   Learning, offers Typing, Flashcards and Quiz. These answers are stored and
   mark the day as practised in the calendar. They never change FSRS or SM-2
   state. Flashcards act only as a lightweight review/preview mode with no
   real scheduling impact on FSRS or SM-2. **Scheduled** is not one of a book's
   sets: **Set 1** of a book stays a plain group of words, and a word can be in
   both. Typing through **Set 1** without consequences is meant as a way to
   learn, not a side door.
6. **Removed:** **Switch** and **Practising now** in set rows, **Mark as
   learned** with its rule of 3 different days, **Learned sets** in the
   catalogs, missed words from other sets joining the plan, independent SM-2
   scheduling for Flashcards, and **Knew it** buttons.
7. **Knowledge of a book or set, instead of "learned".** It is the mean over
   its translated words of the FSRS recall probability (retrievability) times
   FSRS stability divided by 30 days, at most 1, with words never practised
   counting as 0. Recall alone is 100% right after any answer, even a wrong
   one, so one quiz would show a whole set as known. It is shown on each book in Sets and on the Scheduled card, for example "Moby-Dick
   · you know about 34% · 412 of 1000 words started", and on each set in its
   row. It falls when reviews are skipped and grows with practice. Every word
   keeps FSRS state whichever algorithm plans, so it works under SM-2 too.

## Removing sets and words

| Action | Today | With the scheduled set |
|---|---|---|
| **Remove from set** (set editor) | The word leaves the set and stays in Vocabulary with its history, kept out of automatic sets | Also leaves **Scheduled**: it is no longer brought in as new, and a started word stops coming back. Its SM-2 and FSRS state stays, so restoring it from the trash or adding it to a set resumes it where it was |
| **Delete set** | The set goes; words and history stay in Vocabulary; the chosen set moves on | Moves to a temporary trash list (for example for 7 days), restorable from the trash icon in Sets. Its words leave **Scheduled** as above; no slot is reserved for them, so the next word from the queue takes their place |
| Delete a word in **Vocabulary** | The word and its reviews are deleted; days practised only with it leave the calendar | Moves to the temporary trash list (for example for 7 days), restorable from the trash icon in Sets, and leaves **Scheduled** as above; no slot is reserved for it, so the next word from the queue takes their place. When restored, it returns to **Scheduled** with its history; free practice answers go with it on permanent deletion |
| **Delete collection** (a book's words) | All its words and reviews are deleted | The same; if it was the chosen book, new words come from the earliest remaining book, and started words of other books carry on |

**Scheduled** draws only on words that belong to a set of their book. One
removal therefore does everything: removing a word means "do not teach me this",
for example a name or a wrong capture. The word leaves its set and **Scheduled**
together and keeps its history in Vocabulary. There is no second place to remove
it from. Removal is temporary first: deleted words and sets go to a trash list
(for example for 7 days), and restoring from the trash icon in Sets brings them
back into **Scheduled** in both cases. Once a word falls out of **Scheduled**
completely, no slot waits for it — the next word from the queue takes its place.
The calendar and a book's knowledge are worked out again at once; that is
expected after a deliberate removal.

Sets no longer mark progress, so there is no reason to delete one to tidy up.
The confirmation still says what happens, for example "Delete Set 1? Its 20
words stop being practised in Scheduled. You can restore it for 7 days from the
trash icon in Sets, and the next words from the queue will take its place in the
meantime."

## Implementation plan

### Domain

- `LearningPath` (`lib/data/learning_path.dart`) becomes the scheduled set:
  - `book` (the chosen collection, or the earliest one);
  - `started` (reps > 0, same language pair);
  - `fresh` (unpractised translated words of the book, in reading order).

  Drop `current`, `next`, `toRelearn`, `carried`, `SetStage` and
  `canBeMarkedLearned`. Keep `sets` for the catalogs.
- `StudyPlan` (`lib/data/study_plan.dart`) places sessions by the rhythm of
  decision 3, counted from the last practised day. It keeps `days`, `firstAfter` and `wordsFor`, so the
  calendar, reminders and Home keep their API. Today:
- a session already started keeps the day planned until its ready words are
    done;
- **Practise** on another day offers the next session early.
- `CapturedWord.toRelearn` and `relearnedOn` go with the carried words.
  `recallDays` stays in the data but is no longer shown.
- `ReviewScheduler` gains `recall(word, at)`, which wraps the package's
  `Scheduler.getCardRetrievability` on the word's FSRS card, and stays otherwise
  as it is.
- A `knowledge(words, at)` helper returns the knowledge level and the started count.
  It is computed on the device, never stored, so it always matches the current
  answers. `WordState.known` and `knownAfterDays` no
  longer steer anything; whether they stay as a label is an open point.

### Free practice

- `launchStudy` gets `scheduled: bool`. The scheduled card, the calendar and
  Home launch scheduled sessions. Set rows and the Learning catalog launch free
  ones.
- In free sessions, Quiz, Typing and Flashcards do not call
  `ReviewScheduler.grade`. They save `(word, correct, mode, answered_at)`
  through a new `WordService.savePractice`.
- Flashcards have no separate SM-2 engine and no real scheduling impact on
  FSRS/SM-2; they act only as a low-impact review/preview mode.

### Data (needs a migration, applied to production only after approval)

- New table `practice_answers`:
  - columns: `id`, `word_id` referencing `words` with on delete cascade,
      `answered_at`, `correct`, `mode`;
- RLS through the word's collection owner.
- New RPC `save_practice_answer(word_identity, answered_at, correct, mode)`.
- `load_activity` counts distinct words from `reviews` and `practice_answers`
  for `practised` and `firstPractised`.
- The chosen book reuses `profiles.current_set_id`: choosing a book stores its
  first set, and only the collection is read. No profile column changes.
- `study_sets.learned` and the `recalled_at` list stay in the schema, unused;
  existing learned sets keep taking no new captures.
- Update `test/database/*.sql`, `scripts/test-rls.sh`,
  `test/support/fake_study_server.dart`, and `docs/data-contract.md`.

### Interface

- Sets: `CurrentSetCard` becomes a **Scheduled** card:
  - the book, with **Change book**;
  - started and waiting counts, and how much of the book is known;
  - the next session;
  - **Practise**.

  Book rows in the catalog show the book's knowledge under the title, and set
  rows show the set's. Set rows lose `SetStageAction` and get the three mode
  icons from
  `recent_study_set_card.dart`. Set options lose **Mark as learned**,
  **Knew it**, and **Switch to this set**.
- Learning: the suggested set becomes **Scheduled**. Recent and catalog sets
  start free practice.
- Home and the calendar: there are no layout changes. The planned icon marks
  session days.

### Documents and tests

- Rewrite `learning-path.md`, and in `learning.md` the parts on sets, the
  plan and relearning. Update `interaction-guidelines.md`: Sets buttons and
  the book menu.
- Replace `current_set_test.dart` with scheduled set tests. Rewrite
  `learning_path_test.dart` and `study_plan_test.dart` for new words per
  session, the rhythm and the 50-word cap. Adjust `study_calendar_test.dart`, the reminder tests,
  `learning_layout_test.dart`, `sets_catalog_test.dart`,
  `expanded_set_rows_test.dart` and `large_text_sets_test.dart`.
- Keep the test that more practice on the same day leaves the plan unchanged.
- Test removal:
  - a removed word is no longer brought in and stops coming back;
  - restoring a word or set from the trash icon in Sets brings it back into
      **Scheduled** with its state, while the queue fills any freed slots in the
      meantime;
- deleting the chosen book moves new words to the earliest remaining book.
- Test knowledge:
  - 0% for a new book;
  - it rises after right answers and falls as days pass without practice;
  - it is the same whichever algorithm is chosen.

## How long a book takes

A simulation of 1000 words with the app's own SM-2 and FSRS gave these results.
It used sessions as above, 85% right answers and no cap. "Started" is when the
last new word came in; after that the algorithm only keeps the words fresh.

| New words | Sessions | All started | Words per session in year 1, FSRS (SM-2) | Afterwards |
|---|---|---|---|---|
| 5 | every day | 6.5 months | 29, peak 57 (28, peak 56) | 15 (12) |
| 10 | every day | 3.3 months | 32, peak 82 (29, peak 85) | 16 (12) |
| 10 | every 2 days | 6.5 months | 51, peak 97 (55, peak 106) | 27 (23) |
| 20 | every 2 days | 3.2 months | 53, peak 135 (58, peak 159) | 28 (25) |
| 15 | every 3 days | 6.5 months | 70, peak 124 (84, peak 151) | 38 (36) |

New words per day set how long a book takes. The rhythm only decides whether the
same work comes in small daily sessions or larger ones. The peaks show why the
cap of 50 is needed: with it, new words wait while reviews pile up.

An earlier version of this plan removed words from the set once known, at 21
days. With 20 places that made 1000 words take 3 to 5 years, and it invented a
"learned" state that FSRS does not have.

## Open points

- Defaults: 10 new words every 2 days gives about 50 words a session in the
  first months; 5 new words every day gives about 30 a day. Both start a
  1000-word book in about 6.5 months.
- Show the estimate in Settings, worked out by the same simulation, for example
  "1000 words started in 6.5 months, about 50 words a session".
- Whether **Practise** on a day without a session should offer the next session
  early or only the due words.
- Whether the "known" label (21 days) stays anywhere in the interface, now that
  knowledge covers it.
- Free practice changes no FSRS state, so it does not raise knowledge. Only
  scheduled answers do.
- Flashcards stay as a non-scheduling review/preview mode (no real FSRS/SM-2
  impact), while **Knew it** buttons are removed.
- Temporary trash retention period (e.g. 7 days) and permanent purge behavior
  for thesis data; soft delete would need a migration.
- **Words per set** then only groups the catalogs. It could go, or stay for free
  practice.
- What the thesis compares, now that sessions are batched: SM-2 and FSRS still
  set each word's date, but a word may wait until the next session.

```