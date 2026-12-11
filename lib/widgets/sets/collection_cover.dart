import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../library/book_cover.dart';

class CollectionCover extends StatelessWidget {
  const CollectionCover({
    super.key,
    required this.title,
    this.book,
    this.width = 26,
    this.height = 38,
  });
  final double width, height;
  final String title;
  final LibraryBook? book;

  @override
  Widget build(BuildContext context) {
    final source = book;
    if (source != null) {
      return BookCover(book: source, width: width, height: height);
    }
    final letter = title.trim().isEmpty
        ? '?'
        : title.trim().characters.first.toUpperCase();
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isEink(context) ? Colors.black : coverColour(title),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontFamily: bookFont,
          fontSize: width * .55,
          fontWeight: FontWeight.w700,
          color: page,
        ),
      ),
    );
  }
}
