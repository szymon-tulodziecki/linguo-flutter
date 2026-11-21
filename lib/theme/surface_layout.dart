import 'package:flutter/material.dart';

import 'eink_theme.dart';

/// Layout is independent of the compact spacing preference.
bool isTabletSurface(BuildContext context) =>
    !isEink(context) && MediaQuery.sizeOf(context).shortestSide >= 600;

/// Gently grows dashboard type on wide tablets without applying a desktop-like
/// scale to every control. System text scaling is still applied afterwards.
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
