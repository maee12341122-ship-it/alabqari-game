import 'dart:async';
import 'dart:convert';

import 'local_game_database.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

class HintWalletSnapshot {
  const HintWalletSnapshot({required this.hearts, this.nextHeartAt});

  final int hearts;
  final DateTime? nextHeartAt;
}

/// Account-scoped hint wallet. The server is authoritative whenever connected;
/// local reservations keep bundled stages playable during a network outage.
/// First-hint unlocks are idempotent per level and are reconciled on reconnect.
class HintHeartService {
  HintHeartService._();

  static final HintHeartService instance = HintHeartService._();

  static const int maxHearts = 5;
  static const Duration heartInterval = Duration(minutes: 30);
  static const String _prefix = 'alabqari.hints.v1';

  final LocalGameKeyValueStore _preferences = LocalGameKeyValueStore.instance;
  static Future<void> _operationTail = Future<void>.value();

  SupabaseClient? get _client {
    if (!AppConfig.supabaseConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String _scope(String? playerId) =>
      playerId == null || playerId.trim().isEmpty ? 'guest' : playerId.trim();
  String _key(String scope, String name) => '$_prefix.$scope.$name';

  Future<T> _serialize<T>(Future<T> Function() action) async {
    final previous = _operationTail;
    final release = Completer<void>();
    _operationTail = release.future;
    try {
      try {
        await previous;
      } catch (_) {
        // A failed previous operation must not block future wallet operations.
      }
      return await action();
    } finally {
      if (!release.isCompleted) release.complete();
    }
  }

  DateTime? _date(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
  }

  Future<HintWalletSnapshot> _readWallet(String scope) async {
    final raw = await _preferences.getString(_key(scope, 'wallet'));
    var hearts = maxHearts;
    DateTime? nextHeartAt;
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        hearts = ((data['hearts'] as num?)?.toInt() ?? maxHearts)
            .clamp(0, maxHearts)
            .toInt();
        nextHeartAt = _date(data['nextHeartAt']);
      } on FormatException {
        hearts = maxHearts;
      } on TypeError {
        hearts = maxHearts;
      }
    }

    final now = DateTime.now();
    if (hearts < maxHearts && nextHeartAt != null && !now.isBefore(nextHeartAt)) {
      final elapsedSeconds = now.difference(nextHeartAt).inSeconds;
      final gained = 1 + (elapsedSeconds ~/ heartInterval.inSeconds);
      hearts = (hearts + gained).clamp(0, maxHearts).toInt();
      nextHeartAt = hearts == maxHearts
          ? null
          : nextHeartAt.add(heartInterval * gained);
    }
    if (hearts == maxHearts) nextHeartAt = null;
    if (hearts < maxHearts && nextHeartAt == null) {
      // Repair old/incomplete local wallet data without granting extra hearts.
      nextHeartAt = now.add(heartInterval);
    }

    final snapshot = HintWalletSnapshot(hearts: hearts, nextHeartAt: nextHeartAt);
    await _writeWallet(scope, snapshot);
    return snapshot;
  }

  Future<void> _writeWallet(String scope, HintWalletSnapshot wallet) =>
      _preferences.setString(
        _key(scope, 'wallet'),
        jsonEncode({
          'hearts': wallet.hearts.clamp(0, maxHearts),
          'nextHeartAt': wallet.nextHeartAt?.toUtc().toIso8601String(),
        }),
      );

  Future<HintWalletSnapshot> wallet({String? playerId}) async {
    final scope = _scope(playerId);
    return _serialize(() async {
      final local = await _readWallet(scope);
      final client = _client;
      if (playerId == null || client == null || client.auth.currentUser == null) {
        return local;
      }

      final pending = await _pending(scope);
      if (pending.isNotEmpty) return local;
      try {
        final raw = await client.rpc(
          'get_hint_wallet_secure',
          params: {'p_player_id': playerId},
        ).timeout(const Duration(seconds: 3));
        final data = raw is Map
            ? Map<String, dynamic>.from(raw)
            : <String, dynamic>{};
        if (data['ok'] != true) return local;
        final remote = HintWalletSnapshot(
          hearts: ((data['hearts'] as num?)?.toInt() ?? maxHearts)
              .clamp(0, maxHearts)
              .toInt(),
          nextHeartAt: _date(data['next_heart_at']),
        );
        await _writeWallet(scope, remote);
        return remote;
      } catch (_) {
        return local;
      }
    });
  }

