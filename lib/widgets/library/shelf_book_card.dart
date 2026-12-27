import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/card_surface.dart';
import 'book_cover.dart';
import 'book_options.dart';
import 'book_progress.dart';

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
  Widget build(BuildContext context) => CardSurface(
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
                color: coverColour(book.title).withValues(alpha: .09),
                child: BookCover(book: book, width: 108, height: 156),
              ),
              Positioned(
                right: 2,
                top: 2,
                child: BookOptions(title: book.title, onRemove: onRemove),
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
                      fontSize: 18,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: slate, fontSize: 14),
                  ),
                  const Spacer(),
                  BookProgress(book: book),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
