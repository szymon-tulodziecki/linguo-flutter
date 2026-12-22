import 'dart:math' as math;

import '../utils/plural.dart';
import 'captured_word.dart';

typedef RecallChance = double Function(CapturedWord word, DateTime at);

class Knowledge {
  static const lastingDays = 30;

  const Knowledge._(this.level, this.started, this.total);

  factory Knowledge.of(
    Iterable<CapturedWord> words,
    DateTime at, {
    required RecallChance recall,
  }) {
    final taught = words.where((word) => word.hasTranslation).toList();
    final started = taught.where((word) => word.reps > 0).toList();
    final sum = started.fold(
      0.0,
      (sum, word) => sum + recall(word, at) * _lasting(word),
    );
    return Knowledge._(
      taught.isEmpty ? 0 : sum / taught.length,
      started.length,
      taught.length,
    );
  }

  static double _lasting(CapturedWord word) =>
      math.min(1, (word.stability ?? 0) / lastingDays);

  final double level;
  final int started;
  final int total;

  int get percent => (level * 100).round();

  String get summary => 'you know about $percent%';
  String get progress => '$started of ${counted(total, 'word')} started';
}
