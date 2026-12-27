import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/study_mode.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class StudyModeButton extends StatelessWidget {
  const StudyModeButton({
    super.key,
    required this.mode,
    required this.unavailable,
    required this.width,
    required this.onPressed,
  });

  final StudyMode mode;
  final String? unavailable;
  final double? width;
  final VoidCallback onPressed;

  (String, Color, Color) get _look => switch (mode) {
    StudyMode.typing => ('typing', const Color(0xFFE3EBDF), coral),
    StudyMode.flashcards => (
      'flashcards',
      const Color(0xFFF2E8D5),
      const Color(0xFF78522E),
    ),
    StudyMode.quiz => (
      'quiz',
      const Color(0xFFE3EBEF),
      const Color(0xFF39586E),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final (glyph, fill, foreground) = _look;
    final reason = unavailable;
    final enabled = reason == null;
    final icon = Opacity(
      opacity: enabled ? 1 : .35,
      child: SvgPicture.asset(
        'assets/icons/study/${paper ? 'eink' : 'color'}/$glyph.svg',
        width: 34,
        height: 34,
      ),
    );
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(52, 52),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      foregroundColor: paperInk(context, foreground),
      backgroundColor: paper ? Colors.white : fill,
      disabledBackgroundColor: paper ? Colors.white : cream,
      side: BorderSide(color: paperInk(context, rule)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(controlRadius),
      ),
    );
    final tooltip = enabled ? mode.label : '${mode.label}: $reason';
    final action = enabled ? onPressed : null;
    final labelled = width;
    if (labelled == null) {
      return IconButton.outlined(
        tooltip: tooltip,
        style: style,
        icon: icon,
        onPressed: action,
      );
    }
    return SizedBox(
      width: labelled,
      child: Tooltip(
        message: tooltip,
        child: OutlinedButton.icon(
          onPressed: action,
          style: style,
          icon: icon,
          label: Text(mode.label),
        ),
      ),
    );
  }
}
