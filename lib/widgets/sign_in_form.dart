import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import 'playful.dart';

class SignInForm extends StatefulWidget {
  const SignInForm({super.key, required this.auth, required this.onCancel});

  final AppAuth auth;
  final VoidCallback onCancel;

  @override
  State<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<SignInForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy) return;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.signIn(email, _password.text);
    } on WrongCredentials {
      _fail('Wrong email or password.');
    } catch (_) {
      _fail('Could not sign in. Check your connection and try again.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final error = _error;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _email,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            autofillHints: const [AutofillHints.username],
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _password,
            enabled: !_busy,
            obscureText: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Password'),
            onSubmitted: (_) => _signIn(),
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
            ),
          ],
          const SizedBox(height: 24),
          ChunkyButton(
            label: _busy ? 'Signing in…' : 'Sign in',
            onPressed: _busy ? null : _signIn,
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: _busy ? null : widget.onCancel,
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }
}
