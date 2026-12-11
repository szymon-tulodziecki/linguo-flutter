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

  Color _surface(bool paper) {
    if (paper) return Colors.white;
    return back ? design.color : cream;
  }

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: paper ? Colors.black : rule,
          width: paper ? 1.5 : 1,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _surface(paper),
          borderRadius: BorderRadius.circular(22),
          boxShadow: paper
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
              if (back) _artwork(context) else _frame(),
              if (!back || !paper) ..._corners(),
              Center(child: _content(paper)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _artwork(BuildContext context) => Image.asset(
    appArtwork(context, design.asset),
    fit: BoxFit.cover,
    cacheWidth: 800,
    excludeFromSemantics: true,
  );

  Widget _frame() => Positioned.fill(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: design.color.withValues(alpha: .25)),
        ),
      ),
    ),
  );

  List<Widget> _corners() {
    final corner = _Corner(number: number, color: back ? cream : design.color);
    return [
      Positioned(top: 24, left: 24, child: corner),
      Positioned(
        bottom: 24,
        right: 24,
        child: RotatedBox(quarterTurns: 2, child: corner),
      ),
    ];
  }

  Widget _content(bool paper) {
    final accent = paper ? Colors.black : design.color;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 70),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: back && paper ? 50 : 14,
          vertical: 22,
        ),
        decoration: back && !paper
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
              style: TextStyle(fontSize: 11, letterSpacing: 2, color: accent),
            ),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: bookFont,
                fontSize: 32,
                height: 1.25,
                color: paper ? Colors.black : ink,
              ),
            ),
            const SizedBox(height: 18),
            Icon(
              back ? Icons.auto_awesome_outlined : Icons.spa_outlined,
              size: 20,
              color: accent,
            ),
          ],
        ),
      ),
    );
  }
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
