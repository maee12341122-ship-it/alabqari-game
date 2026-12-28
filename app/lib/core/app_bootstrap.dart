import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';
import 'app_settings.dart';
import 'auth_recovery.dart';

/// Starts optional services after the first frame. Local content is the source
/// of truth for first paint; remote services announce readiness independently.
class AppBootstrap {
  AppBootstrap._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static bool _started = false;
  static bool _supabaseInitializing = false;
  static Timer? _supabaseRetryTimer;
  static bool supabaseReady = false;

  static void start() {
    if (_started) return;
    _started = true;
    unawaited(_loadSettings());
    if (AppConfig.supabaseConfigured) {
      unawaited(_initializeSupabase());
      _supabaseRetryTimer ??= Timer.periodic(const Duration(seconds: 20), (_) {
        if (!supabaseReady && !_supabaseInitializing) unawaited(_initializeSupabase());
      });
    }
  }

  static Future<void> _loadSettings() async {
    try {
      await AppSettingsController.instance.load().timeout(
        const Duration(seconds: 4),
      );
    } catch (_) {
      // Device preferences never block gameplay.
    }
    revision.value++;
  }

  static Future<void> _initializeSupabase() async {
    if (_supabaseInitializing || supabaseReady || !AppConfig.supabaseConfigured) return;
    _supabaseInitializing = true;
    var timedOut = false;
    final initialization = Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
    try {
      await initialization.timeout(const Duration(seconds: 8));
      _markSupabaseReady();
    } on TimeoutException {
      timedOut = true;
      // Future.timeout does not cancel the underlying initialization. Attach
      // readiness handling so a slow network can still enable cloud features.
      unawaited(initialization.then<void>(
        (_) => _markSupabaseReady(),
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Delayed Supabase initialization failed: $error');
          _supabaseInitializing = false;
          revision.value++;
        },
      ));
      // The timed-out initializer still owns the initialization attempt. The
      // completion callback above clears the guard before a later retry.
      return;
    } catch (error) {
      // A previous attempt may have completed just as the timeout/error fired.
      try {
        Supabase.instance.client;
        _markSupabaseReady();
      } catch (_) {
        debugPrint('Supabase is unavailable; local play remains enabled: $error');
        revision.value++;
      }
    } finally {
      if (!timedOut) _supabaseInitializing = false;
    }
  }

  static void _markSupabaseReady() {
    try {
      AuthRecoveryStatus.attach(Supabase.instance.client);
      supabaseReady = true;
    } catch (error) {
      debugPrint('Supabase recovery hooks could not attach: $error');
    }
    revision.value++;
    _supabaseInitializing = false;
    _supabaseRetryTimer?.cancel();
    _supabaseRetryTimer = null;
  }
}
