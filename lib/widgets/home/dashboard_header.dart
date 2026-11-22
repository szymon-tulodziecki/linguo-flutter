import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import '../brand_mark.dart';
import '../language_picker.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.onSettings,
    required this.onLogout,
  });
  final VoidCallback onSettings, onLogout;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (MediaQuery.sizeOf(context).shortestSide >= 600 &&
          MediaQuery.sizeOf(context).width >= 900)
        Expanded(
          child: Text(
            'Your personal library',
            style: TextStyle(
              color: slate,
              fontSize: tabletTextSize(context, 14, maxGrowth: .14),
            ),
          ),
        )
      else ...[
        BrandMark(size: roomy(context, 36.0, 52.0)),
        SizedBox(width: roomy(context, 10.0, 14.0)),
        Expanded(
          child: Text(
            'linguo',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: roomy(context, 25.0, 34.0),
              letterSpacing: -1,
            ),
          ),
        ),
      ],
      const LanguageButton(),
      _AccountMenuButton(onSettings: onSettings, onLogout: onLogout),
    ],
  );
}

class _AccountMenuButton extends StatelessWidget {
  const _AccountMenuButton({required this.onSettings, required this.onLogout});

  final VoidCallback onSettings;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return PopupMenuButton<String>(
      tooltip: 'Account',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 210, maxWidth: 230),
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
        child: Icon(
          Icons.person_outline_rounded,
          color: paperInk(context, coral),
        ),
      ),
      onSelected: (value) {
        if (value == 'settings') {
          onSettings();
        } else if (value == 'logout') {
          onLogout();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          height: 42,
          child: Text(
            'ACCOUNT',
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: paperInk(context, teal),
            ),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'settings',
          height: 54,
          child: _AccountMenuRow(
            icon: Icons.tune_rounded,
            label: 'Settings',
            trailing: Icons.arrow_forward_rounded,
          ),
        ),
        const PopupMenuDivider(height: 1),
        const PopupMenuItem<String>(
          value: 'logout',
          height: 54,
          child: _AccountMenuRow(icon: Icons.logout_rounded, label: 'Sign out'),
        ),
      ],
    );
  }
}

class _AccountMenuRow extends StatelessWidget {
  const _AccountMenuRow({
    required this.icon,
    required this.label,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: paperInk(context, coral)),
      const SizedBox(width: 12),
      Expanded(
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      if (trailing != null)
        Icon(trailing, size: 18, color: paperInk(context, slate)),
    ],
  );
}
