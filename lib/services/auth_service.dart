import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/supabase/client.dart';

abstract interface class AppAuth {
  String? get userId;

  Stream<String?> get userChanges;

  Future<void> continueAsGuest();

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
  Future<void> continueAsGuest() => _client.auth.signInAnonymously();

  @override
  Future<void> signOut() => _client.auth.signOut();
}

final AppAuth appAuth = SupabaseAppAuth(supabase);
