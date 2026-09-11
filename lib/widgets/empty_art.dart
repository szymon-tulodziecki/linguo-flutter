import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: coral.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: rule),
      ),
      child: Icon(fallback, size: size * 0.42, color: coral),
    );
  }
}
