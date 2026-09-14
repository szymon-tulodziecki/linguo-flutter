import 'package:flutter/material.dart';

import '../theme/eink_theme.dart';

/// One wordless emblem shared by app chrome and the Android launcher.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) {
    final mark = Image.asset(
      'assets/logo/philosopher-mark.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
      excludeFromSemantics: true,
    );
    return Semantics(
      label: 'Linguo',
      image: true,
      child: isEink(context)
          ? ClipRRect(
              borderRadius: BorderRadius.circular(size * .18),
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix([
                  .638, 2.146, .217, 0, -450, //
                  .638, 2.146, .217, 0, -450, //
                  .638, 2.146, .217, 0, -450, //
                  0, 0, 0, 1, 0, //
                ]),
                child: mark,
              ),
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(size * .18),
              child: mark,
            ),
    );
  }
}
