import 'package:material_ui/material_ui.dart';

import 'eink_theme.dart';

const _grain = DecorationImage(
  image: AssetImage('assets/textures/paper-grain.png'),
  repeat: ImageRepeat.repeat,
  scale: 2,
);

const _depth = [
  BoxShadow(
    color: Color(0x2E1F3B33),
    blurRadius: 28,
    spreadRadius: -8,
    offset: Offset(0, 14),
  ),
  BoxShadow(
    color: Color(0x141F3B33),
    blurRadius: 8,
    spreadRadius: -2,
    offset: Offset(0, 4),
  ),
  BoxShadow(color: Color(0x1A000000), blurRadius: 2, offset: Offset(0, 1)),
];

Gradient _sheen(Color color) {
  final dark = color.computeLuminance() < .3;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: const [0, .45, 1],
    colors: [
      Color.lerp(color, Colors.white, dark ? .12 : .6)!,
      color,
      Color.lerp(color, dark ? Colors.black : const Color(0xFFE4DDCB), .2)!,
    ],
  );
}

ShapeDecoration paperDecoration(Color color, ShapeBorder shape) =>
    ShapeDecoration(
      shape: shape,
      gradient: _sheen(color),
      image: _grain,
      shadows: _depth,
    );

class PaperMaterial extends StatelessWidget {
  const PaperMaterial({
    super.key,
    required this.color,
    required this.shape,
    this.clipBehavior = Clip.none,
    required this.child,
  });

  final Color color;
  final ShapeBorder shape;
  final Clip clipBehavior;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isEink(context)) {
      return Material(
        color: color,
        shape: shape,
        clipBehavior: clipBehavior,
        child: child,
      );
    }
    return DecoratedBox(
      decoration: paperDecoration(color, shape),
      child: Material(
        type: MaterialType.transparency,
        shape: shape,
        clipBehavior: clipBehavior,
        child: child,
      ),
    );
  }
}
