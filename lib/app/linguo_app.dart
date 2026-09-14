import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../services/study_preferences.dart';
import '../theme/app_theme.dart';

class LinguoApp extends StatelessWidget {
  const LinguoApp({super.key, this.preferences, this.home});
  final StudyPreferences? preferences;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    final settings = preferences ?? studyPreferences;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        title: 'Linguo',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(
          eink: settings.einkMode,
          compact: settings.compactInterface,
        ),
        themeAnimationDuration: Duration.zero,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations:
                settings.einkMode || MediaQuery.disableAnimationsOf(context),
          ),
          child: child!,
        ),
        home: home ?? const LoginScreen(),
      ),
    );
  }
}
