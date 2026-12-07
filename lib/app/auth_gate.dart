import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../services/auth_service.dart';
import 'app_shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth});

  final AppAuth auth;

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
    stream: auth.userChanges,
    initialData: auth.userId,
    builder: (context, snapshot) {
      if (snapshot.data != null) {
        return AppShell(
          guest: auth.isGuest,
          onSignOut: auth.signOut,
          onKeepAccount: auth.signInWithMicrosoft,
        );
      }
      return LoginScreen(auth: auth);
    },
  );
}
