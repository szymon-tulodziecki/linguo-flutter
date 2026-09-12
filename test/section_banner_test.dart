import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/section_banner.dart';

void main() {
  for (final asset in ['library-philosopher', 'reading-world']) {
    for (final width in [320.0, 600.0, 800.0, 1200.0]) {
      testWidgets('$asset is uncropped and unobscured at $width', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  SectionBanner(
                    asset: 'assets/illustrations/$asset.png',
                    title: 'Your books. Your vocabulary.',
                    subtitle: 'Open a collection to study, resize or duplicate its sets.',
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final imageFinder = find.descendant(
          of: find.byType(SectionBanner),
          matching: find.byType(Image),
        );
        final illustration = tester.getRect(imageFinder);
        expect(illustration.width / illustration.height, closeTo(1.5, .001));
        expect(tester.widget<Image>(imageFinder).fit, BoxFit.contain);
        for (final text in [
          'Your books. Your vocabulary.',
          'Open a collection to study, resize or duplicate its sets.',
        ]) {
          final copy = tester.getRect(find.text(text));
          expect(illustration.overlaps(copy), isFalse);
          if (width - 40 < 640) {
            expect(copy.top, greaterThanOrEqualTo(illustration.bottom));
          } else {
            expect(copy.right, lessThanOrEqualTo(illustration.left));
          }
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
