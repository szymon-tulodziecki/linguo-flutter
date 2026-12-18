import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/utils/plural.dart';

void main() {
  test('picks the Polish ending the counters actually produce', () {
    expect(plural(0, 'książka', 'książki', 'książek'), 'książek');
    expect(plural(1, 'książka', 'książki', 'książek'), 'książka');
    expect(plural(2, 'książka', 'książki', 'książek'), 'książki');
    expect(plural(4, 'książka', 'książki', 'książek'), 'książki');
    expect(plural(5, 'książka', 'książki', 'książek'), 'książek');
    expect(plural(12, 'książka', 'książki', 'książek'), 'książek');
    expect(plural(14, 'książka', 'książki', 'książek'), 'książek');
    expect(plural(22, 'książka', 'książki', 'książek'), 'książki');
    expect(plural(67, 'książka', 'książki', 'książek'), 'książek');
    expect(plural(102, 'książka', 'książki', 'książek'), 'książki');
  });

  test('verb agreement for the review counter', () {
    expect(
      plural(1, 'słowo czeka', 'słowa czekają', 'słów czeka'),
      'słowo czeka',
    );
    expect(
      plural(3, 'słowo czeka', 'słowa czekają', 'słów czeka'),
      'słowa czekają',
    );
    expect(
      plural(5, 'słowo czeka', 'słowa czekają', 'słów czeka'),
      'słów czeka',
    );
  });

  test('counts English nouns', () {
    expect(counted(0, 'word'), '0 words');
    expect(counted(1, 'word'), '1 word');
    expect(counted(2, 'set'), '2 sets');
  });
}
