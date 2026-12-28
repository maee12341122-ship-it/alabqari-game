import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'ads_service.dart';
import 'app_config.dart';
import 'app_settings.dart';
import 'auth_recovery.dart';

/// Starts remote/optional services after the first local screen is visible.
/// The bundled game and durable local database never wait for Supabase.
class AppBootstrap {
  AppBootstrap._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static bool _started = false;
  static bool supabaseReady = false;

  static void start() {
    if (_started) return;
    _started = true;
    unawaited(_loadSettings());
    if (AppConfig.supabaseConfigured) {
      unawaited(_initializeSupabase());
    } else {
      // With no account backend, age is unknown and ads default to child-safe.
      unawaited(AdsService.instance.initialize());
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
    final initialization = Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
    try {
      await initialization.timeout(const Duration(seconds: 12));
      _markSupabaseReady();
      unawaited(AdsService.instance.initialize());
    } on TimeoutException {
      // Future.timeout does not cancel initialization. Attach a late completion
      // handler so cloud features can activate without delaying local play.
      unawaited(AdsService.instance.initialize());
      unawaited(initialization.then<void>(
        (_) => _markSupabaseReady(),
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Delayed Supabase initialization failed: $error');
          revision.value++;
        },
      ));
    } catch (error) {
      debugPrint('Supabase is unavailable; using offline play: $error');
      unawaited(AdsService.instance.initialize());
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
