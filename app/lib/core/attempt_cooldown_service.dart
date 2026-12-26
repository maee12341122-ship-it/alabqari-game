import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Device-side fallback for the two-mistake / thirty-second retry rule.
/// The server remains authoritative for signed-in players.
class AttemptCooldownService {
  AttemptCooldownService._();
  static final AttemptCooldownService instance = AttemptCooldownService._();

  static const int maxMistakes = 2;
  static const Duration cooldown = Duration(seconds: 30);
  static const String _prefix = 'alabqari.attempt_guard.v1';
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
  Future<int> registerMistake({
    required String playerId,
    required String levelId,
  }) => _serialize(() async {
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
        await _preferences.setString(key, jsonEncode({'mistakes': 0, 'until': until.toUtc().toIso8601String()}));
        return cooldown.inSeconds;
      });

  Future<void> reset({required String playerId, required String levelId}) =>
      _preferences.remove(_key(playerId, levelId));
}
