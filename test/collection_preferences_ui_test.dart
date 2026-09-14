import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/collection_screen.dart';
import 'package:linguo/screens/profile_settings_screen.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/sets/batch_card.dart';

void main() {
  testWidgets('collection reacts to persisted size and copied-set membership', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('linguo-collection-ui-');
    addTearDown(() => dir.delete(recursive: true));
    final prefs = (await tester.runAsync(
      () async => StudyPreferences(file: File('${dir.path}/prefs.json')),
    ))!;
    final words = List.generate(
      12,
      (i) => CapturedWord(
        word: 'word$i',
        sentence: '',
        translation: 'słowo$i',
        addedAt: DateTime(2026, 1, 1).add(Duration(seconds: i)),
        due: DateTime.now(),
        bookId: 'book',
        bookTitle: 'Book',
      ),
    );
    final id = words.first.collectionKey;
    await tester.runAsync(() => prefs.setSize(id, 5));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: CollectionScreen(
          id: id,
          title: 'Book',
          loadWords: () async => words,
          preferences: prefs,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Set 3'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Set 3'), findsOneWidget);
    await tester.runAsync(
      () => prefs.duplicate(id, 'Set 1', words.take(5).map((w) => w.identity)),
    );
    await tester.runAsync(() => prefs.setSize(id, 10));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Set 1 · copy 1'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    final copy = tester
        .widgetList<BatchCard>(find.byType(BatchCard))
        .where((w) => w.title != null)
        .single;
    expect(copy.words, hasLength(5));
    expect(prefs.collection(id).size, 10);
    expect(words, hasLength(12));
    await tester.pumpWidget(const SizedBox());
    prefs.dispose();
  });

  testWidgets('profile displays and updates persisted study preferences', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('linguo-profile-ui-');
    addTearDown(() => dir.delete(recursive: true));
    final prefs = (await tester.runAsync(
      () async => StudyPreferences(file: File('${dir.path}/prefs.json')),
    ))!;
    await tester.runAsync(() => prefs.setDesign('celestial'));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: ProfileSettingsScreen(preferences: prefs),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retype after a mistake'), findsOneWidget);
    final celestial = find.ancestor(
      of: find.text('Celestial'),
      matching: find.byType(ListTile),
    );
    await tester.scrollUntilVisible(
      find.text('Celestial'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: celestial,
        matching: find.byIcon(Icons.radio_button_checked),
      ),
      findsOneWidget,
    );
    await tester.runAsync(() => prefs.setRetypeMistakes(false));
    await tester.scrollUntilVisible(
      find.text('Retype after a mistake'),
      -180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Retype after a mistake'),
          )
          .value,
      isFalse,
    );
    await tester.pumpWidget(const SizedBox());
    prefs.dispose();
  });
}
