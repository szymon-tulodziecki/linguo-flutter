import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A small editorial accent, not a full-width cropped photograph.
class EditorialMasthead extends StatelessWidget {
  const EditorialMasthead({
    super.key,
    required this.title,
    required this.subtitle,
    this.asset = 'assets/illustrations/library-philosopher.png',
  });
  final String title, subtitle, asset;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(24, 16, 12, 16),
    decoration: BoxDecoration(
      color: const Color(0xFFEDEBDD),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: bookFont,
                  fontSize: 27,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Text(subtitle, style: const TextStyle(color: slate, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Image.asset(
          asset,
          width: 180,
          height: 120,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ],
    ),
  );
}
