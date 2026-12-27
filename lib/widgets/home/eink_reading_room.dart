part of 'home_dashboard.dart';

class _EditorialReadingCard extends StatelessWidget {
  const _EditorialReadingCard({this.artworkBeside = false});

  final bool artworkBeside;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('A quiet place\nfor another world.', style: headingStyle(context)),
        const SizedBox(height: 8),
        const Text(
          'Read a little. Keep what matters.',
          style: TextStyle(height: 1.4, fontSize: 14),
        ),
      ],
    );
    final artwork = ClipRRect(
      borderRadius: BorderRadius.circular(controlRadius),
      child: AspectRatio(
        aspectRatio: 3 / 2,
        child: appArtworkImage(
          context,
          'assets/illustrations/home-reading-nook.png',
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          semanticLabel: 'A quiet reading chair beside an open book',
        ),
      ),
    );
    return CardSurface(
      child: artworkBeside
          ? Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(flex: 11, child: text),
                  const SizedBox(width: 14),
                  Expanded(flex: 9, child: artwork),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [artwork, text],
              ),
            ),
    );
  }
}

class _LoadingReadingCard extends StatelessWidget {
  const _LoadingReadingCard({required this.minHeight});

  final double minHeight;

  @override
  Widget build(BuildContext context) => CardSurface(
    color: coral,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Center(
        child: CircularProgressIndicator(
          color: isEink(context) ? Colors.black : Colors.white,
        ),
      ),
    ),
  );
}

enum _PracticeKind { typing, flashcards, collections }

class _PracticeLink extends StatelessWidget {
  const _PracticeLink({
    required this.kind,
    required this.title,
    required this.onTap,
    this.featured = false,
  });

  final _PracticeKind kind;
  final String title;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) => CardSurface(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(featured ? 22 : 15),
        child: Row(
          children: [
            SizedBox(
              width: featured ? 88 : 60,
              child: Center(
                child: MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.noScaling),
                  child: _ActionArtwork(
                    kind: kind,
                    color: Colors.black,
                    large: featured,
                  ),
                ),
              ),
            ),
            SizedBox(width: featured ? 20 : 13),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: featured
                    ? headingStyle(context)
                    : const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ),
  );
}
