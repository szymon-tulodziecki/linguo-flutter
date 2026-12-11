import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/widgets/sets/set_edit_dialogs.dart';

void main() {
  testWidgets(
    'a duplicate requires a normalized word unique to the collection',
    (tester) async {
      final cat = CapturedWord(
        word: 'cat',
        translation: 'kot',
        sentence: '',
        due: DateTime(2026),
        addedAt: DateTime(2026),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAddWordDialog(
                context,
                template: cat,
                existing: {'cat', 'dog'},
              ),
              child: const Text('Duplicate'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, ' Dog! ');
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextFormField).first, 'kitten');
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
        isNotNull,
      );
    },
  );
}
