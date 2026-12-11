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
    final paper = isEink(context);
    final foreground = paper ? Colors.black : ink;
    final accent = paper ? Colors.black : coral;
    final line = paper ? const Color(0xFFAAAAAA) : rule;
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: SizedBox(
          width: 150,
          height: 130,
          child: switch (mode) {
            StudyMode.flashcards => Stack(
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
            ),
            StudyMode.typing => Transform.rotate(
              angle: -.08,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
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
                  ),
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
                              color: foreground,
                            ),
                          ),
                          Icon(Icons.edit_outlined, color: accent, size: 22),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (final letter in ['a', 'b', 'c', 'd'])
                            Expanded(
                              child: Container(
                                margin: const EdgeInsets.all(2),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: letter == 'b'
                                      ? (paper ? Colors.black : sun)
                                      : (paper ? Colors.white : rule),
                                  border: paper ? Border.all() : null,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  letter,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: paper && letter == 'b'
                                        ? Colors.white
                                        : foreground,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Container(
                        height: 9,
                        margin: const EdgeInsets.fromLTRB(20, 5, 20, 0),
                        decoration: BoxDecoration(
                          color: line,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            StudyMode.quiz => Transform.rotate(
              angle: .06,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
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
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 5, width: 76, color: foreground),
                    const SizedBox(height: 10),
                    for (var i = 0; i < 3; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Icon(
                              i == 1
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: i == 1
                                  ? accent
                                  : (paper ? Colors.black : slate),
                              size: 17,
                            ),
                            const SizedBox(width: 8),
                            Container(
                              height: 5,
                              width: i == 1 ? 72 : 52,
                              decoration: BoxDecoration(
                                color: i == 1 ? accent : line,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          },
        ),
      ),
    );
  }
}
