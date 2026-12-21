import 'package:material_ui/material_ui.dart';

import '../../data/learning_path.dart';
import '../../data/review_algorithm.dart';
import '../../data/study_activity.dart';
import '../../data/study_reminder.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/plural.dart';

class StudyDayDetails extends StatelessWidget {
  const StudyDayDetails({
    super.key,
    required this.day,
    required this.today,
    required this.algorithm,
    this.learning,
    this.carried = 0,
    this.next,
    this.reminder,
    this.onPractise,
  });

  final ActivityDay day;
  final DateTime today;
  final ReviewAlgorithm algorithm;
  final PathSet? learning;
  final int carried;
  final DateTime? next;
  final String? reminder;
  final VoidCallback? onPractise;

  bool get _isToday => day.date == today;

  List<String> _lines(BuildContext context) {
    final learning = this.learning;
    return [
      if (day.learned) 'Practised ${counted(day.practised, 'word')}.',
      if (day.read) 'Read a book.',
      ..._plan(context),
      if (_isToday && learning != null) _learningLine(learning),
      if (day.planned != null && reminder != null) 'Reminder at $reminder.',
    ];
  }

  List<String> _plan(BuildContext context) {
    final planned = day.planned;
    if (planned != null) {
      return [
        '${counted(planned.words.length, 'word')} to practise: '
            '${plannedWords(reviews: planned.reviews, fresh: planned.fresh)}.',
        _isToday
            ? 'Planned by ${algorithm.label}.'
            : 'Planned by ${algorithm.label} if your answers are correct.',
      ];
    }
    if (_isToday) return [_nextPractice(context)];
    if (day.date.isAfter(today)) return const ['No practice planned.'];
    if (!day.learned && !day.read) return const ['No reading or practice.'];
    return const [];
  }

  String _nextPractice(BuildContext context) {
    final next = this.next;
    if (next == null) return 'No practice planned.';
    final done = day.learned ? 'Done for today' : 'Nothing to practise today';
    final date = MaterialLocalizations.of(context).formatMediumDate(next);
    return '$done. Next practice: $date.';
  }

  String _learningLine(PathSet learning) {
    final relearn = carried > 0
        ? ', with ${counted(carried, 'word')} to relearn'
        : '';
    return 'Learning ${learning.set.title} from '
        '${learning.collection.title}$relearn.';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isToday
              ? 'Today'
              : MaterialLocalizations.of(context).formatMediumDate(day.date),
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: paperInk(context, ink),
          ),
        ),
        for (final line in _lines(context))
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              line,
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                color: paperInk(context, slate),
              ),
            ),
          ),
        if (onPractise != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: FilledButton(
              onPressed: onPractise,
              child: const Text('Practise now'),
            ),
          ),
      ],
    );
  }
}
