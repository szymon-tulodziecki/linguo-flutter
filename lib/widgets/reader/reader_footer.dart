import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: page > 0 ? () => onTurn(-1) : null,
                tooltip: 'Previous page',
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${page + 1} / $pages',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Chapter ${chapter + 1} of $chapters',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: slate, fontSize: 10),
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
          LinearProgressIndicator(
            value: pages <= 1 ? 0 : page / (pages - 1),
            minHeight: 2,
          ),
        ],
      ),
    ),
  );
}
