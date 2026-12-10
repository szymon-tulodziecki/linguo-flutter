import 'package:flutter/widgets.dart';

import '../utils/sentence_text.dart';
import 'book_content.dart';
import 'paginator.dart';

class ReadingPage {
  const ReadingPage(this.chapter, this.offset, this.text);
  final int chapter;
  final int offset;
  final String text;
}

class ReaderPagination {
  ReaderPagination(List<BookChapter> chapters)
    : texts = chapters
          .map((c) => '${c.title}\n\n${c.paragraphs.join('\n\n')}')
          .toList();
  final List<String> texts;

  List<ReadingPage> paginate(Size size, TextStyle style) {
    final pages = <ReadingPage>[];
    for (var chapter = 0; chapter < texts.length; chapter++) {
      var offset = 0;
      for (final text in Paginator.paginate(
        text: texts[chapter],
        style: style,
        size: size,
      )) {
        pages.add(ReadingPage(chapter, offset, text));
        offset += text.length;
      }
    }
    return pages;
  }

  static int indexAt(List<ReadingPage> pages, int chapter, int offset) {
    final index = pages.lastIndexWhere(
      (p) => p.chapter == chapter && p.offset <= offset,
    );
    return index < 0 ? 0 : index;
  }

  String sentenceAt(ReadingPage page, int start, int length) {
    final from = page.offset + start;
    return sentenceAround(texts[page.chapter], from, from + length);
  }
}
