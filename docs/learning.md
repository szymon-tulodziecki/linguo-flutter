# Local learning

Typing shows the saved translation (target language) and asks for the original
word (source language). It never displays the source sentence. Matching ignores
outer whitespace and letter case, but requires correct spelling and accents.
Edit an ambiguous translation under **Sets → Vocabulary** before practising.

`TypingSession` manages mastery within a session: a miss moves to the end of the
remaining queue; a correct answer removes that word. The session finishes only
when all included words have been typed correctly. Missing translations are
excluded and duplicate identities are collapsed. A failed save leaves the
question retryable. Results are saved when checked, including if the user leaves
before confirming. **I don't know** records Again and reveals the correction.
Wrong answers have red feedback. By default the correction must be retyped;
Profile & preferences can switch this to a simple acknowledgment. Copying a
shown answer never grades Good or removes it from the retry queue.

## FSRS, without an API

The existing `fsrs` Dart dependency runs entirely on the device. Anki also
supports the FSRS algorithm; Linguo uses the Dart implementation, not copied
Anki application code or an Anki web service.

- Correct typed answers and correct quiz answers map to **Good**.
- Incorrect answers map to **Again**.
- Flashcard flips/swipes are ungraded browsing and never change review dates.
- The scheduler uses the package's default parameters and learning/relearning
  steps, with desired retention explicitly set to 0.90. This is a model target,
  not a guarantee of remembering 90%.
- Stability, difficulty, state, step, due date and last review are stored with
  each word locally. Scheduling uses UTC, with dates converted for local storage.
- The in-session retry queue does not wait for the next FSRS due date. Future
  sessions can use **Only words due**, or practise a full book set early.

This is not the full Anki scheduler/product: no per-user parameter optimisation,
complete review-log history, Anki sync or deck import is implemented. Current
card state adapts to answers; the shared model weights are not personalised.
Typing and quiz currently share a word's scheduling state.

Sources: [Anki FSRS documentation](https://docs.ankiweb.net/deck-options.html#fsrs)
and [Dart-FSRS implementation (MIT)](https://github.com/open-spaced-repetition/dart-fsrs).

## Sets and cards

Collections group words by book identity and language pair, in stable batches of
20 by default. Each collection can use 5, 10, 15, 20, 30 or 50 words per set.
Duplicate sets are persisted snapshots of word identities; they share the
underlying words and review history. Changing size does not change copies.
Learning opens with Typing, Flashcards and Quiz. Choose a mode, expand a book in the searchable cover catalog and select a set
to start practising. Sets contains the book collections, vocabulary editor and
sorting by due count, recent additions or title. Flashcards include all translated words
in the chosen set, regardless of due date. Tap/Space flips; swipe or arrow keys
move in either direction. Each new page starts on the word face. Botanical and
Celestial card backs are selectable in Profile & preferences and persisted on
the device, not switched from the browsing screen.

Source words use a shared normalisation policy (lowercase, strip surrounding
punctuation; preserve accents and compound spelling). Same-language pairs are
not eligible for practice. EPUB language resolution recognises common ISO
three-letter aliases and region tags. An unchanged automatic translation is
left for manual review, not silently accepted as a ready flashcard.

Reader capture uses three taps on the same occurrence while capture mode is on.
Triple-tap its highlight again, or use Reader options → Undo last saved word,
to remove a word added during this reading session from the book's sets.
Words saved before this session are not removed by this shortcut. Late
translation responses never recreate deleted words.

Profile & preferences includes an independent Compact interface setting for
smaller controls, headings and artwork, without reducing book text size.

## Activity calendar fixtures

The activity calendar always shows the latest 14 local calendar days. Reading
activity comes from a book's `lastOpenedAt`; practice activity comes from a
word's `lastReview`. Calendar tests intentionally use 19–20 November 2026 as
fixed dates so their expected day positions do not depend on the current clock.

See [interaction guidelines](interaction-guidelines.md) for the reader and UI
decisions to preserve in future work.
