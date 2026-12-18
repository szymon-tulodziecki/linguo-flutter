import 'package:material_ui/material_ui.dart';

import '../data/review_algorithm.dart';
import '../services/study_preferences.dart';
import 'setting_switch.dart';

class ReviewAlgorithmSetting extends StatelessWidget {
  const ReviewAlgorithmSetting({super.key, required this.preferences});
  final StudyPreferences preferences;

  @override
  Widget build(BuildContext context) {
    final sm2 = preferences.reviewAlgorithm == ReviewAlgorithm.sm2;
    return SettingSwitch(
      icon: Icons.event_repeat,
      title: 'Classic scheduling (SM-2)',
      subtitle: sm2
          ? 'SM-2 plans reviews in Typing, Quiz and Flashcards.'
          : 'FSRS plans reviews in Typing, Quiz and Flashcards.',
      value: sm2,
      save: (value) => preferences.setReviewAlgorithm(
        value ? ReviewAlgorithm.sm2 : ReviewAlgorithm.fsrs,
      ),
    );
  }
}
