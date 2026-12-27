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
  Widget build(BuildContext context) => SafeArea(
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
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              children: [
                Text('${page + 1} of $pages', style: _style(context)),
                Text(
                  'Chapter ${chapter + 1} of $chapters',
                  style: _style(context),
                ),
              ],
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

  TextStyle _style(BuildContext context) => TextStyle(
    fontSize: isEink(context) ? 14 : 13,
    color: paperInk(context, slate),
  );
}
