import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/screens/profile_settings_screen.dart';
import 'package:linguo/data/study_mode.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_artwork.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/learning/card_design.dart';
import 'package:linguo/widgets/learning/card_face.dart';
import 'package:linguo/widgets/learning/learning_mode_art.dart';
import 'package:linguo/widgets/learning/study_mode_tile.dart';

String assetName(Image image) {
  final provider = image.image;
  final asset = provider is ResizeImage ? provider.imageProvider : provider;
  return (asset as AssetImage).assetName;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final name in [
    'library-philosopher',
    'card-botanical',
    'card-celestial',
  ]) {
    test('$name e-ink asset decodes with the expected proportions', () async {
      final bytes = await rootBundle.load(
        'assets/illustrations/$name-eink.png',
      );
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      expect(
        frame.image.width / frame.image.height,
        closeTo(name.startsWith('card-') ? 2 / 3 : 3 / 2, .001),
      );
      frame.image.dispose();
      codec.dispose();
    });
  }

  testWidgets('e-ink study tiles render large monochrome illustrations', (
    tester,
  ) async {
    for (final mode in StudyMode.values) {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: true),
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: key,
                child: SizedBox(
                  width: 300,
                  child: StudyModeTile(
                    mode: mode,
                    landscape: mode == StudyMode.quiz,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final art = find.descendant(
        of: find.byType(StudyModeTile),
        matching: find.byType(FittedBox),
      );
      expect(
        tester.getSize(art).height,
        greaterThanOrEqualTo(mode == StudyMode.quiz ? 40 : 80),
      );
      await tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        try {
          final pixels = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          for (var i = 0; i < pixels.lengthInBytes; i += 4) {
            final red = pixels.getUint8(i);
            if (pixels.getUint8(i + 1) != red ||
                pixels.getUint8(i + 2) != red) {
              fail('Found a coloured pixel in the ${mode.label} e-ink tile.');
            }
          }
        } finally {
          image.dispose();
        }
      });
    }
  });

  testWidgets('banners, learning cards and settings switch to dedicated art', (
    tester,
  ) async {
    final prefs = StudyPreferences();
    for (final eink in [true, false]) {
      final suffix = eink ? '-eink' : '';
      Widget app(Widget child) => MaterialApp(
        key: UniqueKey(),
        theme: buildAppTheme(eink: eink),
        home: Scaffold(body: child),
      );
      await tester.pumpWidget(
        app(const LearningModeArt(mode: StudyMode.flashcards)),
      );
      final context = tester.element(find.byType(LearningModeArt));
      expect(
        appArtwork(context, 'assets/imported-cover.png'),
        'assets/imported-cover.png',
      );
      expect(tester.widgetList<Image>(find.byType(Image)).map(assetName), [
        'assets/illustrations/card-botanical$suffix.png',
        'assets/illustrations/card-celestial$suffix.png',
      ]);
      for (final design in CardDesign.values) {
        await tester.pumpWidget(
          app(
            CardFace(
              text: 'apple',
              language: 'English',
              design: design,
              back: true,
            ),
          ),
        );
        expect(
          assetName(tester.widget<Image>(find.byType(Image))),
          'assets/illustrations/card-${design.name}$suffix.png',
        );
        expect(find.text('apple'), findsOneWidget);
      }
      await tester.pumpWidget(app(ProfileSettingsScreen(preferences: prefs)));
      await tester.scrollUntilVisible(
        find.text('Celestial'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.widgetList<Image>(find.byType(Image)).map(assetName), [
        'assets/illustrations/card-botanical$suffix.png',
        'assets/illustrations/card-celestial$suffix.png',
      ]);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
    prefs.dispose();
  });
}
