import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/app_artwork.dart';
import '../../theme/eink_theme.dart';
import 'card_design.dart';

class CardFace extends StatelessWidget {
  const CardFace({
    super.key,
    required this.text,
    required this.language,
    required this.number,
    required this.design,
    required this.back,
  });
  final String text;
  final String language;
  final int number;
  final CardDesign design;
  final bool back;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: isEink(context) ? Colors.black : rule,
        width: isEink(context) ? 1.5 : 1,
      ),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: isEink(context) ? Colors.white : (back ? design.color : cream),
        borderRadius: BorderRadius.circular(22),
        boxShadow: isEink(context)
            ? []
            : [
                BoxShadow(
                  color: ink.withValues(alpha: .12),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (back)
              Image.asset(
                appArtwork(context, design.asset),
                fit: BoxFit.cover,
                cacheWidth: 800,
                excludeFromSemantics: true,
              ),
            if (!back)
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: design.color.withValues(alpha: .25),
                      ),
                    ),
                  ),
                ),
              ),
            if (!back || !isEink(context))
              Positioned(
                top: 24,
                left: 24,
                child: _Corner(
                  number: number,
                  color: back ? cream : design.color,
                ),
              ),
            if (!back || !isEink(context))
              Positioned(
                bottom: 24,
                right: 24,
                child: RotatedBox(
                  quarterTurns: 2,
                  child: _Corner(
                    number: number,
                    color: back ? cream : design.color,
                  ),
                ),
              ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 70,
                ),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: back && isEink(context) ? 50 : 14,
                    vertical: 22,
                  ),
                  decoration: back && !isEink(context)
                      ? BoxDecoration(
                          color: cream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: sun),
                        )
                      : null,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        language.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 2,
                          color: isEink(context) ? Colors.black : design.color,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: bookFont,
                          fontSize: 32,
                          height: 1.25,
                          color: isEink(context) ? Colors.black : ink,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Icon(
                        back ? Icons.auto_awesome_outlined : Icons.spa_outlined,
                        size: 20,
                        color: isEink(context) ? Colors.black : design.color,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Corner extends StatelessWidget {
  const _Corner({required this.number, required this.color});
  final int number;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        number.toString().padLeft(2, '0'),
        style: TextStyle(fontFamily: bookFont, fontSize: 16, color: color),
      ),
      Icon(Icons.spa_outlined, size: 15, color: color),
    ],
  );
}
