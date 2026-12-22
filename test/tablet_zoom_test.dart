import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/theme/tablet_zoom.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final eink in [false, true]) {
    for (final (screen, zoomed) in [
      (const Size(800, 1280), true),
      (const Size(490, 662), false),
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
        expect(TabletZoom.of(context), zoomed ? greaterThan(1.2) : 1);
        expect(
          MediaQuery.sizeOf(context).shortestSide,
          moreOrLessEquals(zoomed ? zoomedShortestSide : screen.shortestSide),
        );
      });
    }
  }
}
