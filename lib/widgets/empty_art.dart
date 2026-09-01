import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class EmptyArt extends StatelessWidget {
  const EmptyArt({
    super.key,
    required this.asset,
    required this.fallback,
    this.size = 88,
  });

  final String asset;
  final IconData fallback;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (asset.endsWith('.svg')) {
      return SvgPicture.asset(
        asset,
        width: size,
        height: size,
        placeholderBuilder: (_) => SizedBox(width: size, height: size),
      );
    }

    return Image.asset(
      asset,
      width: size,
      height: size,
      errorBuilder: (context, _, _) => Icon(
        fallback,
        size: size * 0.64,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
