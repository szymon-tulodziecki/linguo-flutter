import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../app_popup_menu.dart';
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
    return AppPopupMenu(
      tooltip: 'Account',
      heading: 'ACCOUNT',
      icon: Icons.person_outline_rounded,
      onSelected: (value) {
        if (value == 'settings') {
          onSettings();
        } else if (value == 'logout') {
          onLogout();
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem<String>(
          value: 'settings',
          height: 54,
          child: AppMenuRow(
            icon: Icons.tune_rounded,
            label: 'Settings',
            trailing: Icons.arrow_forward_rounded,
          ),
        ),
        const PopupMenuDivider(height: 1),
        const PopupMenuItem<String>(
          value: 'logout',
          height: 54,
          child: AppMenuRow(icon: Icons.logout_rounded, label: 'Sign out'),
        ),
      ],
    );
  }
}
