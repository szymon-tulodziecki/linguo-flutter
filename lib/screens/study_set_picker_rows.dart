part of 'flashcards_tab.dart';

Widget _setRow(
  BuildContext context,
  StudyMode mode,
  String title,
  List<CapturedWord> words, {
  String? label,
  String? note,
}) {
  final ready = words.where((word) => word.hasTranslation).toList();
  final unavailable = mode.whyUnavailable(
    ready,
    StudyScope.of(context).account.words,
  );
  final asked = mode == StudyMode.typing
      ? ready.where(canBeTyped).length
      : ready.length;
  final total = counted(ready.length, 'word');
  return SetTile(
    title: label ?? title,
    subtitle: ready.isEmpty
        ? 'Needs a translation'
        : unavailable ??
              note ??
              (asked == ready.length ? total : '$asked of $total'),
    icon: Icons.play_arrow_outlined,
    onTap: ready.isNotEmpty && unavailable == null
        ? () => launchStudy(context, ready, mode, title: title, fromSets: true)
        : null,
  );
}

class _SuggestedSet extends StatelessWidget {
  const _SuggestedSet({required this.mode, required this.path});

  final StudyMode mode;
  final LearningPath path;

  @override
  Widget build(BuildContext context) {
    final current = path.current;
    final carried = path.carried.length;
    return LearningFrame(
      label: 'SUGGESTED FOR YOU',
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _setRow(
          context,
          mode,
          current?.set.title ?? 'Words to relearn',
          path.practice,
          label: switch (current) {
            null => 'Relearn missed words',
            PathSet(practised: > 0) => 'Continue ${current.set.title}',
            _ => 'Start ${current.set.title}',
          },
          note: current == null
              ? counted(carried, 'word')
              : '${current.collection.title} · '
                    '${counted(current.words.length, 'word')}'
                    '${carried == 0 ? '' : ' + $carried to relearn'}',
        ),
      ),
    );
  }
}
