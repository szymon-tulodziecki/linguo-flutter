import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/services/study.dart';
import 'package:path_provider/path_provider.dart';

final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
var _surfaceReady = false;

Future<void> screenshot(WidgetTester tester, String name) async {
  if (!_surfaceReady) {
    await binding.convertFlutterSurfaceToImage();
    _surfaceReady = true;
    addTearDown(() => _surfaceReady = false);
  }
  await tester.pumpAndSettle();
  final bytes = await binding.takeScreenshot(name);
  await _saveOnDevice(name, bytes);
}

Future<void> _saveOnDevice(String name, List<int> bytes) async {
  if (!Platform.isAndroid) return;
  final storage = await getExternalStorageDirectory();
  if (storage == null) {
    throw StateError('No external storage to save the $name screenshot');
  }
  final file = File('${storage.path}/screenshots/$name.png');
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes);
}

Widget themed(Widget home, {required bool eink, Study? study}) => StudyScope(
  study: study ?? Study.detached,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(eink: eink),
    themeAnimationDuration: Duration.zero,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: eink),
      child: child!,
    ),
    home: home,
  ),
);

const sampleBook = LibraryBook(
  id: 'device-test-book',
  title: 'The Old Man and the Sea',
  author: 'Ernest Hemingway',
  fileName: 'missing.epub',
  directory: '/nonexistent',
  chapterCount: 2,
  language: 'en',
);

final sampleWords = [
  for (final (i, (word, translation)) in const [
    ('skiff', 'łódka'),
    ('harpoon', 'harpun'),
    ('marlin', 'marlin'),
    ('current', 'prąd'),
    ('bait', 'przynęta'),
    ('tide', 'pływ'),
  ].indexed)
    CapturedWord(
      word: word,
      translation: translation,
      sentence: 'He fished alone in a $word today.',
      bookId: sampleBook.id,
      bookTitle: sampleBook.title,
      sourceLanguage: 'en',
      targetLanguage: 'pl',
      addedAt: DateTime(2026, 1, 1).add(Duration(minutes: i)),
      due: DateTime(2026, 1, 1),
    ),
];

Rect visibleArea(WidgetTester tester) {
  final context = tester.element(find.byType(Scaffold).first);
  final size = MediaQuery.sizeOf(context);
  final insets = MediaQuery.viewInsetsOf(context);
  return Rect.fromLTRB(0, 0, size.width, size.height - insets.bottom);
}

Future<void> waitUntil(
  WidgetTester tester,
  bool Function() done,
  String what, {
  int seconds = 5,
}) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (done()) {
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('$what within $seconds seconds.');
}

Future<void> waitForKeyboard(WidgetTester tester) => waitUntil(
  tester,
  () =>
      MediaQuery.viewInsetsOf(tester.element(find.byType(Scaffold).first))
          .bottom >
      0,
  'The device keyboard did not open',
);

Future<void> waitFor(WidgetTester tester, Finder finder, {int seconds = 10}) =>
    waitUntil(
      tester,
      () => finder.evaluate().isNotEmpty,
      'Nothing matched $finder',
      seconds: seconds,
    );
