import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/app/auth_gate.dart';
import 'package:linguo/services/auth_service.dart';
import 'package:linguo/theme/app_theme.dart';

class FakeAuth implements AppAuth {
  final _changes = StreamController<bool>.broadcast();
  bool signedIn = false;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  bool get isSignedIn => signedIn;

  @override
  Stream<bool> get signedInChanges => _changes.stream;

  @override
  Future<void> signInWithMicrosoft() async {
    signInCalls++;
  }

  @override
  Future<void> signInAsGuest() async => completeSignIn();

  @override
  Future<void> signOut() async {
    signOutCalls++;
    signedIn = false;
    _changes.add(false);
  }

  void completeSignIn() {
    signedIn = true;
    _changes.add(true);
  }

  Future<void> close() => _changes.close();
}

void main() {
  testWidgets('guest access enters without starting Microsoft OAuth', (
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

    final guestButton = find.widgetWithText(
      TextButton,
      'Continue without an account',
    );
    final ink = tester.widget<InkWell>(
      find.descendant(of: guestButton, matching: find.byType(InkWell)),
    );
    expect(
      ink.overlayColor!.resolve({WidgetState.hovered}),
      Colors.transparent,
    );

    await tester.tap(guestButton);
    await tester.pump();

    expect(auth.signInCalls, 0);
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('Microsoft auth opens OAuth and enters after session change', (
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

    await tester.tap(find.text('Continue with Microsoft'));
    await tester.pump();
    expect(auth.signInCalls, 1);
    expect(find.text('Continue with Microsoft'), findsOneWidget);

    auth.completeSignIn();
    await tester.pump();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Continue with Microsoft'), findsNothing);
  });
}
