import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'eink_theme.dart';

class CardSurface extends StatelessWidget {
  const CardSurface({
    super.key,
    this.color = glassFill,
    this.borderWidth = 1,
    this.clipBehavior = Clip.antiAlias,
    required this.child,
  });

  final Color color;
  final double borderWidth;
  final Clip clipBehavior;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: isEink(context) ? Colors.white : color,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(cardRadius),
      side: BorderSide(
        color: paperInk(context, color == glassFill ? rule : color),
        width: isEink(context) ? borderWidth : 1,
      ),
    ),
    clipBehavior: clipBehavior,
    child: child,
  );
}

class CardRows extends StatelessWidget {
  const CardRows({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CardSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, child) in children.indexed)
          CardRow(first: index == 0, child: child),
      ],
    ),
  );
}

class CardRow extends StatelessWidget {
  const CardRow({super.key, required this.first, required this.child});

  final bool first;
  final Widget child;

  @override
  Widget build(BuildContext context) => first
      ? child
      : DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: paperInk(context, rule))),
          ),
          child: child,
        );
}
