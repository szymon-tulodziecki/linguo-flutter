import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/services/word_service.dart';
import 'package:linguo/theme/app_theme.dart';

void main() {
  testWidgets(
    'swipe both ways, reset face and browse future-due cards without grading',
    (tester) async {
      final words = ['one', 'two', 'three']
          .map(
            (text) => CapturedWord(
              word: text,
              translation: '$text translated',
              sentence: 'Hidden context',
              addedAt: DateTime.now(),
              due: DateTime.now().add(const Duration(days: 30)),
            ),
          )
          .toList();
      final revision = WordService.revision.value;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ReviewSessionScreen(loadWords: () async => words),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 of 3'), findsOneWidget);
      await tester.tap(find.text('Flip card'));
      await tester.pumpAndSettle();
      expect(find.text('one translated'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-700, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 of 3'), findsOneWidget);
      expect(find.text('two translated'), findsNothing);
      await tester.tap(find.byTooltip('Next card'));
      await tester.pumpAndSettle();
      expect(find.text('3 of 3'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == 'Next card',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.drag(find.byType(PageView), const Offset(700, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 of 3'), findsOneWidget);
      expect(find.text('Celestial'), findsNothing);
      expect(find.text('Botanical'), findsNothing);
      await tester.tap(find.text('Flip card'));
      await tester.pumpAndSettle();
      expect(find.text('two translated'), findsOneWidget);
      expect(find.text('Hidden context'), findsNothing);
      expect(WordService.revision.value, revision);
      expect(words.every((w) => w.reps == 0), isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
