import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart';

import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class SetWordColumns extends StatelessWidget {
  const SetWordColumns({
    super.key,
    required this.source,
    required this.translation,
  });
  final Widget source, translation;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Row(
      spacing: 16,
      children: [
        SizedBox(
          width: ((constraints.maxWidth - 16) / 2).clamp(0, 200).toDouble(),
          child: source,
        ),
        Expanded(child: translation),
      ],
    ),
  );
}

class SetWordRow extends StatefulWidget {
  const SetWordRow({
    super.key,
    required this.word,
    required this.onSave,
    required this.onRemove,
  });

  final CapturedWord word;
  final Future<void> Function(String) onSave;
  final Future<void> Function() onRemove;

  @override
  State<SetWordRow> createState() => _SetWordRowState();
}

class _SetWordRowState extends State<SetWordRow> {
  late final _controller = TextEditingController(text: widget.word.translation);
  final _focus = FocusNode();
  late String _submitted;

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
    widget.onSave(text).catchError((Object error) {
      if (!mounted || _submitted != text) return;
      _submitted = widget.word.translation ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save translation. Try again.')),
      );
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
      const CustomSemanticsAction(label: 'Remove from set'): widget.onRemove,
    },
    child: Dismissible(
      key: ValueKey(widget.word.identity),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 16),
        child: const Icon(
          Icons.remove_circle_outline,
          semanticLabel: 'Remove from set',
        ),
      ),
      confirmDismiss: (_) async {
        await widget.onRemove();
        // Membership changes only after storage succeeds; the parent removes the row.
        return false;
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: paperInk(context, rule))),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SetWordColumns(
            source: Text(widget.word.word),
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
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
