import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/app/auth_gate.dart';
import 'package:linguo/theme/app_theme.dart';

import 'support/fake_auth.dart';

void main() {
  testWidgets('Start reading enters the app as a guest', (tester) async {
    final auth = FakeAuth();
    addTearDown(auth.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: AuthGate(auth: auth),
      ),
    );

    await tester.tap(find.text('Start reading'));
    await tester.pump();

    expect(auth.guestCalls, 1);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Start reading'), findsNothing);
  });

  testWidgets('a failed start explains itself and can be tried again', (
    tester,
  ) async {
    final auth = FakeAuth()..failGuest = true;
    addTearDown(auth.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: AuthGate(auth: auth),
      ),
    );

    await tester.tap(find.text('Start reading'));
    await tester.pump();
    expect(find.textContaining('Could not get started'), findsOneWidget);

    auth.failGuest = false;
    await tester.tap(find.text('Start reading'));
    await tester.pump();
    expect(find.text('Home'), findsWidgets);
  });
}
