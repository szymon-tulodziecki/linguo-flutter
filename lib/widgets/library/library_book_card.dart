import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import 'book_cover.dart';

class LibraryBookCard extends StatelessWidget {
  const LibraryBookCard({
    super.key,
    required this.book,
    required this.onOpen,
    required this.onRemove,
  });

  final LibraryBook book;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        onTap: onOpen,
        onLongPress: onRemove,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: book, width: 68, height: 100),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: bookFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    if (book.percentRead > 0)
                      LinearProgressIndicator(
                        value: (book.percentRead / 100).clamp(0.0, 1.0),
                        minHeight: 3,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      book.percentRead == 0
                          ? 'Not started · ${book.chapterCount} chapters'
                          : '${book.percentRead}% · chapter '
                                '${book.lastChapter + 1} of ${book.chapterCount}',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
