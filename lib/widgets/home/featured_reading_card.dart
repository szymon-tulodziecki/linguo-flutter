import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import '../library/book_cover.dart';

class FeaturedReadingCard extends StatelessWidget {
  const FeaturedReadingCard({
    super.key,
    this.book,
    required this.onRead,
    required this.onLibrary,
    this.stacked = false,
  });
  final LibraryBook? book;
  final VoidCallback onRead, onLibrary;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final current = book;
    final eink = isEink(context);
    final primaryText = eink ? Colors.black : cream;
    final secondaryText = eink ? Colors.black87 : const Color(0xFFCFD9CB);
    final eyebrow = Text(
      current == null ? 'A PLACE TO BEGIN' : 'ON YOUR NIGHTSTAND',
      style: TextStyle(
        fontFamily: 'IBMPlexMono',
        fontSize: tabletTextSize(context, 10),
        letterSpacing: 1.6,
        color: secondaryText,
      ),
    );
    final action = SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: eink ? Colors.black : cream,
          foregroundColor: eink ? Colors.white : ink,
        ),
        onPressed: current == null ? onLibrary : onRead,
        icon: Icon(current == null ? Icons.add : Icons.arrow_forward, size: 20),
        label: Text(current == null ? 'Add EPUB' : 'Resume'),
      ),
    );
    final title = current == null
        ? null
        : Text(
            current.title,
            maxLines: stacked ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: tabletTextSize(context, stacked ? 21 : 23),
              height: 1.2,
              color: primaryText,
            ),
          );
    final author = current == null
        ? null
        : Text(
            current.author,
            maxLines: stacked ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: secondaryText,
              fontSize: tabletTextSize(context, 13),
            ),
          );
    final progress = current == null
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${current.percentRead}% read · Chapter ${current.lastChapter + 1}',
                style: TextStyle(
                  fontSize: tabletTextSize(context, 12),
                  color: secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: current.percentRead / 100,
                minHeight: 3,
                color: eink ? Colors.black : sun,
                backgroundColor: eink ? Colors.black12 : Colors.white24,
              ),
            ],
          );
    final Widget content;
    if (current == null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              eyebrow,
              const SizedBox(height: 18),
              Text(
                'Bring your first\nbook to the shelf.',
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: tabletTextSize(context, 27),
                  height: 1.2,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Choose an EPUB.',
                style: TextStyle(
                  color: secondaryText,
                  height: 1.5,
                  fontSize: tabletTextSize(context, 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          action,
        ],
      );
    } else if (stacked) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCover(
            book: current,
            width: 80,
            height: 120,
            fit: eink ? BoxFit.contain : BoxFit.cover,
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                eyebrow,
                const SizedBox(height: 10),
                title!,
                const SizedBox(height: 4),
                author!,
                const SizedBox(height: 14),
                progress!,
                const SizedBox(height: 14),
                action,
              ],
            ),
          ),
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              eyebrow,
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookCover(
                    book: current,
                    width: 96,
                    height: 144,
                    fit: eink ? BoxFit.contain : BoxFit.cover,
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [title!, const SizedBox(height: 10), author!],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              progress!,
            ],
          ),
          const SizedBox(height: 20),
          action,
        ],
      );
    }
    return Container(
      constraints: BoxConstraints(minHeight: stacked ? 0 : 300),
      padding: EdgeInsets.all(stacked ? 18 : 22),
      decoration: BoxDecoration(
        color: eink ? Colors.white : coral,
        borderRadius: BorderRadius.circular(22),
        border: eink ? Border.all(color: Colors.black) : null,
      ),
      child: content,
    );
  }
}
