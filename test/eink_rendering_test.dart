import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/linguo_app.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/services/study_preferences.dart';

void main() {
  testWidgets('e-ink renders artwork in grayscale and restores its colours', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = StudyPreferences();
    final boundaryKey = GlobalKey();
    for (final eink in [true, false]) {
      // Rendering fixture only; persistence is covered separately.
      prefs.einkMode = eink;
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: LinguoApp(
            preferences: prefs,
            home: AppShell(loadBooks: () async => []),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      String nameOf(Image image) {
        final provider = image.image;
        return ((provider is ResizeImage ? provider.imageProvider : provider)
                as AssetImage)
            .assetName;
      }

      final artwork = tester
          .widgetList<Image>(find.byType(Image))
          .firstWhere((image) => nameOf(image).contains('reading-world'));
      expect(
        nameOf(artwork),
        'assets/illustrations/reading-world${eink ? '-eink' : ''}.png',
      );
      await tester.runAsync(
        () => precacheImage(
          artwork.image,
          tester.element(find.byType(AppShell)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.runAsync(() async {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final bytes = data!.buffer.asUint8List();
        var saturated = 0;
        var peak = 0;
        for (var i = 0; i < bytes.length; i += 4) {
          final r = bytes[i], g = bytes[i + 1], b = bytes[i + 2];
          final high = [r, g, b].reduce((a, c) => a > c ? a : c);
          final low = [r, g, b].reduce((a, c) => a < c ? a : c);
          final chroma = high - low;
          if (chroma > peak) peak = chroma;
          if (chroma > 40) saturated++;
        }
        expect(saturated, eink ? 0 : greaterThan(1000));
        if (eink) expect(peak, lessThanOrEqualTo(40));
        image.dispose();
      });
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
    prefs.dispose();
  });
}
