part of 'home_dashboard.dart';

class _ActionArtwork extends StatelessWidget {
  const _ActionArtwork({required this.kind, required this.large});

  final _PracticeKind kind;
  final bool large;

  @override
  Widget build(BuildContext context) => switch (kind) {
    _PracticeKind.typing => _TypingArtwork(large: large),
    _PracticeKind.flashcards => const _CardsArtwork(),
    _PracticeKind.collections => const _BooksArtwork(),
  };
}

class _TypingArtwork extends StatelessWidget {
  const _TypingArtwork({required this.large});

  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: large ? 82 : 58,
      height: large ? 64 : 46,
      padding: EdgeInsets.all(large ? 9 : 6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(width: 2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'word_',
            style: TextStyle(
              fontFamily: uiFont,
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
                    color: index == 2 ? Colors.black : Colors.white,
                    border: Border.all(),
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
  const _CardsArtwork();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 52,
    height: 48,
    child: Stack(
      children: [
        Positioned(left: 10, top: 2, child: _LetterCard(letter: 'B')),
        Positioned(left: 2, top: 10, child: _LetterCard(letter: 'A')),
      ],
    ),
  );
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({required this.letter});

  final String letter;
  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 34,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(width: 2),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      letter,
      style: const TextStyle(
        fontFamily: bookFont,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _BooksArtwork extends StatelessWidget {
  const _BooksArtwork();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 52,
    height: 46,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _BookSpine(height: 35),
        SizedBox(width: 3),
        _BookSpine(height: 43),
        SizedBox(width: 3),
        _BookSpine(height: 30),
      ],
    ),
  );
}

class _BookSpine extends StatelessWidget {
  const _BookSpine({required this.height});

  final double height;
  @override
  Widget build(BuildContext context) => Container(
    width: 11,
    height: height,
    decoration: BoxDecoration(
      color: height == 43 ? Colors.black : Colors.white,
      border: Border.all(width: 1.5),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
    ),
  );
}
