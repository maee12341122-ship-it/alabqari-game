import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'platform/local_database_factory_stub.dart'
    if (dart.library.io) 'platform/local_database_factory_io.dart'
    if (dart.library.html) 'platform/local_database_factory_web.dart' as platform_db;

/// One durable cross-platform database for gameplay state and offline queues.
/// Android/iOS use a Sembast file; Flutter Web uses IndexedDB through
/// `sembast_web`. SharedPreferences remains only as the legacy migration source
/// and for non-critical presentation settings.
class LocalGameDatabase {
  LocalGameDatabase._(this._database, {this._legacy});

  static const String databaseName = 'alabqari_game_v1.db';
  static const String _storeName = 'game_key_value';
  static const String _migrationMarker = 'meta.shared_preferences_migrated.v1';

  static const List<String> _legacyPrefixes = [
    'alabqari.progress.v1.',
    'alabqari.wallet.v1.',
    'alabqari.streak.v1.',
    'alabqari.installation_id.v1',
    'alabqari.active_player.v1',
    'alabqari.active_level.v1.',
    'alabqari.pending_sync.v1.',
    'alabqari.pending_sync_operation.v1',
    'alabqari.pending_sync_target_player.v1',
    'alabqari.pending_sync_revision.v1',
    'alabqari.attempt_guard.v1.',
    'alabqari.attempt_guard_outbox.v1',
    'alabqari.hints.v1.',
    'alabqari.engagement.snapshot.v1.',
    'alabqari.guest_hint3.v1.',
    'alabqari.game_session.v1.',
    'alabqari.auth_player.v1.',
    'alabqari.offline_attempt_outbox.v1',
  ];

  static Future<LocalGameDatabase>? _opening;
  static LocalGameDatabase? _instance;
  static int _testDatabaseSequence = 0;

  final Database _database;
  final SharedPreferencesAsync? _legacy;
  final StoreRef<String, Map<String, Object?>> _store =
      stringMapStoreFactory.store(_storeName);

