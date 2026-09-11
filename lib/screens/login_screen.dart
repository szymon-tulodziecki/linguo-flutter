import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../app/app_shell.dart';
import '../widgets/playful.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(text: 'szymon@linguo.app');
  final _password = TextEditingController(text: '••••••••');
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.auto_stories_outlined,
                    size: 48,
                    color: coral,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Linguo',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: bookFont,
                      fontSize: 40,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -1,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Read a little. Discover more.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      color: coral,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tap a word you don\'t know while you read.\nIt comes back until it sticks.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 36),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'E-mail',
                      prefixIcon: Icon(Icons.mail_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ChunkyButton(
                    label: _busy ? 'One moment…' : 'Sign in',
                    onPressed: _busy ? null : _enter,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy ? null : _enter,
                    child: const Text('Continue without an account'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Sign-in is a placeholder for now — accounts arrive with sync.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
