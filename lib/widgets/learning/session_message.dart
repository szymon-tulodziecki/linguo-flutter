import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class SessionMessage extends StatelessWidget {
  const SessionMessage({
    super.key,
    required this.title,
    required this.message,
    this.completed = false,
  });
  final String title;
  final String message;
  final bool completed;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            completed ? Icons.task_alt : Icons.auto_stories_outlined,
            size: 56,
            color: coral,
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: bookFont, fontSize: 30),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: slate, height: 1.5),
          ),
          if (completed) ...[
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ],
      ),
    ),
  );
}
