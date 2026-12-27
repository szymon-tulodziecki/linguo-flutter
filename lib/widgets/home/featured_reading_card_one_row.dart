part of 'featured_reading_card.dart';

extension on FeaturedReadingCard {
  Widget _oneRowBook(BuildContext context, LibraryBook current) =>
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            SizedBox(width: 44, child: _fillingCover(current)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: headingStyle(context).copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 4),
                  BookProgress(book: current),
                ],
              ),
            ),
            Center(child: _button()),
          ],
        ),
      );

  Widget _oneRowEmpty(BuildContext context) => Row(
    spacing: 14,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              FeaturedReadingCard._emptyTitle,
              style: headingStyle(context).copyWith(fontSize: 20),
            ),
            const SizedBox(height: 2),
            const Text(
              FeaturedReadingCard._emptyHint,
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
      _button(),
    ],
  );
}
