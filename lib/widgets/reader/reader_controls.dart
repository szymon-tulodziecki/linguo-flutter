import 'package:flutter/material.dart';

import '../language_picker.dart';

class ReaderControls extends StatelessWidget {
  const ReaderControls({
    super.key,
    required this.bookId,
    this.bookLanguage,
    required this.selecting,
    required this.fullscreen,
    required this.onSelection,
    required this.onFullscreen,
  });
  final String bookId;
  final String? bookLanguage;
  final bool selecting, fullscreen;
  final VoidCallback onSelection, onFullscreen;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        onPressed: () => showLanguagePicker(
          context,
          bookId: bookId,
          bookLanguage: bookLanguage,
        ),
        tooltip: 'Translation languages',
        icon: const Icon(Icons.translate),
      ),
      ReaderToggle(
        active: selecting,
        tooltip: selecting ? 'Stop catching words' : 'Catch words',
        icon: Icons.text_fields,
        onPressed: onSelection,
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

/// Both toggles intentionally share active, hover and focus treatments.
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
      icon: Icon(icon),
      selectedIcon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: active ? colors.primary : Colors.transparent,
        foregroundColor: active ? colors.onPrimary : colors.onSurface,
        hoverColor: colors.primary.withValues(alpha: .16),
        focusColor: colors.primary.withValues(alpha: .16),
      ),
    );
  }
}
