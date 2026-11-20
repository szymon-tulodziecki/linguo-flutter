import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../services/auth_service.dart';
import '../widgets/playful.dart';
import '../widgets/brand_mark.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.auth, this.onContinueWithoutAccount});

  final AppAuth? auth;
  final VoidCallback? onContinueWithoutAccount;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _enter() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await (widget.auth ?? appAuth).signInWithMicrosoft();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Microsoft sign-in failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
                  const SizedBox(height: 6),
                  Text(
                    'Catch unfamiliar words as you read.\nThey come back until they stick.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      color: scheme.onSurfaceVariant,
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
                    onPressed: _busy ? null : widget.onContinueWithoutAccount,
                    child: const Text('Continue without an account'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Microsoft verifies your identity. Your password is never shared with Linguo.',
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
