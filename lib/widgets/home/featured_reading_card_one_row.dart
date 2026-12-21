part of 'featured_reading_card.dart';

extension on FeaturedReadingCard {
  Widget _oneRowBook(BuildContext context, _Look look, LibraryBook current) =>
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            SizedBox(width: 44, child: _fillingCover(look, current)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: bookFont,
                      fontSize: tabletTextSize(context, 19),
                      height: 1.2,
                      color: look.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _progress(context, look, current),
                ],
              ),
            ),
            Center(child: _button(look)),
          ],
        ),
      );

  Widget _oneRowEmpty(BuildContext context, _Look look) => Row(
    spacing: 14,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              FeaturedReadingCard._emptyTitle,
              style: TextStyle(
                fontFamily: bookFont,
                fontSize: tabletTextSize(context, 19),
                height: 1.2,
                color: look.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              FeaturedReadingCard._emptyHint,
              style: TextStyle(
                color: look.secondary,
                fontSize: tabletTextSize(context, 13),
              ),
            ),
          ],
        ),
      ),
      _button(look),
    ],
  );
}

class _Look {
  _Look(BuildContext context) : eink = isEink(context);

  final bool eink;

  Color get primary => eink ? Colors.black : cream;
  Color get secondary => eink ? Colors.black87 : const Color(0xFFCFD9CB);
}
