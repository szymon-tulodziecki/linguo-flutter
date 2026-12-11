import 'dart:async';

import 'package:linguo/services/auth_service.dart';

class FakeAuth implements AppAuth {
  final _changes = StreamController<String?>.broadcast();
  @override
  String? userId;
  int guestCalls = 0;
  bool failGuest = false;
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
  Future<void> signOut() async {
    signOutCalls++;
    userId = null;
    _changes.add(null);
  }

  void _enter(String id) {
    userId = id;
    _changes.add(id);
  }

  Future<void> close() => _changes.close();
}
