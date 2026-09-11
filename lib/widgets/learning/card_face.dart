import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'card_design.dart';

class CardFace extends StatelessWidget {
  const CardFace({
    super.key,
    required this.text,
    required this.language,
    required this.number,
    required this.design,
    required this.back,
  });
  final String text;
  final String language;
  final int number;
  final CardDesign design;
  final bool back;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: back ? design.color : cream,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: rule),
      boxShadow: [
        BoxShadow(
          color: ink.withValues(alpha: .12),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (back)
            Image.asset(
              design.asset,
              fit: BoxFit.cover,
              cacheWidth: 800,
              excludeFromSemantics: true,
            ),
          if (!back)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: design.color.withValues(alpha: .25),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: 24,
            left: 24,
            child: _Corner(number: number, color: back ? cream : design.color),
          ),
          Positioned(
            bottom: 24,
            right: 24,
            child: RotatedBox(
              quarterTurns: 2,
              child: _Corner(
                number: number,
                color: back ? cream : design.color,
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 70),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 22,
                ),
                decoration: back
                    ? BoxDecoration(
                        color: cream,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: sun),
                      )
                    : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      language.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 2,
                        color: design.color,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: bookFont,
                        fontSize: 32,
                        height: 1.25,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Icon(
                      back ? Icons.auto_awesome_outlined : Icons.spa_outlined,
                      size: 20,
                      color: design.color,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Corner extends StatelessWidget {
  const _Corner({required this.number, required this.color});
  final int number;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        number.toString().padLeft(2, '0'),
        style: TextStyle(fontFamily: bookFont, fontSize: 16, color: color),
      ),
      Icon(Icons.spa_outlined, size: 15, color: color),
    ],
  );
}
