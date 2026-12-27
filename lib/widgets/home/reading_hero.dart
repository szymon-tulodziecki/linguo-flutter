part of 'featured_reading_card.dart';

const _artHeight = 168.0;

extension on FeaturedReadingCard {
  Widget _hero(BuildContext context) => CardSurface(
    color: coral,
    child: switch (layout) {
      ReadingCardLayout.stacked => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: _artHeight, child: _heroArt()),
          _heroCopy(context),
        ],
      ),
      ReadingCardLayout.filling => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _artHeight),
              child: _heroArt(),
            ),
          ),
          _heroCopy(context),
        ],
      ),
      ReadingCardLayout.beside => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 262),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _heroCopy(context, spread: true)),
              Expanded(child: _heroArt()),
            ],
          ),
        ),
      ),
    },
  );

  Widget _heroArt() => Stack(
    children: [
      Positioned.fill(
        child: Image.asset(
          'assets/illustrations/home-reading-nook.png',
          fit: BoxFit.cover,
          alignment: const Alignment(.45, .3),
          semanticLabel: 'A quiet reading chair beside an open book',
        ),
      ),
    ],
  );

  Widget _heroCopy(BuildContext context, {bool spread = false}) {
    final current = book;
    return Padding(
      padding: EdgeInsets.all(spread ? 20 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (current == null)
            _heroEmpty(context)
          else ...[
            _heroBook(context, current, progressBelow: spread),
            if (spread) ...[
              const SizedBox(height: 12),
              BookProgress(book: current, onCoral: true),
            ],
          ],
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: cream,
              foregroundColor: ink,
              minimumSize: const Size(0, 48),
            ),
            onPressed: current == null ? onLibrary : onRead,
            child: Text(current == null ? 'Add EPUB' : 'Continue reading'),
          ),
        ],
      ),
    );
  }

  Widget _heroEmpty(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text(
        FeaturedReadingCard._emptyTitle,
        style: headingStyle(context).copyWith(color: Colors.white),
      ),
      const Text(
        FeaturedReadingCard._emptyHint,
        style: TextStyle(fontSize: 14, color: BookProgress.coralText),
      ),
    ],
  );

  Widget _heroBook(
    BuildContext context,
    LibraryBook current, {
    required bool progressBelow,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      BookCover(book: current, width: 76, height: 114),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              current.title,
              maxLines: progressBelow ? 3 : 2,
              overflow: TextOverflow.ellipsis,
              style: headingStyle(context).copyWith(color: Colors.white),
            ),
            const SizedBox(height: 2),
            Text(
              current.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                color: BookProgress.coralText,
              ),
            ),
            if (!progressBelow) ...[
              const SizedBox(height: 10),
              BookProgress(book: current, onCoral: true),
            ],
          ],
        ),
      ),
    ],
  );
}
