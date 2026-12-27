import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/learning/card_design.dart';
import 'package:linguo/widgets/learning/card_face.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (eink, back) in [(false, false), (true, true), (false, true)]) {
    testWidgets('a long word stays whole, e-ink $eink, back $back', (
      tester,
    ) async {
      Future<RenderParagraph> show(String text) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(eink: eink),
            home: Center(
              child: SizedBox(
                width: 280,
                height: 420,
                child: CardFace(
                  text: text,
                  language: 'Polski',
                  design: CardDesign.botanical,
                  back: back,
                ),
              ),
            ),
          ),
        );
        return tester.renderObject<RenderParagraph>(find.text(text));
      }

      double lines(RenderParagraph paragraph) {
        final style = paragraph.text.style!;
        return paragraph.size.height / (style.fontSize! * style.height!);
      }

      final short = await show('dom');
      final largest = eink ? 40.0 : 34.0;
      expect(short.text.style!.fontSize, largest);

      final long = await show('zrozumiałość');
      expect(long.text.style!.fontSize, lessThan(largest));
      expect(lines(long), closeTo(1, .1));

      final phrase = await show('zrozumiałość języka');
      expect(lines(phrase), closeTo(2, .1));
      expect(tester.takeException(), isNull);
    });
  }
}
