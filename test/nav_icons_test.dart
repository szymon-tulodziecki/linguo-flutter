import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

List<String> _navIcons(WidgetTester tester) => tester
    .widgetList<SvgPicture>(find.byType(SvgPicture))
    .map((icon) => (icon.bytesLoader as SvgAssetLoader).assetName)
    .where((name) => name.contains('/nav/'))
    .toList();

void main() {
  for (final eink in [false, true]) {
    for (final size in [const Size(412, 800), const Size(1000, 700)]) {
      testWidgets('navigation shows the same icons when selected or not '
          '(e-ink: $eink, ${size.width} dp)', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(eink: eink),
            home: AppShell(
              initialIndex: 1,
              loadBooks: () async => const [],
              loadWords: () async => const [],
            ),
          ),
        );
        await tester.pumpAndSettle();
        final variant = eink ? '_eink' : '';
        expect(
          _navIcons(tester),
          unorderedEquals([
            for (final name in ['home', 'library', 'learning', 'sets'])
              'assets/icons/nav/$name$variant.svg',
          ]),
        );
      });
    }
  }
}
