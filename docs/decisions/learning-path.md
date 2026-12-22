# Decision: one learning path from reading to review

Accepted on 20 December 2026, changed on 22 December 2026: one **Scheduled** set
replaced the set chosen by the learner, see [`scheduled-set.md`](scheduled-set.md).
This document explains how the parts work together and why. The exact rules are in
[`learning.md`](../learning.md), the stored fields in
[`data-contract.md`](../data-contract.md). Where this document repeats a rule to
show the whole path, `learning.md` is the one to change first.

## Problem

Reading produces words faster than anyone can learn them. After a few books
there are dozens of sets. If the learner had to choose one, switching would move
the whole plan, and if every word came on its own date, nearly every day would have
something to practise and the calendar would say little.

## Decision

The app keeps one **Scheduled** set. It drives the sessions, the calendar and the
reminders. The learner chooses a book, a rhythm and an algorithm. Everything else
can be read, saved and practised freely, without changing the plan.

```mermaid
flowchart TD
  read[Reading a book] -->|save a word| words[Words of one book and language pair]
  native[Native language] --> words
  words --> sets[Sets of the book]
  size[Words per set] --> sets
  sets -->|new words of the chosen book| scheduled[Scheduled]
  rhythm[Rhythm and new words per session] --> scheduled
  scheduled --> plan[Sessions]
  plan --> calendar[Calendar]
  plan --> reminders[Reminders]
  plan --> practice[Quiz and Typing]
  practice -->|first answer of the day| both[FSRS and SM-2 state]
  both -->|the algorithm chosen in Settings| scheduled
  both --> knowledge[Knowledge of a book or set]
  sets --> free[Free practice: Quiz, Typing, Flashcards]
  free -->|practised day only| calendar
```

## 1. Words become sets while reading

- A saved word joins the collection of its book and language pair. Its automatic
  sets fill in the order the words were saved; a full set starts the next one.
- Saving has no daily limit. A limit would interrupt reading, and the plan does
  not need one, because a session brings only a few new words.
- A set the user renamed or merged takes no new words.

## 2. What the settings change

| Setting | Effect on sets | Effect on **Scheduled** |
|---|---|---|
| **Practice sessions** | None | Same words, other session days |
| **New words per session** | None | A book is started sooner or later |
| **Words per set** | Automatic sets of every book are grouped again; renamed, merged and duplicated sets stay | None |
| **Native language** | Only words saved from now on use it; they form their own sets | None |
| **Algorithm** | None | Same words, other review dates |
| **Reminder time** | None | Same days, other hour |

## 3. The Scheduled set

- It holds the started words of the chosen book's language pair and brings new words
  from that book. Changing the book changes only where new words come from.
- Nothing in it is ever learned. As in FSRS itself, a word stays and comes back ever
  less often. Progress is shown as knowledge: how likely the words of a
  book or set are recalled today and how long that memory lasts.
- A session holds at most 50 words, reviews first. Reviews that do not fit wait, so
  a long break does not end in one huge session.
- One removal takes a word out of its set and **Scheduled**. Deleted sets and words
  wait 7 days in the trash.

## 4. Calendar and reminders

- Past days show what was done: reading from the opened books, practice from the
  stored answers, scheduled or free. Reading never counts as practice.
- Today shows the words planned and left. Later days are a forecast that assumes
  right answers, so it is computed again after every answer.
- The reminders come from the same forecast. They are scheduled when the app goes
  into the background, so a missed day gets one more reminder the next day.
- A missed session loses nothing. It waits for the next day.

## 5. Practising something else

| What the user does | Plan |
|---|---|
| Practises any set of a book | Unchanged; the day counts as practised |
| Turns flashcards | Unchanged; the day counts as practised |
| Reads and saves words | New words join the end of the queue |
| Practises the next session early | The answered words move and the rhythm counts from today |
| Chooses another book | New words come from it; started words keep their dates |

Typing through a set without consequences is meant as a way to learn, not a side
door.

## 6. Which answers count

| Mode | Scheduled session | Free practice |
|---|---|---|
| Quiz, Typing | Right is **Good**, wrong is **Again** | Stored, moves nothing |
| Flashcards | Not offered for a session | Stored, moves nothing |

Turning a card and saying "I knew it" is weak evidence, so flashcards only preview.

Only the first scheduled answer to a word on a day counts. It moves the word's dates
in both algorithms. Later answers that day, in any mode or in **Practise these
again**, move nothing, so the plan stays as the day's first session left it.

## 7. Two algorithms

Every counted answer updates both states. Only the chosen one sets the dates the
plan uses. Switching is therefore immediate and loses no history.

| | SM-2 | FSRS |
|---|---|---|
| Keeps per word | Interval, right answers in a row, ease factor | Stability, difficulty, learning state |
| Question it answers | Which step of the series is next? | When does the chance of recall fall to 90%? |
| Right, on time | 1 day, 6 days, then the interval × 2.5 | Stability grows with every recall, less for difficult words |
| Right, too early | Ignored until the review day | Counts, but less than on time |
| Right, late | The same next interval | A longer one: the word was remembered for longer |
| Wrong | Starts again with 1 day | Stability falls, difficulty grows |

The ease factor of SM-2 stays at 2.5, because the app grades only right and wrong.

Example: a new word answered right on its review date, starting on day 0, with a
session every day. With a slower rhythm a word waits for the next session.
Practice days are 0, 1, 7, and the next review is day 22 in SM-2 and day 28 in
FSRS. The next answer gives:

| Next answer | SM-2 | FSRS |
|---|---|---|
| Right, halfway to the review | Keeps day 22 | 46 days later |
| Right, on the day | 38 days later | 67 days later |
| Right, 10 days late | 38 days later | 82 days later |
| Wrong, at any time | The next day | The next day |

A new word answered right comes back the next day in both algorithms, and so does
any word answered wrong. More answers on the same day change nothing.

The FSRS numbers leave out the small random spread that it adds to real
intervals. `test/review_examples_test.dart` checks the table and the same-day
rule.

The notebook [`simulation.ipynb`](../../simulations/simulation.ipynb) compares both
on 1000 words, with Leitner as a reference.

## 8. Keeping it in sync

- The server stores the words, both algorithm states, the first scheduled answer to
  each word on each day, free practice answers, the edited sets, the chosen book, the
  trash and the settings. The plan and knowledge are not stored. Each device computes
  them from the same data, so calendar, reminders and practice agree.
- A day is a calendar day of the device.
- Words and reading progress saved offline wait on the device and are sent later.
  An answer needs a connection; a failed save can be retried.
- Another device reloads after a change. Reminders are local to each device.

## Rejected alternatives

| Alternative | Why not |
|---|---|
| Let the learner choose a set to follow | Switching moves the whole plan, and nearly every day has something to practise |
| **Mark as learned**, by hand or after 21 days | It invents a state that neither algorithm has, and made 1000 words take 3 to 5 years |
| Let practice in any set move review dates | One look at another set would move the calendar |
| Limit the words saved per day | It interrupts reading |
| Take every due review, however many | After a break one session could hold hundreds of words |
| Store the plan | It would go stale after every answer and on every other device |

## Limits

- Free practice does not raise knowledge, because it changes no FSRS state.
- **Practise early** can be repeated on one day, and each time brings new words.
- A session whose words can be neither typed nor asked in Quiz opens Flashcards, and
  its words stay planned. This needs an alphabet the learner cannot type and no word
  with a different translation to build a quiz from.
