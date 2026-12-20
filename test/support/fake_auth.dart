import 'dart:async';

import 'package:linguo/services/auth_service.dart';

class FakeAuth implements AppAuth {
  final _changes = StreamController<String?>.broadcast();
  @override
  String? userId;
  @override
  bool isGuest = true;
  int guestCalls = 0;
  bool failGuest = false;
  Exception? signInError;
  (String, String)? credentials;
  int signOutCalls = 0;

  @override
  Stream<String?> get userChanges => _changes.stream;

  @override
  Future<void> continueAsGuest() async {
    guestCalls++;
    if (failGuest) throw StateError('offline');
    _enter('guest');
  }

  @override
  Future<void> signIn(String email, String password) async {
    credentials = (email, password);
    final error = signInError;
    if (error != null) throw error;
    isGuest = false;
    _enter('reader');
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    userId = null;
    isGuest = true;
    _changes.add(null);
  }

  void _enter(String id) {
    userId = id;
    _changes.add(id);
  }

  Future<void> close() => _changes.close();
}
