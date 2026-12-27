import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

class EinkTheme extends ThemeExtension<EinkTheme> {
  const EinkTheme();

  @override
  EinkTheme copyWith() => this;
  @override
  EinkTheme lerp(covariant EinkTheme? other, double t) => this;
}

bool isEink(BuildContext context) =>
    Theme.of(context).extension<EinkTheme>() != null;

Color paperInk(BuildContext context, Color colour) =>
    isEink(context) ? Colors.black : colour;

const einkGrayscale = ColorFilter.matrix([
  .2126, .7152, .0722, 0, 0, //
  .2126, .7152, .0722, 0, 0, //
  .2126, .7152, .0722, 0, 0, //
  0, 0, 0, 1, 0, //
]);

ThemeData buildEinkTheme(ThemeData base) {
  const black = Colors.black;
  const white = Colors.white;
  const grey = Color(0xFFDDDDDD);
  const scheme = ColorScheme.light(
    primary: black,
    onPrimary: white,
    primaryContainer: grey,
    onPrimaryContainer: black,
    secondary: black,
    onSecondary: white,
    secondaryContainer: grey,
    onSecondaryContainer: black,
    tertiary: black,
    onTertiary: white,
    tertiaryContainer: grey,
    onTertiaryContainer: black,
    error: black,
    onError: white,
    errorContainer: grey,
    onErrorContainer: black,
    surface: white,
    onSurface: black,
    onSurfaceVariant: black,
    surfaceContainerLowest: white,
    surfaceContainerLow: white,
    surfaceContainer: white,
    surfaceContainerHigh: grey,
    surfaceContainerHighest: grey,
    outline: black,
    outlineVariant: black,
    surfaceTint: Colors.transparent,
    inverseSurface: black,
    onInverseSurface: white,
    inversePrimary: white,
    shadow: Colors.transparent,
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(controlRadius),
    borderSide: const BorderSide(color: black),
  );
  return base.copyWith(
    extensions: [...base.extensions.values, const EinkTheme()],
    colorScheme: scheme,
    scaffoldBackgroundColor: white,
    canvasColor: white,
    shadowColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: black, displayColor: black),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: white,
      foregroundColor: black,
      titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(color: black),
    ),
    cardTheme: base.cardTheme.copyWith(
      color: white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: const BorderSide(color: black),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style?.copyWith(
        foregroundColor: const WidgetStatePropertyAll(black),
        side: const WidgetStatePropertyAll(BorderSide(color: black)),
        animationDuration: Duration.zero,
      ),
    ),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(animationDuration: Duration.zero),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style?.copyWith(
        animationDuration: Duration.zero,
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      fillColor: white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: black, width: 2),
      ),
    ),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      backgroundColor: white,
      indicatorColor: black,
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: black)),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => navLabelStyle.copyWith(
          fontSize: 14,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: black,
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(color: black, space: 1, thickness: 1),
    floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
      backgroundColor: black,
      foregroundColor: white,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: black,
      linearTrackColor: grey,
    ),
    dialogTheme: base.dialogTheme.copyWith(backgroundColor: white),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(backgroundColor: white),
    snackBarTheme: base.snackBarTheme.copyWith(backgroundColor: black),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const _InstantTransition(),
      },
    ),
  );
}

class _InstantTransition extends PageTransitionsBuilder {
  const _InstantTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
