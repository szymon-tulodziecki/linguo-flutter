import 'package:material_ui/material_ui.dart';

import '../../data/collection_options.dart';
import '../../data/library_book.dart';
import '../../data/set_catalog.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/plural.dart';
import 'collection_tile.dart';
import 'study_set_icon.dart';

const setCatalogRowExtent = 76.0;

List<Widget> setCatalogRows({
  required List<CatalogEntry> entries,
  required String query,
  required Set<String> toggled,
  required List<LibraryBook> books,
  required ValueChanged<String> onToggle,
  required Widget Function(CatalogEntry, SetCopy) setRow,
  bool showOptions = true,
}) => [
  for (final entry in entries) ...[
    Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: CollectionTile(
        collection: entry.collection,
        book: sourceBook(entry.collection.words.first, books),
        count: entry.sets.length,
        shownCount: entry.matches.length,
        expanded: entry.isExpanded(query, toggled),
        showOptions: showOptions,
        onTap: () => onToggle(entry.collection.id),
      ),
    ),
    if (entry.isExpanded(query, toggled))
      ..._setRows(entry, query, toggled, onToggle, setRow),
  ],
];

List<Widget> _setRows(
  CatalogEntry entry,
  String query,
  Set<String> toggled,
  ValueChanged<String> onToggle,
  Widget Function(CatalogEntry, SetCopy) setRow,
) {
  final learned = query.trim().isEmpty
      ? entry.matches.where((set) => set.learned).toList()
      : const <SetCopy>[];
  final id = '${entry.collection.id}#learned';
  final open = toggled.contains(id);
  return [
    for (final set in entry.matches)
      if (!learned.contains(set)) setRow(entry, set),
    if (learned.isNotEmpty)
      SetTile(
        title: 'Learned sets',
        subtitle: counted(learned.length, 'set'),
        icon: open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
        onTap: () => onToggle(id),
      ),
    if (open)
      for (final set in learned) setRow(entry, set),
  ];
}

class SetTile extends StatelessWidget {
  const SetTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.action,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 18),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: BorderSide(
              color: paperInk(context, coral),
              width: eink ? 2 : 3,
            ),
          ),
        ),
        child: ListTile(
          dense: true,
          enabled: onTap != null,
          contentPadding: const EdgeInsetsDirectional.only(start: 14, end: 12),
          leading: const StudySetIcon(),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: onTap == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 20,
                  children: [?action, Icon(icon)],
                ),
          onTap: onTap,
        ),
      ),
    );
  }
}
