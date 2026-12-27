import 'package:material_ui/material_ui.dart';

import 'eink_theme.dart';
import 'compact_theme.dart';
import 'surface_layout.dart';

const coral = Color(0xFF285749);
const teal = Color(0xFF527565);
const sun = Color(0xFFC6A66A);
const sky = Color(0xFF657C91);
const ink = Color(0xFF263C34);
const slate = Color(0xFF5B635C);
const cream = Color(0xFFF7F5EF);
const rule = Color(0xFFE2E5DC);
const sand = Color(0xFFF2E8D5);
const sage = Color(0xFFDCE6DA);
const onSand = Color(0xFF55594B);
const sandTrack = Color(0xFFDCCDAE);
const onCoral = Color(0xFFD5E0D8);
const controlBorder = Color(0xFFCDD3C8);
const todayFill = Color(0xFFEDF2EA);
const activeDayFill = Color(0xFFF4EEDF);
const nestedRowFill = Color(0xFFF9F7F0);
const typingTint = Color(0xFFE3EBDF);
const quizTint = Color(0xFFE3EBEF);

const Color rubric = coral;
const Color amber = sun;
const Color moss = teal;
const Color page = Colors.white;

const uiFont = 'Nunito';
const bookFont = 'Literata';

const glassFill = Color(0xFFFFFEFA);
const Color glassEdge = rule;

const cardRadius = 20.0;
const controlRadius = 12.0;
const cellRadius = 8.0;

const navLabelStyle = TextStyle(
  fontFamily: uiFont,
  fontSize: 13,
  fontWeight: FontWeight.w700,
);

TextStyle labelStyle(BuildContext context) =>
    navLabelStyle.copyWith(fontSize: isEink(context) ? 14 : 13);

TextStyle headingStyle(BuildContext context) => TextStyle(
  fontFamily: bookFont,
  fontSize: 22,
  height: 1.25,
  fontWeight: isEink(context) ? FontWeight.w600 : FontWeight.w400,
  color: paperInk(context, ink),
);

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
        borderRadius: BorderRadius.circular(cardRadius),
        side: const BorderSide(color: glassEdge),
      ),
      margin: EdgeInsets.zero,
    ),
    textTheme: const TextTheme().apply(fontFamily: uiFont),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: rule),
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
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
      indicatorColor: sage,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      height: 76,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? navLabelStyle.copyWith(fontWeight: FontWeight.w800, color: coral)
            : navLabelStyle.copyWith(fontWeight: FontWeight.w600, color: slate),
      ),
      iconTheme: const WidgetStatePropertyAll(IconThemeData(size: 23)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: rule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
        borderSide: const BorderSide(color: rule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlRadius),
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(controlRadius),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: teal,
      linearTrackColor: rule,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: cream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(cardRadius)),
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
    isEink(context) ? const Color(0xFFDDDDDD) : const Color(0xFFEADBB9);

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
