import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/reader_screen.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/services/book_content.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/utils/supabase/client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support.dart';

const chapters = [
  BookChapter(
    title: 'First chapter',
    paragraphs: ['He fished alone in a skiff in the Gulf Stream.'],
  ),
];

Future<CapturedWord> translated(Study study, String word) async {
  for (var i = 0; i < 120; i++) {
    final saved = (await study.words.load()).where((w) => w.word == word);
    if (saved.isNotEmpty && saved.single.hasTranslation) return saved.single;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  fail('“$word” was not translated within 60 seconds.');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await dotenv.load(fileName: '.env');
    await Supabase.initialize(
      url: dotenv.env['SUPABASE_URL']!,
      publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY']!,
      authOptions: const FlutterAuthClientOptions(
        persistSession: false,
        detectSessionInUri: false,
      ),
    );
  });

  for (final eink in [true, false]) {
    final mode = eink ? 'eink' : 'colour';

    testWidgets('$mode read, save, translate, type and reschedule', (
      tester,
    ) async {
      final user = (await supabase.auth.signInAnonymously()).user!;
      addTearDown(supabase.auth.signOut);
      final study = Study(StudyAccount(supabase, user.id));
      addTearDown(study.close);
      await study.account.load();
      await study.preferences.setLanguages(
        from: 'en',
        to: 'pl',
        bookId: sampleBook.id,
        bookLanguage: 'en',
      );

      await tester.pumpWidget(
        themed(
          ReaderScreen(book: sampleBook, loadChapters: (_) async => chapters),
          eink: eink,
          study: study,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Catch words'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tapOnText(
          find.textRange.ofSubstring(
            'skiff',
            descendentOf: find.byType(PageView),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));
      }
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-flow-reader');

      await tester.pumpWidget(const SizedBox());
      final saved = await translated(study, 'skiff');
      expect(saved.sentence, contains('skiff'));
      expect(saved.reps, 0);

      await tester.pumpWidget(
        themed(
          TypingReviewScreen(
            title: 'Device flow',
            loadDue: () async => [saved],
            requireCorrection: true,
          ),
          eink: eink,
          study: study,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'skiff');
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-flow-typing');

      final reloaded = StudyAccount(supabase, user.id);
      await reloaded.load();
      final reviewed = reloaded.words.singleWhere((w) => w.word == 'skiff');
      expect(reviewed.reps, 1);
      expect(reviewed.lastReview, isNotNull);
      expect(reviewed.due.isAfter(saved.due), isTrue);

      await study.words.remove(reviewed);
    });
  }
}
