import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/supabase/client.dart';

const authCallbackUrl = 'com.linguo.linguo://login-callback/';

abstract interface class AppAuth {
  String? get userId;

  Stream<String?> get userChanges;

  bool get isGuest;

  Future<void> continueAsGuest();

  Future<void> signInWithMicrosoft();

  Future<void> signOut();
}

class SupabaseAppAuth implements AppAuth {
  SupabaseAppAuth(this._client);

  final SupabaseClient _client;

  @override
  String? get userId => _client.auth.currentUser?.id;

  @override
  Stream<String?> get userChanges => _client.auth.onAuthStateChange
      .map((state) => state.session?.user.id)
      .distinct();

  @override
  bool get isGuest => _client.auth.currentUser?.isAnonymous ?? false;

  @override
  Future<void> continueAsGuest() => _client.auth.signInAnonymously();

  /// Linking keeps the guest's user id, so their study data stays theirs.
  @override
  Future<void> signInWithMicrosoft() async {
    final launched = isGuest
        ? await _client.auth.linkIdentity(
            OAuthProvider.azure,
            redirectTo: authCallbackUrl,
            scopes: 'email',
          )
        : await _client.auth.signInWithOAuth(
            OAuthProvider.azure,
            redirectTo: authCallbackUrl,
            scopes: 'email',
          );
    if (!launched) {
      throw const AuthException('Could not open Microsoft sign-in.');
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

final AppAuth appAuth = SupabaseAppAuth(supabase);
