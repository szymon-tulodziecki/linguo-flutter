import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import '../library/book_cover.dart';
import '../../theme/paper_surface.dart';

part 'featured_reading_card_one_row.dart';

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

  static const _emptyTitle = 'Bring your first\nbook to the shelf.';
  static const _emptyHint = 'Choose an EPUB.';

  @override
  Widget build(BuildContext context) {
    final current = book;
    final look = _Look(context);
    final Widget content;
    final oneRow = stacked && isCompactEink(context);
    if (current == null) {
      content = oneRow ? _oneRowEmpty(context, look) : _empty(context, look);
    } else if (oneRow) {
      content = _oneRowBook(context, look, current);
    } else if (stacked) {
      content = _stackedBook(context, look, current);
    } else {
      content = _tallBook(context, look, current);
    }
    return Container(
      constraints: BoxConstraints(minHeight: stacked ? 0 : 300),
      padding: EdgeInsets.all(oneRow ? 12 : (stacked ? 18 : 22)),
      decoration: look.eink
          ? BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.black),
            )
          : paperDecoration(
              coral,
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            ),
      child: content,
    );
  }

  Widget _eyebrow(BuildContext context, _Look look) => Text(
    book == null ? 'A PLACE TO BEGIN' : 'ON YOUR NIGHTSTAND',
    style: TextStyle(
      fontFamily: 'IBMPlexMono',
      fontSize: tabletTextSize(context, 10),
      letterSpacing: 1.6,
      color: look.secondary,
    ),
  );

  Widget _action(_Look look, {bool compact = false}) {
    final button = _button(look, compact: compact);
    return compact ? button : SizedBox(width: double.infinity, child: button);
  }

  Widget _button(_Look look, {bool compact = false}) {
    final empty = book == null;
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: look.eink ? Colors.black : cream,
        foregroundColor: look.eink ? Colors.white : ink,
        side: look.eink ? const BorderSide(color: Colors.black) : null,
        minimumSize: compact ? const Size(0, 40) : null,
        padding: compact ? const EdgeInsets.symmetric(horizontal: 18) : null,
        visualDensity: compact ? VisualDensity.compact : null,
      ),
      onPressed: empty ? onLibrary : onRead,
      icon: Icon(empty ? Icons.add : Icons.arrow_forward, size: 18),
      label: Text(empty ? 'Add EPUB' : 'Resume'),
    );
  }

  Widget _title(BuildContext context, _Look look, LibraryBook current) => Text(
    current.title,
    maxLines: stacked ? 2 : 3,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: bookFont,
      fontSize: tabletTextSize(context, stacked ? 21 : 23),
      height: 1.2,
      color: look.primary,
    ),
  );

  Widget _author(BuildContext context, _Look look, LibraryBook current) => Text(
    current.author,
    maxLines: stacked ? 1 : 2,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      color: look.secondary,
      fontSize: tabletTextSize(context, 13),
    ),
  );

  Widget _progress(BuildContext context, _Look look, LibraryBook current) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${current.percentRead}% read · Chapter ${current.lastChapter + 1}',
            style: TextStyle(
              fontSize: tabletTextSize(context, 12),
              color: look.secondary,
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: current.percentRead / 100,
            minHeight: 3,
            color: look.eink ? Colors.black : sun,
            backgroundColor: look.eink ? Colors.black12 : Colors.white24,
          ),
        ],
      );

  Widget _cover(_Look look, LibraryBook current, Size size) => BookCover(
    book: current,
    width: size.width,
    height: size.height,
    fit: look.eink ? BoxFit.contain : BoxFit.cover,
  );

  Widget _fillingCover(_Look look, LibraryBook current) => Stack(
    children: [
      Positioned.fill(
        child: LayoutBuilder(
          builder: (context, space) {
            final height = space.maxHeight;
            final width = (height * 2 / 3).clamp(0.0, space.maxWidth);
            return Center(child: _cover(look, current, Size(width, height)));
          },
        ),
      ),
    ],
  );

  Widget _empty(BuildContext context, _Look look) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _eyebrow(context, look),
          const SizedBox(height: 18),
          Text(
            _emptyTitle,
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: tabletTextSize(context, 27),
              height: 1.2,
              color: look.primary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _emptyHint,
            style: TextStyle(
              color: look.secondary,
              height: 1.5,
              fontSize: tabletTextSize(context, 14),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      _action(look),
    ],
  );

  Widget _stackedBook(BuildContext context, _Look look, LibraryBook current) =>
      LayoutBuilder(
        builder: (context, constraints) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: (constraints.maxWidth * .26).clamp(64.0, 124.0),
                child: _fillingCover(look, current),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _eyebrow(context, look),
                    const SizedBox(height: 8),
                    _title(context, look, current),
                    const SizedBox(height: 4),
                    _author(context, look, current),
                    const SizedBox(height: 12),
                    _progress(context, look, current),
                    const SizedBox(height: 12),
                    _action(look, compact: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _tallBook(BuildContext context, _Look look, LibraryBook current) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _eyebrow(context, look),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cover(look, current, const Size(96, 144)),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _title(context, look, current),
                        const SizedBox(height: 10),
                        _author(context, look, current),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _progress(context, look, current),
            ],
          ),
          const SizedBox(height: 20),
          _action(look),
        ],
      );
}
