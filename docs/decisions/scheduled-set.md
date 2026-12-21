# Proposal: one scheduled set instead of a chosen set

Status: proposed on 21 December 2026, not implemented. It would replace parts of
[`learning-path.md`](learning-path.md) once built. Already done on the way: only
the first graded answer to a word on a day moves its dates (commit `938e66f`).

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
2. **Words rotate through it.** The set holds **Words per set** places. A word
   gives up its place once it is known (SM-2 interval or FSRS stability of 21
   days). The next translated word of the chosen book, in reading order, takes
   the place. Known words keep their reviews: they join a session when due, but
   hold no place.
3. **The calendar shows sessions, not word dates.** A day is a session day
   when one of these holds:
   - at least half the set size of words are ready;
   - the oldest ready word has waited 2 days;
   - the set has no started word and new words wait.

   A session takes every ready word (at most 50) and new words for the free
   places. Ready means due by that day: set words and known words of the same
   language pair. The forecast still assumes right answers.
4. **The learner chooses a book, not a set.** Changing the book changes where new
   words come from. Words already started keep their progress and stay until
   known, so the plan does not jump. Started words of another language pair
   wait and continue when a book of that pair is chosen again.
5. **Free practice everywhere else.** Every set row in Sets, and every set in
   Learning, offers Typing, Flashcards and Quiz. These answers are stored and
   mark the day as practised in the calendar. They never change FSRS or SM-2
   state.
6. **Removed:** **Switch** and **Practising now** in set rows, **Mark as
   learned** with its rule of 3 different days, **Learned sets** in the
   catalogs, and missed words from other sets joining the plan.

## Implementation plan

### Domain

- `LearningPath` (`lib/data/learning_path.dart`) becomes the scheduled set:
  - `book` (the chosen collection, or the earliest one);
  - `started` (reps > 0, not known, same language pair);
  - `fresh` (unpractised translated words of the book that fill the free places);
  - `reviews` (known words of the pair).

  Drop `current`, `next`, `toRelearn`, `carried`, `SetStage` and
  `canBeMarkedLearned`. Keep `sets` for the catalogs.
- `StudyPlan` (`lib/data/study_plan.dart`) applies the session rule of
  decision 3 day by day. It keeps `days`, `firstAfter` and `wordsFor`, so the
  calendar, reminders and Home keep their API. Today:
  - a session already started keeps the day planned until its ready words are
    done;
  - **Practise** on another day offers the next session early.
- `CapturedWord.toRelearn` and `relearnedOn` go with the carried words.
  `recallDays` stays in the data but is no longer shown.
- `ReviewScheduler` stays as it is.

### Free practice

- `launchStudy` gets `scheduled: bool`. The scheduled card, the calendar and
  Home launch scheduled sessions. Set rows and the Learning catalog launch free
  ones.
- In free sessions, Quiz, Typing and Flashcards do not call
  `ReviewScheduler.grade`. They save `(word, correct, mode, answered_at)`
  through a new `WordService.savePractice`.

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
  - learning, known and waiting counts;
  - the next session;
  - **Practise**.

  Set rows lose `SetStageAction` and get the three mode icons from
  `recent_study_set_card.dart`. Set options lose **Mark as learned** and
  **Switch to this set**.
- Learning: the suggested set becomes **Scheduled**. Recent and catalog sets
  start free practice.
- Home and the calendar: there are no layout changes. The planned icon marks
  session days.

### Documents and tests

- Rewrite `learning-path.md`, and in `learning.md` the parts on sets, the
  plan and relearning. Update `interaction-guidelines.md`: Sets buttons and
  the book menu.
- Replace `current_set_test.dart` with scheduled set tests. Rewrite
  `learning_path_test.dart` and `study_plan_test.dart` for rotation and the
  session rule. Adjust `study_calendar_test.dart`, the reminder tests,
  `learning_layout_test.dart`, `sets_catalog_test.dart`,
  `expanded_set_rows_test.dart` and `large_text_sets_test.dart`.
- Keep the test that more practice on the same day leaves the plan unchanged.

## Open points

- The thresholds (half the set, 2 days) are a first guess to check on real use.
- Whether **Practise** on a day without a session should offer the next session
  early or only the ready words.
- What the thesis compares, now that sessions are batched: SM-2 and FSRS still
  set each word's date, but a word may wait up to 2 days past it.
