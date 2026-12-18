import 'package:material_ui/material_ui.dart';

import '../data/review_algorithm.dart';
import '../services/study_preferences.dart';

class ReviewAlgorithmSetting extends StatelessWidget {
  const ReviewAlgorithmSetting({super.key, required this.preferences});
  final StudyPreferences preferences;

  @override
  Widget build(BuildContext context) {
    final sm2 = preferences.reviewAlgorithm == ReviewAlgorithm.sm2;
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.event_repeat),
      title: const Text('Classic scheduling (SM-2)'),
      subtitle: Text(
        sm2
            ? 'SM-2 plans reviews in Typing, Quiz and Flashcards.'
            : 'FSRS plans reviews in Typing, Quiz and Flashcards.',
      ),
      value: sm2,
      onChanged: (value) async {
        try {
          await preferences.setReviewAlgorithm(
            value ? ReviewAlgorithm.sm2 : ReviewAlgorithm.fsrs,
          );
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not save. Try again.')),
            );
          }
        }
      },
    );
  }
}
