import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../services/typing_session.dart';
import '../services/word_service.dart';
import '../widgets/learning/session_message.dart';
import '../widgets/learning/typing_prompt.dart';

class TypingReviewScreen extends StatefulWidget {
  const TypingReviewScreen({
    super.key,
    this.loadDue,
    this.saveReview,
    this.title,
  });
  final Future<List<CapturedWord>> Function()? loadDue;
  final Future<void> Function(CapturedWord)? saveReview;
  final String? title;

  @override
  State<TypingReviewScreen> createState() => _TypingReviewScreenState();
}

class _TypingReviewScreenState extends State<TypingReviewScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  TypingSession? _session;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final words = await (widget.loadDue ?? WordService.due)();
      if (mounted) {
        setState(
          () => _session = TypingSession(
            words,
            save: widget.saveReview ?? WordService.update,
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final session = _session!;
    if (session.saving) return;
    if (session.correct != null) {
      setState(() {
        session.next();
        _input.clear();
      });
      if (session.finished) {
        _focus.unfocus();
      } else {
        _focus.requestFocus();
      }
      return;
    }
    final saving = session.submit(_input.text);
    setState(() {});
    try {
      await saving;
      if (mounted) {
        setState(() {});
        HapticFeedback.lightImpact();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Type it out'),
        bottom: session == null || session.total == 0
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: session.completed / session.total,
                  minHeight: 4,
                ),
              ),
      ),
      body: _loadFailed
          ? const SessionMessage(
              title: 'Could not load words',
              message: 'Go back and try opening this set again.',
            )
          : session == null
          ? const Center(child: CircularProgressIndicator())
          : session.current == null
          ? SessionMessage(
              title: session.finished ? 'Set complete' : 'Nothing due',
              message: session.finished
                  ? 'All ${session.total} words typed correctly. Your next reviews are scheduled on this device with FSRS.'
                  : 'Catch new words while you read, or practise a full set.',
              completed: session.finished,
            )
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '${session.completed} / ${session.total} words learned',
                              ),
                              const SizedBox(height: 28),
                              TypingPrompt(
                                word: session.current!,
                                input: _input,
                                focus: _focus,
                                correct: session.correct,
                                busy: session.saving,
                                onSubmit: _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                        child: FilledButton(
                          onPressed: session.saving ? null : _submit,
                          child: Text(
                            session.saving
                                ? 'Saving…'
                                : session.correct == null
                                ? 'Check'
                                : 'Next',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
