part of 'flashcards_tab.dart';

Widget _recentSetButton(
  BuildContext context,
  _RecentSet set,
  List<LibraryBook> books,
) {
  const sideInset = 16.0;
  const buttonGap = 4.0;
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
      padding: const EdgeInsets.symmetric(horizontal: sideInset, vertical: 6),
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final buttonWidth = 130 * scale.clamp(1.0, double.infinity);
                final showLabels =
                    constraints.maxWidth >=
                    420 * scale.clamp(1.0, double.infinity);
                final title = InkWell(
                  onTap: () => open(StudyMode.flashcards),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${set.title} · ${set.words.length} ${set.words.length == 1 ? 'word' : 'words'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        set.book,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
                final paper = isEink(context);
                final actions = Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: buttonGap,
                  children: [
                    for (final mode in StudyMode.values)
                      Flexible(
                        fit: showLabels ? FlexFit.loose : FlexFit.tight,
                        child: Builder(
                          builder: (context) {
                            final enabled = mode != StudyMode.quiz || quizReady;
                            final (glyph, fill, foreground) = switch (mode) {
                              StudyMode.typing => (
                                Icons.keyboard_rounded,
                                const Color(0xFFE3EBDF),
                                coral,
                              ),
                              StudyMode.flashcards => (
                                Icons.style_rounded,
                                const Color(0xFFF2E8D5),
                                const Color(0xFF78522E),
                              ),
                              StudyMode.quiz => (
                                Icons.fact_check_outlined,
                                const Color(0xFFE3EBEF),
                                const Color(0xFF39586E),
                              ),
                            };
                            final icon = Icon(glyph, size: 24);
                            final style = OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              foregroundColor: paperInk(context, foreground),
                              backgroundColor: paper ? Colors.white : fill,
                              disabledBackgroundColor: paper
                                  ? Colors.white
                                  : cream,
                              side: BorderSide(color: paperInk(context, rule)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            );
                            final tooltip = enabled
                                ? mode.label
                                : 'Quiz needs two different translations';
                            if (showLabels) {
                              return SizedBox(
                                width: buttonWidth,
                                child: Tooltip(
                                  message: tooltip,
                                  child: OutlinedButton.icon(
                                    onPressed: enabled
                                        ? () => open(mode)
                                        : null,
                                    style: style,
                                    icon: icon,
                                    label: Text(mode.label),
                                  ),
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
                      ),
                  ],
                );
                if (constraints.maxWidth >=
                    560 * scale.clamp(1.0, double.infinity)) {
                  final count = StudyMode.values.length;
                  final actionsWidth =
                      count * buttonWidth + (count - 1) * buttonGap;
                  return Row(
                    spacing: sideInset,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth:
                              constraints.maxWidth - actionsWidth - sideInset,
                        ),
                        child: title,
                      ),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: actions,
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [title, actions],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
