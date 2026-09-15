import 'package:flutter/material.dart';

import 'eink_theme.dart';

/// Layout is independent of the compact spacing preference.
bool isTabletSurface(BuildContext context) =>
    !isEink(context) && MediaQuery.sizeOf(context).shortestSide >= 600;
