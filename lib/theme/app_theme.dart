import 'package:flutter/material.dart';

const coral = Color(0xFFFF6B4A);
const teal = Color(0xFF16BFA6);
const sun = Color(0xFFFFC53D);
const grape = Color(0xFF7C6BF5);
const ink = Color(0xFF23202B);
const slate = Color(0xFF6B6779);
const cream = Color(0xFFFDF8F3);
const rule = Color(0x1A23202B);

const rubric = coral;
const amber = sun;
const moss = teal;
const page = Colors.white;

const uiFont = 'Nunito';
const bookFont = 'Literata';

const glassFill = Color(0xB3FFFFFF);
const glassEdge = Color(0x66FFFFFF);

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: coral,
        brightness: Brightness.light,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        primary: coral,
        onPrimary: Colors.white,
        secondary: teal,
        tertiary: grape,
        surface: cream,
        onSurface: ink,
        onSurfaceVariant: slate,
        outlineVariant: rule,
      );

  return ThemeData(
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
        fontFamily: uiFont,
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: glassEdge, width: 1.5),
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
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(0, 54),
        side: const BorderSide(color: rule, width: 2),
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
      backgroundColor: Colors.white.withValues(alpha: 0.86),
      indicatorColor: coral.withValues(alpha: 0.18),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      height: 68,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: uiFont,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 26,
          color: states.contains(WidgetState.selected) ? coral : slate,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: rule, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: rule, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: coral, width: 2.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: const TextStyle(
        fontFamily: uiFont,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
}

Color wordMarkColor(BuildContext context) => sun.withValues(alpha: 0.55);

TextStyle bookTextStyle(BuildContext context) => const TextStyle(
  fontFamily: bookFont,
  fontSize: 18,
  height: 1.72,
  color: ink,
);
