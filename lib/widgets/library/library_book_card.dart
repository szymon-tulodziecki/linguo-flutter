import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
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
    final paper = isEink(context);

    return Card(
      child: InkWell(
        onTap: onOpen,
        onLongPress: onRemove,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: EdgeInsets.all(paper ? 10 : roomy(context, 16.0, 22.0)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(
                book: book,
                width: paper ? 52 : roomy(context, 68.0, 92.0),
                height: paper ? 78 : roomy(context, 100.0, 136.0),
              ),
              SizedBox(width: paper ? 12 : roomy(context, 20.0, 26.0)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            book.title,
                            maxLines: paper ? 1 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: bookFont,
                              fontSize: paper ? 18 : roomy(context, 18.0, 23.0),
                              fontWeight: FontWeight.w400,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (!paper)
                          IconButton(
                            tooltip: 'Remove ${book.title}',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 32,
                            ),
                            onPressed: onRemove,
                            icon: const Icon(Icons.more_horiz, size: 20),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    SizedBox(height: paper ? 4 : 10),
                    if (book.percentRead > 0)
                      LinearProgressIndicator(
                        value: (book.percentRead / 100).clamp(0.0, 1.0),
                        minHeight: 3,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    SizedBox(height: paper ? 4 : 8),
                    Text(
                      book.percentRead == 0
                          ? 'Not started · ${book.chapterCount} chapters'
                          : '${book.percentRead}% · chapter '
                                '${book.lastChapter + 1} of ${book.chapterCount}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
