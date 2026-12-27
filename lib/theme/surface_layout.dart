import 'package:material_ui/material_ui.dart';

import 'eink_theme.dart';
import 'tablet_zoom.dart';

const tabletShortestSide = 600.0;

const largeTabletShortestSide = 720.0;

const shortScreenHeight = 600.0;

EdgeInsets pagePadding(BuildContext context) {
  final side = MediaQuery.sizeOf(context).width < 600 ? 16.0 : 20.0;
  return EdgeInsets.fromLTRB(side, 0, side, 20);
}

bool isTabletSurface(BuildContext context) =>
    !isEink(context) &&
    MediaQuery.sizeOf(context).shortestSide >= tabletShortestSide;

bool isLargeTabletSize(Size size) =>
    size.shortestSide >= largeTabletShortestSide;

double tabletTextSize(
  BuildContext context,
  double base, {
  double maxGrowth = .12,
}) {
  final size = TabletZoom.screenSizeOf(context);
  if (!isLargeTabletSize(size)) return base;
  final progress = ((size.width - 800) / 480).clamp(0.0, 1.0);
  return base * (1 + maxGrowth * progress);
}
