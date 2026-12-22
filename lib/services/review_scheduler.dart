import 'package:fsrs/fsrs.dart' as fsrs;

import '../data/captured_word.dart';
import '../data/review_algorithm.dart';
import '../utils/day.dart';

class ReviewScheduler {
  static final _scheduler = fsrs.Scheduler(desiredRetention: 0.9);
  static final _steadyScheduler = fsrs.Scheduler(
    desiredRetention: 0.9,
    enableFuzzing: false,
  );

  static CapturedWord expected(CapturedWord word, DateTime at) {
    if (word.answeredOn(at)) return word;
    if (word.algorithm == ReviewAlgorithm.sm2) {
      return word.copyWith(
        lastReview: at,
        reps: word.reps + 1,
        sm2: word.sm2Card.graded(true, at),
      );
    }
    return _withFsrs(word, _steadyScheduler, true, at.toUtc());
  }

  static double recall(CapturedWord word, DateTime at) => word.reps == 0
      ? 0
      : _scheduler.getCardRetrievability(
          _cardOf(word),
          currentDateTime: at.toUtc(),
        );

  static CapturedWord grade(CapturedWord word, bool known, {DateTime? at}) {
    final now = (at ?? DateTime.now()).toUtc();
    if (word.answeredOn(now)) return word;
    return _withFsrs(word, _scheduler, known, now).copyWith(
      sm2: word.sm2Card.graded(known, now.toLocal()),
      recallDays: known ? {...word.recallDays, dayNumber(now)} : null,
    );
  }

  static fsrs.Card _cardOf(CapturedWord word) => fsrs.Card(
    cardId: word.addedAt.microsecondsSinceEpoch,
    state: fsrs.State.fromValue(word.fsrsState),
    step: word.step,
    stability: word.stability,
    difficulty: word.difficulty,
    due: word.fsrsDue.toUtc(),
    lastReview: word.lastReview?.toUtc(),
  );

  static CapturedWord _withFsrs(
    CapturedWord word,
    fsrs.Scheduler scheduler,
    bool known,
    DateTime now,
  ) {
    final reviewed = scheduler
        .reviewCard(
          _cardOf(word),
          known ? fsrs.Rating.good : fsrs.Rating.again,
          reviewDateTime: now,
        )
        .card;

    return word.copyWith(
      fsrsDue: reviewed.due.toLocal(),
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
