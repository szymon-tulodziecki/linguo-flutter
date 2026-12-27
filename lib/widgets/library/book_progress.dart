import 'package:material_ui/material_ui.dart';

import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/plural.dart';

class BookProgress extends StatelessWidget {
  const BookProgress({
    super.key,
    required this.book,
    this.inverted = false,
    this.inline = false,
  });

  final LibraryBook book;
  final bool inverted;
  final bool inline;

  String get _place {
    if (book.percentRead >= 100) return 'Finished';
    if (book.percentRead == 0) {
      return 'Not started · ${counted(book.chapterCount, 'chapter')}';
    }
    return 'Chapter ${book.lastChapter + 1} of ${book.chapterCount}';
  }

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final style = TextStyle(
      fontSize: eink ? 14 : 13,
      height: 1.3,
      color: inverted ? onCoral : paperInk(context, slate),
    );
    final place = Text(
      _place,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (book.percentRead == 0 || book.percentRead >= 100) return place;
    final bar = LinearProgressIndicator(
      value: book.percentRead / 100,
      minHeight: eink ? 6 : 4,
      borderRadius: BorderRadius.circular(3),
      color: inverted ? sun : null,
      backgroundColor: inverted ? Colors.white24 : null,
    );
    final percent = Text('${book.percentRead}%', style: style);
    if (inline) {
      return Row(
        spacing: 10,
        children: [
          Flexible(flex: 2, child: place),
          Expanded(child: bar),
          percent,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        bar,
        Row(
          spacing: 8,
          children: [
            Expanded(child: place),
            percent,
          ],
        ),
      ],
    );
  }
}
