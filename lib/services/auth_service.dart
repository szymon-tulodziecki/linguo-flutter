import 'package:supabase_flutter/supabase_flutter.dart';

const authCallbackUrl = 'com.linguo.linguo://login-callback/';

abstract interface class AppAuth {
  bool get isSignedIn;

  Stream<bool> get signedInChanges;

  Future<void> signInWithMicrosoft();

  Future<void> signInAsGuest();

  Future<void> signOut();
}

class SupabaseAppAuth implements AppAuth {
  SupabaseAppAuth(this._client);

  final SupabaseClient _client;

  @override
  bool get isSignedIn => _client.auth.currentSession != null;

  @override
  Stream<bool> get signedInChanges => _client.auth.onAuthStateChange
      .map((state) => state.session != null)
      .distinct();

  @override
  Future<void> signInWithMicrosoft() async {
    final launched = await _client.auth.signInWithOAuth(
      OAuthProvider.azure,
      redirectTo: authCallbackUrl,
      scopes: 'email',
    );
    if (!launched) {
      throw const AuthException('Could not open Microsoft sign-in.');
    }
  }

  @override
  Future<void> signInAsGuest() async {
    await _client.auth.signInAnonymously();
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

final AppAuth appAuth = SupabaseAppAuth(Supabase.instance.client);
