import 'package:flutter/material.dart';

const paper = Color(0xFFE8EAE3);
const page = Color(0xFFF4F5F0);
const ink = Color(0xFF1B1D1C);
const graphite = Color(0xFF5F6462);
const rubric = Color(0xFFB23A26);
const rule = Color(0xFFD3D6CD);

const amber = Color(0xFF8A5E15);
const moss = Color(0xFF4A7150);

const bookFont = 'Literata';

ThemeData buildAppTheme() {
  final base = ColorScheme.fromSeed(
    seedColor: rubric,
    brightness: Brightness.light,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  );

  final scheme = base.copyWith(
    primary: rubric,
    onPrimary: page,
    surface: paper,
    onSurface: ink,
    onSurfaceVariant: graphite,
    surfaceContainerLowest: const Color(0xFFFBFCF8),
    surfaceContainerLow: page,
    surfaceContainer: const Color(0xFFEDEEE8),
    surfaceContainerHigh: const Color(0xFFE4E6DF),
    surfaceContainerHighest: const Color(0xFFDDDFD7),
    outlineVariant: rule,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      scrolledUnderElevation: 1,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: page,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: rule),
      ),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        side: const BorderSide(color: rule),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    ),
    dividerTheme: const DividerThemeData(color: rule, space: 1, thickness: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: page,
      indicatorColor: rubric.withValues(alpha: 0.16),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ink),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? rubric : graphite,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink,
      contentTextStyle: const TextStyle(fontSize: 14.5, color: page),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: rubric,
      linearTrackColor: rule,
    ),
  );
}

Color wordMarkColor(BuildContext context) => rubric.withValues(alpha: 0.30);

TextStyle bookTextStyle(BuildContext context) => const TextStyle(
  fontFamily: bookFont,
  fontSize: 18,
  height: 1.72,
  color: ink,
);
