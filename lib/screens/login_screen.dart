import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../services/auth_service.dart';
import '../widgets/playful.dart';
import '../widgets/brand_mark.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.auth});

  final AppAuth? auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _attempt(Future<void> Function() signIn, String failure) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await signIn();
    } catch (_) {
      if (mounted) setState(() => _error = failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  AppAuth get _auth => widget.auth ?? appAuth;

  Future<void> _enter() => _attempt(
    _auth.signInWithMicrosoft,
    'Microsoft sign-in failed. Please try again.',
  );

  Future<void> _continueAsGuest() => _attempt(
    _auth.continueAsGuest,
    'Could not start a guest account. Check your connection.',
  );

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
                  const Center(child: BrandMark(size: 96)),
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
                  Text(
                    'Read a little. Discover more.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                      color: isEink(context) ? Colors.black : coral,
                    ),
                  ),
                  const SizedBox(height: 36),
                  if (_error != null) ...[
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.error),
                    ),
                    const SizedBox(height: 16),
                  ],
                  ChunkyButton(
                    label: _busy
                        ? 'Opening Microsoft…'
                        : 'Continue with Microsoft',
                    onPressed: _busy ? null : _enter,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    style: ButtonStyle(
                      overlayColor: WidgetStateProperty.fromMap({
                        WidgetState.focused | WidgetState.pressed: null,
                        WidgetState.hovered: Colors.transparent,
                      }),
                    ),
                    onPressed: _busy ? null : _continueAsGuest,
                    child: const Text('Continue without an account'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Secure sign-in by Microsoft.',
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
