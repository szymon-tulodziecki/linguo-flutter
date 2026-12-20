import 'package:material_ui/material_ui.dart';

import '../../data/learning_path.dart';
import '../../utils/plural.dart';

const markLearnedRule =
    'Answer every word right on ${PathSet.recallGoal} different days to mark '
    'the set as learned.';

String setStatus(PathSet item) {
  final count = counted(item.words.length, 'word');
  if (item.set.learned) return '$count · learned';
  if (item.known) return '$count · known';
  return item.practised > 0 ? '$count · ${item.practised} practised' : count;
}

class SetStageAction extends StatelessWidget {
  const SetStageAction({
    super.key,
    required this.stage,
    required this.onLearn,
    required this.onPractise,
  });

  final SetStage stage;
  final VoidCallback? onLearn;
  final VoidCallback? onPractise;

  @override
  Widget build(BuildContext context) => switch (stage) {
    SetStage.current => _learning(context),
    SetStage.waiting => _learn(context, 'Learn', Icons.school_outlined),
    SetStage.learned => _learn(context, 'Learn again', Icons.replay_rounded),
    SetStage.untranslated => const SizedBox.shrink(),
  };

  Widget _learning(BuildContext context) => _hasRoom(context)
      ? FilledButton(
          onPressed: onPractise,
          style: FilledButton.styleFrom(
            padding: _padding,
            minimumSize: _size(context),
            fixedSize: _size(context),
          ),
          child: const Text('Learning'),
        )
      : IconButton.filled(
          tooltip: 'Learning',
          onPressed: onPractise,
          icon: const Icon(Icons.school),
        );

  Widget _learn(BuildContext context, String label, IconData icon) =>
      _hasRoom(context)
      ? OutlinedButton(
          onPressed: onLearn,
          style: OutlinedButton.styleFrom(
            padding: _padding,
            minimumSize: _size(context),
            fixedSize: stage == SetStage.waiting ? _size(context) : null,
          ),
          child: Text(label),
        )
      : IconButton.outlined(
          tooltip: label,
          onPressed: onLearn,
          icon: Icon(icon),
        );
}

const _padding = EdgeInsets.symmetric(horizontal: 12);

Size _size(BuildContext context) =>
    Size(MediaQuery.textScalerOf(context).scale(72) + _padding.horizontal, 48);

bool _hasRoom(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) <= 1.3;
