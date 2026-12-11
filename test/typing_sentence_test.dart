import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/services/study.dart';

const original = 'The farmer works all day in the fields.';
const mixed = 'The farmer works all day in the polach.';
const translated = 'Rolnik pracuje cały dzień na polach.';
const long =
    'There was a bright brass plate on the door of the house with the name '
    'W. Rabbit engraved upon it.';

CapturedWord fields({String sentence = original}) => CapturedWord(
  word: 'fields',
  translation: 'pole',
  sentence: sentence,
  studySentence: original,
  sentenceTranslation: 'Rolnik pracuje cały dzień na *polach*.',
  bookTitle: 'The Farm',
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

Finder rich(String text) => find.text(text, findRichText: true);

late Study study;

void main() {
  setUp(() => study = Study(StudyAccount.inMemory()));
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader(bookFont)
      ..addFont(rootBundle.load('assets/fonts/Literata-Regular.ttf'));
    await font.load();
  });

  Future<void> open(
    WidgetTester tester,
    CapturedWord word,
    Size size,
    double keyboard, {
    bool eink = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      StudyScope(
        study: study,
        child: MaterialApp(
          theme: buildAppTheme(eink: eink, compact: eink),
          home: TypingReviewScreen(
            key: UniqueKey(),
            loadDue: () async => [word],
            saveReview: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final eink in [false, true]) {
    testWidgets('Typing hides the word until the answer, e-ink $eink', (
      tester,
    ) async {
      study = Study(StudyAccount.inMemory());
      const size = Size(632, 840);
      await open(tester, fields(), size, 0, eink: eink);
      expect(find.text('pole'), findsOneWidget);
      expect(rich(mixed), findsOneWidget);
      expect(rich(translated), findsOneWidget);
      expect(find.textContaining('fields', findRichText: true), findsNothing);
      expect(find.text('The Farm'), findsNothing);

      await tester.enterText(find.byType(TextField), 'fields');
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      expect(rich(original), findsOneWidget);
      expect(rich(mixed), findsNothing);
      expect(find.text('The Farm'), findsOneWidget);

      await open(tester, fields(sentence: 'fields 1'), size, 0, eink: eink);
      expect(find.text('Example, not from the book'), findsOneWidget);

      await study.preferences.setTypingInContext(false);
      await open(tester, fields(), size, 0, eink: eink);
      expect(find.text('pole'), findsOneWidget);
      expect(rich(mixed), findsNothing);
      expect(rich(translated), findsNothing);
    });
  }

  for (final (size, keyboard) in [
    (const Size(360, 640), 260.0),
    (const Size(480, 640), 260.0),
    (const Size(572, 772), 320.0),
    (const Size(632, 840), 320.0),
    (const Size(840, 632), 300.0),
  ]) {
    testWidgets('a long sentence fits above the keyboard at $size', (
      tester,
    ) async {
      study = Study(StudyAccount.inMemory());
      final plate = CapturedWord(
        word: 'plate',
        translation: 'tabliczka',
        sentence: long,
        studySentence: long,
        sentenceTranslation:
            'Na drzwiach domu była jasna mosiężna *tabliczka* z '
            'wygrawerowanym nazwiskiem W. Rabbit.',
        addedAt: DateTime(2026),
        due: DateTime(2026),
      );
      await open(tester, plate, size, keyboard);
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(
        find.textContaining('brass tabliczka on', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
    });
  }

  testWidgets('Flashcards show no sentence', (tester) async {
    await tester.pumpWidget(
      StudyScope(
        study: study,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: ReviewSessionScreen(loadWords: () async => [fields()]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('farmer', findRichText: true), findsNothing);
    expect(find.textContaining('Rolnik', findRichText: true), findsNothing);
  });

  test('a new manual meaning drops the translated sentence', () {
    expect(
      fields().withManualTranslation('pole').sentenceTranslation,
      isNotNull,
    );
    final edited = fields().withManualTranslation('łąka');
    expect(edited.sentenceTranslation, isNull);
    expect(edited.studySentence, original);
  });
}
