import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/app_popup_menu.dart';

void main() {
  for (final (name, theme, direction) in [
    ('colour', buildAppTheme(), TextDirection.ltr),
    ('e-ink', buildAppTheme(eink: true), TextDirection.ltr),
    ('right-to-left', buildAppTheme(), TextDirection.rtl),
  ]) {
    testWidgets('a menu opened at the screen edge stays on screen ($name)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(572, 772);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) =>
              Directionality(textDirection: direction, child: child!),
          home: Scaffold(
            appBar: AppBar(
              actions: [
                AppPopupMenu(
                  tooltip: 'Account',
                  heading: 'ACCOUNT',
                  icon: Icons.person_outline_rounded,
                  actions: [
                    AppMenuAction(
                      icon: Icons.tune_rounded,
                      label: 'Settings',
                      opensScreen: true,
                      onPressed: () {},
                    ),
                    AppMenuAction(
                      icon: Icons.logout_rounded,
                      label: 'Sign out',
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();

      const screen = Rect.fromLTWH(0, 0, 572, 772);
      for (final text in ['ACCOUNT', 'Settings', 'Sign out']) {
        final item = find.ancestor(
          of: find.text(text),
          matching: find.byWidgetPredicate(
            (w) => w is Container || w is MenuItemButton,
          ),
        );
        final rect = tester.getRect(item.first);
        expect(
          rect.left >= 8 &&
              rect.top >= 0 &&
              rect.right <= screen.right - 8 &&
              rect.bottom <= screen.bottom,
          isTrue,
          reason: '$text at $rect',
        );
      }
    });
  }
}
