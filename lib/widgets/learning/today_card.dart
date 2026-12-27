import 'package:material_ui/material_ui.dart';

import '../../data/study_plan.dart';
import '../../data/study_reminder.dart';
import '../../theme/app_theme.dart';
import '../../theme/card_surface.dart';
import '../../theme/eink_theme.dart';
import '../../utils/day.dart';
import '../../utils/plural.dart';

String sessionDay(BuildContext context, DateTime day, DateTime today) {
  if (day == today) return 'Today';
  if (day == daysAfter(today, 1)) return 'Tomorrow';
  return MaterialLocalizations.of(context).formatMediumDate(day);
}

class TodayCard extends StatelessWidget {
  const TodayCard({
    super.key,
    required this.session,
    required this.today,
    required this.stacked,
    required this.onPractise,
  });

  static bool stacksAt(BuildContext context, double width) =>
      width < MediaQuery.textScalerOf(context).scale(340);

  final PlannedDay session;
  final DateTime today;
  final bool stacked;
  final VoidCallback? onPractise;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final due = session.date == today;
    final day = sessionDay(context, session.date, today);
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$day, ${counted(session.words.length, 'word')}',
          style: headingStyle(context).copyWith(fontSize: eink ? 20 : null),
        ),
        Text(
          plannedWords(reviews: session.reviews, fresh: session.fresh),
          style: TextStyle(
            fontSize: 14,
            height: 1.35,
            color: paperInk(context, slate),
          ),
        ),
      ],
    );
    final button = onPractise == null
        ? null
        : due
        ? FilledButton(onPressed: onPractise, child: const Text('Practise'))
        : OutlinedButton(
            onPressed: onPractise,
            child: const Text('Practise early'),
          );
    return CardSurface(
      color: sand,
      borderWidth: 2,
      child: Padding(
        padding: button == null
            ? EdgeInsets.symmetric(horizontal: eink ? 14 : 18, vertical: 14)
            : eink
            ? const EdgeInsets.fromLTRB(14, 7, 8, 7)
            : const EdgeInsets.fromLTRB(18, 14, 16, 14),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [copy, ?button],
              )
            : Row(
                spacing: 12,
                children: [
                  Expanded(child: copy),
                  ?button,
                ],
              ),
      ),
    );
  }
}
