import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

const _removeLabel = 'Remove from set';
const double _actionsWidth = 2 * kMinInteractiveDimension;

class SetWordColumns extends StatelessWidget {
  const SetWordColumns({
    super.key,
    required this.source,
    required this.translation,
    this.actions,
  });
  final Widget source, translation;
  final Widget? actions;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final tight = constraints.maxWidth < 360;
      return Padding(
        padding: EdgeInsetsDirectional.only(start: tight ? 8 : 16),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: source,
              ),
            ),
            SizedBox(width: tight ? 4 : 12),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: translation,
              ),
            ),
            SizedBox(width: _actionsWidth, child: actions),
          ],
        ),
      );
    },
  );
}

class SetWordRow extends StatefulWidget {
  const SetWordRow({
    super.key,
    required this.word,
    required this.onSave,
    required this.onRemove,
    required this.onDuplicate,
  });

  final CapturedWord word;
  final Future<void> Function(String) onSave;
  final Future<void> Function() onRemove;
  final VoidCallback onDuplicate;

  @override
  State<SetWordRow> createState() => _SetWordRowState();
}

class _SetWordRowState extends State<SetWordRow> {
  late final _controller = TextEditingController(text: widget.word.translation);
  final _focus = FocusNode();
  late String _submitted;
  ScaffoldMessengerState? _messenger;

  @override
  void initState() {
    super.initState();
    _submitted = _controller.text;
    _focus.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(SetWordRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus &&
        oldWidget.word.translation != widget.word.translation &&
        _controller.text == (oldWidget.word.translation ?? '')) {
      _submitted = widget.word.translation ?? '';
      _controller.text = _submitted;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  void _focusChanged() {
    if (!_focus.hasFocus) _commit();
  }

  void _commit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      _controller.text = _submitted;
      return;
    }
    if (text == _submitted) return;
    _submitted = text;
    final messenger = _messenger;
    widget.onSave(text).catchError((Object error) {
      if (mounted) {
        if (_submitted != text) return;
        _submitted = widget.word.translation ?? '';
      }
      if (messenger != null && messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Could not save the translation of “${widget.word.word}”.',
            ),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    _commit();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    customSemanticsActions: {
      const CustomSemanticsAction(label: _removeLabel): widget.onRemove,
    },
    child: Dismissible(
      key: ValueKey(widget.word.identity),
      direction: isEink(context)
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 16),
        child: const Icon(
          Icons.remove_circle_outline,
          semanticLabel: _removeLabel,
        ),
      ),
      confirmDismiss: (_) async {
        await widget.onRemove();
        return false;
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isEink(context) ? Colors.white : glassFill,
          border: Border(top: BorderSide(color: paperInk(context, rule))),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SetWordColumns(
            source: Text(
              widget.word.word,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: IconTheme.merge(
              data: IconThemeData(size: 20, color: paperInk(context, slate)),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Duplicate word',
                    icon: const Icon(Icons.copy_outlined),
                    onPressed: widget.onDuplicate,
                  ),
                  IconButton(
                    tooltip: _removeLabel,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: widget.onRemove,
                  ),
                ],
              ),
            ),
            translation: Semantics(
              label: 'Translation for ${widget.word.word}',
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                maxLines: null,
                textInputAction: TextInputAction.done,
                onEditingComplete: () {
                  _commit();
                  _focus.unfocus();
                },
                onTapOutside: (_) => _focus.unfocus(),
                decoration: InputDecoration(
                  hintText: 'Add translation',
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: paperInk(context, rule)),
                  ),
                  focusedBorder: const UnderlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
