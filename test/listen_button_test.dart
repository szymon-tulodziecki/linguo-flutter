import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/widgets/learning/listen_button.dart';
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
}
