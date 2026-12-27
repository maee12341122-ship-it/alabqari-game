import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

/// Device-only preferences. These settings never contain player progress,
/// account secrets or wallet balances.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();

  static final AppSettingsController instance = AppSettingsController._();

  static const _themeKey = 'alabqari.settings.theme.v1';
  static const _textScaleKey = 'alabqari.settings.text_scale.v1';
  static const _soundKey = 'alabqari.settings.sound.v1';
  static const _hapticsKey = 'alabqari.settings.haptics.v1';
  static const _reduceMotionKey = 'alabqari.settings.reduce_motion.v1';
  static const _highContrastKey = 'alabqari.settings.high_contrast.v1';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  // Retain the light-theme preference as the single source of truth.
  // It is intentionally never set to dark or system mode.
  String _theme = 'light';
  double _textScale = 1;
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  bool _reduceMotion = false;
  bool _highContrast = false;
  bool _loaded = false;
  bool _changedBeforeLoad = false;

  bool get loaded => _loaded;
  // AL ABQARI uses one consistent light appearance across every screen.
  ThemeMode get themeMode => _theme == 'light' ? ThemeMode.light : ThemeMode.light;
  String get themePreference => _theme;
  double get textScale => _textScale;
  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get reduceMotion => _reduceMotion;
  bool get highContrast => _highContrast;

  Future<void> load() async {
    if (_loaded) return;
    try {
      // Read the old preference only for migration compatibility; the app is
      // intentionally unified on light mode now.
      await _preferences.getString(_themeKey);
      final savedTextScale = await _preferences.getDouble(_textScaleKey) ?? 1;
      final savedSound = await _preferences.getBool(_soundKey) ?? true;
      final savedHaptics = await _preferences.getBool(_hapticsKey) ?? true;
      final savedReduceMotion = await _preferences.getBool(_reduceMotionKey) ?? false;
      final savedHighContrast = await _preferences.getBool(_highContrastKey) ?? false;
      // A user may change settings while a slow platform store is loading.
      // Do not overwrite those newer choices with the older snapshot.
      if (!_changedBeforeLoad) {
        _textScale = savedTextScale.clamp(0.9, 1.3).toDouble();
        _soundEnabled = savedSound;
        _hapticsEnabled = savedHaptics;
        _reduceMotion = savedReduceMotion;
        _highContrast = savedHighContrast;
      }
    } catch (_) {
      // Settings are optional; safe defaults keep the application usable.
      _theme = 'light';
      _textScale = 1;
      _soundEnabled = true;
      _hapticsEnabled = true;
      _reduceMotion = false;
      _highContrast = false;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist(Future<void> write) async {
    try {
      await write;
    } catch (_) {
      // Keep the in-memory preference active if local storage is temporarily unavailable.
      debugPrint('Could not persist an optional application setting.');
    }
  }

  Future<void> setThemePreference(String value) async {
    // Keep compatibility with old settings callers while enforcing the
    // application's single light palette.
    _changedBeforeLoad = true;
    _theme = 'light';
    notifyListeners();
    await _persist(_preferences.setString(_themeKey, _theme));
  }

  Future<void> setTextScale(double value) async {
    _changedBeforeLoad = true;
    _textScale = value.clamp(0.9, 1.3).toDouble();
    notifyListeners();
    await _persist(_preferences.setDouble(_textScaleKey, _textScale));
  }

  Future<void> setSoundEnabled(bool value) async {
    _changedBeforeLoad = true;
    _soundEnabled = value;
    notifyListeners();
    await _persist(_preferences.setBool(_soundKey, value));
  }

  Future<void> setHapticsEnabled(bool value) async {
    _changedBeforeLoad = true;
    _hapticsEnabled = value;
    notifyListeners();
    await _persist(_preferences.setBool(_hapticsKey, value));
  }

  Future<void> setReduceMotion(bool value) async {
    _changedBeforeLoad = true;
    _reduceMotion = value;
    notifyListeners();
    await _persist(_preferences.setBool(_reduceMotionKey, value));
  }

  Future<void> setHighContrast(bool value) async {
    _changedBeforeLoad = true;
    _highContrast = value;
    notifyListeners();
    await _persist(_preferences.setBool(_highContrastKey, value));
  }
}

class AppFeedback {
  AppFeedback._();

  static final Map<String, AudioPlayer> _players = <String, AudioPlayer>{};

  static Future<void> _play(String cue, {double volume = 0.28}) async {
    if (!AppSettingsController.instance.soundEnabled) return;
    try {
      final player = _players.putIfAbsent(cue, () => AudioPlayer());
      await player.stop();
      await player.play(AssetSource('audio/$cue.wav'), volume: volume);
    } catch (_) {
      // Sound is optional; a playback failure must never interrupt the game.
    }
  }

  static Future<void> tap() async {
    await _play('tap', volume: 0.20);
    if (AppSettingsController.instance.hapticsEnabled) {
      try { await HapticFeedback.selectionClick(); } catch (_) {}
    }
  }

  static Future<void> back() async {
    await _play('back', volume: 0.24);
    if (AppSettingsController.instance.hapticsEnabled) {
      try { await HapticFeedback.lightImpact(); } catch (_) {}
    }
  }

  static Future<void> match() async {
    await _play('match', volume: 0.30);
    if (AppSettingsController.instance.hapticsEnabled) {
      try { await HapticFeedback.selectionClick(); } catch (_) {}
    }
  }

  static Future<void> error() async {
    await _play('error', volume: 0.22);
    if (AppSettingsController.instance.hapticsEnabled) {
      try { await HapticFeedback.lightImpact(); } catch (_) {}
    }
  }

  static Future<void> success() async {
    await _play('success', volume: 0.34);
    if (AppSettingsController.instance.hapticsEnabled) {
      try { await HapticFeedback.mediumImpact(); } catch (_) {}
    }
  }
}


/// Plays one quiet exit cue whenever the app navigator pops a route.
/// This also covers Android system-back gestures and modal dismissals.
class AppFeedbackNavigatorObserver extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    unawaited(AppFeedback.back());
  }
}
