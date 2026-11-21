import 'package:flutter/material.dart';

import 'eink_theme.dart';

bool isTabletSurface(BuildContext context) =>
    !isEink(context) && MediaQuery.sizeOf(context).shortestSide >= 600;

double tabletTextSize(
  BuildContext context,
  double base, {
  double maxGrowth = .12,
}) {
  if (MediaQuery.sizeOf(context).shortestSide < 600) return base;
  final progress = ((MediaQuery.sizeOf(context).width - 800) / 480).clamp(
    0.0,
    1.0,
  );
  return base * (1 + maxGrowth * progress);
}
