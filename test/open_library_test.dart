import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/screens/library_screen.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the empty Sets tab opens the Library tab', (tester) async {
    tester.view.physicalSize = const Size(412, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: AppShell(
          initialIndex: 3,
          loadBooks: () async => const [],
          loadWords: () async => const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Open library').last);
    await tester.tap(find.text('Open library').last);
    await tester.pumpAndSettle();
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
    expect(find.byType(LibraryScreen), findsOneWidget);
  });

  testWidgets('a library opened on its own paints a background', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: LibraryScreen(loadBooks: () async => const []),
      ),
    );
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, isNot(Colors.transparent));
  });
}
