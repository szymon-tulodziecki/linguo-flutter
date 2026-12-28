import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/context_card.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/reader_screen.dart';
import 'package:linguo/services/book_content.dart';
import 'package:linguo/services/context_translation.dart';
import 'package:linguo/services/paginator.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/translation_queue.dart';
import 'package:linguo/services/word_capture.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

const book = LibraryBook(
  id: 'b1',
  title: 'A long title of a book about the sea',
  author: '',
  fileName: 'b1.epub',
  directory: '/tmp',
  chapterCount: 1,
);

Study studyWith(TranslateInContext inContext) => Study(
  StudyAccount.inMemory(),
  translations: (words) => TranslationQueue(
    words,
    inContext: inContext,
    translateWord: (_, _, _) async => 'iść',
  ),
);

Future<Map<String, ContextCard>> inSentence(List<CapturedWord> batch) async => {
  for (final word in batch)
    word.captureKey: const ContextCard(
      translation: 'iść',
      lemma: 'go',
      partOfSpeech: 'verb',
      useSentence: true,
      sentenceTranslation: 'Oni *poszli* wczoraj do domu.',
    ),
};

Future<void> openAndCatch(
  WidgetTester tester,
  Study study, {
  bool eink = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    StudyScope(
      study: study,
      child: MaterialApp(
        theme: buildAppTheme(eink: eink),
        home: ReaderScreen(
          book: book,
          loadChapters: (_) async => const [
            BookChapter(
              title: 'One',
              paragraphs: ['They went home yesterday. He went too.'],
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Catch words'));
  await tester.pumpAndSettle();
  for (var i = 0; i < 3; i++) {
    await tester.tapOnText(
      find.textRange
          .ofSubstring('went', descendentOf: find.byType(PageView))
          .first,
    );
    await tester.pump(const Duration(milliseconds: 80));
  }
  await tester.pumpAndSettle();
  await tester.pump(captureGatheringTime);
  await tester.pumpAndSettle();
}

Finder page(String text) => find.descendant(
  of: find.byType(PageView),
  matching: find.textContaining(text),
);

void main() {
  test('a page with longer words is made to fit', () {
    const style = TextStyle(fontSize: 18, height: 1.7);
    const size = Size(200, 120);
    const text = 'longer words longer words';
    final fitted = Paginator.fittingStyle(text, style, size);
    expect(fitted.fontSize, lessThan(18));
    final painter = TextPainter(
      text: TextSpan(text: text, style: fitted),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width);
    expect(painter.height, lessThanOrEqualTo(size.height));
    painter.dispose();
    expect(Paginator.fittingStyle('short', style, size).fontSize, 18);
  });

  for (final eink in [false, true]) {
    testWidgets('one captured word is covered and revealed (e-ink $eink)', (
      tester,
    ) async {
      await openAndCatch(tester, studyWith(inSentence), eink: eink);
      expect(page('They poszli home yesterday. He went too.'), findsOneWidget);
      await tester.tap(find.byTooltip('Show original words'));
      await tester.pumpAndSettle();
      expect(page('They went home yesterday.'), findsOneWidget);
      await tester.tap(find.byTooltip('Show translations'));
      await tester.pumpAndSettle();
      expect(page('They poszli home'), findsOneWidget);
      await tester.tap(find.byTooltip('Reader options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo last saved word'));
      await tester.pumpAndSettle();
      expect(page('They went home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('words captured one after another share one request', (
    tester,
  ) async {
    final batches = <List<String>>[];
    final study = studyWith((batch) {
      batches.add([for (final word in batch) word.word]);
      return inSentence(batch);
    });
    final capture = WordCapture(study: study, book: book, onMessage: (_) {});
    await capture.capture('They', '0:0', 'They went home.');
    await tester.pump(const Duration(seconds: 1));
    await capture.capture('went', '0:5', 'They went home.');
    await tester.pump(const Duration(seconds: 1));
    expect(batches, isEmpty);
    await tester.pump(captureGatheringTime);
    expect(batches, [
      ['they', 'went'],
    ]);
    capture.dispose();
  });

  testWidgets('the word alone is translated when the model fails', (
    tester,
  ) async {
    await openAndCatch(
      tester,
      studyWith((_) async => throw const ContextFailed()),
    );
    expect(page('They iść home yesterday.'), findsOneWidget);
  });

  test('a copy in another language does not cover the original', () async {
    final at = DateTime(2026, 12, 28);
    CapturedWord went(String target, String translation, {String? place}) =>
        CapturedWord(
          word: 'went',
          sentence: 'They went home.',
          translation: translation,
          bookId: book.id,
          readerOccurrence: place,
          targetLanguage: target,
          addedAt: at,
          due: at,
        );
    final capture = WordCapture(
      study: studyWith(inSentence),
      book: book,
      onMessage: (_) {},
      loadWords: () async => [
        went('pl', 'poszli', place: '0:5'),
        went('de', 'gingen'),
      ],
    );
    await capture.load(chapters: ['They went home.']);
    expect(capture.translationAt('0:5', 'went'), 'poszli');
    capture.dispose();
  });
}
