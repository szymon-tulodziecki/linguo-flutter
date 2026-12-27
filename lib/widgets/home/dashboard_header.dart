import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../app_popup_menu.dart';
import '../../theme/surface_layout.dart';
import '../brand_mark.dart';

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
      if (MediaQuery.sizeOf(context).shortestSide >= tabletShortestSide &&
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
      heading: 'Your account',
      icon: Icons.person_outline_rounded,
      framed: false,
      actions: [
        AppMenuAction(
          icon: Icons.tune_rounded,
          label: 'Settings',
          opensScreen: true,
          onPressed: onSettings,
        ),
        AppMenuAction(
          icon: Icons.logout_rounded,
          label: 'Sign out',
          onPressed: onLogout,
        ),
      ],
    );
  }
}
