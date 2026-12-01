import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../data/word_collection.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import 'collection_cover.dart';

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
        trailing: Icon(expanded ? Icons.expand_less : Icons.expand_more),
        onTap: onTap,
      ),
    );
  }
}
