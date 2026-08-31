import 'package:flutter/material.dart';

abstract final class LinguoColors {
  static const paper = Color(0xFFE8EAE3);
  static const page = Color(0xFFF4F5F0);
  static const ink = Color(0xFF1B1D1C);
  static const graphite = Color(0xFF5F6462);
  static const rubric = Color(0xFFB23A26);
  static const rule = Color(0xFFD3D6CD);
}

abstract final class LinguoSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const section = 32.0;
  static const gutter = 22.0;
}

abstract final class LinguoFonts {
  static const display = 'Literata';
  static const mono = 'IBMPlexMono';
}

abstract final class LinguoType {
  static const wordmark = TextStyle(
    fontFamily: LinguoFonts.display,
    fontSize: 25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: LinguoColors.ink,
  );

  static const title = TextStyle(
    fontFamily: LinguoFonts.display,
    fontSize: 25,
    fontWeight: FontWeight.w600,
    height: 1.22,
    letterSpacing: -0.3,
    color: LinguoColors.ink,
  );

  static const heading = TextStyle(
    fontFamily: LinguoFonts.display,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: LinguoColors.ink,
  );

  static const passage = TextStyle(
    fontFamily: LinguoFonts.display,
    fontSize: 17.5,
    fontWeight: FontWeight.w400,
    fontStyle: FontStyle.italic,
    height: 1.62,
    color: LinguoColors.ink,
  );

  static const body = TextStyle(
    fontFamily: LinguoFonts.display,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.55,
    color: LinguoColors.ink,
  );

  static const headword = TextStyle(
    fontFamily: LinguoFonts.display,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: LinguoColors.ink,
  );

  static const tally = TextStyle(
    fontFamily: LinguoFonts.display,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.1,
    letterSpacing: -0.5,
    color: LinguoColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const eyebrow = TextStyle(
    fontFamily: LinguoFonts.mono,
    fontSize: 10.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.6,
    height: 1.2,
    color: LinguoColors.graphite,
  );

  static const meta = TextStyle(
    fontFamily: LinguoFonts.mono,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
    height: 1.4,
    color: LinguoColors.graphite,
  );

  static const action = TextStyle(
    fontFamily: LinguoFonts.display,
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.2,
    color: LinguoColors.page,
  );
}

ThemeData buildLinguoTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: LinguoColors.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: LinguoColors.rubric,
      surface: LinguoColors.paper,
      primary: LinguoColors.ink,
    ),
    fontFamily: LinguoFonts.display,
    splashFactory: InkRipple.splashFactory,
    splashColor: LinguoColors.ink.withValues(alpha: 0.05),
    highlightColor: LinguoColors.ink.withValues(alpha: 0.03),
    focusColor: LinguoColors.rubric.withValues(alpha: 0.16),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: LinguoColors.ink,
      contentTextStyle: const TextStyle(
        fontFamily: LinguoFonts.display,
        fontSize: 14.5,
        height: 1.4,
        color: LinguoColors.page,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      elevation: 0,
    ),
  );
}
