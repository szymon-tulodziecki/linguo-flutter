import 'package:material_ui/material_ui.dart';

import '../../services/word_capture.dart';
import 'reader_options.dart';

class ReaderControls extends StatelessWidget {
  const ReaderControls({
    super.key,
    required this.bookId,
    required this.capture,
    this.bookLanguage,
    required this.selecting,
    required this.showOriginals,
    required this.fullscreen,
    required this.onSelection,
    required this.onOriginals,
    required this.onFullscreen,
  });
  final String bookId;
  final WordCapture capture;
  final String? bookLanguage;
  final bool selecting, showOriginals, fullscreen;
  final VoidCallback onSelection, onOriginals, onFullscreen;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ReaderOptions(
        capture: capture,
        bookId: bookId,
        bookLanguage: bookLanguage,
      ),
      ReaderToggle(
        active: selecting,
        tooltip: selecting ? 'Stop catching words' : 'Catch words',
        icon: Icons.text_fields,
        onPressed: onSelection,
      ),
      ReaderToggle(
        active: showOriginals,
        tooltip: showOriginals ? 'Show translations' : 'Show original words',
        icon: Icons.visibility_outlined,
        onPressed: onOriginals,
      ),
      ReaderToggle(
        active: fullscreen,
        tooltip: fullscreen ? 'Leave full screen' : 'Full screen',
        icon: fullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
        onPressed: onFullscreen,
      ),
    ],
  );
}

class ReaderToggle extends StatelessWidget {
  const ReaderToggle({
    super.key,
    required this.active,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });
  final bool active;
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton.filledTonal(
      isSelected: active,
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      selectedIcon: Icon(icon, size: 22),
      style: IconButton.styleFrom(
        backgroundColor: active ? colors.primary : Colors.transparent,
        foregroundColor: active ? colors.onPrimary : colors.onSurface,
        hoverColor: colors.primary.withValues(alpha: .16),
        focusColor: colors.primary.withValues(alpha: .16),
      ),
    );
  }
}
