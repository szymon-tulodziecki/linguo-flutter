import 'package:material_ui/material_ui.dart';

import '../theme/card_surface.dart';
import '../theme/eink_theme.dart';
import '../theme/surface_layout.dart';
import 'paged_items.dart';

class AdaptivePagedBody extends StatelessWidget {
  const AdaptivePagedBody({
    super.key,
    required this.header,
    required this.items,
    required this.itemExtent,
    this.pageKey,
    this.padding = const EdgeInsets.all(20),
    this.onRefresh,
    this.gridTileWidth,
    this.gridTileHeight = 260,
    this.joined = false,
  });

  final List<Widget> header;
  final List<Widget> items;
  final double itemExtent;
  final Key? pageKey;
  final EdgeInsets padding;
  final Future<void> Function()? onRefresh;
  final double? gridTileWidth;
  final double gridTileHeight;
  final bool joined;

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
                    joined: joined,
                  ),
                ),
            ],
          ),
        ),
      );
    }
    final Widget list = isTabletSurface(context) && gridTileWidth != null
        ? LayoutBuilder(
            builder: (context, constraints) => CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: padding,
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: header,
                        ),
                      ),
                      SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount:
                              ((constraints.maxWidth - padding.horizontal) /
                                      gridTileWidth!)
                                  .floor()
                                  .clamp(1, 4),
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 4,
                          mainAxisExtent:
                              gridTileHeight +
                              (MediaQuery.textScalerOf(context).scale(14) / 14 -
                                          1)
                                      .clamp(0, 2) *
                                  160,
                        ),
                        delegate: SliverChildListDelegate(items),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        : CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: padding.copyWith(bottom: 0),
                sliver: SliverList.list(children: header),
              ),
              SliverPadding(
                padding: padding.copyWith(top: 0),
                sliver: joined
                    ? SliverCardRows(children: items)
                    : SliverList.list(children: items),
              ),
            ],
          );
    return onRefresh == null
        ? list
        : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}
