import 'package:flutter/material.dart';

import '../../data/captured_word.dart';
import '../app_popup_menu.dart';

class SetWordRow extends StatefulWidget {
  const SetWordRow({
    super.key,
    required this.word,
    required this.onSave,
    required this.onRemove,
  });

  final CapturedWord word;
  final Future<void> Function(String) onSave;
  final VoidCallback onRemove;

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
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Expanded(child: Text(widget.word.word)),
      Expanded(
        child: Semantics(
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
            decoration: const InputDecoration(
              hintText: 'Add translation',
              border: UnderlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
      ),
      AppPopupMenu(
        tooltip: 'Options for ${widget.word.word}',
        heading: 'WORD',
        icon: Icons.more_horiz,
        actions: [
          AppMenuAction(
            icon: Icons.remove_circle_outline,
            label: 'Remove from set',
            onPressed: widget.onRemove,
          ),
        ],
      ),
    ],
  );
}
