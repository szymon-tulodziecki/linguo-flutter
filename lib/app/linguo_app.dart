import 'package:material_ui/material_ui.dart';

import 'auth_gate.dart';
import '../services/auth_service.dart';
import '../services/study_preferences.dart';
import '../theme/app_theme.dart';
import '../theme/tablet_zoom.dart';
import 'study_scope.dart';

class LinguoApp extends StatelessWidget {
  const LinguoApp({super.key, this.preferences, this.home, this.auth});
  final StudyPreferences? preferences;
  final Widget? home;
  final AppAuth? auth;

  @override
  Widget build(BuildContext context) {
    final settings = preferences ?? StudyScope.of(context).preferences;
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
          child: TabletZoom(
            child: Builder(
              builder: (context) => Theme(
                data: fitThemeToScreen(
                  Theme.of(context),
                  MediaQuery.sizeOf(context),
                ),
                child: child!,
              ),
            ),
          ),
        ),
        home: home ?? AuthGate(auth: auth ?? appAuth),
      ),
    );
  }
}
