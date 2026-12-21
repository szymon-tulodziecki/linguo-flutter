import 'package:material_ui/material_ui.dart';

import '../../data/study_activity.dart';
import '../../data/study_reminder.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/plural.dart';
import 'activity_calendar.dart';

class StudyDayDetails extends StatelessWidget {
  const StudyDayDetails({
    super.key,
    required this.day,
    required this.today,
    this.next,
    this.onPractise,
  });

  final ActivityDay day;
  final DateTime today;
  final DateTime? next;
  final VoidCallback? onPractise;

  bool get _isToday => day.date == today;

  String _title(BuildContext context) => _isToday
      ? 'Today'
      : MaterialLocalizations.of(context).formatMediumDate(day.date);

  String? get _planned {
    final planned = day.planned;
    if (planned == null) return null;
    return plannedWords(reviews: planned.reviews, fresh: planned.fresh);
  }

  String _headline() {
    final planned = _planned;
    if (planned != null) return planned;
    if (_isToday) return day.learned ? 'Done for today' : 'Nothing to practise';
    if (day.date.isAfter(today)) return 'No practice planned';
    if (day.learned) return 'Practised ${counted(day.practised, 'word')}';
    return day.read ? 'Read a book' : 'No reading or practice';
  }

  String? _nextPractice(BuildContext context) {
    final next = this.next;
    if (!_isToday || day.planned != null || next == null) return null;
    final date = MaterialLocalizations.of(context).formatMediumDate(next);
    return 'Next practice: $date';
  }

  List<(String, String)> _activity() {
    final headline = _headline();
    return [
      if (day.read && headline != 'Read a book')
        (readActivityIcon, 'Read a book'),
      if (day.learned && !headline.startsWith('Practised'))
        (practiceActivityIcon, 'Practised ${counted(day.practised, 'word')}'),
    ];
  }

  Widget? _practise() {
    final onPractise = this.onPractise;
    if (onPractise == null) return null;
    return FilledButton.icon(
      onPressed: onPractise,
      icon: const Icon(Icons.arrow_forward, size: 18),
      label: const Text('Practise now'),
    );
  }

  Widget _paragraph(BuildContext context) {
    final planned = _planned;
    final sentences = [
      if (planned != null) '$planned to practise.' else '${_headline()}.',
      if (_nextPractice(context) case final next?) '$next.',
      for (final (_, label) in _activity()) '$label.',
    ];
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: _title(context),
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: paperInk(context, ink),
            ),
          ),
          TextSpan(text: ' · ${sentences.join(' ')}'),
        ],
      ),
      style: TextStyle(
        fontSize: 14,
        height: 1.35,
        color: paperInk(context, slate),
      ),
    );
    final practise = _practise();
    if (practise == null) return text;
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 320
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [text, practise],
            )
          : Row(
              spacing: 12,
              children: [
                Expanded(child: text),
                practise,
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) => _paragraph(context);
}
