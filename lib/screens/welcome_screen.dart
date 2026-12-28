import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../services/auth_service.dart';
import '../widgets/playful.dart';
import '../widgets/brand_mark.dart';
import '../widgets/sign_in_form.dart';

class _MarkedQuote extends StatelessWidget {
  const _MarkedQuote();

  @override
  Widget build(BuildContext context) {
    final style = bookTextStyle(context).copyWith(
      fontSize: 21,
      height: 1.5,
      fontStyle: FontStyle.italic,
      color: Theme.of(context).colorScheme.onSurface,
    );
    return Column(
      children: [
        Text.rich(
          TextSpan(
            style: style,
            children: [
              const TextSpan(text: '“The limits of my '),
              TextSpan(
                text: 'language',
                style: style.copyWith(
                  fontStyle: FontStyle.normal,
                  fontWeight: FontWeight.w600,
                  backgroundColor: wordMarkColor(context),
                  decoration: isEink(context) ? TextDecoration.underline : null,
                ),
              ),
              const TextSpan(text: ' mean the limits of my world.”'),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          'Ludwig Wittgenstein',
          style: labelStyle(context)
              .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.auth});

  final AppAuth? auth;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _busy = false;
  bool _signingIn = false;
  String? _error;

  void _showSignIn(bool shown) => setState(() {
    _signingIn = shown;
    _error = null;
  });

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await (widget.auth ?? appAuth).continueAsGuest();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not get started. Check your connection.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eink = isEink(context);

    return PopScope(
      canPop: !_signingIn,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _showSignIn(false);
      },
      child: Scaffold(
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
                        color: eink ? Colors.black : coral,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const _MarkedQuote(),
                    const SizedBox(height: 36),
                    if (_signingIn)
                      SignInForm(
                        auth: widget.auth ?? appAuth,
                        onCancel: () => _showSignIn(false),
                      )
                    else
                      ..._guestStart(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _guestStart(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return [
      if (_error != null) ...[
        Text(
          _error!,
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.error),
        ),
        const SizedBox(height: 16),
      ],
      ChunkyButton(
        label: _busy ? 'Getting your shelf ready…' : 'Start reading',
        onPressed: _busy ? null : _start,
      ),
      const SizedBox(height: 14),
      Text(
        'No sign-up, no password. Free and open source.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: isEink(context) ? 14 : 13,
          color: scheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 14),
      TextButton(
        onPressed: _busy ? null : () => _showSignIn(true),
        child: const Text('I have an account'),
      ),
    ];
  }
}
