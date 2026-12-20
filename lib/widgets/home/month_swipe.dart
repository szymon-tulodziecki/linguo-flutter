import 'package:material_ui/material_ui.dart';

import '../../theme/eink_theme.dart';

class MonthSwipe extends StatefulWidget {
  const MonthSwipe({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
    required this.child,
  });

  static const distance = 56.0;
  static const speed = 300.0;

  final DateTime month;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final Widget child;

  @override
  State<MonthSwipe> createState() => _MonthSwipeState();
}

class _MonthSwipeState extends State<MonthSwipe> {
  double _dragged = 0;
  bool _forward = true;

  @override
  void didUpdateWidget(MonthSwipe old) {
    super.didUpdateWidget(old);
    if (widget.month != old.month) {
      _forward = widget.month.isAfter(old.month);
    }
  }

  void _finish(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final far = _dragged.abs() >= MonthSwipe.distance;
    final fast = speed.abs() >= MonthSwipe.speed && speed * _dragged > 0;
    if (!far && !fast) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final forward = _dragged < 0 != rtl;
    (forward ? widget.onNext : widget.onPrevious)?.call();
  }

  Widget _slide(Widget child, Animation<double> animation) {
    final entering = child.key == ValueKey(widget.month);
    final side = _forward == entering ? 1.0 : -1.0;
    return SlideTransition(
      position: Tween(
        begin: Offset(side, 0),
        end: Offset.zero,
      ).animate(animation),
      textDirection: Directionality.of(context),
      child: FadeTransition(opacity: animation, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final still = isEink(context) || MediaQuery.disableAnimationsOf(context);
    final month = KeyedSubtree(
      key: ValueKey(widget.month),
      child: widget.child,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _dragged = 0,
      onHorizontalDragUpdate: (details) => _dragged += details.delta.dx,
      onHorizontalDragEnd: _finish,
      child: still
          ? month
          : ClipRect(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: _slide,
                  layoutBuilder: (shown, previous) => Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      for (final child in previous)
                        Positioned(top: 0, left: 0, right: 0, child: child),
                      ?shown,
                    ],
                  ),
                  child: month,
                ),
              ),
            ),
    );
  }
}
