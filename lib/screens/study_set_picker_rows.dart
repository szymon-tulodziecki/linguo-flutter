part of 'flashcards_tab.dart';

Widget _setRow(
  BuildContext context,
  StudyMode mode,
  String title,
  List<CapturedWord> words, {
  String? label,
  String? note,
  bool scheduled = false,
}) {
  final ready = words.where((word) => word.hasTranslation).toList();
  final unavailable = mode.whyUnavailable(
    ready,
    StudyScope.of(context).account.words,
  );
  final asked = mode.asks(ready).length;
  final total = counted(ready.length, 'word');
  return SetTile(
    title: label ?? title,
    subtitle: ready.isEmpty
        ? 'Needs a translation'
        : unavailable ??
              note ??
              (asked == ready.length ? total : '$asked of $total'),
    icon: Icons.play_arrow_outlined,
    color: scheduled ? sand : const Color(0xFFF9F7F0),
    onTap: ready.isNotEmpty && unavailable == null
        ? () => launchStudy(
            context,
            ready,
            mode,
            title: title,
            fromSets: true,
            scheduled: scheduled,
          )
        : null,
  );
}

class _ScheduledSession extends StatelessWidget {
  const _ScheduledSession({
    required this.mode,
    required this.path,
    required this.session,
  });

  final StudyMode mode;
  final LearningPath path;
  final PlannedDay session;

  @override
  Widget build(BuildContext context) => LearningFrame(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: _setRow(
        context,
        mode,
        'Scheduled',
        session.words,
        label: session.date == dayOf(DateTime.now())
            ? "Today's session"
            : 'Next session, early',
        note:
            '${path.book?.title} · '
            '${plannedWords(reviews: session.reviews, fresh: session.fresh)}',
        scheduled: true,
      ),
    ),
  );
}
