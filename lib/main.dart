import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/linguo_app.dart';
import 'services/language_settings.dart';
import 'app/study_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LanguageSettings.load();
  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY']!,
  );

  final auth = Supabase.instance.client.auth;
  runApp(
    StreamBuilder<String?>(
      stream: auth.onAuthStateChange
          .map((event) => event.session?.user.id)
          .distinct(),
      initialData: auth.currentUser?.id,
      builder: (context, snapshot) => StudySession(
        key: ValueKey(snapshot.data),
        userId: snapshot.data,
        child: const LinguoApp(),
      ),
    ),
  );
}
