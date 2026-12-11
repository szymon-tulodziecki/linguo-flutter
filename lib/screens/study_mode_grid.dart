part of 'flashcards_tab.dart';

typedef _TileBuilder = Widget Function(StudyMode mode, {bool landscape});

class _ModeGrid extends StatelessWidget {
  const _ModeGrid({required this.tile});

  final _TileBuilder tile;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final minWidth = 190 * scale.clamp(1.0, 1.6);
      final gap = isEink(context) ? 8.0 : 14.0;
      if (width >= 3 * minWidth + 2 * gap) {
        return _row(StudyMode.values, gap);
      }
      final single = width < 2 * minWidth + gap;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: single
            ? [for (final mode in StudyMode.values) tile(mode, landscape: true)]
            : _pairs(isEink(context), gap),
      );
    },
  );

  List<Widget> _pairs(bool paper, double gap) {
    const modes = StudyMode.values;
    return [
      for (var i = 0; i < modes.length; i += 2)
        if (i + 1 < modes.length)
          _row([modes[i], modes[i + 1]], gap)
        else if (paper)
          tile(modes[i], landscape: true)
        else
          _row([modes[i]], gap),
    ];
  }

  Widget _row(List<StudyMode> row, double gap) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        for (final mode in row) Expanded(child: tile(mode)),
        if (row.length == 1) const Spacer(),
      ],
    ),
  );
}
