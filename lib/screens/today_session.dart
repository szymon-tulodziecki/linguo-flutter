import 'package:material_ui/material_ui.dart';

import '../app/study_scope.dart';
import '../data/captured_word.dart';
import '../data/study_plan.dart';
import '../services/study_preferences.dart';
import '../utils/day.dart';
import '../widgets/learning/today_card.dart';
import 'study_launcher.dart';

class TodaySession extends StatefulWidget {
  const TodaySession({
    super.key,
    required this.words,
    required this.stacked,
    this.padding = EdgeInsets.zero,
    this.clock = DateTime.now,
  });

  final List<CapturedWord> words;
  final bool stacked;
  final EdgeInsets padding;
  final DateTime Function() clock;

  @override
  State<TodaySession> createState() => _TodaySessionState();
}

class _TodaySessionState extends State<TodaySession> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = StudyScope.of(context).preferences;
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) {
        final now = widget.clock();
        final session = StudyPlan.next(
          preferences.path(widget.words),
          now: now,
        );
        if (session == null || session.words.isEmpty) {
          return const SizedBox.shrink();
        }
        final ready = session.unanswered(now).words;
        return Padding(
          padding: widget.padding,
          child: TodayCard(
            session: session,
            today: dayOf(now),
            stacked: widget.stacked,
            onPractise: ready.isEmpty
                ? null
                : () => launchPlan(context, ready, title: 'Scheduled'),
          ),
        );
      },
    );
  }
}
