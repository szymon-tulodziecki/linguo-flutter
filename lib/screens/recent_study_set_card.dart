part of 'flashcards_tab.dart';

const _sideInset = 16.0;
const _buttonGap = 4.0;

Widget _recentSetButton(
  BuildContext context,
  _RecentSet set,
  List<LibraryBook> books,
) {
  final book = sourceBook(set.words.first, books);
  void open(StudyMode mode) =>
      launchStudy(context, set.words, mode, title: set.title);
  return PaperMaterial(
    color: isEink(context) ? Colors.white : glassFill,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: paperInk(context, rule)),
      borderRadius: BorderRadius.circular(14),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: _sideInset, vertical: 6),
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
              builder: (context, constraints) =>
                  _recentSetBody(context, constraints, set, open),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _recentSetBody(
  BuildContext context,
  BoxConstraints constraints,
  _RecentSet set,
  void Function(StudyMode) open,
) {
  final scale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
    1.0,
    double.infinity,
  );
  final buttonWidth = 130 * scale;
  final showLabels = constraints.maxWidth >= 420 * scale;
  final all = StudyScope.of(context).account.words;
  final title = _recentSetTitle(context, set, open);
  final actions = Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.end,
    spacing: _buttonGap,
    children: [
      for (final mode in StudyMode.values)
        Flexible(
          fit: showLabels ? FlexFit.loose : FlexFit.tight,
          child: StudyModeButton(
            mode: mode,
            unavailable: mode.whyUnavailable(set.words, all),
            width: showLabels ? buttonWidth : null,
            onPressed: () => open(mode),
          ),
        ),
    ],
  );
  if (constraints.maxWidth < 560 * scale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [title, actions],
    );
  }
  final count = StudyMode.values.length;
  final actionsWidth = count * buttonWidth + (count - 1) * _buttonGap;
  return Row(
    spacing: _sideInset,
    children: [
      ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: constraints.maxWidth - actionsWidth - _sideInset,
        ),
        child: title,
      ),
      Expanded(
        child: Align(alignment: AlignmentDirectional.centerEnd, child: actions),
      ),
    ],
  );
}

Widget _recentSetTitle(
  BuildContext context,
  _RecentSet set,
  void Function(StudyMode) open,
) => InkWell(
  onTap: () => open(StudyMode.flashcards),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '${set.title} · ${counted(set.words.length, 'word')}',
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
