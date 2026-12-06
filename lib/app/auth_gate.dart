import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../services/auth_service.dart';
import 'app_shell.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.auth});

  final AppAuth auth;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _guest = false;

  Future<void> _signOut() async {
    if (_guest) {
      setState(() => _guest = false);
      return;
    }
    await widget.auth.signOut();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: widget.auth.signedInChanges,
    initialData: widget.auth.isSignedIn,
    builder: (context, snapshot) {
      if (_guest || snapshot.data == true) {
        return AppShell(onSignOut: _signOut);
      }
      return LoginScreen(
        auth: widget.auth,
        onContinueWithoutAccount: () => setState(() => _guest = true),
      );
    },
  );
}
