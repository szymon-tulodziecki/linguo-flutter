part of 'flashcards_tab.dart';

typedef _TileBuilder = Widget Function(StudyMode mode, {bool landscape});

class _ModeGrid extends StatelessWidget {
  const _ModeGrid({required this.tile});

  static const _gap = 14.0;

  final _TileBuilder tile;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final minWidth = 190 * scale.clamp(1.0, 1.6);
      if (constraints.maxWidth < 3 * minWidth + 2 * _gap) {
        return CardRows(
          children: [
            for (final mode in StudyMode.values) tile(mode, landscape: true),
          ],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            for (final mode in StudyMode.values) Expanded(child: tile(mode)),
          ],
        ),
      );
    },
  );
}
