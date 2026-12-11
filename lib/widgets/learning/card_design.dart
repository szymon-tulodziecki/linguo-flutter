import 'package:material_ui/material_ui.dart';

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