  Future<Set<String>> _unlocked(String scope, String name) async =>
      (await _preferences.getStringList(_key(scope, name)) ?? const <String>[])
          .toSet();

  Future<bool> hasFirstHint(String levelId, {String? playerId}) async {
    final id = levelId.trim();
    if (id.isEmpty) return false;
    return (await _unlocked(_scope(playerId), 'first')).contains(id);
  }

  Future<bool> hasSecondHint(String levelId, {String? playerId}) async {
    final id = levelId.trim();
    if (id.isEmpty) return false;
    return (await _unlocked(_scope(playerId), 'second')).contains(id);
  }

  Future<void> _addUnlock(String scope, String name, String levelId) async {
    final values = await _unlocked(scope, name);
    values.add(levelId);
    await _preferences.setStringList(
      _key(scope, name),
      values.toList()..sort(),
    );
  }

  Future<List<String>> _pending(String scope) async =>
      await _preferences.getStringList(_key(scope, 'pending_first')) ?? <String>[];

  String _retryAfterKey(String scope, String levelId) =>
      _key(scope, 'retry_after_${Uri.encodeComponent(levelId)}');

  Future<void> _queuePending(String scope, String levelId) async {
    final pending = await _pending(scope);
    if (pending.contains(levelId)) return;
    pending.add(levelId);
    pending.sort();
    await _preferences.setStringList(_key(scope, 'pending_first'), pending);
  }

  Future<void> _removePending(String scope, String levelId) async {
    final pending = await _pending(scope);
    pending.remove(levelId);
    await _preferences.setStringList(_key(scope, 'pending_first'), pending);
  }

  /// Removes local hint-wallet and hint-entitlement caches for a deleted account.
  Future<void> clearPlayerData({
    required String playerId,
    Iterable<String> levelIds = const <String>[],
  }) async {
    final scope = playerId.trim();
    if (scope.isEmpty || scope == 'guest') return;
    await _serialize(() async {
      for (final name in const ['wallet', 'first', 'second', 'pending_first']) {
        await _preferences.remove(_key(scope, name));
      }
      for (final levelId in levelIds) {
        final id = levelId.trim();
        if (id.isNotEmpty) {
          await _preferences.remove(_retryAfterKey(scope, id));
        }
      }
    });
  }

  /// Uses the server transaction when online, otherwise reserves one local
  /// heart. Reopening the same level never consumes another heart.
  Future<bool> unlockFirstHint({
    required String levelId,
    String? playerId,
  }) {
    final id = levelId.trim();
    final scope = _scope(playerId);
    return _serialize(() async {
      if (id.isEmpty) return false;
      if ((await _unlocked(scope, 'first')).contains(id)) return true;

      final client = _client;
      if (playerId != null &&
          client != null &&
          client.auth.currentUser != null) {
        try {
          final raw = await client.rpc(
            'unlock_first_hint_heart_secure',
            params: {'p_player_id': playerId, 'p_level_id': id},
          ).timeout(const Duration(seconds: 3));
          final data = raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{};
          if (data['ok'] == true) {
            await _addUnlock(scope, 'first', id);
            await _writeWallet(scope, HintWalletSnapshot(
              hearts: ((data['hearts'] as num?)?.toInt() ?? maxHearts)
                  .clamp(0, maxHearts)
                  .toInt(),
              nextHeartAt: _date(data['next_heart_at']),
            ));
            await _removePending(scope, id);
            return true;
          }
          if (data['code'] == 'no_hearts') {
            await _writeWallet(scope, HintWalletSnapshot(
              hearts: ((data['hearts'] as num?)?.toInt() ?? 0)
                  .clamp(0, maxHearts)
                  .toInt(),
              nextHeartAt: _date(data['next_heart_at']),
            ));
            return false;
          }
          if (data['code'] != 'level_not_found') return false;
          // Bundled stages can still use the local wallet if they are not yet
          // present in the currently published cloud catalogue.
        } catch (_) {
          // A timed-out request may already have committed. The queued retry is
          // idempotent and will reconcile without charging a second heart.
        }
      }

      final wallet = await _readWallet(scope);
      if (wallet.hearts <= 0) return false;
      final nextHeartAt = wallet.hearts == maxHearts
          ? DateTime.now().add(heartInterval)
          : wallet.nextHeartAt;
      final updated = HintWalletSnapshot(
        hearts: wallet.hearts - 1,
        nextHeartAt: nextHeartAt,
      );
      await _writeWallet(scope, updated);
      await _addUnlock(scope, 'first', id);
      if (playerId != null && AppConfig.supabaseConfigured) {
        await _queuePending(scope, id);
      }
      return true;
    });
  }

