import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/eink_theme.dart';

/// One wordless emblem shared by app chrome and the Android launcher.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final mark = SvgPicture.asset(
      'assets/logo/philosopher-mark.svg',
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorFilter: eink
          ? const ColorFilter.mode(Colors.black, BlendMode.srcIn)
          : null,
    );
    return Semantics(
      label: 'Linguo',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * .18),
        child: ColoredBox(
          color: eink ? Colors.white : const Color(0xFFF7F5EF),
          child: mark,
        ),
      ),
    );
  }
}
