import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/reader_screen.dart';
import 'package:linguo/services/book_content.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/reader/reader_page_text.dart';

void main() {
  for (final (size, scale) in [
    (const Size(1072 / 1.875, 1448 / 1.875), .85),
    (const Size(320, 740), 1.3),
  ]) {
    testWidgets('every page fits with real Literata at $size and scale $scale', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await (FontLoader('Literata')
              ..addFont(rootBundle.load('assets/fonts/Literata-Regular.ttf')))
            .load();
      });
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final paragraph = List.filled(
        18,
        'A small boat travelled across the sea. Łódka, café and an extraordinarily long journey.',
      ).join(' ');
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: true, compact: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              padding: const EdgeInsets.only(top: 44, bottom: 24),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: ReaderScreen(
            book: const LibraryBook(
              id: 'layout',
              title: 'Layout test',
              author: '',
              fileName: '',
              directory: '/tmp',
              chapterCount: 1,
            ),
            loadChapters: (_) async => [
              BookChapter(
                title: 'Chapter one',
                paragraphs: [paragraph, paragraph],
              ),
            ],
            saveWord: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final fullscreen in [false, true]) {
        if (fullscreen) {
          await tester.tap(find.byTooltip('Full screen'));
          await tester.pumpAndSettle();
        }
        final pager = tester.widget<PageView>(find.byType(PageView));
        final count = pager.childrenDelegate.estimatedChildCount!;
        final text = StringBuffer();
        for (var i = 0; i < count; i++) {
          pager.controller!.jumpToPage(i);
          await tester.pumpAndSettle();
          final viewport = tester.getRect(find.byType(PageView));
          final page = find.byWidgetPredicate(
            (w) =>
                w is ReaderPageText &&
                tester.getRect(find.byWidget(w)).overlaps(viewport),
          );
          expect(page, findsOneWidget);
          text.write(tester.widget<ReaderPageText>(page).page.text);
          final rich = find.descendant(
            of: page,
            matching: find.byType(RichText),
          );
          final render = tester.renderObject<RenderParagraph>(rich);
          final painter = TextPainter(
            text: render.text,
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: render.size.width);
          final top = render.localToGlobal(Offset.zero).dy;
          expect(
            top + painter.height,
            lessThanOrEqualTo(viewport.bottom - 15),
            reason:
                'Page $i/$count must not lose its last line (fullscreen=$fullscreen).',
          );
          expect(painter.height, lessThanOrEqualTo(render.size.height + .01));
          painter.dispose();
        }
        expect(text.toString(), 'Chapter one\n\n$paragraph\n\n$paragraph');
      }
      expect(tester.takeException(), isNull);
    });
  }
}
