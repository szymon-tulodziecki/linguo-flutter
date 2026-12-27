import 'package:material_ui/material_ui.dart';

import '../../data/knowledge.dart';
import '../../data/library_book.dart';
import '../../data/study_plan.dart';
import '../../data/study_reminder.dart';
import '../../data/word_collection.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../learning/today_card.dart';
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

  @override
  Widget build(BuildContext context) {
    final source = collection;
    return LearningFrame(
      onTap: onPractise,
      child: Padding(
        padding: isEink(context)
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
            : const EdgeInsets.all(16),
        child: source == null
            ? _note(
                context,
                'Nothing to schedule yet. Words you save while reading come '
                'here.',
              )
            : LayoutBuilder(
                builder: (context, bounds) => _layout(
                  context,
                  source,
                  wide:
                      bounds.maxWidth >=
                      MediaQuery.textScalerOf(context).scale(640),
                ),
              ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    WordCollection source, {
    required bool wide,
  }) {
    final details = Row(
      spacing: 14,
      children: [
        CollectionCover(
          title: source.title,
          book: book,
          width: isEink(context) ? 46 : roomy(context, 60.0, 72.0),
          height: isEink(context) ? 69 : roomy(context, 90.0, 108.0),
        ),
        Expanded(child: _details(context, source)),
      ],
    );
    if (wide) {
      return Row(
        spacing: 16,
        children: [
          Expanded(child: details),
          _actions(filling: false),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: isEink(context) ? 6 : 14,
      children: [
        details,
        if (onPractise != null || onChangeBook != null) _actions(filling: true),
      ],
    );
  }

  Widget _details(BuildContext context, WordCollection source) {
    final planned = session;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          book?.title ?? source.title,
          maxLines: isCompactEink(context) ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: headingStyle(context)
              .copyWith(fontSize: isEink(context) ? 20 : null),
        ),
        if (planned != null)
          _note(
            context,
            '${sessionDay(context, planned.date, today)}: '
            '${plannedWords(reviews: planned.reviews, fresh: planned.fresh)}',
          ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: knowledge.level,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
          backgroundColor: isEink(context) ? null : const Color(0xFFDCCDAE),
        ),
        const SizedBox(height: 4),
        _note(
          context,
          '${_capitalised(knowledge.summary)} · ${knowledge.progress}',
        ),
      ],
    );
  }

  Widget _actions({required bool filling}) {
    final change = onChangeBook == null
        ? null
        : TextButton(
            onPressed: onChangeBook,
            child: const Text('Change book', textAlign: TextAlign.center),
          );
    final practise = onPractise == null
        ? null
        : FilledButton(
            onPressed: onPractise,
            child: Text(
              session?.date == today ? 'Practise' : 'Practise early',
              textAlign: TextAlign.center,
            ),
          );
    return Row(
      mainAxisSize: filling ? MainAxisSize.max : MainAxisSize.min,
      spacing: 8,
      children: [
        if (practise != null) filling ? Expanded(child: practise) : practise,
        if (change != null) Flexible(flex: filling ? 1 : 0, child: change),
      ],
    );
  }

  String _capitalised(String text) =>
      '${text[0].toUpperCase()}${text.substring(1)}';

  Widget _note(BuildContext context, String text) => Text(
    text,
    style: TextStyle(
      fontSize: 14,
      height: 1.35,
      color: paperInk(context, const Color(0xFF55594B)),
    ),
  );
}
