import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class RemovedWordRow extends StatelessWidget {
  const RemovedWordRow({super.key, required this.word, required this.onUndo});

  final CapturedWord word;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: paperInk(context, rule))),
    ),
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                'Removed “${word.word}”',
                style: TextStyle(color: paperInk(context, slate)),
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onUndo,
            child: const Text('Undo'),
          ),
        ],
      ),
    ),
  );
}
