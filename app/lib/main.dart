import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_config.dart';
import 'core/local_game_database.dart';
import 'core/firebase_config.dart';
import 'core/push_notification_service.dart';
import 'core/auth_recovery.dart';
import 'core/app_settings.dart';
import 'core/ads_service.dart';
import 'core/theme.dart';
import 'features/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Open the durable local database and migrate gameplay records from the old
  // SharedPreferences store before constructing any player-facing screens.
  await LocalGameDatabase.instance;
  if (AbqariFirebaseConfig.isConfigured) {
    // Register the FCM background handler before runApp; all network failures
    // are non-fatal and do not block the offline-first application shell.
    await PushNotificationService.instance
        .initialize()
        .timeout(const Duration(seconds: 4), onTimeout: () => false);
  }
  await AppSettingsController.instance
      .load()
      .timeout(const Duration(seconds: 3), onTimeout: () {});
  if (AppConfig.supabaseConfigured) {
    final initialization = Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
    try {
      // Startup is bounded: local play must remain available during outages.
      await initialization.timeout(const Duration(seconds: 8));
      AuthRecoveryStatus.attach(Supabase.instance.client);
    } on TimeoutException {
      debugPrint('Supabase initialization timed out; starting in offline mode.');
      // If initialization finishes later, attach recovery handling without
      // blocking the offline-first application startup.
      unawaited(initialization.then<void>(
        (_) => AuthRecoveryStatus.attach(Supabase.instance.client),
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Delayed Supabase initialization failed: $error');
        },
      ));
    } catch (error) {
      debugPrint('Supabase initialization failed; starting in offline mode: $error');
    }
  }
  // Start optional ads without delaying the first screen. Guests and profiles
  // with unknown age are conservatively served child-safe ad requests.
  unawaited(AdsService.instance.initialize());
  runApp(const ProviderScope(child: AbqariApp()));
}

class AbqariApp extends StatelessWidget {
  const AbqariApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) => MaterialApp(
        title: 'العبقري | AL ABQARI',
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        navigatorKey: PushNotificationService.navigatorKey,
        navigatorObservers: [AppFeedbackNavigatorObserver()],
        theme: buildAbqariTheme(highContrast: settings.highContrast),
        darkTheme: buildAbqariDarkTheme(highContrast: settings.highContrast),
        themeMode: settings.themeMode,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(textScaler: TextScaler.linear(settings.textScale)),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const WelcomeScreen(),
      ),
    );
  }
}
