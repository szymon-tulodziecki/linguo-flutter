import 'package:material_ui/material_ui.dart';

import '../../data/session_summary.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../adaptive_paged_body.dart';

part 'session_summary_parts.dart';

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
                  itemExtent: 92,
                  header: [
                    _ScoreCard(summary: summary),
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          for (final (index, (label, value))
                              in summary.stats.indexed)
                            Expanded(
                              child: _Stat(
                                label: label,
                                value: value,
                                accent: _accents[index % _accents.length],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (next != null) ...[
                      const SizedBox(height: 12),
                      _NextReviews(text: next),
                    ],
                    if (summary.missed.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        'WORDS TO LOOK AT',
                        style: TextStyle(
                          fontFamily: 'IBMPlexMono',
                          fontSize: 11,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w700,
                          color: paperInk(context, slate),
                        ),
                      ),
                      const SizedBox(height: 8),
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
