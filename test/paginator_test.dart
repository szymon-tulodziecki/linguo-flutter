import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/services/paginator.dart';

const style = TextStyle(fontSize: 16, height: 1.5);

String longText(int sentences) => List.generate(
  sentences,
  (i) => 'This is sentence number $i and it carries a little weight.',
).join(' ');

void main() {
  test('no page is lost or duplicated', () {
    final text = longText(120);

    final pages = Paginator.paginate(
      text: text,
      style: style,
      size: const Size(320, 480),
    );

    expect(pages.length, greaterThan(1));
    expect(pages.join(), text);
  });

  test('a short text stays on one page', () {
    final pages = Paginator.paginate(
      text: 'Short.',
      style: style,
      size: const Size(320, 480),
    );

    expect(pages, ['Short.']);
  });

  test('a taller page holds more text than a short one', () {
    final text = longText(120);

    final tall = Paginator.paginate(
      text: text,
      style: style,
      size: const Size(320, 800),
    );
    final short = Paginator.paginate(
      text: text,
      style: style,
      size: const Size(320, 300),
    );

    expect(tall.length, lessThan(short.length));
    expect(tall.first.length, greaterThan(short.first.length));
  });

  test('empty text produces no pages', () {
    expect(
      Paginator.paginate(text: '   ', style: style, size: const Size(320, 480)),
      isEmpty,
    );
  });
}
