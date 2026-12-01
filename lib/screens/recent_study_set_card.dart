part of 'flashcards_tab.dart';

Widget _recentSetButton(
  BuildContext context,
  _RecentSet set,
  List<LibraryBook> books,
) {
  final book = _sourceBook(set.words.first, books);
  final quizReady =
      set.words.map((word) => word.translation!.trim()).toSet().length >= 2;
  void open(StudyMode mode) =>
      launchStudy(context, set.words, mode, title: set.title);
  return Material(
    color: isEink(context) ? Colors.white : glassFill,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: paperInk(context, rule)),
      borderRadius: BorderRadius.circular(14),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          InkWell(
            onTap: () => open(StudyMode.flashcards),
            child: CollectionCover(
              title: set.book,
              book: book,
              width: 64,
              height: 96,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => open(StudyMode.flashcards),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        set.book,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${set.title} · ${set.words.length} ${set.words.length == 1 ? 'word' : 'words'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final showLabels =
                        constraints.maxWidth >=
                        420 * MediaQuery.textScalerOf(context).scale(14) / 14;
                    final paper = isEink(context);
                    final style = OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: paperInk(context, coral),
                      backgroundColor: paper
                          ? Colors.white
                          : const Color(0xFFEDF2EA),
                      side: BorderSide(color: paperInk(context, rule)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                    return Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final mode in StudyMode.values)
                          Builder(
                            builder: (context) {
                              final enabled =
                                  mode != StudyMode.quiz || quizReady;
                              final icon = Icon(switch (mode) {
                                StudyMode.typing => Icons.keyboard_outlined,
                                StudyMode.flashcards => Icons.style_outlined,
                                StudyMode.quiz => Icons.fact_check_outlined,
                              }, size: 26);
                              final tooltip = enabled
                                  ? mode.label
                                  : 'Quiz needs two different translations';
                              if (showLabels) {
                                return Tooltip(
                                  message: tooltip,
                                  child: OutlinedButton.icon(
                                    onPressed: enabled
                                        ? () => open(mode)
                                        : null,
                                    style: style,
                                    icon: icon,
                                    label: Text(mode.label),
                                  ),
                                );
                              }
                              return IconButton.outlined(
                                tooltip: tooltip,
                                style: style,
                                icon: icon,
                                onPressed: enabled ? () => open(mode) : null,
                              );
                            },
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
