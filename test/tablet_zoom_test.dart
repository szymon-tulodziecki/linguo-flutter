import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/theme/tablet_zoom.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final eink in [false, true]) {
    for (final (screen, side) in [
      (const Size(800, 1280), zoomedShortestSide),
      (const Size(600, 960), eink ? 600.0 : smallTabletLayoutSide),
      (const Size(700, 1100), 700.0),
      (const Size(490, 662), 490.0),
    ]) {
      testWidgets('zoom on $screen, e-ink $eink', (tester) async {
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(eink: eink),
            builder: (context, child) => TabletZoom(child: child!),
            home: const Scaffold(),
          ),
        );
        final context = tester.element(find.byType(Scaffold));
        expect(
          MediaQuery.sizeOf(context).shortestSide,
          moreOrLessEquals(side, epsilon: .01),
        );
        expect(
          TabletZoom.screenSizeOf(context).shortestSide,
          moreOrLessEquals(screen.shortestSide, epsilon: .01),
        );
      });
    }
  }
}
