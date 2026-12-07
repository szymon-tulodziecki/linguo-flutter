import 'dart:async';

import 'package:linguo/services/auth_service.dart';

class FakeAuth implements AppAuth {
  final _changes = StreamController<String?>.broadcast();
  @override
  String? userId;
  @override
  bool isGuest = false;
  int signInCalls = 0;
  int guestCalls = 0;
  int signOutCalls = 0;

  @override
  Stream<String?> get userChanges => _changes.stream;

  @override
  Future<void> continueAsGuest() async {
    guestCalls++;
    isGuest = true;
    _enter('guest');
  }

  @override
  Future<void> signInWithMicrosoft() async {
    signInCalls++;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    userId = null;
    _changes.add(null);
  }

  void completeSignIn() {
    isGuest = false;
    _enter('member');
  }

  void _enter(String id) {
    userId = id;
    _changes.add(id);
  }

  Future<void> close() => _changes.close();
}
