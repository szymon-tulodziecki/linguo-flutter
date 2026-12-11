import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/widgets/context_settings.dart';

void main() {
  testWidgets('Quiz and Typing context are switched separately', (
    tester,
  ) async {
    final preferences = StudyPreferences();
    addTearDown(preferences.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: preferences,
            builder: (_, _) => ContextSettings(preferences: preferences),
          ),
        ),
      ),
    );
    expect(find.text('Word in a sentence.'), findsNWidgets(2));
    await tester.tap(find.text('Typing in context'));
    await tester.pumpAndSettle();
    expect(find.text('Single word only.'), findsOneWidget);
    expect(preferences.quizInContext, isTrue);
    expect(preferences.typingInContext, isFalse);
    final restored = StudyPreferences()..restore(preferences.toJson());
    addTearDown(restored.dispose);
    expect(restored.typingInContext, isFalse);
    expect(restored.quizInContext, isTrue);
  });
}
