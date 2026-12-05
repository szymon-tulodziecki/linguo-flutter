part of 'flashcards_tab.dart';

Widget _bookTile(
  BuildContext context,
  String title,
  LibraryBook? book,
  int count,
  bool expanded,
  VoidCallback onToggle,
) {
  return Semantics(
    button: true,
    expanded: expanded,
    child: Padding(
      padding: EdgeInsets.only(bottom: expanded ? 4 : 10),
      child: Material(
        color: isEink(context) ? Colors.white : glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: paperInk(context, rule)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                CollectionCover(
                  title: title,
                  book: book,
                  width: 68,
                  height: 102,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: bookFont,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('$count ${count == 1 ? 'set' : 'sets'}'),
                    ],
                  ),
                ),
                Icon(expanded ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _setRow(
  BuildContext context,
  StudyMode mode,
  WordCollection collection,
  String title,
  List<CapturedWord> words,
) {
  final language = collection.words.first;
  final ready = words.where((word) => word.hasTranslation).toList();
  final needsChoices =
      mode == StudyMode.quiz &&
      ready.map((word) => word.translation!.trim()).toSet().length < 2;
  final enabled = ready.isNotEmpty && !needsChoices;
  final status = ready.isEmpty
      ? 'Needs a translation'
      : needsChoices
      ? 'Needs two different translations'
      : '${ready.length} ${ready.length == 1 ? 'word' : 'words'}';
  return Padding(
    padding: const EdgeInsetsDirectional.only(start: 20),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: paperInk(context, rule), width: 2),
        ),
      ),
      child: ListTile(
        leading: const Icon(Icons.style_outlined),
        enabled: enabled,
        title: Text(title),
        subtitle: Text(
          '${language.sourceLanguage.toUpperCase()} → ${language.targetLanguage.toUpperCase()}\n$status',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: enabled ? const Icon(Icons.play_arrow_outlined) : null,
        onTap: enabled
            ? () => launchStudy(context, ready, mode, title: title)
            : null,
      ),
    ),
  );
}
