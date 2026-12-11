import 'package:material_ui/material_ui.dart';

import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_artwork.dart';
import '../../theme/eink_theme.dart';
import 'card_design.dart';

/// Native illustrations keep keyboard keys and quiz marks crisp at any size.
class LearningModeArt extends StatelessWidget {
  const LearningModeArt({super.key, required this.mode});
  final StudyMode mode;
  @override
  Widget build(BuildContext context) {
    final palette = _Palette(isEink(context));
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: SizedBox(
          width: 150,
          height: 130,
          child: switch (mode) {
            StudyMode.flashcards => const _CardsArt(),
            StudyMode.typing => _TypingArt(palette),
            StudyMode.quiz => _QuizArt(palette),
          },
        ),
      ),
    );
  }
}

class _Palette {
  const _Palette(this.paper);

  final bool paper;

  Color get foreground => paper ? Colors.black : ink;
  Color get accent => paper ? Colors.black : coral;
  Color get line => paper ? const Color(0xFFAAAAAA) : rule;
  Color get muted => paper ? Colors.black : slate;

  BoxDecoration get sheet => BoxDecoration(
    color: paper ? Colors.white : cream,
    borderRadius: BorderRadius.circular(12),
    border: paper ? Border.all() : null,
    boxShadow: paper
        ? []
        : const [
            BoxShadow(
              color: Colors.black26,
              offset: Offset(4, 6),
              blurRadius: 12,
            ),
          ],
  );
}

class _CardsArt extends StatelessWidget {
  const _CardsArt();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      for (var i = 0; i < 2; i++)
        Transform.translate(
          offset: Offset(i == 0 ? -18 : 18, 0),
          child: Transform.rotate(
            angle: i == 0 ? -.15 : .12,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                appArtwork(context, CardDesign.values[i].asset),
                width: 80,
                height: 120,
                fit: BoxFit.cover,
                cacheWidth: 220,
              ),
            ),
          ),
        ),
    ],
  );
}

class _TypingArt extends StatelessWidget {
  const _TypingArt(this.palette);

  final _Palette palette;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.08,
    child: Center(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: palette.sheet,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Aa',
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: 24,
                    color: palette.foreground,
                  ),
                ),
                Icon(Icons.edit_outlined, color: palette.accent, size: 22),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final letter in ['a', 'b', 'c', 'd'])
                  Expanded(child: _key(letter, chosen: letter == 'b')),
              ],
            ),
            Container(
              height: 9,
              margin: const EdgeInsets.fromLTRB(20, 5, 20, 0),
              decoration: BoxDecoration(
                color: palette.line,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _key(String letter, {required bool chosen}) {
    final paper = palette.paper;
    final fill = paper ? Colors.white : rule;
    final chosenFill = paper ? Colors.black : sun;
    return Container(
      margin: const EdgeInsets.all(2),
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: chosen ? chosenFill : fill,
        border: paper ? Border.all() : null,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        letter,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: paper && chosen ? Colors.white : palette.foreground,
        ),
      ),
    );
  }
}

class _QuizArt extends StatelessWidget {
  const _QuizArt(this.palette);

  final _Palette palette;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: .06,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: palette.sheet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 5, width: 76, color: palette.foreground),
          const SizedBox(height: 10),
          for (var i = 0; i < 3; i++) _answer(correct: i == 1),
        ],
      ),
    ),
  );

  Widget _answer({required bool correct}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(
          correct ? Icons.check_circle : Icons.radio_button_unchecked,
          color: correct ? palette.accent : palette.muted,
          size: 17,
        ),
        const SizedBox(width: 8),
        Container(
          height: 5,
          width: correct ? 72 : 52,
          decoration: BoxDecoration(
            color: correct ? palette.accent : palette.line,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ],
    ),
  );
}
