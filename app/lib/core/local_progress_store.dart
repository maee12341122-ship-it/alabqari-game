import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'local_game_database.dart';

import 'models.dart';

class LocalProgressStore {
  static final ValueNotifier<int> activePlayerRevision = ValueNotifier<int>(0);
  static final ValueNotifier<int> mascotProgressRevision = ValueNotifier<int>(0);
  static const _progressPrefix = 'alabqari.progress.v1.';
  static const _walletPrefix = 'alabqari.wallet.v1.';
  static const _streakPrefix = 'alabqari.streak.v1.';
  static const _installKey = 'alabqari.installation_id.v1';
  static const _activePlayerKey = 'alabqari.active_player.v1';
  static const _displayNamePrefix = 'alabqari.display_name.v1.';
  static const _taskEventsPrefix = 'alabqari.local_task_events.v1.';
  final LocalGameKeyValueStore _prefs = LocalGameKeyValueStore.instance;

  Future<String> _scope() async => (await _prefs.getString(_activePlayerKey)) ?? 'guest';

  Future<String> displayName() async {
    final scope = await _scope();
    final stored = (await _prefs.getString('$_displayNamePrefix$scope'))?.trim();
    return stored == null || stored.isEmpty ? 'لاعب العبقري' : stored;
  }

  Future<void> setDisplayName(String value) async {
    final name = value.trim();
    if (name.isEmpty || name.length > 40) throw ArgumentError('يجب أن يكون الاسم بين حرف واحد و40 حرفاً.');
    await _prefs.setString('$_displayNamePrefix${await _scope()}', name);
  }

