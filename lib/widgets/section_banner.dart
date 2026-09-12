import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Keeps the complete 3:2 illustration visible, separate from the text.
class SectionBanner extends StatelessWidget {
  const SectionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.asset = 'assets/illustrations/reading-world.png',
  });
  final String title;
  final String subtitle;
  final String asset;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: ColoredBox(
      color: glassFill,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final artwork = AspectRatio(
            aspectRatio: 3 / 2,
            child: Image.asset(
              asset,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          );
          final copy = Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: bookFont,
                    color: ink,
                    fontSize: 27,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  style: const TextStyle(color: slate, height: 1.5),
                ),
              ],
            ),
          );
          if (constraints.maxWidth >= 640) {
            return Row(
              children: [
                Expanded(child: copy),
                SizedBox(
                  width: (constraints.maxWidth / 2).clamp(0.0, 520.0),
                  child: artwork,
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [artwork, copy],
          );
        },
      ),
    ),
  );
}
