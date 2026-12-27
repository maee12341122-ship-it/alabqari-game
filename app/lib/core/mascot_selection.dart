import 'dart:async';

import 'package:flutter/foundation.dart';

import 'local_game_database.dart';
import 'local_progress_store.dart';

/// Keeps the player's equipped 3D companion available offline on every screen.
/// The server remains authoritative for ownership/equipment; this local value
/// is the instant, last-known presentation state used while the network loads.
class MascotSelectionController {
  MascotSelectionController._() {
    LocalProgressStore.activePlayerRevision.addListener(_onPlayerChanged);
  }

  static final MascotSelectionController instance = MascotSelectionController._();
  static const String defaultMascotKey = 'owl_avatar';
  static const String _activePlayerKey = 'alabqari.active_player.v1';
  static const String _mascotPrefix = 'alabqari.active_mascot.v1.';

  final ValueNotifier<String> activeKey = ValueNotifier<String>(defaultMascotKey);
  bool _loading = false;
  bool _reloadRequested = false;

  String _storageKey(String scope) => '$_mascotPrefix$scope';

  Future<void> load() => _reload();

  void _onPlayerChanged() {
    unawaited(_reload());
  }

  Future<void> _reload() async {
    if (_loading) {
      _reloadRequested = true;
      return;
    }
    _loading = true;
    try {
      do {
        _reloadRequested = false;
        final db = LocalGameKeyValueStore.instance;
        final scope = (await db.getString(_activePlayerKey)) ?? 'guest';
        final saved = await db.getString(_storageKey(scope));
        final key = saved?.trim();
        activeKey.value = key == null || key.isEmpty ? defaultMascotKey : key;
      } while (_reloadRequested);
    } catch (_) {
      activeKey.value = defaultMascotKey;
    } finally {
      _loading = false;
    }
  }

  Future<void> setActiveMascot(String? mascotKey) async {
    final normalized = mascotKey?.trim();
    if (normalized == null || normalized.isEmpty) return;
    activeKey.value = normalized;
    try {
      final db = LocalGameKeyValueStore.instance;
      final scope = (await db.getString(_activePlayerKey)) ?? 'guest';
      await db.setString(_storageKey(scope), normalized);
    } catch (_) {
      // The live selection remains active for this session if storage fails.
    }
  }
}
