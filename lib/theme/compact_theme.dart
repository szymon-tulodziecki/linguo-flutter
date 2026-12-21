import 'package:material_ui/material_ui.dart';

import 'eink_theme.dart';
import 'surface_layout.dart';
import 'tablet_zoom.dart';

class CompactTheme extends ThemeExtension<CompactTheme> {
  const CompactTheme();
  @override
  CompactTheme copyWith() => this;
  @override
  CompactTheme lerp(covariant CompactTheme? other, double t) => this;
}

bool isCompact(BuildContext context) =>
    Theme.of(context).extension<CompactTheme>() != null;

bool isCompactEink(BuildContext context) =>
    isEink(context) && isCompact(context);

bool isRoomy(BuildContext context) =>
    !isCompact(context) &&
    !isEink(context) &&
    isLargeTabletSize(TabletZoom.screenSizeOf(context));

T roomy<T>(BuildContext context, T small, T large) =>
    isRoomy(context) ? large : small;

ThemeData withDenseChrome(ThemeData base) => base.copyWith(
  appBarTheme: base.appBarTheme.copyWith(
    toolbarHeight: 48,
    titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(fontSize: 24),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: base.filledButtonTheme.style?.copyWith(
      minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: base.outlinedButtonTheme.style?.copyWith(
      minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
    ),
  ),
);

ThemeData buildCompactTheme(ThemeData base) => withDenseChrome(base).copyWith(
  extensions: [...base.extensions.values, const CompactTheme()],
  inputDecorationTheme: base.inputDecorationTheme.copyWith(
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  ),
  navigationBarTheme: base.navigationBarTheme.copyWith(height: 64),
  listTileTheme: base.listTileTheme.copyWith(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    dense: true,
    minVerticalPadding: 2,
  ),
);
