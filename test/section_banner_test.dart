import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/section_banner.dart';

void main() {
  for (final width in [320.0, 600.0, 800.0, 1200.0]) {
    testWidgets('banner keeps its copy inside the card at $width', (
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
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                SectionBanner(
                  title: 'Your books. Your vocabulary.',
                  subtitle:
                      'Open a collection to study, resize or duplicate its sets.',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final banner = tester.getRect(find.byType(SectionBanner));
      for (final text in [
        'Your books. Your vocabulary.',
        'Open a collection to study, resize or duplicate its sets.',
      ]) {
        final copy = tester.getRect(find.text(text));
        expect(banner.contains(copy.topLeft), isTrue);
        expect(banner.contains(copy.bottomRight), isTrue);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
