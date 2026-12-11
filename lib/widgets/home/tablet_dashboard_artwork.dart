part of 'tablet_dashboard.dart';

class _ActionArtwork extends StatelessWidget {
  const _ActionArtwork({
    required this.kind,
    required this.color,
    required this.large,
  });

  final _PracticeKind kind;
  final Color color;
  final bool large;

  @override
  Widget build(BuildContext context) => switch (kind) {
    _PracticeKind.typing => _TypingArtwork(color: color, large: large),
    _PracticeKind.flashcards => _CardsArtwork(color: color),
    _PracticeKind.collections => _BooksArtwork(color: color),
  };
}

class _TypingArtwork extends StatelessWidget {
  const _TypingArtwork({required this.color, required this.large});

  final Color color;

  Color _stripeColor(bool eink, bool middle) {
    if (eink) return middle ? Colors.black : Colors.white;
    return color.withValues(alpha: middle ? .3 : .13);
  }

  final bool large;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Container(
      width: large ? 82 : 58,
      height: large ? 64 : 46,
      padding: EdgeInsets.all(large ? 9 : 6),
      decoration: BoxDecoration(
        color: eink ? Colors.white : cream,
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'word_',
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              color: color,
              fontSize: large ? 12 : 8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Row(
            children: List.generate(
              5,
              (index) => Expanded(
                child: Container(
                  height: large ? 7 : 5,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: _stripeColor(eink, index == 2),
                    border: eink ? Border.all(color: Colors.black) : null,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardsArtwork extends StatelessWidget {
  const _CardsArtwork({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 52,
    height: 48,
    child: Stack(
      children: [
        Positioned(
          left: 10,
          top: 2,
          child: _LetterCard(
            letter: 'B',
            color: isEink(context)
                ? Colors.black
                : color.withValues(alpha: .55),
          ),
        ),
        Positioned(
          left: 2,
          top: 10,
          child: _LetterCard(letter: 'A', color: color),
        ),
      ],
    ),
  );
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({required this.letter, required this.color});

  final String letter;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 34,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: isEink(context) ? Colors.white : cream,
      border: Border.all(color: color, width: 2),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      letter,
      style: TextStyle(
        fontFamily: bookFont,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  );
}

class _BooksArtwork extends StatelessWidget {
  const _BooksArtwork({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 52,
    height: 46,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _BookSpine(height: 35, color: color),
        const SizedBox(width: 3),
        const _BookSpine(height: 43, color: coral),
        const SizedBox(width: 3),
        const _BookSpine(height: 30, color: teal),
      ],
    ),
  );
}

class _BookSpine extends StatelessWidget {
  const _BookSpine({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 11,
    height: height,
    decoration: BoxDecoration(
      color: isEink(context)
          ? height == 43
                ? Colors.black
                : Colors.white
          : color.withValues(alpha: .15),
      border: Border.all(
        color: isEink(context) ? Colors.black : color,
        width: 1.5,
      ),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
    ),
  );
}
