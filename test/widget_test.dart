import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/screens/home_screen.dart';

void main() {
  testWidgets('HomeScreen shows title and navigation cards', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: HomeScreen()),
    );

    expect(find.text('Linguo'), findsOneWidget);
    expect(find.text('Moje Książki'), findsOneWidget);
    expect(find.text('Fiszki'), findsOneWidget);
    expect(find.text('Powtórz słowa'), findsOneWidget);
  });
}
