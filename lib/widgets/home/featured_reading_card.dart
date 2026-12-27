import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/card_surface.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../library/book_cover.dart';
import '../library/book_progress.dart';

part 'featured_reading_card_one_row.dart';
part 'reading_hero.dart';

enum ReadingCardLayout { stacked, beside, filling }

class FeaturedReadingCard extends StatelessWidget {
  const FeaturedReadingCard({
    super.key,
    this.book,
    required this.onRead,
    required this.onLibrary,
    this.layout = ReadingCardLayout.stacked,
  });
  final LibraryBook? book;
  final VoidCallback onRead, onLibrary;
  final ReadingCardLayout layout;

  bool get stacked => layout != ReadingCardLayout.filling;

  static const _emptyTitle = 'Bring your first\nbook to the shelf.';
  static const _emptyHint = 'Choose an EPUB.';

  @override
  Widget build(BuildContext context) {
    if (!isEink(context)) return _hero(context);
    final current = book;
    final oneRow = stacked && isCompactEink(context);
    final Widget content;
    if (current == null) {
      content = oneRow ? _oneRowEmpty(context) : _empty(context);
    } else if (oneRow) {
      content = _oneRowBook(context, current);
    } else if (stacked) {
      content = _stackedBook(context, current);
    } else {
      content = _tallBook(context, current);
    }
    return CardSurface(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: stacked ? 0 : 300),
        child: Padding(
          padding: EdgeInsets.all(oneRow ? 10 : 18),
          child: content,
        ),
      ),
    );
  }

  Widget _button({bool wide = false}) {
    final empty = book == null;
    final button = FilledButton(
      onPressed: empty ? onLibrary : onRead,
      child: Text(empty ? 'Add EPUB' : 'Continue'),
    );
    return wide ? SizedBox(width: double.infinity, child: button) : button;
  }

  Widget _title(
    BuildContext context,
    LibraryBook current, {
    int maxLines = 2,
  }) => Text(
    current.title,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    style: headingStyle(context),
  );

  Widget _author(LibraryBook current) => Text(
    current.author,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 14),
  );

  Widget _cover(LibraryBook current, Size size) => BookCover(
    book: current,
    width: size.width,
    height: size.height,
    fit: BoxFit.contain,
  );

  Widget _fillingCover(LibraryBook current) => Stack(
    children: [
      Positioned.fill(
        child: LayoutBuilder(
          builder: (context, space) {
            final height = space.maxHeight;
            final width = (height * 2 / 3).clamp(0.0, space.maxWidth);
            return Center(child: _cover(current, Size(width, height)));
          },
        ),
      ),
    ],
  );

  Widget _empty(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(_emptyTitle, style: headingStyle(context)),
      const SizedBox(height: 8),
      const Text(_emptyHint, style: TextStyle(fontSize: 14)),
      const SizedBox(height: 16),
      _button(wide: true),
    ],
  );

  Widget _stackedBook(BuildContext context, LibraryBook current) =>
      LayoutBuilder(
        builder: (context, constraints) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              SizedBox(
                width: (constraints.maxWidth * .26).clamp(64.0, 124.0),
                child: _fillingCover(current),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title(context, current),
                    const SizedBox(height: 2),
                    _author(current),
                    const SizedBox(height: 12),
                    BookProgress(book: current),
                    const SizedBox(height: 12),
                    _button(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _tallBook(BuildContext context, LibraryBook current) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 18,
        children: [
          _cover(current, const Size(96, 144)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                _title(context, current, maxLines: 3),
                _author(current),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      BookProgress(book: current),
      const SizedBox(height: 16),
      _button(wide: true),
    ],
  );
}
