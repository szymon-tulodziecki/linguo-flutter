import 'package:material_ui/material_ui.dart';

import '../app/study_scope.dart';
import '../data/study_reminder.dart';
import '../screens/study_launcher.dart';
import '../services/study_reminders.dart';

class StudyReminderListener extends StatefulWidget {
  const StudyReminderListener({
    super.key,
    required this.child,
    required this.onOpen,
  });
  final Widget child;
  final VoidCallback onOpen;

  @override
  State<StudyReminderListener> createState() => _StudyReminderListenerState();
}

class _StudyReminderListenerState extends State<StudyReminderListener> {
  @override
  void initState() {
    super.initState();
    StudyReminders.instance.opened.addListener(_open);
    StudyReminders.instance.problem.addListener(_showProblem);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _open();
      _showProblem();
    });
    StudyReminders.instance.start();
  }

  @override
  void dispose() {
    StudyReminders.instance.opened.removeListener(_open);
    StudyReminders.instance.problem.removeListener(_showProblem);
    super.dispose();
  }

  void _showProblem() {
    final message = StudyReminders.instance.problem.value;
    if (!mounted || message == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _open() async {
    final reminders = StudyReminders.instance;
    final target = reminders.opened.value;
    if (target == null || !mounted) return;
    reminders.opened.value = null;
    final study = StudyScope.of(context);
    final words = await study.words.load();
    if (!mounted) return;
    final set = StudyReminder.setOf(
      target,
      words,
      study.preferences.collection,
    );
    if (set == null) return;
    widget.onOpen();
    final ready = set.words.where((word) => word.hasTranslation);
    final translations = ready.map((word) => word.translation!.trim()).toSet();
    await launchStudy(
      context,
      set.words,
      translations.length >= 2 ? StudyMode.quiz : StudyMode.typing,
      title: set.title,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
