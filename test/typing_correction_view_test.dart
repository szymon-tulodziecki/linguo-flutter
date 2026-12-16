import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final size in [const Size(840, 632), const Size(360, 640)]) {
    for (final retype in [true, false]) {
      testWidgets('a miss keeps the correction in view at $size, '
          'retyping: $retype', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: TypingReviewScreen(
              loadDue: () async => [
                CapturedWord(
                  word: 'skiff',
                  translation: 'łódka',
                  sentence: '',
                  addedAt: DateTime(2026),
                  due: DateTime(2026),
                ),
              ],
              saveReview: (_) async {},
              requireCorrection: retype,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'boat');
        await tester.pump();
        await tester.tap(find.text('Check'));
        await tester.pumpAndSettle();
        expect(find.text('skiff').hitTestable(), findsOneWidget);
        expect(find.byType(TextField).hitTestable(), findsOneWidget);
        if (!retype) return;
        await tester.tap(find.text('Confirm correction'));
        await tester.pumpAndSettle();
        expect(find.text('skiff').hitTestable(), findsOneWidget);
      });
    }
  }
}