  String _taskEventsKey(String scope) => '$_taskEventsPrefix$scope';
  DateTime _localWeekStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  Future<void> _recordTaskCompletion(String scope, String levelId) async {
    final key = _taskEventsKey(scope);
    final raw = await _prefs.getString(key);
    final rows = <Map<String, dynamic>>[];
    if (raw != null && raw.isNotEmpty) {
      try { final decoded = jsonDecode(raw); if (decoded is List) for (final row in decoded) { if (row is Map) rows.add(Map<String, dynamic>.from(row)); } } catch (_) {}
    }
    final now = DateTime.now();
    final dateKey = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (!rows.any((row) => row['level_id'] == levelId && row['date'] == dateKey)) {
      rows.add({'level_id': levelId, 'date': dateKey, 'completed_at': now.toIso8601String()});
      final cutoff = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 7));
      rows.removeWhere((row) { final date = DateTime.tryParse(row['completed_at']?.toString() ?? ''); return date == null || date.isBefore(cutoff); });
      await _prefs.setString(key, jsonEncode(rows));
    }
  }

  Future<List<Map<String, dynamic>>> localTaskSnapshot() async {
    final scope = await _scope();
    final raw = await _prefs.getString(_taskEventsKey(scope));
    final rows = <Map<String, dynamic>>[];
    if (raw != null && raw.isNotEmpty) {
      try { final decoded = jsonDecode(raw); if (decoded is List) for (final row in decoded) { if (row is Map) rows.add(Map<String, dynamic>.from(row)); } } catch (_) {}
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = _localWeekStart(now);
    String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final definitions = <Map<String, dynamic>>[
      {'task_key':'daily_3_levels','title_ar':'نشاط اليوم','description_ar':'أكمل 3 مراحل مختلفة اليوم.','period':'daily','target_count':3,'reward_coins':20,'reward_xp':35},
      {'task_key':'daily_5_levels','title_ar':'همة العبقري','description_ar':'أكمل 5 مراحل مختلفة اليوم.','period':'daily','target_count':5,'reward_coins':35,'reward_xp':60},
      {'task_key':'weekly_10_levels','title_ar':'أسبوع الإنجاز','description_ar':'أكمل 10 مراحل مختلفة هذا الأسبوع.','period':'weekly','target_count':10,'reward_coins':90,'reward_xp':160},
      {'task_key':'weekly_20_levels','title_ar':'تحدي الأسبوع','description_ar':'أكمل 20 مرحلة مختلفة هذا الأسبوع.','period':'weekly','target_count':20,'reward_coins':180,'reward_xp':300},
    ];
    final result = <Map<String, dynamic>>[];
    for (final task in definitions) {
      final daily = task['period'] == 'daily';
      final start = daily ? today : weekStart;
      final ids = rows.where((row) {
        final parsed = DateTime.tryParse(row['date']?.toString() ?? '');
        if (parsed == null) return false;
        final date = DateTime(parsed.year, parsed.month, parsed.day);
        return daily ? date == today : !date.isBefore(weekStart) && !date.isAfter(today);
      }).map((row) => row['level_id']?.toString() ?? '').where((id) => id.isNotEmpty).toSet();
      final periodStart = key(start);
      final claimKey = 'alabqari.local_task_claim.v1.$scope.${task['task_key']}.$periodStart';
      final claimed = await _prefs.getBool(claimKey) == true;
      result.add({...task, 'progressId': null, 'periodStart': periodStart, 'progressCount': ids.length,
        'completed': ids.length >= (task['target_count'] as int), 'claimed': claimed,
        'local': true, 'localClaimAllowed': scope == 'guest'});
    }
    return result;
  }

  Future<bool> claimLocalTask(Map<String, dynamic> task) async {
    if (await _scope() != 'guest' || task['local'] != true) return false;
    final target = (task['target_count'] as num?)?.toInt() ?? 1;
    final count = (task['progressCount'] as num?)?.toInt() ?? 0;
    if (count < target || task['claimed'] == true) return false;
    final taskKey = task['task_key']?.toString() ?? '';
    final period = task['periodStart']?.toString() ?? '';
    if (taskKey.isEmpty || period.isEmpty) return false;
    final claimKey = 'alabqari.local_task_claim.v1.guest.$taskKey.$period';
    if (await _prefs.getBool(claimKey) == true) return false;
    final wallet = await _readWallet(_walletKey('guest'));
    wallet['coins'] = (wallet['coins'] ?? 0) + ((task['reward_coins'] as num?)?.toInt() ?? 0);
    wallet['xp'] = (wallet['xp'] ?? 0) + ((task['reward_xp'] as num?)?.toInt() ?? 0);
    await _prefs.setString(_walletKey('guest'), jsonEncode(wallet));
    await _prefs.setBool(claimKey, true);
    return true;
  }
  String _progressKey(String scope) => '$_progressPrefix$scope';
  String _walletKey(String scope) => '$_walletPrefix$scope';
  String _streakKey(String scope) => '$_streakPrefix$scope';
  String _pendingSyncKey(String scope) => 'alabqari.pending_sync.v1.$scope';
  static const _pendingSyncOperationKey = 'alabqari.pending_sync_operation.v1';
  static const _pendingSyncTargetPlayerKey = 'alabqari.pending_sync_target_player.v1';
  static const _pendingSyncRevisionKey = 'alabqari.pending_sync_revision.v1';
  static const _activeLevelPrefix = 'alabqari.active_level.v1.';
  static const _gameSessionPrefix = 'alabqari.game_session.v1.';
  static const _userPlayerPrefix = 'alabqari.auth_player.v1.';
  static const _offlineAttemptOutboxKey = 'alabqari.offline_attempt_outbox.v1';

  Future<String> installationId() async {
    final existing = await _prefs.getString(_installKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = _randomUuid();
    await _prefs.setString(_installKey, id);
    return id;
  }

  String createOperationId() => _randomUuid();

  String _randomUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<Map<String, LevelProgress>> _readProgress(String key) async {
    final raw = await _prefs.getString(key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) {
        final item = Map<String, dynamic>.from(value as Map);
        return MapEntry(
          key,
          LevelProgress(
            bestStars: (item['best_stars'] as num?)?.toInt() ?? 0,
            bestScore: (item['best_score'] as num?)?.toInt() ?? 0,
            completed: item['completed'] as bool? ?? false,
            contentVersion: (item['content_version'] as num?)?.toInt() ?? 1,
            serverVerified: item['server_verified'] as bool? ?? false,
          ),
        );
      });
    } on FormatException {
      return {};
    } on TypeError {
      return {};
    }
  }

  Future<void> _writeProgress(String key, Map<String, LevelProgress> progress) async {
    await _prefs.setString(
      key,
      jsonEncode(progress.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  Future<Map<String, LevelProgress>> _readMergedProgress(String scope) async {
    final current = await _readProgress(_progressKey(scope));
    if (scope == 'guest') return current;
    final guest = await _readProgress(_progressKey('guest'));
    for (final entry in guest.entries) {
      final existing = current[entry.key];
      final incoming = entry.value;
      if (existing == null || incoming.contentVersion > existing.contentVersion) {
        current[entry.key] = incoming;
      } else if (incoming.contentVersion == existing.contentVersion) {
        current[entry.key] = LevelProgress(
          bestStars: max(existing.bestStars, incoming.bestStars),
          bestScore: max(existing.bestScore, incoming.bestScore),
          completed: existing.completed || incoming.completed,
          contentVersion: existing.contentVersion,
          serverVerified: existing.serverVerified || incoming.serverVerified,
        );
      }
    }
    return current;
  }

  Future<Map<String, LevelProgress>> allProgress() async =>
      _readMergedProgress(await _scope());

  Future<Map<String, LevelProgress>> guestProgress() async =>
      _readProgress(_progressKey('guest'));

  Future<LevelProgress?> progressFor(String levelId) async =>
      (await allProgress())[levelId];

  Future<Map<String, int>> _readWallet(String key) async {
    final raw = await _prefs.getString(key);
    if (raw == null) return {'xp': 0, 'coins': 0};
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return {
        'xp': (json['xp'] as num?)?.toInt() ?? 0,
        'coins': (json['coins'] as num?)?.toInt() ?? 0,
      };
    } on FormatException {
      return {'xp': 0, 'coins': 0};
    } on TypeError {
      return {'xp': 0, 'coins': 0};
    }
  }

  Future<Map<String, int>> wallet() async {
    final scope = await _scope();
    final stored = await _prefs.getString(_walletKey(scope));
    if (scope != 'guest' && stored == null) {
      return _readWallet(_walletKey('guest'));
    }
    return _readWallet(_walletKey(scope));
  }

  /// Unlock a third hint once per level for an offline guest.
  /// Cloud-player balances must always be changed through the trusted API.
  Future<bool> unlockGuestThirdHint(String levelId, int amount) async {
    if (levelId.isEmpty || amount < 1 || amount > 500) return false;
    final scope = await _scope();
    if (scope != 'guest') return false;
    final unlockKey = 'alabqari.guest_hint3.v1.$levelId';
    if (await _prefs.getBool(unlockKey) == true) return true;

    final key = _walletKey(scope);
    final walletData = await _readWallet(key);
    final balance = walletData['coins'] ?? 0;
    if (balance < amount) return false;

    walletData['coins'] = balance - amount;
    await _prefs.setString(key, jsonEncode(walletData));
    await _prefs.setBool(unlockKey, true);
    return true;
  }

  Future<void> setCloudWallet({required int coins, required int xp}) async {
    final scope = await _scope();
    final walletData = await _readWallet(_walletKey(scope));
    walletData['coins'] = max(0, coins);
    walletData['xp'] = max(0, xp);
    await _prefs.setString(_walletKey(scope), jsonEncode(walletData));
    mascotProgressRevision.value++;
  }

  /// Record that a UQI ticketed stage was completed, without touching the
  /// Little Genius wallet, task claims, or offline reward queue. The UQI
  /// server verifies the answer; cross-project rewards stay disabled until
  /// a trusted server-to-server claim bridge exists.
  Future<void> completeUqiStageLocally(String levelId) async {
    if (!levelId.startsWith('uqi:little_genius:')) {
      throw ArgumentError.value(levelId, 'levelId', 'Expected a Little Genius UQI stage ID');
    }
    final scope = await _scope();
    final progressKey = _progressKey(scope);
    final progress = await _readMergedProgress(scope);
    final previous = progress[levelId];
    progress[levelId] = LevelProgress(
      bestStars: previous?.bestStars ?? 0,
      bestScore: previous?.bestScore ?? 0,
      completed: true,
      contentVersion: previous?.contentVersion ?? 1,
      serverVerified: false,
    );
    await _writeProgress(progressKey, progress);
    mascotProgressRevision.value++;
  }

  Future<Map<String, dynamic>> recordResult({
    required GameLevel level,
    required int score,
    required int stars,
    bool awardLocalCurrency = true,
  }) async {
    final scope = await _scope();
    final progressKey = _progressKey(scope);
    final progress = await _readMergedProgress(scope);
    final previous = progress[level.id];
    final sameContentVersion = previous?.contentVersion == level.contentVersion;
    final isFirstCompletion = previous?.completed != true || !sameContentVersion;
    final previousVerified = sameContentVersion && (previous?.serverVerified ?? false);
    final result = LevelProgress(
      bestStars: awardLocalCurrency
          ? max(sameContentVersion ? previous?.bestStars ?? 0 : 0, stars)
          : (previousVerified ? previous!.bestStars : 0),
      bestScore: awardLocalCurrency
          ? max(sameContentVersion ? previous?.bestScore ?? 0 : 0, score)
          : (previousVerified ? previous!.bestScore : 0),
      completed: true,
      contentVersion: level.contentVersion,
      serverVerified: previousVerified,
    );
    progress[level.id] = result;
    await _writeProgress(progressKey, progress);
    await _recordTaskCompletion(scope, level.id);

    final walletKey = _walletKey(scope);
    final accountWalletExists = await _prefs.getString(walletKey) != null;
    final walletData = scope != 'guest' && !accountWalletExists
        ? await _readWallet(_walletKey('guest'))
        : await _readWallet(walletKey);
    final xpEarned = awardLocalCurrency && isFirstCompletion ? 25 + stars * 5 : 0;
    final coinsEarned = awardLocalCurrency && isFirstCompletion ? 5 + stars * 2 : 0;
    walletData['xp'] = walletData['xp']! + xpEarned;
    walletData['coins'] = walletData['coins']! + coinsEarned;
    await _prefs.setString(walletKey, jsonEncode(walletData));
    mascotProgressRevision.value++;
    await _prefs.setBool(_pendingSyncKey(scope), true);
    final revision = await _prefs.getInt(_pendingSyncRevisionKey) ?? 0;
    await _prefs.setInt(_pendingSyncRevisionKey, revision + 1);
    await _updateStreak(scope);

    return {
      'first_completion': isFirstCompletion,
      'xp_earned': xpEarned,
      'coins_earned': coinsEarned,
      'xp_total': walletData['xp'],
      'coins_total': walletData['coins'],
    };
  }

  Future<void> markLevelServerVerified({
    required GameLevel level,
    required int score,
    required int stars,
  }) async {
    final scope = await _scope();
    final key = _progressKey(scope);
    final progress = await _readMergedProgress(scope);
    final previous = progress[level.id];
    final sameVerifiedVersion = previous?.contentVersion == level.contentVersion &&
        (previous?.serverVerified ?? false);
    progress[level.id] = LevelProgress(
      bestStars: sameVerifiedVersion ? max(previous!.bestStars, stars) : stars,
      bestScore: sameVerifiedVersion ? max(previous!.bestScore, score) : score,
      completed: true,
      contentVersion: level.contentVersion,
      serverVerified: true,
    );
    await _writeProgress(key, progress);
  }

  Future<int> streakDays() async {
    final raw = await _prefs.getString(_streakKey(await _scope()));
    if (raw == null) return 0;
    try {
      final value = jsonDecode(raw) as Map<String, dynamic>;
      final last = DateTime.tryParse(value['date'] as String? ?? '');
      final days = (value['days'] as num?)?.toInt() ?? 0;
      if (last == null) return 0;
      final today = DateTime.now();
      final lastDay = DateTime(last.year, last.month, last.day);
      final todayDay = DateTime(today.year, today.month, today.day);
      final gap = todayDay.difference(lastDay).inDays;
      return gap <= 1 && gap >= 0 ? max(0, days) : 0;
    } on FormatException {
      return 0;
    } on TypeError {
      return 0;
    }
  }

  Future<void> _updateStreak(String scope) async {
    final key = _streakKey(scope);
    final raw = await _prefs.getString(key);
    final now = DateTime.now();
    final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (raw == null) {
      await _prefs.setString(key, jsonEncode({'date': today, 'days': 1}));
      return;
    }
    try {
      final value = jsonDecode(raw) as Map<String, dynamic>;
      final last = DateTime.tryParse(value['date'] as String? ?? '');
      var days = (value['days'] as num?)?.toInt() ?? 0;
      if (last == null) {
        days = 1;
      } else if (last == DateTime(now.year, now.month, now.day)) {
        return;
      } else if (DateTime(now.year, now.month, now.day)
              .difference(DateTime(last.year, last.month, last.day))
              .inDays ==
          1) {
        days += 1;
      } else {
        days = 1;
      }
      await _prefs.setString(key, jsonEncode({'date': today, 'days': days}));
    } on FormatException {
      await _prefs.setString(key, jsonEncode({'date': today, 'days': 1}));
    }
  }

  Future<List<Map<String, dynamic>>> _exportScope(
    String scope, {bool verifiedOnly = false}
  ) async {
    final map = await _readProgress(_progressKey(scope));
    return map.entries
        .where((entry) => !verifiedOnly || entry.value.serverVerified)
        .map((entry) => {
              'level_id': entry.key,
              'best_score': entry.value.bestScore,
              'best_stars': entry.value.bestStars,
              'completed': entry.value.completed,
              'content_version': entry.value.contentVersion,
            })
        .toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> exportProgress() async =>
      _exportScope(await _scope());

  Future<List<Map<String, dynamic>>> exportGuestProgress() async =>
      _exportScope('guest');

  Future<List<Map<String, dynamic>>> exportSyncProgress() async {
    // Only server-verified progress may use the legacy guest-claim RPC. New
    // offline completions are reconciled with their answer payload through
    // alabqari_submit_offline_attempt first. Sending unverified local results
    // to claim_guest_progress would bypass the game evaluator.
    final merged = <String, Map<String, dynamic>>{};
    for (final row in await _exportScope('guest', verifiedOnly: true)) {
      merged[row['level_id'] as String] = row;
    }
    for (final row in await _exportScope(await _scope(), verifiedOnly: true)) {
      final id = row['level_id'] as String;
      final old = merged[id];
      if (old == null) {
        merged[id] = row;
      } else {
        final oldVersion = old['content_version'] as int;
        final newVersion = row['content_version'] as int;
        if (newVersion > oldVersion) {
          merged[id] = row;
        } else if (newVersion == oldVersion) {
          merged[id] = {
            ...row,
            'best_score': max(old['best_score'] as int, row['best_score'] as int),
            'best_stars': max(old['best_stars'] as int, row['best_stars'] as int),
            'completed': (old['completed'] as bool) || (row['completed'] as bool),
          };
        }
      }
    }
    return merged.values.toList(growable: false);
  }

  Future<bool> hasPendingSync() async {
    final scope = await _scope();
    final guestPending = await _prefs.getBool(_pendingSyncKey('guest')) ?? false;
    final profilePending = await _prefs.getBool(_pendingSyncKey(scope)) ?? false;
    return guestPending || profilePending;
  }

  Future<int> pendingSyncRevision() async =>
      await _prefs.getInt(_pendingSyncRevisionKey) ?? 0;

  Future<String> pendingSyncOperationId({required String playerId}) async {
    final existing = await _prefs.getString(_pendingSyncOperationKey);
    final existingTarget = await _prefs.getString(_pendingSyncTargetPlayerKey);
    if (existing != null && existing.isNotEmpty && existingTarget == playerId) {
      return existing;
    }
    // A claim receipt is scoped to parent + claim id on the server. A different
    // target player therefore needs a different stable idempotency key.
    final id = createOperationId();
    await _prefs.setString(_pendingSyncOperationKey, id);
    await _prefs.setString(_pendingSyncTargetPlayerKey, playerId);
    return id;
  }

  Future<void> markPendingSyncCompleted({required int syncedRevision}) async {
    final scope = await _scope();
    final currentRevision = await pendingSyncRevision();
    if (currentRevision == syncedRevision) {
      await _prefs.remove(_pendingSyncKey('guest'));
      await _prefs.remove(_pendingSyncKey(scope));
      await _prefs.remove(_pendingSyncOperationKey);
      await _prefs.remove(_pendingSyncTargetPlayerKey);
      return;
    }
    // A result was recorded while the request was in flight. Keep the outbox
    // dirty and rotate the idempotency key for the next, larger snapshot.
    await _prefs.setString(_pendingSyncOperationKey, createOperationId());
  }

  Future<void> markCurrentScopeSynced() async {
    final scope = await _scope();
    await _prefs.remove(_pendingSyncKey(scope));
  }

  Future<void> importCloudProgress(List<dynamic> rows) async {
    final scope = await _scope();
    final key = _progressKey(scope);
    final current = await _readProgress(key);
    for (final raw in rows) {
      if (raw is! Map) continue;
      final row = Map<String, dynamic>.from(raw);
      final id = row['level_id'] as String?;
      if (id == null) continue;
      final incoming = LevelProgress(
        bestStars: (row['best_stars'] as num?)?.toInt() ?? 0,
        bestScore: (row['best_score'] as num?)?.toInt() ?? 0,
        completed: row['completed'] as bool? ?? false,
        contentVersion: (row['content_version'] as num?)?.toInt() ?? 1,
        serverVerified: row['server_verified'] as bool? ?? false,
      );
      final existing = current[id];
      if (existing == null || incoming.contentVersion > existing.contentVersion) {
        current[id] = incoming;
      } else if (incoming.contentVersion == existing.contentVersion) {
        if (incoming.serverVerified && !existing.serverVerified) {
          current[id] = incoming;
        } else if (incoming.serverVerified == existing.serverVerified) {
          current[id] = LevelProgress(
            bestStars: max(existing.bestStars, incoming.bestStars),
            bestScore: max(existing.bestScore, incoming.bestScore),
            completed: existing.completed || incoming.completed,
            contentVersion: existing.contentVersion,
            serverVerified: existing.serverVerified,
          );
        }
      }
    }
    await _writeProgress(key, current);
  }

  /// Purges only this authenticated player's on-device cache after the server
  /// confirms account deletion. Guest progress and installation-wide settings
  /// are intentionally preserved.
  Future<void> clearAccountLocalData({
    required String userId,
    required String playerId,
    Iterable<String> levelIds = const <String>[],
  }) async {
    final scope = playerId.trim();
    final user = userId.trim();
    if (scope.isEmpty || user.isEmpty) return;
    for (final key in <String>[
      _progressKey(scope),
      _walletKey(scope),
      _streakKey(scope),
      '$_displayNamePrefix$scope',
      _taskEventsKey(scope),
      _pendingSyncKey(scope),
      '$_activeLevelPrefix$scope',
      '$_userPlayerPrefix$user',
    ]) {
      await _prefs.remove(key);
    }
    for (final levelId in levelIds) {
      final id = levelId.trim();
      if (id.isNotEmpty) {
        await _prefs.remove(_gameSessionKey(scope, id));
      }
    }
    // Remove all account-scoped keys, including old task claims, local hint
    // records, attempt cooldowns, jigsaw drafts and the equipped mascot cache.
    final scopedPrefixes = <String>[
      'alabqari.local_task_claim.v1.$scope.',
      '$_gameSessionPrefix$scope.',
      'alabqari.hints.v1.$scope.',
      'alabqari.attempt_guard.v1.${Uri.encodeComponent(scope)}.',
      'alabqari.active_mascot.v1.$scope',
    ];
    final allKeys = await _prefs.getKeys();
    for (final key in allKeys) {
      if (scopedPrefixes.any(key.startsWith)) {
        await _prefs.remove(key);
      }
    }
    const attemptGuardOutboxKey = 'alabqari.attempt_guard_outbox.v1';
    final rawGuardOutbox = await _prefs.getString(attemptGuardOutboxKey);
    if (rawGuardOutbox != null && rawGuardOutbox.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawGuardOutbox);
        if (decoded is List) {
          final remaining = decoded
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .where((row) => row['player_id']?.toString() != scope)
              .toList(growable: false);
          if (remaining.isEmpty) {
            await _prefs.remove(attemptGuardOutboxKey);
          } else {
            await _prefs.setString(attemptGuardOutboxKey, jsonEncode(remaining));
          }
        }
      } catch (_) {
        // Keep an unreadable outbox intact rather than deleting other players' events.
      }
    }

    if (await _prefs.getString(_pendingSyncTargetPlayerKey) == scope) {
      await _prefs.remove(_pendingSyncOperationKey);
      await _prefs.remove(_pendingSyncTargetPlayerKey);
      await _prefs.remove(_pendingSyncRevisionKey);
    }
    final rawOutbox = await _prefs.getString(_offlineAttemptOutboxKey);
    if (rawOutbox != null && rawOutbox.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawOutbox);
        if (decoded is List) {
          final remaining = decoded
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .where((row) => row['owner_user_id']?.toString() != user)
              .toList(growable: false);
          if (remaining.isEmpty) {
            await _prefs.remove(_offlineAttemptOutboxKey);
          } else {
            await _prefs.setString(_offlineAttemptOutboxKey, jsonEncode(remaining));
          }
        }
      } catch (_) {
        // Do not delete an unreadable outbox; preserve it for safe recovery.
      }
    }
    if (await _prefs.getString(_activePlayerKey) == scope) {
      await _prefs.remove(_activePlayerKey);
      activePlayerRevision.value++;
    }
  }

  Future<void> setActivePlayerId(String? playerId) async {
    final previous = await _prefs.getString(_activePlayerKey);
    if (playerId == null) {
      await _prefs.remove(_activePlayerKey);
    } else {
      final id = playerId.trim();
      if (id.isEmpty) {
        await _prefs.remove(_activePlayerKey);
      } else {
        // When a guest links an account, carry the resume pointer into that
        // account scope. The saved puzzle draft itself is migrated lazily by
        // gameSessionFor(), so the app can reopen the exact board offline.
        final targetActiveKey = '$_activeLevelPrefix$id';
        final targetActive = await _prefs.getString(targetActiveKey);
        final guestActive = await _prefs.getString('${_activeLevelPrefix}guest');
        if ((targetActive == null || targetActive.isEmpty) &&
            guestActive != null && guestActive.isNotEmpty) {
          await _prefs.setString(targetActiveKey, guestActive);
        }

        // Keep the guest's chosen name and locally earned mission progress
        // when the guest links an account. Never overwrite an existing profile
        // name or duplicate a level completion event.
        final targetNameKey = '$_displayNamePrefix$id';
        final targetName = await _prefs.getString(targetNameKey);
        final guestName = await _prefs.getString('${_displayNamePrefix}guest');
        if ((targetName == null || targetName.trim().isEmpty) &&
            guestName != null && guestName.trim().isNotEmpty) {
          await _prefs.setString(targetNameKey, guestName);
        }
        final guestEvents = await _prefs.getString(_taskEventsKey('guest'));
        if (guestEvents != null && guestEvents.isNotEmpty) {
          final targetEvents = await _prefs.getString(_taskEventsKey(id));
          final merged = <String, Map<String, dynamic>>{};
          for (final raw in [targetEvents, guestEvents]) {
            if (raw == null || raw.isEmpty) continue;
            try {
              final decoded = jsonDecode(raw);
              if (decoded is List) {
                for (final item in decoded) {
                  if (item is! Map) continue;
                  final event = Map<String, dynamic>.from(item);
                  final eventId = event['level_id']?.toString() ?? '';
                  final eventDate = event['date']?.toString() ?? '';
                  if (eventId.isNotEmpty && eventDate.isNotEmpty) {
                    merged['$eventId|$eventDate'] = event;
                  }
                }
              }
            } catch (_) {
              // Keep valid events from the other scope if one cache is damaged.
            }
          }
          if (merged.isNotEmpty) {
            await _prefs.setString(_taskEventsKey(id), jsonEncode(merged.values.toList()));
          }
        }
        await _prefs.setString(_activePlayerKey, id);
      }
    }
    final current = await _prefs.getString(_activePlayerKey);
    if (previous != current) activePlayerRevision.value++;
  }

  Future<String?> activePlayerId() => _prefs.getString(_activePlayerKey);

  Future<void> rememberPlayerForUser({required String userId, required String playerId}) async {
    final user = userId.trim();
    final player = playerId.trim();
    if (user.isEmpty || player.isEmpty) return;
    await _prefs.setString('$_userPlayerPrefix$user', player);
  }

  Future<String?> playerForUser(String userId) async {
    final user = userId.trim();
    if (user.isEmpty) return null;
    return _prefs.getString('$_userPlayerPrefix$user');
  }

  Future<void> enqueueOfflineAttempt(Map<String, dynamic> attempt) async {
    final requestId = attempt['request_id']?.toString().trim() ?? '';
    if (requestId.isEmpty) throw ArgumentError('request_id_required');
    final raw = await _prefs.getString(_offlineAttemptOutboxKey);
    final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final row in decoded) {
            if (row is Map) rows.add(Map<String, dynamic>.from(row));
          }
        }
      } catch (_) {
        // A corrupt outbox is not allowed to crash gameplay. Preserve a copy
        // for diagnostics and start a clean queue.
        await _prefs.setString('$_offlineAttemptOutboxKey.corrupt', raw);
      }
    }
    if (rows.any((row) => row['request_id'] == requestId)) return;
    rows.add(Map<String, dynamic>.from(attempt));
    await _prefs.setString(_offlineAttemptOutboxKey, jsonEncode(rows));
  }

  Future<List<Map<String, dynamic>>> pendingOfflineAttempts({required String userId}) async {
    final raw = await _prefs.getString(_offlineAttemptOutboxKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded.whereType<Map>().map((row) => Map<String, dynamic>.from(row))
          .where((row) => (row['status'] ?? 'pending') == 'pending')
          // Never attach one signed-in account's queued results to another.
          // Legacy guest rows have no owner and may be claimed when the guest links an account.
          .where((row) => row['owner_user_id'] == null || row['owner_user_id'] == userId)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> markOfflineAttemptSynced(String requestId) =>
      _updateOfflineAttempt(requestId, remove: true);

  Future<void> markOfflineAttemptBlocked(String requestId, String reason) =>
      _updateOfflineAttempt(requestId, status: 'blocked', reason: reason);

  Future<void> _updateOfflineAttempt(
    String requestId, {bool remove = false, String? status, String? reason}
  ) async {
    final raw = await _prefs.getString(_offlineAttemptOutboxKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final rows = <Map<String, dynamic>>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final row = Map<String, dynamic>.from(item);
        if (row['request_id'] == requestId) {
          if (remove) continue;
          if (status != null) row['status'] = status;
          if (reason != null) row['last_error'] = reason;
          row['updated_at'] = DateTime.now().toUtc().toIso8601String();
        }
        rows.add(row);
      }
      await _prefs.setString(_offlineAttemptOutboxKey, jsonEncode(rows));
    } catch (_) {
      // Do not interrupt a game when an outbox update fails.
    }
  }

  String _gameSessionKey(String scope, String levelId) =>
      '$_gameSessionPrefix$scope.$levelId';

  Future<void> saveGameSession({
    required String levelId,
    required int contentVersion,
    required DateTime startedAt,
    int hintStage = 0,
    Map<String, dynamic> engineState = const <String, dynamic>{},
    String? friendChallengeId,
    String? dailyChallengeId,
    String? tournamentRoundId,
  }) async {
    final scope = await _scope();
    final snapshot = <String, dynamic>{
      'level_id': levelId,
      'content_version': contentVersion,
      'started_at': startedAt.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'hint_stage': hintStage.clamp(0, 2),
      'engine_state': engineState,
      'friend_challenge_id': friendChallengeId,
      'daily_challenge_id': dailyChallengeId,
      'tournament_round_id': tournamentRoundId,
    };
    await _prefs.setString(_gameSessionKey(scope, levelId), jsonEncode(snapshot));
    await saveActiveLevel(levelId);
  }

  Future<Map<String, dynamic>?> gameSessionFor({required String levelId}) async {
    final scope = await _scope();
    var raw = await _prefs.getString(_gameSessionKey(scope, levelId));
    // A guest may link an account while a puzzle is open. Migrate that draft
    // into the linked profile rather than making the player restart it.
    if ((raw == null || raw.isEmpty) && scope != 'guest') {
      raw = await _prefs.getString(_gameSessionKey('guest', levelId));
      if (raw != null && raw.isNotEmpty) {
        await _prefs.setString(_gameSessionKey(scope, levelId), raw);
        await _prefs.remove(_gameSessionKey('guest', levelId));
      }
    }
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearGameSession({required String levelId}) async {
    final scope = await _scope();
    await _prefs.remove(_gameSessionKey(scope, levelId));
    if (scope != 'guest') await _prefs.remove(_gameSessionKey('guest', levelId));
  }


  /// Remembers the last stage opened by this local player. This is a safe
  /// resume pointer; individual puzzle-board drafts are stored separately by
  /// each engine when that engine exposes resumable state.
  Future<void> saveActiveLevel(String levelId) async {
    final id = levelId.trim();
    if (id.isEmpty) return;
    final scope = await _scope();
    await _prefs.setString('$_activeLevelPrefix$scope', id);
  }

  Future<String?> activeLevelId() async {
    final scope = await _scope();
    return _prefs.getString('$_activeLevelPrefix$scope');
  }

  Future<void> clearActiveLevel({String? expectedLevelId}) async {
    final scope = await _scope();
    final key = '$_activeLevelPrefix$scope';
    if (expectedLevelId != null && await _prefs.getString(key) != expectedLevelId) {
      return;
    }
    await _prefs.remove(key);
  }
}
