import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../services/language_settings.dart';
import 'card_design.dart';
import 'card_face.dart';
import 'listen_button.dart';

class StudyCard extends StatelessWidget {
  const StudyCard({
    super.key,
    required this.word,
    required this.flipped,
    required this.design,
    required this.onFlip,
  });
  final CapturedWord word;
  final bool flipped;
  final CardDesign design;
  final VoidCallback onFlip;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Flip card',
    child: GestureDetector(
      onTap: onFlip,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: flipped ? math.pi : 0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 360),
        curve: Curves.easeInOutCubic,
        builder: (context, angle, _) {
          final back = angle > math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .001)
              ..rotateY(angle),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationY(back ? math.pi : 0),
              child: CardFace(
                text: back ? word.translation!.trim() : word.word,
                language: languageLabel(
                  back ? word.targetLanguage : word.sourceLanguage,
                ),
                design: design,
                back: back,
                action: back ? null : ListenButton(word: word),
              ),
            ),
          );
        },
      ),
    ),
  );
}
