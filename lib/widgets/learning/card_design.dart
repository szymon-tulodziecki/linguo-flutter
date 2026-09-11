import 'package:flutter/material.dart';

enum CardDesign {
  botanical(
    'Botanical',
    'assets/illustrations/card-botanical.png',
    Color(0xFF285749),
  ),
  celestial(
    'Celestial',
    'assets/illustrations/card-celestial.png',
    Color(0xFF8D5142),
  );

  const CardDesign(this.label, this.asset, this.color);
  final String label;
  final String asset;
  final Color color;
}

class CardDesignPicker extends StatelessWidget {
  const CardDesignPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final CardDesign selected;
  final ValueChanged<CardDesign> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 8,
    alignment: WrapAlignment.center,
    children: [
      for (final design in CardDesign.values)
        ChoiceChip(
          selected: design == selected,
          avatar: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.asset(
              design.asset,
              width: 22,
              height: 26,
              fit: BoxFit.cover,
              cacheWidth: 80,
              excludeFromSemantics: true,
            ),
          ),
          label: Text(design.label),
          onSelected: (_) => onChanged(design),
        ),
    ],
  );
}
