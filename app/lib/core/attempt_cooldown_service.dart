import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Device-side fallback for the two-mistake / thirty-second retry rule.
/// The server remains authoritative for signed-in players.
class AttemptMistakeReceipt {
  const AttemptMistakeReceipt({required this.remainingSeconds, this.requestId, this.occurredAt});

  final int remainingSeconds;
  final String? requestId;
  final String? occurredAt;
}

class AttemptCooldownService {
  AttemptCooldownService._();
  static final AttemptCooldownService instance = AttemptCooldownService._();

  static const int maxMistakes = 2;
  static const Duration cooldown = Duration(seconds: 30);
  static const String _prefix = 'alabqari.attempt_guard.v1';
  static const String _outboxKey = 'alabqari.attempt_guard_outbox.v1';
  static const int _maxOutboxRows = 1000;
  static const int _maxSyncedHistoryRows = 200;
  static const Duration _retryBase = Duration(seconds: 5);
  static const Duration _retryCap = Duration(minutes: 15);
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  static Future<void> _tail = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() action) async {
    final previous = _tail;
    final release = Completer<void>();
    _tail = release.future;
    try {
      try { await previous; } catch (_) {}
      return await action();
    } finally {
      if (!release.isCompleted) release.complete();
    }
  }

  String _key(String playerId, String levelId) =>
      '$_prefix.${Uri.encodeComponent(playerId)}.${Uri.encodeComponent(levelId)}';

  Future<Map<String, dynamic>> _read(String playerId, String levelId) async {
    final raw = await _preferences.getString(_key(playerId, levelId));
    if (raw == null || raw.isEmpty) return {'mistakes': 0, 'until': null};
    try {
      final value = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return {
        'mistakes': ((value['mistakes'] as num?)?.toInt() ?? 0).clamp(0, 1),
        'until': DateTime.tryParse(value['until']?.toString() ?? ''),
      };
    } catch (_) {
      return {'mistakes': 0, 'until': null};
    }
  }

  Future<int> remainingSeconds({
    required String playerId,
    required String levelId,
  }) async {
    final state = await _read(playerId, levelId);
    final until = state['until'] as DateTime?;
    if (until == null) return 0;
    final remaining = until.difference(DateTime.now()).inMilliseconds;
    if (remaining <= 0) {
      await _preferences.remove(_key(playerId, levelId));
      return 0;
    }
    return (remaining / 1000).ceil();
  }

  /// Returns the number of seconds remaining. The first mistake only records
  /// progress; the second starts a 30-second lock for this level on this device.
  Future<int> _registerMistakeUnlocked({
    required String playerId,
    required String levelId,
  }) async {
    final key = _key(playerId, levelId);
    final remaining = await remainingSeconds(playerId: playerId, levelId: levelId);
    if (remaining > 0) return remaining;
    final state = await _read(playerId, levelId);
    final mistakes = ((state['mistakes'] as num?)?.toInt() ?? 0) + 1;
    if (mistakes < maxMistakes) {
      await _preferences.setString(key, jsonEncode({'mistakes': mistakes, 'until': null}));
      return 0;
    }
    final until = DateTime.now().add(cooldown);
    await _preferences.setString(key, jsonEncode({
      'mistakes': 0,
      'until': until.toUtc().toIso8601String(),
    }));
    return cooldown.inSeconds;
  }

  Future<int> registerMistake({
    required String playerId,
    required String levelId,
  }) => _serialize(() => _registerMistakeUnlocked(
        playerId: playerId,
        levelId: levelId,
      ));

  String _newRequestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<List<Map<String, dynamic>>> _readOutbox() async {
    final raw = await _preferences.getString(_outboxKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    } catch (_) {
      // Keep the gameplay guard operational even if an old queue is corrupt.
      return <Map<String, dynamic>>[];
    }
  }

  Future<void> _writeOutbox(List<Map<String, dynamic>> rows) =>
      _preferences.setString(_outboxKey, jsonEncode(rows));

  /// Registers a mistake locally and appends an idempotent event before any
  /// network request. The same request ID is reused until the server confirms it.
  Future<AttemptMistakeReceipt> registerMistakeWithReceipt({
    required String playerId,
    required String levelId,
  }) => _serialize(() async {
        final remaining = await remainingSeconds(playerId: playerId, levelId: levelId);
        if (remaining > 0) {
          return AttemptMistakeReceipt(remainingSeconds: remaining);
        }
        final requestId = _newRequestId();
        final occurredAt = DateTime.now().toUtc().toIso8601String();
        final rows = await _readOutbox();
        rows.add({
          'request_id': requestId,
          'player_id': playerId,
          'level_id': levelId,
          'created_at': occurredAt,
          'attempts': 0,
          'status': 'pending',
        });
        // Keep all pending operations; only prune terminal history when bounded.
        await _writeBoundedOutbox(rows);
        final seconds = await _registerMistakeUnlocked(
          playerId: playerId,
          levelId: levelId,
        );
        return AttemptMistakeReceipt(
          remainingSeconds: seconds,
          requestId: requestId,
          occurredAt: occurredAt,
        );
      });

  Future<List<Map<String, dynamic>>> eventsFor(String playerId) async {
    final rows = await _readOutbox();
    return rows.where((row) => row['player_id'] == playerId).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> pendingEventsFor(String playerId) async {
    final rows = await eventsFor(playerId);
    final now = DateTime.now().toUtc();
    final pending = rows.where((row) {
      if (row['status'] != 'pending') return false;
      final next = DateTime.tryParse(row['next_attempt_at']?.toString() ?? '');
      return next == null || !next.isAfter(now);
    }).toList()
      ..sort((a, b) => (a['created_at'] ?? '').toString().compareTo((b['created_at'] ?? '').toString()));
    return pending;
  }

  Future<void> _writeBoundedOutbox(List<Map<String, dynamic>> rows) async {
    final pending = rows.where((row) => row['status'] == 'pending').toList();
    final terminal = rows.where((row) => row['status'] != 'pending').toList();
    final keepTerminal = terminal.length > _maxSyncedHistoryRows
        ? terminal.sublist(terminal.length - _maxSyncedHistoryRows)
        : terminal;
    final bounded = <Map<String, dynamic>>[...keepTerminal, ...pending];
    if (bounded.length > _maxOutboxRows) {
      // Keep existing pending work rather than pruning a possibly billable event.
      throw StateError('offline_attempt_queue_full');
    }
    await _writeOutbox(bounded);
  }

  Future<void> markEventSynced(String requestId) => _serialize(() async {
        final rows = await _readOutbox();
        for (final row in rows) {
          if (row['request_id'] == requestId) {
            row['status'] = 'synced';
            row['synced_at'] = DateTime.now().toUtc().toIso8601String();
            row.remove('last_error');
            row.remove('next_attempt_at');
          }
        }
        await _writeBoundedOutbox(rows);
      });

  Future<void> markEventRetry(String requestId) => _serialize(() async {
        final rows = await _readOutbox();
        final now = DateTime.now().toUtc();
        for (final row in rows) {
          if (row['request_id'] == requestId) {
            final attempts = ((row['attempts'] as num?)?.toInt() ?? 0) + 1;
            row['attempts'] = attempts;
            row['last_attempt_at'] = now.toIso8601String();
            final exponent = (attempts - 1).clamp(0, 20).toInt();
            final delaySeconds = (_retryBase.inSeconds * (1 << exponent))
                .clamp(_retryBase.inSeconds, _retryCap.inSeconds)
                .toInt();
            row['next_attempt_at'] = now.add(Duration(seconds: delaySeconds)).toIso8601String();
          }
        }
        await _writeBoundedOutbox(rows);
      });

  Future<void> markEventFailed(String requestId, {String reason = 'permanent_error'}) =>
      _serialize(() async {
        final rows = await _readOutbox();
        for (final row in rows) {
          if (row['request_id'] == requestId) {
            row['status'] = 'failed';
            row['failed_at'] = DateTime.now().toUtc().toIso8601String();
            row['last_error'] = reason;
            row.remove('next_attempt_at');
          }
        }
        await _writeBoundedOutbox(rows);
      });

  Future<void> retryFailedEvent(String requestId) => _serialize(() async {
        final rows = await _readOutbox();
        for (final row in rows) {
          if (row['request_id'] == requestId && row['status'] == 'failed') {
            row['status'] = 'pending';
            row['attempts'] = 0;
            row['last_error'] = null;
            row['next_attempt_at'] = null;
          }
        }
        await _writeBoundedOutbox(rows);
      });

  Future<void> reset({required String playerId, required String levelId}) =>
      _preferences.remove(_key(playerId, levelId));
}
