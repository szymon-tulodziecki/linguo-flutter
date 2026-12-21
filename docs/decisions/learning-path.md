# Decision: one learning path from reading to review

Accepted on 20 December 2026. This document explains how the parts work together
and why. The exact rules are in [`learning.md`](../learning.md), the stored
fields in [`data-contract.md`](../data-contract.md). Where this document repeats a rule to
show the whole path, `learning.md` is the one to change first.

## Problem

Reading produces words faster than anyone can learn them. After a few books
there are dozens of sets, each with its own review dates. If all of them fed the
calendar, every day would be full and the plan would say nothing. If none did,
the review algorithm would stay invisible.

## Decision

One chosen set drives the daily plan, the calendar and the reminders. The
algorithm chosen in Settings decides when its words return. Everything else can
be read, saved and practised freely, without changing the choice.

```mermaid
flowchart TD
  read[Reading a book] -->|save a word| words[Words of one book and language pair]
  native[Native language] --> words
  words --> sets[Automatic sets]
  size[Words per set] --> sets
  sets --> current[Chosen set]
  current --> plan[Daily plan]
  other[Another set] -->|missed words, at most 10| plan
  plan --> calendar[Calendar]
  plan --> reminders[Reminders]
  plan --> practice[Quiz, Typing, Flashcards]
  current --> practice
  practice -->|every graded answer| both[FSRS and SM-2 state]
  both -->|the algorithm chosen in Settings| plan
  practice -->|right on 3 different days| learned[Mark as learned]
  learned -->|next set in the queue| current
```

## 1. Words become sets while reading

- A saved word joins the collection of its book and language pair. Its automatic
  sets fill in the order the words were saved; a full set starts the next one.
- Saving has no daily limit. A limit would interrupt reading, and the plan does
  not need one, because it only looks at the chosen set.
- A set the user renamed, merged or marked as learned takes no new words.

## 2. What the settings change

| Setting | Effect on sets | Effect on the chosen set |
|---|---|---|
| **Words per set** | Automatic sets of every book are grouped again; renamed, merged, duplicated and learned sets stay | It becomes the set with its first word not practised yet |
| **Native language** | Only words saved from now on use it; they form their own sets | None |
| **Algorithm** | None | Same words, other review dates |
| **Reminder time** | None | Same days, other hour |

**Words per set** is one setting for every book, because it sets the learner's
pace, not a property of a book. Changing the language of an existing set is a
separate action in its options: the words get their own review history, and the
choice follows a converted set.

## 3. The suggested set

- It is the chosen set. Until the first choice it is the first set of the book
  whose words were saved first.
- It is at the top of Sets and the first suggestion in every Learning mode.
- Only the learner moves on from it: by choosing another set, or by marking it as
  learned, which takes the following sets of the book, then its earlier ones, then
  other books. Deleting it moves on in the same order.
- When sets are grouped again, merged or converted, the choice follows its words.

**Mark as learned** needs a right answer for every translated word on 3 different
days. Counting answers was not enough: Quiz, Typing and Quiz again collected three
in one evening, and wrong answers counted too. The days do not have to follow
each other. They are worked out from the stored reviews, so nothing is kept twice
and every device in the same time zone agrees.

## 4. Calendar and reminders

- Past days show what was done: reading from the opened books, practice from the
  stored answers. Reading never counts as practice.
- Today shows the words planned and left. Later days are a forecast that assumes
  right answers, so it is computed again after every answer.
- The reminders come from the same forecast. They are scheduled when the app goes
  into the background, so a missed day gets one more reminder the next day.
- A missed day loses nothing. Its words wait, and at most 50 words of the set are
  planned for one day.

## 5. Practising something else

| What the user does | Chosen set | Plan |
|---|---|---|
| Practises another set | Unchanged | Its missed words join, at most 10 at a time and only in the same two languages |
| Reads and saves words | Unchanged | Unchanged, unless the words fill the chosen set |
| Practises the whole chosen set early | Unchanged | Depends on the algorithm, see below |
| Chooses another set | The new one | Uses the new set; the old one keeps its dates |

Words never practised do not join from other sets. They are not a debt, only words
nobody started.

## 6. Which answers count

| Mode | Right | Wrong |
|---|---|---|
| Quiz | **Good** | **Again** |
| Typing | **Good** | **Again** |
| Flashcards | **Knew it** changes nothing, except for a word that no other mode can ask | **Didn't know** is **Again** |

Turning a card and saying "I knew it" is weak evidence, so it moves no date.
Admitting that a word was not known is reliable.

Only the first graded answer to a word on a day counts. It moves the word's dates
in both algorithms and decides whether the day is one of its right days. Later
answers that day, in any mode or in **Practise these again**, are practice only:
they move nothing and are not stored. The calendar shows the plan of the chosen
set's practice days, so practising it again in quiz, flashcards and typing on the
same day leaves the plan as the first session made it. Only choosing another set,
or another algorithm, changes the plan without a new day's answers.

## 7. Two algorithms

Every graded answer updates both states. Only the chosen one sets the dates the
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

Example: a new word answered right on the day it was planned, starting on day 0.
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

## 8. Keeping it in sync

- The server stores the words, both algorithm states, the first graded answer to
  each word on each day, the edited sets, the chosen set and the settings. The plan is not stored. Each device
  computes it from the same data, so calendar, reminders and practice agree.
- A day is a calendar day of the device.
- Words and reading progress saved offline wait on the device and are sent later.
  A graded answer needs a connection; a failed save can be retried.
- Another device reloads after a change. Reminders are local to each device.

## Rejected alternatives

| Alternative | Why not |
|---|---|
| Plan all sets together | Days fill up with old books and the plan stops being useful |
| Choose the set automatically from what was practised last | One look at another set would move the calendar |
| Limit the words saved per day | It interrupts reading |
| Carry over words never practised | With many sets, the current one would never end |
| Close a set when every word was practised | The learner decides; its reviews still have value |
| Store the plan | It would go stale after every answer and on every other device |

## Limits

- The server does not check the rule for **Mark as learned**; the app does.
- Answers given before the app stored single reviews do not count towards the 3
  days.
- Words in an alphabet that cannot be typed are practised in Quiz. Without another
  word in the same two languages and with a different translation there is no quiz,
  so only then **Knew it** counts as a right answer.
