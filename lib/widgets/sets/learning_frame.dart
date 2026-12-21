import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/paper_surface.dart';

class LearningFrame extends StatelessWidget {
  const LearningFrame({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return PaperMaterial(
      color: eink ? Colors.white : glassFill,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(eink ? 12 : 18),
        side: BorderSide(color: paperInk(context, coral), width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'IBMPlexMono',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: paperInk(context, coral),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
