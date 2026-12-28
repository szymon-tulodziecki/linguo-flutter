import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/widgets/learning/listen_button.dart';
import 'package:linguo/widgets/learning/quiz_option.dart';
import 'package:material_ui/material_ui.dart';

const channel = MethodChannel('flutter_tts');

Future<List<(String, Object?)>> listen(
  WidgetTester tester, {
  required List<int> languageAnswers,
  String event = 'speak.onStart',
}) async {
  final calls = <(String, Object?)>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  final answers = [...languageAnswers];
  messenger.setMockMethodCallHandler(channel, (call) async {
    calls.add((call.method, call.arguments));
    if (call.method == 'getDefaultEngine') return 'engine';
    if (call.method == 'setLanguage') return answers.removeAt(0);
    if (call.method == 'speak') {
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(event, 'detail')),
        (_) {},
      );
    }
    return 1;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListenButton(
          word: CapturedWord(
            word: 'went',
            sentence: 'They went home.',
            addedAt: DateTime(2026),
            due: DateTime(2026),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byTooltip('Listen'));
  await tester.pumpAndSettle();
  return calls;
}

void main() {
  testWidgets('speaks in the source language', (tester) async {
    final calls = await listen(tester, languageAnswers: [1]);
    expect(calls, contains(('setLanguage', 'en')));
    expect(calls.last.$1, 'speak');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('restarts an engine that lost its connection', (tester) async {
    final calls = await listen(tester, languageAnswers: [0, 1]);
    expect(calls, contains(('setEngine', 'engine')));
    expect(calls.last.$1, 'speak');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('says when the language has no voice', (tester) async {
    final calls = await listen(tester, languageAnswers: [0, 0]);
    expect(calls.map((call) => call.$1), isNot(contains('speak')));
    expect(find.textContaining('No English voice'), findsOneWidget);
  });

  testWidgets('says when the voice fails', (tester) async {
    await listen(tester, languageAnswers: [1], event: 'speak.onError');
    expect(find.textContaining('Could not read the word'), findsOneWidget);
  });

  CapturedWord word(String text, String translation, {String? lemma}) =>
      CapturedWord(
        word: text,
        translation: translation,
        lemma: lemma,
        sentence: '',
        addedAt: DateTime(2026),
        due: DateTime(2026),
      );

  testWidgets('quiz offers it on the correct option after the answer', (
    tester,
  ) async {
    final words = [word('lantern', 'latarnia'), word('tower', 'wieża')];
    await tester.pumpWidget(
      MaterialApp(
        home: QuizScreen(
          words: [words.first],
          others: words,
          saveReview: (_) async {},
        ),
      ),
    );
    expect(find.byTooltip('Listen'), findsNothing);
    await tester.tap(find.text('tower'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.widgetWithText(QuizOption, 'lantern'),
        matching: find.byTooltip('Listen'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Listen'), findsOneWidget);
  });

  for (final (typed, beside) in [
    ('went', find.byType(TextField)),
    ('go', find.text('Saved as “went”')),
    ('gone', find.text('went')),
  ]) {
    testWidgets('typing offers it beside the word after "$typed"', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TypingReviewScreen(
            loadDue: () async => [word('went', 'iść', lemma: 'go')],
            saveReview: (_) async {},
            requireCorrection: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Listen'), findsNothing);
      await tester.enterText(find.byType(TextField), typed);
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.byTooltip('Listen')).dy,
        moreOrLessEquals(tester.getCenter(beside).dy, epsilon: 12),
      );
    });
  }
}
