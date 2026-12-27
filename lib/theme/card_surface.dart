import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'eink_theme.dart';

class CardSurface extends StatelessWidget {
  const CardSurface({
    super.key,
    this.color = glassFill,
    this.borderWidth = 1,
    required this.child,
  });

  final Color color;
  final double borderWidth;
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
    clipBehavior: Clip.antiAlias,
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

class SliverCardRows extends StatelessWidget {
  const SliverCardRows({super.key, required this.children});

  static const _radius = Radius.circular(cardRadius);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedSliver(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      border: Border.all(color: paperInk(context, rule)),
      borderRadius: const BorderRadius.all(_radius),
    ),
    sliver: SliverList.builder(
      itemCount: children.length,
      itemBuilder: (context, index) => ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: index == 0 ? _radius : Radius.zero,
          bottom: index == children.length - 1 ? _radius : Radius.zero,
        ),
        child: Material(
          color: isEink(context) ? Colors.white : glassFill,
          child: CardRow(first: index == 0, child: children[index]),
        ),
      ),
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
