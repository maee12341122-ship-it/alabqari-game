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
  static bool supabaseReady = false;

  static void start() {
    if (_started) return;
    _started = true;
    unawaited(_loadSettings());
    if (AppConfig.supabaseConfigured) unawaited(_initializeSupabase());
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
    final initialization = Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
    try {
      await initialization.timeout(const Duration(seconds: 8));
      _markSupabaseReady();
    } on TimeoutException {
      // Future.timeout does not cancel the underlying initialization. Attach
      // readiness handling so a slow network can still enable cloud features.
      unawaited(initialization.then<void>(
        (_) => _markSupabaseReady(),
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Delayed Supabase initialization failed: $error');
          revision.value++;
        },
      ));
    } catch (error) {
      // The local game stays playable when the remote service is unavailable.
      debugPrint('Supabase is unavailable; using local play: $error');
      revision.value++;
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
  }
}
