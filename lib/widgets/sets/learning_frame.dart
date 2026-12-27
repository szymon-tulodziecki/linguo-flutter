import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/card_surface.dart';

class LearningFrame extends StatelessWidget {
  const LearningFrame({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => CardSurface(
    color: sand,
    borderWidth: 2,
    child: InkWell(onTap: onTap, child: child),
  );
}
