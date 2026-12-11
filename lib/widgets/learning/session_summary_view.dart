import 'package:material_ui/material_ui.dart';

import '../../data/session_summary.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../adaptive_paged_body.dart';

class SessionSummaryView extends StatelessWidget {
  const SessionSummaryView({
    super.key,
    required this.summary,
    required this.onPractiseAgain,
    this.fromSets = false,
  });

  final SessionSummary summary;
  final VoidCallback onPractiseAgain;
  final bool fromSets;

  @override
  Widget build(BuildContext context) {
    final quiet = TextStyle(color: paperInk(context, slate));
    final next = summary.nextReviews(DateTime.now());
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AdaptivePagedBody(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                  itemExtent: 80,
                  header: [
                    Text('Set complete', style: quiet),
                    Text(
                      summary.headline,
                      style: TextStyle(
                        fontFamily: bookFont,
                        fontSize: 30,
                        color: paperInk(context, ink),
                      ),
                    ),
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          for (final (label, value) in summary.stats)
                            Expanded(
                              child: _Stat(label: label, value: value),
                            ),
                        ],
                      ),
                    ),
                    if (next != null) ...[
                      const SizedBox(height: 12),
                      Text('Next reviews: $next', style: quiet),
                    ],
                    if (summary.missed.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Words to look at',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ],
                  items: [
                    for (final word in summary.missed) _MissedRow(word: word),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    if (summary.practiseAgain.isNotEmpty)
                      FilledButton(
                        onPressed: onPractiseAgain,
                        child: const Text('Practise these again'),
                      ),
                    Row(
                      spacing: 8,
                      children: [
                        if (fromSets)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Back to sets'),
                            ),
                          ),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => fromSets
                                ? Navigator.popUntil(
                                    context,
                                    (route) => route.isFirst,
                                  )
                                : Navigator.pop(context),
                            child: const Text('Done'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: isEink(context) ? Colors.white : glassFill,
        border: Border.all(color: paperInk(context, rule)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: paperInk(context, slate)),
          ),
        ],
      ),
    ),
  );
}

class _MissedRow extends StatelessWidget {
  const _MissedRow({required this.word});

  final MissedWord word;

  List<Widget> _lines(BuildContext context, {required bool clip}) {
    Widget line(String text, TextStyle style) => Text(
      text,
      maxLines: clip ? 1 : null,
      overflow: clip ? TextOverflow.ellipsis : null,
      style: style,
    );
    final quiet = TextStyle(fontSize: 13, color: paperInk(context, slate));
    return [
      line(word.answer, const TextStyle(fontWeight: FontWeight.w700)),
      line(word.prompt, quiet),
      line(
        word.given.isEmpty
            ? 'Didn’t know'
            : 'Your answer: ${word.given.join(', ')}',
        quiet,
      ),
    ];
  }

  void _showAll(BuildContext context) => showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: _lines(context, clip: false),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final paged = isEink(context);
    return InkWell(
      onTap: paged ? () => _showAll(context) : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: paperInk(context, rule))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: _lines(context, clip: paged),
        ),
      ),
    );
  }
}
