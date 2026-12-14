import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/screens/study_launcher.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/library_service.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/translation_queue.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/learning/study_mode_tile.dart';
import 'package:material_ui/material_ui.dart';

import 'sample_library.dart';
import 'support.dart';

const _dictionary = {'lantern': 'latarnia', 'tower': 'wieża'};

Study _offlineStudy() => Study(
  StudyAccount.inMemory(),
  translations: (words) => TranslationQueue(
    words,
    inContext: (_) async => {},
    translateWord: (word, from, to) async => _dictionary[word] ?? word,
  ),
);

Widget _app(
  Study study, {
  required bool eink,
  required ValueListenable<double> scale,
}) => StudyScope(
  study: study,
  child: ValueListenableBuilder(
    valueListenable: scale,
    builder: (context, factor, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(eink: eink),
      themeAnimationDuration: Duration.zero,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: eink,
          textScaler: TextScaler.linear(factor),
        ),
        child: child!,
      ),
      home: const AppShell(),
    ),
  ),
);

(int, int) _page(WidgetTester tester) {
  final label = tester
      .widgetList<Text>(find.byType(Text))
      .map((text) => text.data ?? '')
      .firstWhere((text) => RegExp(r'^\d+ / \d+$').hasMatch(text));
  final parts = label.split(' / ').map(int.parse).toList();
  return (parts[0], parts[1]);
}

Future<void> _catch(WidgetTester tester, String word) async {
  for (var i = 0; i < 3; i++) {
    await tester.tapOnText(
      find.textRange
          .ofSubstring(word, descendentOf: find.byType(PageView))
          .first,
    );
    await tester.pump(const Duration(milliseconds: 80));
  }
  await tester.pumpAndSettle();
}

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

Future<List<CapturedWord>> _translated(Study study, Set<String> words) async {
  for (var i = 0; i < 100; i++) {
    final saved = await study.words.load();
    final done = saved.where((w) => words.contains(w.word) && w.hasTranslation);
    if (done.length == words.length) return done.toList();
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  fail('$words were not translated within 10 seconds.');
}

final _sampleTitles = {for (final book in sampleLibrary) book.title};

Future<void> _removeSamples(Study study) async {
  for (final book in await LibraryService.load(study.account)) {
    if (_sampleTitles.contains(book.title)) await LibraryService.remove(book);
  }
}

Future<void> _quiz(WidgetTester tester, String mode) async {
  await tester.tap(find.text('Learning').last);
  await tester.pumpAndSettle();
  await tester.tap(
    find.byWidgetPredicate(
      (w) => w is StudyModeTile && w.mode == StudyMode.quiz,
    ),
  );
  await tester.pumpAndSettle();
  if (find.text('Set 1').evaluate().isEmpty) {
    await tester.tap(find.text(lanternKeeper.title).first);
    await tester.pumpAndSettle();
  }
  await screenshot(tester, '$mode-flow-7-quiz-sets');
  await tester.tap(find.text('Set 1').first);
  await tester.pumpAndSettle();
  for (var question = 0; question < 2; question++) {
    final asked = find.text('latarnia').evaluate().isNotEmpty
        ? 'lantern'
        : 'tower';
    await tester.tap(find.text(asked));
    await tester.pumpAndSettle();
    expect(find.text('Correct!'), findsOneWidget);
    if (question == 0) await screenshot(tester, '$mode-flow-8-quiz-answer');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }
  expect(find.text('2 / 2 correct'), findsOneWidget);
  await screenshot(tester, '$mode-flow-9-quiz-summary');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final eink in [false, true]) {
    final mode = eink ? 'eink' : 'colour';

    testWidgets('$mode add books, read, enlarge text, catch words, quiz', (
      tester,
    ) async {
      final folder = await Directory.systemTemp.createTemp('linguo-books');
      addTearDown(() => folder.delete(recursive: true));
      final picker = FilePickerPlatform.instance;
      addTearDown(() => FilePickerPlatform.instance = picker);
      FilePickerPlatform.instance = QueuedFilePicker(
        await writeSampleEpubs(folder),
      );
      final study = _offlineStudy();
      addTearDown(study.close);
      await _removeSamples(study);
      addTearDown(() => _removeSamples(study));
      final before = (await LibraryService.load(study.account)).length;
      final scale = ValueNotifier(1.0);

      await tester.pumpWidget(_app(study, eink: eink, scale: scale));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Library').last);
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-flow-1-empty-library');

      for (final book in sampleLibrary) {
        await tester.tap(find.text('Add EPUB'));
        await _waitFor(tester, find.text(book.title));
        expect(find.text(book.title), findsWidgets);
      }
      expect(
        await LibraryService.load(study.account),
        hasLength(before + sampleLibrary.length),
      );
      await screenshot(tester, '$mode-flow-2-library');

      final added = await LibraryService.load(study.account);
      await study.preferences.setLanguages(
        from: 'en',
        to: 'pl',
        bookId: added.firstWhere((b) => b.title == lanternKeeper.title).id,
        bookLanguage: 'en',
      );
      await tester.tap(find.text(lanternKeeper.title).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Every evening Ada'), findsOneWidget);
      final (first, pages) = _page(tester);
      expect(first, 1);
      await screenshot(tester, '$mode-flow-3-reader');

      await tester.tap(find.byTooltip('Next page'));
      await tester.pumpAndSettle();
      expect(_page(tester), (2, pages));
      await screenshot(tester, '$mode-flow-4-next-page');

      scale.value = 1.6;
      await tester.pumpAndSettle();
      final (_, enlarged) = _page(tester);
      expect(enlarged, greaterThan(pages));
      expect(tester.takeException(), isNull);
      while (_page(tester).$1 > 1) {
        await tester.tap(find.byTooltip('Previous page'));
        await tester.pumpAndSettle();
      }
      await screenshot(tester, '$mode-flow-5-larger-text');

      await tester.tap(find.byTooltip('Catch words'));
      await tester.pumpAndSettle();
      await _catch(tester, 'lantern');
      await _catch(tester, 'tower');
      await screenshot(tester, '$mode-flow-6-caught-words');

      final words = await _translated(study, {'lantern', 'tower'});
      expect(
        words.map((w) => w.sentence),
        everyElement(contains('Every evening Ada')),
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      await _quiz(tester, mode);
      expect(tester.takeException(), isNull);
    });
  }
}
