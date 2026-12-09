import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/language_picker.dart';

void main() {
  for (final scale in [0.85, 1.0, 1.3]) {
    testWidgets(
      'the EPUB language hint does not overlap Translate into at $scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(572, 772);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showLanguagePicker(
                    context,
                    bookId: 'book',
                    bookLanguage: 'en',
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        final hint = tester.getRect(find.textContaining('From this EPUB'));
        final label = tester.getRect(find.text('Translate into'));
        expect(hint.overlaps(label), isFalse);
        expect(hint.bottom, lessThanOrEqualTo(label.top));
      },
    );
  }
}
