part of 'flashcards_tab.dart';

class _RecentSetRow extends StatelessWidget {
  const _RecentSetRow({required this.set, required this.books});

  static const _buttonGap = 4.0;

  final _RecentSet set;
  final List<LibraryBook> books;

  void _open(BuildContext context, StudyMode mode) =>
      launchStudy(context, set.words, mode, title: set.title);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width =
          constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
      final title = Row(
        spacing: 14,
        children: [
          if (width >= 440)
            CollectionCover(
              title: set.book,
              book: sourceBook(set.words.first, books),
              width: isCompactEink(context) ? 34 : 44,
              height: isCompactEink(context) ? 51 : 66,
            ),
          Expanded(child: _title(context)),
        ],
      );
      return InkWell(
        onTap: () => _open(context, StudyMode.flashcards),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: isCompactEink(context) ? 6 : 10,
          ),
          child: width < 300
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [title, _actions(context, labelled: false)],
                )
              : Row(
                  spacing: 12,
                  children: [
                    Expanded(child: title),
                    _actions(context, labelled: width >= 680),
                  ],
                ),
        ),
      );
    },
  );

  List<String> _lines(BuildContext context) {
    final count = counted(set.words.length, 'word');
    return isCompactEink(context)
        ? ['$count · ${set.book}']
        : [count, set.book];
  }

  Widget _title(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        set.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: headingStyle(context).copyWith(fontSize: 18),
      ),
      for (final line in _lines(context))
        Text(
          line,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isEink(context) ? 14 : 13,
            height: 1.35,
            color: paperInk(context, slate),
          ),
        ),
    ],
  );

  Widget _actions(BuildContext context, {required bool labelled}) {
    final all = StudyScope.of(context).account.words;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: _buttonGap,
      children: [
        for (final mode in StudyMode.values)
          StudyModeButton(
            mode: mode,
            unavailable: mode.whyUnavailable(set.words, all),
            width: labelled ? 130 * scale : null,
            onPressed: () => _open(context, mode),
          ),
      ],
    );
  }
}
