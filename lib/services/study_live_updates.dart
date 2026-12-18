import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'study_account.dart';

const liveTables = ['profiles', 'words', 'reading_progress'];
const _tablesWithOwner = {'profiles'};

class StudyLiveUpdates {
  StudyLiveUpdates(
    this.account, {
    required this.onRefreshed,
    this.delay = const Duration(seconds: 1),
  });

  final StudyAccount account;
  final VoidCallback onRefreshed;
  final Duration delay;
  RealtimeChannel? _channel;
  Timer? _timer;
  bool _stopped = false;

  void start() {
    final client = account.client;
    final user = account.userId;
    if (client == null || user == null) return;
    final channel = client.channel('study:$user');
    for (final table in liveTables) {
      for (final event in [
        PostgresChangeEvent.insert,
        PostgresChangeEvent.update,
      ]) {
        channel.onPostgresChanges(
          event: event,
          schema: 'public',
          table: table,
          filter: _tablesWithOwner.contains(table)
              ? PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: 'user_id',
                  value: user,
                )
              : null,
          callback: (change) => changed(table, change.newRecord),
        );
      }
    }
    _channel = channel..subscribe();
  }

  void changed(String table, Map<String, dynamic> row) {
    if (_stopped || !account.isNews(table, row)) return;
    _timer?.cancel();
    _timer = Timer(delay, refresh);
  }

  Future<void> refresh() async {
    if (_stopped) return;
    try {
      await account.refresh();
    } catch (_) {
      return;
    }
    if (!_stopped) onRefreshed();
  }

  Future<void> stop() async {
    _stopped = true;
    _timer?.cancel();
    final channel = _channel;
    if (channel != null) await account.client?.removeChannel(channel);
  }
}
