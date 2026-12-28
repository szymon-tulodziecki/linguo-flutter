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
    required this.design,
    required this.back,
    this.action,
  });
  final String text;
  final String language;
  final CardDesign design;
  final bool back;
  final Widget? action;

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
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: paper ? Colors.black : rule,
          width: paper ? 1.5 : 1,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _surface(paper),
          borderRadius: BorderRadius.circular(cardRadius),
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
          borderRadius: BorderRadius.circular(cardRadius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (back) _artwork(context) else if (!paper) _frame(),
              Center(child: _content(paper)),
              if (action case final action?)
                Positioned(top: 16, right: 16, child: action),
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
          borderRadius: BorderRadius.circular(controlRadius),
          border: Border.all(color: sun),
        ),
      ),
    ),
  );

  Widget _content(bool paper) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: back && paper ? 22 : 14,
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
            _CardText(
              text: text,
              color: paper ? Colors.black : ink,
              largest: paper ? 40 : 34,
            ),
            const SizedBox(height: 10),
            Text(
              language,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: paper ? Colors.black : slate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardText extends StatelessWidget {
  const _CardText({
    required this.text,
    required this.color,
    required this.largest,
  });
  final String text;
  final Color color;
  final double largest;

  static const _smallest = 14.0;
  static const _slack = .94;

  double _fittingSize(BuildContext context, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    final widest = text
        .split(RegExp(r'\s+'))
        .map((word) => _width(word, scaler))
        .fold(0.0, (widest, next) => next > widest ? next : widest);
    final room = width * _slack;
    if (widest <= room) return largest;
    return (largest * room / widest).floorToDouble().clamp(_smallest, largest);
  }

  double _width(String word, TextScaler scaler) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: _style(largest)),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  TextStyle _style(double size) => TextStyle(
    fontFamily: bookFont,
    fontSize: size,
    height: 1.25,
    color: color,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Text(
      text,
      textAlign: TextAlign.center,
      style: _style(_fittingSize(context, constraints.maxWidth)),
    ),
  );
}
