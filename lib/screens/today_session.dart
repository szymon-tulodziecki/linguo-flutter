import 'package:material_ui/material_ui.dart';

import '../app/study_scope.dart';
import '../data/captured_word.dart';
import '../data/study_plan.dart';
import '../services/study_preferences.dart';
import '../utils/day.dart';
import '../widgets/learning/today_card.dart';
import 'study_launcher.dart';

class TodaySession extends StatelessWidget {
  const TodaySession({
    super.key,
    required this.words,
    required this.stacked,
    this.padding = EdgeInsets.zero,
  });

  final List<CapturedWord> words;
  final bool stacked;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final preferences = StudyScope.of(context).preferences;
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) {
        final now = DateTime.now();
        final session = StudyPlan.next(
          preferences.path(words),
          now: now,
        )?.unanswered(now);
        if (session == null || session.words.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: padding,
          child: TodayCard(
            session: session,
            today: dayOf(now),
            stacked: stacked,
            onPractise: () =>
                launchPlan(context, session.words, title: 'Scheduled'),
          ),
        );
      },
    );
  }
}
