import 'package:flutter/material.dart';

import '../theme/eink_theme.dart';
import 'paged_items.dart';

/// Scrolling on LCD; a stationary header and whole-row pages on e-paper.
class AdaptivePagedBody extends StatelessWidget {
  const AdaptivePagedBody({
    super.key,
    required this.header,
    required this.items,
    required this.itemExtent,
    this.pageKey,
    this.padding = const EdgeInsets.all(20),
    this.onRefresh,
  });

  final List<Widget> header;
  final List<Widget> items;
  final double itemExtent;
  final Key? pageKey;
  final EdgeInsets padding;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (isEink(context)) {
      return Padding(
        padding: padding,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: items.isEmpty
                      ? constraints.maxHeight
                      : (constraints.maxHeight -
                                (52 +
                                        itemExtent *
                                            MediaQuery.textScalerOf(context)
                                                .scale(14)
                                                .clamp(14, 28) /
                                            14)
                                    .clamp(0, constraints.maxHeight * .75))
                            .clamp(0, constraints.maxHeight),
                ),
                // Accessibility fallback for an open keyboard / enlarged type.
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: header,
                  ),
                ),
              ),
              if (items.isNotEmpty)
                Expanded(
                  child: PagedItems(
                    key: pageKey,
                    items: items,
                    itemExtent: itemExtent,
                  ),
                ),
            ],
          ),
        ),
      );
    }
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: [...header, ...items],
    );
    return onRefresh == null
        ? list
        : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}
