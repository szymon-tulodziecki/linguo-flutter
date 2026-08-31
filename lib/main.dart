import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/home_screen.dart';
import 'screens/reader_screen.dart';
import 'theme/linguo_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY']!,
  );

  runApp(const LinguoApp());
}

class LinguoApp extends StatelessWidget {
  const LinguoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Linguo',
      debugShowCheckedModeBanner: false,
      theme: buildLinguoTheme(),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeScreen(),
        '/reader': (context) => const ReaderScreen(),
      },
    );
  }
}
