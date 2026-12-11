import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/linguo_app.dart';
import 'app/study_session.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY']!,
  );

  runApp(
    StreamBuilder<String?>(
      stream: appAuth.userChanges,
      initialData: appAuth.userId,
      builder: (context, snapshot) => StudySession(
        key: ValueKey(snapshot.data),
        userId: snapshot.data,
        child: const LinguoApp(),
      ),
    ),
  );
}
