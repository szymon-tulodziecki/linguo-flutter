import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/widgets/context_settings.dart';

void main() {
  testWidgets('only Quiz can be switched to context', (tester) async {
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
    expect(find.text('Typing in context'), findsNothing);
    expect(find.text('Word in a sentence.'), findsOneWidget);
    await tester.tap(find.text('Quiz in context'));
    await tester.pumpAndSettle();
    expect(find.text('Single word only.'), findsOneWidget);
    expect(preferences.quizInContext, isFalse);
    final restored = StudyPreferences()..restore(preferences.toJson());
    addTearDown(restored.dispose);
    expect(restored.quizInContext, isFalse);
  });
}
