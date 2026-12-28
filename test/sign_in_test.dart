import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:linguo/app/auth_gate.dart';
import 'package:linguo/services/auth_service.dart';
import 'package:linguo/theme/app_theme.dart';

import 'support/fake_auth.dart';

Future<FakeAuth> openSignIn(WidgetTester tester, {bool eink = false}) async {
  final auth = FakeAuth();
  addTearDown(auth.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(eink: eink),
      home: AuthGate(auth: auth),
    ),
  );
  await tester.ensureVisible(find.text('I have an account'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('I have an account'));
  await tester.pumpAndSettle();
  return auth;
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> submit(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.widgetWithText(TextField, 'Email'), email);
  await tester.enterText(find.widgetWithText(TextField, 'Password'), password);
  final button = find.widgetWithText(FilledButton, 'Sign in');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await settle(tester);
}

Future<void> openSignOut(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Account'));
  await settle(tester);
  await tester.tap(find.text('Sign out'));
  await settle(tester);
}

void main() {
  testWidgets('an account signs in and keeps its data after signing out', (
    tester,
  ) async {
    final auth = await openSignIn(tester);

    await submit(tester, ' reader@example.com ', 'secret');

    expect(auth.credentials, ('reader@example.com', 'secret'));
    expect(find.text('Home'), findsWidgets);
    expect(find.byType(TextField), findsNothing);

    await openSignOut(tester);
    expect(find.textContaining('stay in your account'), findsOneWidget);
    expect(find.textContaining('cannot be brought back'), findsNothing);
  });

  testWidgets('a guest is warned that signing out loses their data', (
    tester,
  ) async {
    final auth = FakeAuth();
    addTearDown(auth.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: AuthGate(auth: auth),
      ),
    );
    await tester.tap(find.text('Start reading'));
    await settle(tester);

    await openSignOut(tester);
    expect(find.textContaining('cannot be brought back'), findsOneWidget);
  });

  testWidgets('the fields open on the welcome screen and close again', (
    tester,
  ) async {
    await openSignIn(tester);
    expect(find.text('Linguo'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Start reading'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Start reading'), findsOneWidget);

    await tester.ensureVisible(find.text('I have an account'));
    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Back'));
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Start reading'), findsOneWidget);
  });

  testWidgets('a refused sign-in says why and can be tried again', (
    tester,
  ) async {
    final auth = await openSignIn(tester);

    auth.signInError = const WrongCredentials();
    await submit(tester, 'reader@example.com', 'wrong');
    expect(find.text('Wrong email or password.'), findsOneWidget);

    auth.signInError = Exception('offline');
    await submit(tester, 'reader@example.com', 'secret');
    expect(find.text('Wrong email or password.'), findsNothing);
    expect(find.textContaining('Check your connection'), findsOneWidget);

    auth.signInError = null;
    await submit(tester, 'reader@example.com', 'secret');
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('missing details are asked for without calling the server', (
    tester,
  ) async {
    final auth = await openSignIn(tester);

    await submit(tester, 'reader@example.com', '');

    expect(find.text('Enter your email and password.'), findsOneWidget);
    expect(auth.credentials, isNull);
  });

  for (final eink in [false, true]) {
    testWidgets(
      'the form fits a small phone with large text and a keyboard, eink $eink',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 568);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);

        final auth = await openSignIn(tester, eink: eink);
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await settle(tester);

        await submit(tester, 'reader@example.com', 'secret');
        expect(tester.takeException(), isNull);
        expect(auth.credentials, ('reader@example.com', 'secret'));
      },
    );
  }
}
