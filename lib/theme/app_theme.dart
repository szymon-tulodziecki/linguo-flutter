import 'package:material_ui/material_ui.dart';

import 'eink_theme.dart';
import 'compact_theme.dart';
import 'surface_layout.dart';

const coral = Color(0xFF285749);
const teal = Color(0xFF527565);
const sun = Color(0xFFC6A66A);
const sky = Color(0xFF657C91);
const ink = Color(0xFF263C34);
const slate = Color(0xFF70766F);
const cream = Color(0xFFF7F5EF);
const rule = Color(0xFFE2E5DC);

const rubric = coral;
const amber = sun;
const moss = teal;
const page = Colors.white;

const uiFont = 'Nunito';
const bookFont = 'Literata';

const glassFill = Color(0xFFFFFEFA);
const glassEdge = rule;

ThemeData buildAppTheme({bool eink = false, bool compact = false}) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: coral,
        brightness: Brightness.light,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        primary: coral,
        onPrimary: Colors.white,
        secondary: teal,
        tertiary: sky,
        surface: cream,
        onSurface: ink,
        onSurfaceVariant: slate,
        outlineVariant: rule,
      );

  final theme = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: uiFont,
    scaffoldBackgroundColor: cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: bookFont,
        fontSize: 28,
        fontWeight: FontWeight.w400,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: glassEdge),
      ),
      margin: EdgeInsets.zero,
    ),
    textTheme: const TextTheme().apply(fontFamily: uiFont),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(0, 54),
        side: const BorderSide(color: rule),
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    ),
    dividerTheme: const DividerThemeData(color: rule, space: 1, thickness: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cream,
      indicatorColor: coral.withValues(alpha: 0.10),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      height: 76,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: uiFont,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected) ? coral : slate,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: rule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: rule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: coral, width: 1.5),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: coral,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: const TextStyle(
        fontFamily: uiFont,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: teal,
      linearTrackColor: rule,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: cream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
  );
  final appearance = eink ? withDenseChrome(buildEinkTheme(theme)) : theme;
  return compact ? buildCompactTheme(appearance) : appearance;
}

ThemeData fitThemeToScreen(ThemeData theme, Size screen) {
  final fitted = screen.height < shortScreenHeight
      ? withDenseChrome(theme)
      : theme;
  return screen.shortestSide < tabletShortestSide
      ? fitted
      : fitted.copyWith(
          snackBarTheme: fitted.snackBarTheme.copyWith(width: 440),
        );
}

Color wordMarkColor(BuildContext context) =>
    isEink(context) ? const Color(0xFFCCCCCC) : sun.withValues(alpha: 0.55);

TextStyle bookTextStyle(BuildContext context) => TextStyle(
  inherit: false,
  fontFamily: bookFont,
  fontSize: 18,
  height: 1.72,
  letterSpacing: 0,
  wordSpacing: 0,
  fontWeight: FontWeight.w400,
  color: isEink(context) ? Colors.black : ink,
);
