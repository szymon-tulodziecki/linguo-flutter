import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/context_card.dart';
import 'package:linguo/services/paginator.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/translation_queue.dart';
import 'package:linguo/services/word_capture.dart';

import 'performance_network.dart';
import 'support.dart';

void recordPerformance(String metric, Map<String, Object?> values) {
  debugPrintSynchronously(
    'LINGUO_PERF ${jsonEncode({'schema': 1, 'metric': metric, 'build_mode': kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug'), 'commit': const String.fromEnvironment('BENCHMARK_COMMIT', defaultValue: 'local'), ...values})}',
  );
}

void main() {
  testWidgets('chapter pagination and capture timing', (tester) async {
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    final pageSize = Size(
      (size.width - 48).clamp(200, 720),
      (size.height - 180).clamp(200, 1200),
    );
    final text = List.filled(
      300,
      'The sailor watched the waves and the birds above the quiet sea.',
    ).join(' ');
    for (var sample = -1; sample < 5; sample++) {
      final clock = Stopwatch()..start();
      final pages = Paginator.paginate(
        text: text,
        style: const TextStyle(fontSize: 20, height: 1.5),
        size: pageSize,
      );
      clock.stop();
      expect(pages.join(), text);
      if (sample >= 0) {
        recordPerformance('pagination', {
          'status': 'ok',
          'sample': sample,
          'elapsed_us': clock.elapsedMicroseconds,
          'characters': text.length,
          'pages': pages.length,
          'width': pageSize.width,
          'height': pageSize.height,
        });
      }
    }
    await tester.runAsync(() async {
      for (var sample = 0; sample < 5; sample++) {
        final pending = Completer<Map<String, ContextCard>>();
        var requested = false;
        final study = Study(
          StudyAccount.inMemory(),
          translations: (words) => TranslationQueue(
            words,
            inContext: (_) {
              requested = true;
              return pending.future;
            },
            translateWord: (_, _, _) async => 'tłumaczenie',
          ),
        );
        final capture = WordCapture(
          study: study,
          book: sampleBook,
          onMessage: fail,
        );
        try {
          for (final word in [
            'one',
            'two',
            'three',
            'four',
            'five',
            'six',
            'seven',
            'eight',
            'nine',
          ]) {
            await capture.capture(word, word, 'A $word.');
          }
          unawaited(study.translations.flush());
          final clock = Stopwatch()..start();
          await capture
              .capture('ten', 'ten', 'A ten.')
              .timeout(const Duration(seconds: 5));
          clock.stop();
          expect(requested, isTrue);
          expect(pending.isCompleted, isFalse);
          expect(capture.marked, contains('ten'));
          recordPerformance('capture_memory', {
            'status': 'ok',
            'sample': sample,
            'elapsed_us': clock.elapsedMicroseconds,
            'translation_pending': true,
          });
        } finally {
          study.close();
          pending.complete({});
          await study.translations.flush();
          capture.dispose();
        }
      }
    });
  });
  testWidgets('network timings on the benchmark project', (tester) async {
    await tester.runAsync(() => measureNetwork(recordPerformance));
  });
}
