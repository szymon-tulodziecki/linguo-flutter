import 'package:material_ui/material_ui.dart';

import '../theme/card_surface.dart';

class PagedItems extends StatefulWidget {
  const PagedItems({
    super.key,
    required this.items,
    required this.itemExtent,
    this.joined = false,
  });

  final List<Widget> items;
  final double itemExtent;
  final bool joined;

  @override
  State<PagedItems> createState() => _PagedItemsState();
}

class _PagedItemsState extends State<PagedItems> {
  int _first = 0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final extent =
          widget.itemExtent *
          MediaQuery.textScalerOf(context).scale(14).clamp(14, 28) /
          14;
      final needsPages = widget.items.length * extent > constraints.maxHeight;
      final capacity =
          ((constraints.maxHeight - (needsPages ? 52 : 0)) / extent)
              .floor()
              .clamp(1, 1000);
      final pages = (widget.items.length / capacity).ceil().clamp(1, 100000);
      final page = (_first ~/ capacity).clamp(0, pages - 1);
      final start = page * capacity;
      final shown = [
        for (final item in widget.items.skip(start).take(capacity))
          SizedBox(height: extent, child: item),
      ];
      return Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              primary: false,
              child: widget.joined
                  ? CardRows(children: shown)
                  : Column(children: shown),
            ),
          ),
          if (needsPages)
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton.outlined(
                    tooltip: 'Previous page',
                    onPressed: page == 0
                        ? null
                        : () => setState(() {
                            _first = (page - 1) * capacity;
                          }),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    '${page + 1} / $pages',
                    semanticsLabel: 'Page ${page + 1} of $pages',
                  ),
                  IconButton.outlined(
                    tooltip: 'Next page',
                    onPressed: page + 1 == pages
                        ? null
                        : () => setState(() {
                            _first = (page + 1) * capacity;
                          }),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
