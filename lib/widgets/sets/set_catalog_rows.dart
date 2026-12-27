import 'package:material_ui/material_ui.dart';

import '../../data/collection_options.dart';
import '../../data/library_book.dart';
import '../../data/set_catalog.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import 'collection_tile.dart';
import 'study_set_icon.dart';

const setCatalogRowExtent = 68.0;

List<Widget> setCatalogRows({
  required List<CatalogEntry> entries,
  required bool Function(CatalogEntry) isExpanded,
  required List<LibraryBook> books,
  required ValueChanged<String> onToggle,
  required Widget Function(CatalogEntry, SetCopy) setRow,
  String? Function(CatalogEntry)? noteFor,
  bool showOptions = true,
}) => [
  for (final entry in entries) ...[
    CollectionTile(
      collection: entry.collection,
      book: sourceBook(entry.collection.words.first, books),
      count: entry.sets.length,
      shownCount: entry.matches.length,
      expanded: isExpanded(entry),
      note: noteFor?.call(entry),
      showOptions: showOptions,
      onTap: () => onToggle(entry.collection.id),
    ),
    if (isExpanded(entry))
      for (final set in entry.matches) setRow(entry, set),
  ],
];

class SetTile extends StatelessWidget {
  const SetTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.action,
    this.color = const Color(0xFFF9F7F0),
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final Widget? action;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final roomForIcons = MediaQuery.sizeOf(context).width >= 440;
    return Material(
      color: eink ? Colors.white : color,
      child: Align(
        child: ListTile(
          dense: true,
          enabled: onTap != null,
          contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
          leading: roomForIcons ? const StudySetIcon() : null,
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            subtitle,
            maxLines: roomForIcons || !eink ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: eink ? 14 : 13,
              color: paperInk(context, slate),
            ),
          ),
          trailing: onTap == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    ?action,
                    if (roomForIcons || action == null) Icon(icon),
                  ],
                ),
          onTap: onTap,
        ),
      ),
    );
  }
}
