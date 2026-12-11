import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/app/linguo_app.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/brand_mark.dart';
import 'package:linguo/widgets/home/featured_reading_card.dart';
import 'package:linguo/widgets/sets/set_word_row.dart';
import 'package:linguo/widgets/sets/set_word_table.dart';

void main() {
  setUpAll(() async {
    for (final name in ['Nunito', 'Literata', 'IBMPlexMono']) {
      await (FontLoader(
        name,
      )..addFont(rootBundle.load('assets/fonts/$name-Regular.ttf'))).load();
    }
  });

  for (final eink in [false, true]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('a 600 dp tablet keeps phone-sized chrome and a short home '
          '(e-ink: $eink, scale $scale)', (tester) async {
        tester.view.physicalSize = const Size(600, 960);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(eink: eink),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: AppShell(
              loadBooks: () async => const [],
              loadWords: () async => const [],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(BrandMark)).height, 36);
        final artwork = tester.getRect(
          find.image(
            const AssetImage('assets/illustrations/home-reading-nook.png'),
          ),
        );
        expect(artwork.width, lessThan(300));
        expect(find.byType(FeaturedReadingCard).hitTestable(), findsOneWidget);
      });
    }
  }

  for (final scale in [0.85, 1.0, 1.3]) {
    testWidgets('an e-ink reader at 489 dp keeps the artwork beside its text '
        '(scale $scale)', (tester) async {
      // Onyx Boox Go 6 with a per-app 350 dpi override: 1072 px / 2.1875.
      tester.view.physicalSize = const Size(489, 585);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: AppShell(
            loadBooks: () async => const [],
            loadWords: () async => const [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final artwork = tester.getRect(
        find.image(
          const AssetImage('assets/illustrations/home-reading-nook.png'),
        ),
      );
      final title = tester.getRect(find.textContaining('A quiet place'));
      expect(artwork.width, lessThan(250));
      expect(artwork.top, lessThan(title.bottom));
      expect(find.byType(FeaturedReadingCard).hitTestable(), findsOneWidget);
    });
  }

  for (final (size, brand) in [
    (const Size(880, 600), 36.0),
    (const Size(719, 1150), 36.0),
    (const Size(720, 1152), 52.0),
  ]) {
    testWidgets('$size gets a $brand dp brand mark', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: AppShell(
            loadBooks: () async => const [],
            loadWords: () async => const [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(BrandMark)).height, brand);
    });
  }

  for (final (size, width) in [
    (const Size(600, 960), equals(440.0)),
    (const Size(800, 390), greaterThan(700.0)),
  ]) {
    for (final eink in [false, true]) {
      testWidgets('the app fits snackbars to $size (e-ink: $eink)', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final preferences = StudyPreferences()..einkMode = eink;
        addTearDown(preferences.dispose);
        await tester.pumpWidget(
          LinguoApp(
            preferences: preferences,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(content: Text('Added'))),
                  child: const Text('Show'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Show'));
        await tester.pumpAndSettle();
        final surface = find
            .descendant(
              of: find.byType(SnackBar),
              matching: find.byType(Material),
            )
            .first;
        expect(tester.getSize(surface).width, width);
      });
    }
  }

  testWidgets('a set table keeps words and translations in aligned columns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final words = [
      for (final (word, translation) in [('young', 'młodych'), ('teacher', '')])
        CapturedWord(
          word: word,
          translation: translation,
          sentence: '',
          addedAt: DateTime(2026),
          due: DateTime(2026),
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: SetWordTable(
              words: words,
              row: (word) => SetWordRow(
                word: word,
                onSave: (_) async {},
                onRemove: () async {},
                onDuplicate: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final header = tester.getRect(find.textContaining('TRANSLATION'));
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    for (final field in fields.evaluate()) {
      expect(tester.getRect(find.byWidget(field.widget)).left, header.left);
    }
    expect(
      tester.getRect(find.text('young')).left,
      tester.getRect(find.textContaining('WORD')).left,
    );
  });
}
