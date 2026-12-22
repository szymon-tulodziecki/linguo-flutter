import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'eink_theme.dart';
import 'surface_layout.dart';

const zoomedShortestSide = 616.0;

const smallTabletLayoutSide = 667.0;

const _maxZoom = 1.4;

double tabletZoomFor(Size size, {bool eink = false}) {
  final side = size.shortestSide;
  if (isLargeTabletSize(size)) {
    return (side / zoomedShortestSide).clamp(1.0, _maxZoom);
  }
  if (eink || side < tabletShortestSide) return 1;
  return math.min(1, side / smallTabletLayoutSide);
}

class TabletZoom extends StatelessWidget {
  const TabletZoom({super.key, required this.child});

  final Widget child;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Zoom>()?.factor ?? 1;

  static Size screenSizeOf(BuildContext context) =>
      MediaQuery.sizeOf(context) * of(context);

  bool get _touchPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final factor = _touchPlatform
        ? tabletZoomFor(media.size, eink: isEink(context))
        : 1.0;
    if (factor == 1) return child;
    final size = media.size / factor;
    return FittedBox(
      alignment: Alignment.topLeft,
      child: SizedBox.fromSize(
        size: size,
        child: _Zoom(
          factor: factor,
          child: MediaQuery(
            data: media.copyWith(
              size: size,
              devicePixelRatio: media.devicePixelRatio * factor,
              padding: media.padding / factor,
              viewPadding: media.viewPadding / factor,
              viewInsets: media.viewInsets / factor,
              systemGestureInsets: media.systemGestureInsets / factor,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Zoom extends InheritedWidget {
  const _Zoom({required this.factor, required super.child});

  final double factor;

  @override
  bool updateShouldNotify(_Zoom oldWidget) => factor != oldWidget.factor;
}
