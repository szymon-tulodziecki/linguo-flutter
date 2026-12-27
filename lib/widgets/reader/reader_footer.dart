import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class ReaderFooter extends StatelessWidget {
  const ReaderFooter({
    super.key,
    required this.page,
    required this.pages,
    required this.chapter,
    required this.chapters,
    required this.onTurn,
  });
  final int page, pages, chapter, chapters;
  final ValueChanged<int> onTurn;
  @override
  Widget build(BuildContext context) {
    final place = '${page + 1} of $pages';
    final part = 'Chapter ${chapter + 1} of $chapters';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
        child: Row(
          spacing: 4,
          children: [
            IconButton(
              onPressed: page > 0 ? () => onTurn(-1) : null,
              tooltip: 'Previous page',
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _enlarged(context)
                    ? [_line(context, place), _line(context, part)]
                    : [_line(context, '$place · $part')],
              ),
            ),
            IconButton(
              onPressed: page + 1 < pages ? () => onTurn(1) : null,
              tooltip: 'Next page',
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  bool _enlarged(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.15;

  Widget _line(BuildContext context, String text) => SizedBox(
    height: MediaQuery.textScalerOf(context).scale(20),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, style: _style(context)),
    ),
  );

  TextStyle _style(BuildContext context) => TextStyle(
    fontSize: isEink(context) ? 14 : 13,
    color: paperInk(context, slate),
  );
}
