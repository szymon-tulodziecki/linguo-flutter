import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../data/word_collection.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/plural.dart';
import 'collection_cover.dart';
import '../app_popup_menu.dart';
import '../../app/study_scope.dart';
import '../../theme/paper_surface.dart';
import '../../theme/compact_theme.dart';

class CollectionTile extends StatelessWidget {
  const CollectionTile({
    super.key,
    required this.collection,
    this.book,
    required this.count,
    required this.shownCount,
    required this.expanded,
    required this.onTap,
    this.note,
    this.showOptions = true,
  });
  final WordCollection collection;
  final LibraryBook? book;
  final int count;
  final int shownCount;
  final bool expanded;
  final VoidCallback onTap;
  final String? note;
  final bool showOptions;

  Future<void> _delete(BuildContext context) async {
    final source = collection.words.first;
    final pair =
        '${source.sourceLanguage.toUpperCase()} → ${source.targetLanguage.toUpperCase()}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete “${collection.title}” collection?'),
        content: Text(
          'Delete ${counted(count, 'set')} and ${counted(collection.words.length, 'saved word')} for $pair for good? '
          'Their review history and reader highlights are removed, and so are '
          'the words and sets of this collection in the trash. '
          'The book stays in Library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete collection'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await StudyScope.of(context).words.removeCollection(collection.id);
    } catch (_) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not finish deleting the collection.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = collection.words.first;
    final eink = isEink(context);
    final large = isRoomy(context);
    return PaperMaterial(
      color: eink ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: expanded
            ? BorderSide(color: paperInk(context, coral), width: 2)
            : BorderSide(color: paperInk(context, rule)),
      ),
      child: ListTile(
        dense: !large,
        visualDensity: large ? const VisualDensity(vertical: 4) : null,
        minTileHeight: large ? 84 : null,
        leading: CollectionCover(
          title: collection.title,
          book: book,
          width: roomy(context, 32.0, 46.0),
          height: roomy(context, 48.0, 69.0),
        ),
        title: Semantics(
          expanded: expanded,
          child: Text(
            collection.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        subtitle: Text(
          [
            counted(shownCount, 'set'),
            ?note,
            '${language.sourceLanguage.toUpperCase()} → '
                '${language.targetLanguage.toUpperCase()}',
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (expanded && showOptions)
              AppPopupMenu(
                tooltip: 'Collection options',
                heading: 'COLLECTION',
                icon: Icons.settings_outlined,
                actions: [
                  AppMenuAction(
                    icon: Icons.delete_outline,
                    label: 'Delete collection',
                    onPressed: () => _delete(context),
                  ),
                ],
              ),
            SizedBox(
              width: 40,
              child: Icon(
                expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                color: paperInk(context, coral),
              ),
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
