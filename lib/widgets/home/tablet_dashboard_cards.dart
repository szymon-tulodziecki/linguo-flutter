part of 'tablet_dashboard.dart';

class _EditorialReadingCard extends StatelessWidget {
  const _EditorialReadingCard();

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Material(
      color: eink ? Colors.white : const Color(0xFFF1EDE4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'THE READING ROOM',
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: tabletTextSize(context, 9),
                    letterSpacing: 1.8,
                    color: paperInk(context, slate),
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'A quiet place\nfor another world.',
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: tabletTextSize(context, 27),
                    height: 1.15,
                    letterSpacing: -.5,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Read a little. Keep what matters.',
                  style: TextStyle(
                    color: paperInk(context, slate),
                    height: 1.4,
                    fontSize: tabletTextSize(context, 14),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 3 / 2,
                child: Image.asset(
                  appArtwork(
                    context,
                    'assets/illustrations/home-reading-nook.png',
                  ),
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                  semanticLabel: 'A quiet reading chair beside an open book',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingReadingCard extends StatelessWidget {
  const _LoadingReadingCard();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 300),
    decoration: BoxDecoration(
      color: isEink(context) ? Colors.white : coral,
      borderRadius: BorderRadius.circular(22),
      border: isEink(context) ? Border.all(color: Colors.black) : null,
    ),
    alignment: Alignment.center,
    child: CircularProgressIndicator(
      color: isEink(context) ? Colors.black : Colors.white,
    ),
  );
}

enum _PracticeKind { typing, flashcards, collections }

class _PracticeLink extends StatelessWidget {
  const _PracticeLink({
    required this.kind,
    required this.title,
    required this.color,
    required this.onTap,
    this.featured = false,
  });

  final _PracticeKind kind;
  final String title;
  final Color color;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final actionColor = eink ? Colors.black : color;
    return Material(
      color: eink
          ? Colors.white
          : featured
          ? const Color(0xFFE7EDE4)
          : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      clipBehavior: Clip.antiAlias,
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
                      color: actionColor,
                      large: featured,
                    ),
                  ),
                ),
              ),
              SizedBox(width: featured ? 20 : 13),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: featured ? bookFont : null,
                        fontSize: tabletTextSize(context, featured ? 22 : 15),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (featured) ...[
                      const SizedBox(height: 18),
                      Text(
                        'START PRACTICE  →',
                        style: TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: tabletTextSize(context, 9),
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8,
                          color: actionColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!featured)
                Text(
                  '→',
                  style: TextStyle(
                    color: actionColor,
                    fontSize: tabletTextSize(context, 18),
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
