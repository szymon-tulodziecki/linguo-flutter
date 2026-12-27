import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import 'book_cover.dart';
import 'book_options.dart';
import 'book_progress.dart';

class LibraryBookCard extends StatelessWidget {
  const LibraryBookCard({
    super.key,
    required this.book,
    required this.onOpen,
    required this.onRemove,
  });

  static const einkExtent = 80.0;

  final LibraryBook book;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return InkWell(
      onTap: onOpen,
      onLongPress: onRemove,
      child: Padding(
        padding: paper
            ? const EdgeInsets.fromLTRB(10, 6, 2, 6)
            : const EdgeInsets.fromLTRB(16, 14, 4, 14),
        child: Row(
          spacing: paper ? 14 : 16,
          children: [
            BookCover(
              book: book,
              width: paper ? 44 : roomy(context, 52.0, 72.0),
              height: paper ? 66 : roomy(context, 78.0, 108.0),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    book.title,
                    maxLines: paper ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: headingStyle(context)
                        .copyWith(fontSize: roomy(context, 18.0, 22.0)),
                  ),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      color: paperInk(context, slate),
                    ),
                  ),
                  SizedBox(height: paper ? 1 : 8),
                  BookProgress(book: book, inline: paper),
                ],
              ),
            ),
            BookOptions(title: book.title, onRemove: onRemove),
          ],
        ),
      ),
    );
  }
}
