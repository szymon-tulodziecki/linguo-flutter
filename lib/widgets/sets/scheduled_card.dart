import 'package:material_ui/material_ui.dart';

import '../../data/knowledge.dart';
import '../../data/library_book.dart';
import '../../data/study_plan.dart';
import '../../data/study_reminder.dart';
import '../../data/word_collection.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/day.dart';
import 'collection_cover.dart';
import 'learning_frame.dart';

class ScheduledCard extends StatelessWidget {
  const ScheduledCard({
    super.key,
    required this.collection,
    required this.knowledge,
    required this.session,
    required this.today,
    this.book,
    required this.onPractise,
    required this.onChangeBook,
  });

  final WordCollection? collection;
  final Knowledge knowledge;
  final PlannedDay? session;
  final DateTime today;
  final LibraryBook? book;
  final VoidCallback? onPractise;
  final VoidCallback? onChangeBook;

  String _when(BuildContext context, DateTime day) {
    if (day == today) return 'Today';
    if (day == daysAfter(today, 1)) return 'Tomorrow';
    return MaterialLocalizations.of(context).formatMediumDate(day);
  }

  @override
  Widget build(BuildContext context) {
    final source = collection;
    final planned = session;
    return LearningFrame(
      label: 'SCHEDULED',
      onTap: onPractise,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (source == null)
              _note(
                context,
                'Nothing to schedule yet. Words you save while reading come '
                'here.',
              )
            else ...[
              _book(context, source),
              LinearProgressIndicator(
                value: knowledge.recall,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ],
            _footer(context, [
              if (source != null)
                _note(context, '${knowledge.summary} · ${knowledge.progress}'),
              if (planned != null)
                _note(
                  context,
                  '${_when(context, planned.date)}: '
                  '${plannedWords(reviews: planned.reviews, fresh: planned.fresh)}',
                ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _book(BuildContext context, WordCollection source) => Row(
    spacing: 14,
    children: [
      CollectionCover(
        title: source.title,
        book: book,
        width: roomy(context, 38.0, 56.0),
        height: roomy(context, 56.0, 84.0),
      ),
      Expanded(
        child: Text(
          book?.title ?? source.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: paperInk(context, ink),
          ),
        ),
      ),
    ],
  );

  Widget _footer(BuildContext context, List<Widget> notes) => LayoutBuilder(
    builder: (context, bounds) {
      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: notes,
      );
      final actions = _actions(session);
      if (bounds.maxWidth < MediaQuery.textScalerOf(context).scale(480)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [text, actions],
        );
      }
      return Row(
        spacing: 16,
        children: [
          Expanded(child: text),
          actions,
        ],
      );
    },
  );

  Widget _actions(PlannedDay? planned) => Wrap(
    alignment: WrapAlignment.end,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: [
      if (onChangeBook != null)
        TextButton(onPressed: onChangeBook, child: const Text('Change book')),
      if (onPractise != null)
        FilledButton(
          onPressed: onPractise,
          child: Text(planned?.date == today ? 'Practise' : 'Practise early'),
        ),
    ],
  );

  Widget _note(BuildContext context, String text) => Text(
    text,
    style: TextStyle(
      fontSize: 13,
      height: 1.35,
      color: paperInk(context, slate),
    ),
  );
}
