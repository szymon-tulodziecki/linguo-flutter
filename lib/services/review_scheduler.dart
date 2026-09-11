import 'package:fsrs/fsrs.dart' as fsrs;

import '../data/captured_word.dart';

class ReviewScheduler {
  // Local FSRS, also used by Anki. Shared defaults, not personalised weights.
  static final _scheduler = fsrs.Scheduler(desiredRetention: 0.9);

  static CapturedWord grade(CapturedWord word, bool known, {DateTime? at}) {
    final now = (at ?? DateTime.now()).toUtc();

    final card = fsrs.Card(
      cardId: word.identity.hashCode,
      state: fsrs.State.fromValue(word.fsrsState),
      step: word.step,
      stability: word.stability,
      difficulty: word.difficulty,
      due: word.due.toUtc(),
      lastReview: word.lastReview?.toUtc(),
    );

    final reviewed = _scheduler
        .reviewCard(
          card,
          known ? fsrs.Rating.good : fsrs.Rating.again,
          reviewDateTime: now,
        )
        .card;

    return word.copyWith(
      due: reviewed.due.toLocal(),
      fsrsState: reviewed.state.value,
      step: reviewed.step ?? 0,
      stability: reviewed.stability,
      difficulty: reviewed.difficulty,
      lastReview: reviewed.lastReview?.toLocal() ?? now.toLocal(),
      reps: word.reps + 1,
      lapses: known ? word.lapses : word.lapses + 1,
    );
  }
}
