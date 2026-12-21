import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../data/learning_path.dart';
import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/plural.dart';
import 'collection_cover.dart';
import 'learning_frame.dart';
import 'set_stage_action.dart';
import '../../theme/compact_theme.dart';

class CurrentSetCard extends StatelessWidget {
  const CurrentSetCard({
    super.key,
    required this.current,
    required this.next,
    this.carried = const [],
    this.book,
    required this.onPractise,
    required this.onLearned,
  });

  final PathSet? current;
  final PathSet? next;
  final List<CapturedWord> carried;
  final LibraryBook? book;
  final VoidCallback? onPractise;
  final ValueChanged<PathSet>? onLearned;

  String _nameOf(PathSet item) => item.collection.id == current?.collection.id
      ? item.set.title
      : '${item.set.title} · ${item.collection.title}';

  @override
  Widget build(BuildContext context) {
    final item = current;
    return LearningFrame(
      label: 'LEARNING NOW',
      onTap: onPractise,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item == null)
              _note(
                context,
                'No set is ready to learn. Words you save while reading '
                'make the next one.',
              )
            else
              ..._current(context, item),
            if (carried.isNotEmpty) ...[
              const SizedBox(height: 4),
              _note(
                context,
                '+ ${carried.length} to relearn: '
                '${carried.map((word) => word.word).join(', ')}',
                maxLines: 2,
              ),
            ],
            _actions(context, item),
          ],
        ),
      ),
    );
  }

  List<Widget> _current(BuildContext context, PathSet item) {
    final count = item.words.length;
    return [
      Row(
        children: [
          CollectionCover(
            title: item.collection.title,
            book: book,
            width: roomy(context, 38.0, 56.0),
            height: roomy(context, 56.0, 84.0),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.set.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: paperInk(context, ink),
                  ),
                ),
                _note(
                  context,
                  book?.title ?? item.collection.title,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      LinearProgressIndicator(
        value: item.practised / count,
        minHeight: 6,
        borderRadius: BorderRadius.circular(3),
      ),
      const SizedBox(height: 6),
      _note(
        context,
        '${item.practised} of ${counted(count, 'word')} practised'
        '${next == null ? '' : ' · next: ${_nameOf(next!)}'}',
      ),
    ];
  }

  Widget _actions(BuildContext context, PathSet? item) {
    final practise = onPractise;
    final learned = onLearned;
    final buttons = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        if (item != null)
          TextButton.icon(
            onPressed: learned == null || !item.canBeMarkedLearned
                ? null
                : () => learned(item),
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Mark as learned'),
          ),
        if (practise != null)
          FilledButton(onPressed: practise, child: const Text('Practise')),
      ],
    );
    if (item == null) return buttons;
    final rule = _note(
      context,
      item.canBeMarkedLearned
          ? 'Every word was right on ${PathSet.recallGoal} days. Mark the set '
                'as learned to move on.'
          : markLearnedRule,
    );
    return LayoutBuilder(
      builder: (context, bounds) =>
          bounds.maxWidth < MediaQuery.textScalerOf(context).scale(480)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [rule, buttons],
            )
          : Row(
              spacing: 16,
              children: [
                Expanded(child: rule),
                buttons,
              ],
            ),
    );
  }

  Widget _note(BuildContext context, String text, {int? maxLines}) => Text(
    text,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 13,
      height: 1.35,
      color: paperInk(context, slate),
    ),
  );
}