  static Future<LocalGameDatabase> get instance {
    final ready = _instance;
    if (ready != null) return Future.value(ready);
    return _opening ??= _openAndMigrate().catchError((Object error, StackTrace stackTrace) {
      _opening = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  static Future<LocalGameDatabase> _openAndMigrate() async {
    final Database database;
    final nativePath = kIsWeb
        ? null
        : await platform_db.getPlatformDatabasePath(databaseName);
    database = await platform_db.openPlatformDatabase(
      databaseName,
      nativePath: nativePath,
    );
    final instance = LocalGameDatabase._(
      database,
      legacy: SharedPreferencesAsync(),
    );
    await instance.migrateLegacyGameplayData();
    _instance = instance;
    return instance;
  }

  /// Test-only constructor that uses an isolated in-memory Sembast database.
  @visibleForTesting
  static Future<LocalGameDatabase> createInMemoryForTest() async {
    final database = await newDatabaseFactoryMemory().openDatabase('alabqari-test');
    return LocalGameDatabase._(database);
  }

  /// Installs an in-memory database behind [instance] for service tests.
  /// This keeps tests away from path_provider, IndexedDB and device files.
  @visibleForTesting
  static Future<LocalGameDatabase> installInMemoryForTest() async {
    // Previous in-memory instances may still have widget-owned async writes
    // completing after a test. Do not await their close here: doing so can
    // deadlock the next widget test. These databases are memory-only and are
    // reclaimed with the test isolate.
    _opening = null;
    final databaseName = 'alabqari-service-test-${_testDatabaseSequence++}';
    final database = await newDatabaseFactoryMemory().openDatabase(databaseName);
    final replacement = LocalGameDatabase._(database);
    _instance = replacement;
    return replacement;
  }

  bool _isGameplayKey(String key) =>
      _legacyPrefixes.any((prefix) => key.startsWith(prefix));

  /// Copies only game-owned preferences. Source keys are removed only after
  /// the destination transaction commits, so a failed migration is retryable.
  Future<int> migrateLegacyGameplayData() async {
    final legacy = _legacy;
    if (legacy == null) return 0;
    final marker = await _store.record(_migrationMarker).get(_database);
    if (marker?['value'] == true) return 0;

    final keys = (await legacy.getKeys()).where(_isGameplayKey).toSet();
    if (keys.isEmpty) {
      await _store.record(_migrationMarker).put(
        _database,
        <String, Object?>{'value': true},
      );
      return 0;
    }

    final values = await legacy.getAll(allowList: keys);
    final copied = <String>[];
    await _database.transaction((transaction) async {
      for (final entry in values.entries) {
        if (entry.value == null) continue;
        final record = _store.record(entry.key);
        final existing = await record.get(transaction);
        // Never overwrite data that was already written to the new database.
        if (existing == null) {
          await record.put(
            transaction,
            <String, Object?>{'value': entry.value},
          );
        }
        copied.add(entry.key);
      }
    });

    for (final key in copied) {
      await legacy.remove(key);
    }
    await _store.record(_migrationMarker).put(
      _database,
      <String, Object?>{'value': true},
    );
    return copied.length;
  }

  Future<T?> getValue<T>(String key) async {
    final row = await _store.record(key).get(_database);
    if (row == null || !row.containsKey('value')) return null;
    final value = row['value'];
    if (value == null) return null;
    if (value is T) return value as T;
    throw StateError('Local database value has an unexpected type for $key.');
  }

  Future<void> setValue(String key, Object? value) async {
    if (value == null) {
      await remove(key);
      return;
    }
    await _store.record(key).put(
      _database,
      <String, Object?>{'value': value},
    );
  }

  Future<void> remove(String key) => _store.record(key).delete(_database);

  Future<List<String>> keys() => _store.findKeys(_database);

  Future<String?> getString(String key) => getValue<String>(key);
  Future<int?> getInt(String key) => getValue<int>(key);
  Future<bool?> getBool(String key) => getValue<bool>(key);
  Future<List<String>?> getStringList(String key) async {
    final value = await getValue<List>(key);
    if (value == null) return null;
    return value.whereType<String>().toList(growable: false);
  }

  Future<void> setString(String key, String value) => setValue(key, value);
  Future<void> setInt(String key, int value) => setValue(key, value);
  Future<void> setBool(String key, bool value) => setValue(key, value);
  Future<void> setStringList(String key, List<String> value) =>
      setValue(key, List<String>.of(value));

  Future<void> close() async {
    await _database.close();
    if (identical(_instance, this)) _instance = null;
    _opening = null;
  }
}

/// Lightweight async key/value facade used by existing services while their
/// records are transparently migrated into the single Sembast database.
class LocalGameKeyValueStore {
  LocalGameKeyValueStore._();
  static final LocalGameKeyValueStore instance = LocalGameKeyValueStore._();

  Future<String?> getString(String key) async =>
      (await LocalGameDatabase.instance).getString(key);
  Future<int?> getInt(String key) async =>
      (await LocalGameDatabase.instance).getInt(key);
  Future<bool?> getBool(String key) async =>
      (await LocalGameDatabase.instance).getBool(key);
  Future<List<String>?> getStringList(String key) async =>
      (await LocalGameDatabase.instance).getStringList(key);
  Future<void> setString(String key, String value) async =>
      (await LocalGameDatabase.instance).setString(key, value);
  Future<void> setInt(String key, int value) async =>
      (await LocalGameDatabase.instance).setInt(key, value);
  Future<void> setBool(String key, bool value) async =>
      (await LocalGameDatabase.instance).setBool(key, value);
  Future<void> setStringList(String key, List<String> value) async =>
      (await LocalGameDatabase.instance).setStringList(key, value);
  Future<void> remove(String key) async =>
      (await LocalGameDatabase.instance).remove(key);
  Future<List<String>> getKeys() async =>
      (await LocalGameDatabase.instance).keys();
}