  /// Unlocks the second hint after the first hint. The server validates that
  /// the signed-in account owns the single active player profile. Offline play
  /// remains available by storing the entitlement locally for this device.
  Future<String?> approveSecondHint({
    required String levelId,
    String? playerId,
  }) async {
    final id = levelId.trim();
    final owner = playerId?.trim();
    if (id.isEmpty) return null;
    final scope = _scope(owner);
    if ((await _unlocked(scope, 'first')).contains(id) == false) return null;
    if ((await _unlocked(scope, 'second')).contains(id)) return '';

    final client = _client;
    if (owner != null && owner.isNotEmpty && client != null && client.auth.currentUser != null) {
      try {
        final raw = await client.rpc(
          'approve_second_hint_secure',
          params: {'p_player_id': owner, 'p_level_id': id},
        ).timeout(const Duration(seconds: 4));
        final data = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
        if (data['ok'] != true) return null;
        await _serialize(() => _addUnlock(scope, 'second', id));
        return data['hint_text']?.toString() ?? '';
      } catch (_) {
        // A temporary network outage must not block local puzzle help.
      }
    }

    await _serialize(() => _addUnlock(scope, 'second', id));
    return '';
  }

  /// Retries locally reserved hearts when the account reconnects.
  /// Server replays are safe because the unlock row has a unique key.
  Future<void> syncPendingHints({required String playerId}) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null || playerId.trim().isEmpty) return;
    final scope = _scope(playerId);
    await _serialize(() async {
      final queued = await _pending(scope);
      for (final levelId in queued) {
        final retryRaw = await _preferences.getString(_retryAfterKey(scope, levelId));
        final retryAfter = _date(retryRaw);
        if (retryAfter != null && DateTime.now().isBefore(retryAfter)) continue;
        try {
          final raw = await client.rpc(
            'unlock_first_hint_heart_secure',
            params: {'p_player_id': playerId, 'p_level_id': levelId},
          ).timeout(const Duration(seconds: 3));
          final data = raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{};
          if (data['ok'] == true) {
            await _writeWallet(scope, HintWalletSnapshot(
              hearts: ((data['hearts'] as num?)?.toInt() ?? maxHearts)
                  .clamp(0, maxHearts)
                  .toInt(),
              nextHeartAt: _date(data['next_heart_at']),
            ));
            await _removePending(scope, levelId);
            await _preferences.remove(_retryAfterKey(scope, levelId));
          } else if (data['code'] == 'level_not_found') {
            await _removePending(scope, levelId);
            await _preferences.remove(_retryAfterKey(scope, levelId));
          } else if (data['code'] == 'no_hearts') {
            final serverNextHeart = _date(data['next_heart_at']);
            final retryAt = (serverNextHeart ?? DateTime.now().add(heartInterval))
                .add(const Duration(seconds: 3));
            await _preferences.setString(
              _retryAfterKey(scope, levelId),
              retryAt.toUtc().toIso8601String(),
            );
          }
          // Heart exhaustion is retried near the server's next regeneration
          // time, not on every 20-second foreground sync tick.
        } catch (_) {
          // Retain the event and use a small backoff during network failures.
          await _preferences.setString(
            _retryAfterKey(scope, levelId),
            DateTime.now().add(const Duration(minutes: 1)).toUtc().toIso8601String(),
          );
        }
      }
    });
  }
}
