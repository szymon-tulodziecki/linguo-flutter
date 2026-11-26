import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/compact_theme.dart';
import '../theme/eink_theme.dart';

class AppPopupMenu extends StatelessWidget {
  const AppPopupMenu({
    super.key,
    required this.tooltip,
    required this.heading,
    required this.icon,
    required this.onSelected,
    required this.itemBuilder,
    this.constraints = const BoxConstraints(minWidth: 210, maxWidth: 230),
  });

  final String tooltip, heading;
  final IconData icon;
  final PopupMenuItemSelected<String> onSelected;
  final PopupMenuItemBuilder<String> itemBuilder;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return PopupMenuButton<String>(
      tooltip: tooltip,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      padding: EdgeInsets.zero,
      constraints: constraints,
      color: paper ? Colors.white : glassFill,
      surfaceTintColor: Colors.transparent,
      elevation: paper ? 0 : 8,
      shadowColor: ink.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: paper ? Colors.black : rule),
      ),
      icon: Container(
        width: roomy(context, 40.0, 48.0),
        height: roomy(context, 40.0, 48.0),
        decoration: BoxDecoration(
          color: paper ? Colors.white : const Color(0xFFE7EDE4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: paper ? Colors.black : rule),
        ),
        child: Icon(icon, color: paperInk(context, coral)),
      ),
      onSelected: onSelected,
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 42,
          child: Text(
            heading,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: paperInk(context, teal),
            ),
          ),
        ),
        ...itemBuilder(context),
      ],
    );
  }
}

class AppMenuRow extends StatelessWidget {
  const AppMenuRow({
    super.key,
    required this.icon,
    required this.label,
    this.trailing,
    this.enabled = true,
  });

  final bool enabled;
  final IconData icon;
  final String label;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(
        icon,
        size: 20,
        color: enabled
            ? paperInk(context, coral)
            : Theme.of(context).disabledColor,
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      if (trailing != null)
        Icon(trailing, size: 18, color: paperInk(context, slate)),
    ],
  );
}
