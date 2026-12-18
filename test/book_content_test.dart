import 'package:epubx/epubx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/services/book_content.dart';

const _oneFile = '''
<html><body>
  <h2 id="ch1">Rozdział pierwszy</h2>
  <p>Treść pierwszego rozdziału.</p>
  <h2 id="ch2">Rozdział drugi</h2>
  <p>Treść drugiego rozdziału.</p>
  <h2 id="ch3">Rozdział trzeci</h2>
  <p>Treść trzeciego rozdziału.</p>
</body></html>
''';

EpubChapter chapter({
  required String title,
  required String file,
  String? anchor,
  required String html,
}) => EpubChapter()
  ..Title = title
  ..ContentFileName = file
  ..Anchor = anchor
  ..HtmlContent = html;

void main() {
  test('anchors into one file split it instead of repeating it', () {
    final epub = EpubBook()
      ..Chapters = [
        chapter(
          title: 'Pierwszy',
          file: 'part1.xhtml',
          anchor: 'ch1',
          html: _oneFile,
        ),
        chapter(
          title: 'Drugi',
          file: 'part1.xhtml',
          anchor: 'ch2',
          html: _oneFile,
        ),
        chapter(
          title: 'Trzeci',
          file: 'part1.xhtml',
          anchor: 'ch3',
          html: _oneFile,
        ),
      ];

    final chapters = BookContent.chaptersOf(epub);

    expect(chapters.length, 3);
    expect(chapters[0].paragraphs.join(' '), contains('pierwszego'));
    expect(chapters[0].paragraphs.join(' '), isNot(contains('drugiego')));
    expect(chapters[1].paragraphs.join(' '), contains('drugiego'));
    expect(chapters[1].paragraphs.join(' '), isNot(contains('trzeciego')));
    expect(chapters[2].paragraphs.join(' '), contains('trzeciego'));
  });

  test('separate files stay separate chapters', () {
    final epub = EpubBook()
      ..Chapters = [
        chapter(
          title: 'Pierwszy',
          file: 'a.xhtml',
          html: '<html><body><p>Alpha.</p></body></html>',
        ),
        chapter(
          title: 'Drugi',
          file: 'b.xhtml',
          html: '<html><body><p>Beta.</p></body></html>',
        ),
      ];

    final chapters = BookContent.chaptersOf(epub);

    expect(chapters.length, 2);
    expect(chapters[0].paragraphs.single, 'Alpha.');
    expect(chapters[1].paragraphs.single, 'Beta.');
  });

  test('a chapter that parses to nothing is dropped', () {
    final epub = EpubBook()
      ..Chapters = [
        chapter(
          title: 'Puste',
          file: 'empty.xhtml',
          html: '<html><body></body></html>',
        ),
        chapter(
          title: 'Treść',
          file: 'real.xhtml',
          html: '<html><body><p>Coś tu jest.</p></body></html>',
        ),
      ];

    final chapters = BookContent.chaptersOf(epub);

    expect(chapters.length, 1);
    expect(chapters.single.title, 'Treść');
  });
}
