import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/supabase/client.dart';

class WrongCredentials implements Exception {
  const WrongCredentials();
}

abstract interface class AppAuth {
  String? get userId;

  bool get isGuest;

  Stream<String?> get userChanges;

  Future<void> continueAsGuest();

  Future<void> signIn(String email, String password);

  Future<void> signOut();
}

class SupabaseAppAuth implements AppAuth {
  SupabaseAppAuth(this._client);

  final SupabaseClient _client;

  @override
  String? get userId => _client.auth.currentUser?.id;

  @override
  bool get isGuest => _client.auth.currentUser?.isAnonymous ?? true;

  @override
  Stream<String?> get userChanges => _client.auth.onAuthStateChange
      .map((state) => state.session?.user.id)
      .distinct();

  @override
  Future<void> continueAsGuest() => _client.auth.signInAnonymously();

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (error) {
      if (error.code == 'invalid_credentials') throw const WrongCredentials();
      rethrow;
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

final AppAuth appAuth = SupabaseAppAuth(supabase);
