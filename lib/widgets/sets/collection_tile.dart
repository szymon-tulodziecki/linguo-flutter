import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../data/word_collection.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import 'collection_cover.dart';
import '../app_popup_menu.dart';
import '../../services/word_service.dart';

class CollectionTile extends StatelessWidget {
  const CollectionTile({
    super.key,
    required this.collection,
    this.book,
    required this.count,
    required this.expanded,
    required this.onTap,
  });
  final WordCollection collection;
  final LibraryBook? book;
  final int count;
  final bool expanded;
  final VoidCallback onTap;

  Future<void> _delete(BuildContext context) async {
    final source = collection.words.first;
    final pair =
        '${source.sourceLanguage.toUpperCase()} → ${source.targetLanguage.toUpperCase()}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete “${collection.title}” collection?'),
        content: Text(
          'Delete all $count sets and ${collection.words.length} saved words for $pair? Their review history and reader highlights are removed. The book stays in Library.',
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
      await WordService.removeCollection(collection.id);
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
    return Material(
      color: isEink(context) ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: paperInk(context, rule)),
      ),
      child: ListTile(
        dense: true,
        leading: CollectionCover(
          title: collection.title,
          book: book,
          width: 32,
          height: 48,
        ),
        title: Text(
          collection.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '$count ${count == 1 ? 'set' : 'sets'} · ${language.sourceLanguage.toUpperCase()} → ${language.targetLanguage.toUpperCase()}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(expanded ? Icons.expand_less : Icons.expand_more),
            AppPopupMenu(
              tooltip: 'Collection options',
              heading: 'COLLECTION',
              icon: Icons.tune_rounded,
              actions: [
                AppMenuAction(
                  icon: expanded ? Icons.expand_less : Icons.expand_more,
                  label: expanded ? 'Collapse sets' : 'Show sets',
                  onPressed: onTap,
                ),
                AppMenuAction(
                  icon: Icons.delete_outline,
                  label: 'Delete collection',
                  onPressed: () => _delete(context),
                ),
              ],
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
