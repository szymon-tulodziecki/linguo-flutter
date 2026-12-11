import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import 'book_cover.dart';

class ShelfBookCard extends StatelessWidget {
  const ShelfBookCard({
    super.key,
    required this.book,
    required this.onOpen,
    required this.onRemove,
  });
  final LibraryBook book;
  final VoidCallback onOpen, onRemove;

  @override
  Widget build(BuildContext context) => Material(
    color: isEink(context) ? Colors.white : glassFill,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: isEink(context) ? Colors.black : rule),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpen,
      onLongPress: onRemove,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Container(
                height: 192,
                alignment: Alignment.center,
                color: isEink(context)
                    ? Colors.white
                    : coverColour(book.title).withValues(alpha: .09),
                child: BookCover(book: book, width: 108, height: 156),
              ),
              Positioned(
                right: 2,
                top: 2,
                child: IconButton(
                  tooltip: 'Remove ${book.title}',
                  onPressed: onRemove,
                  icon: const Icon(Icons.more_horiz, size: 20),
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: bookFont,
                      fontSize: 17,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: slate, fontSize: 12),
                  ),
                  const Spacer(),
                  if (book.percentRead > 0) ...[
                    LinearProgressIndicator(
                      value: book.percentRead / 100,
                      minHeight: 2,
                    ),
                    const SizedBox(height: 7),
                  ],
                  Text(
                    book.percentRead == 0
                        ? 'Not started'
                        : '${book.percentRead}% read',
                    style: const TextStyle(color: slate, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
