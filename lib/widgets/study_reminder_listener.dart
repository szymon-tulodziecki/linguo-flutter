import 'package:material_ui/material_ui.dart';

import '../app/study_scope.dart';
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
    if (!reminders.opened.value || !mounted) return;
    reminders.opened.value = false;
    final words = await StudyScope.of(context).words.today();
    if (!mounted || words.isEmpty) return;
    widget.onOpen();
    await launchPlan(context, words);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
