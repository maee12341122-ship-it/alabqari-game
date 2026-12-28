import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/local_game_database.dart';
import 'core/app_bootstrap.dart';
import 'core/app_settings.dart';
import 'core/theme.dart';
import 'core/push_notification_service.dart';
import 'features/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Open the durable local database and migrate gameplay records from the old
  // SharedPreferences store before constructing any player-facing screens.
  // Local storage is prepared before the first frame when possible. A
  // settings migration error must never prevent the player opening the game.
  await LocalGameDatabase.instance;
  try {
    await AppSettingsController.instance
        .load()
        .timeout(const Duration(seconds: 2), onTimeout: () {});
  } catch (error) {
    debugPrint('Settings are unavailable at startup; using defaults: $error');
  }
  runApp(const ProviderScope(child: AbqariApp()));
  // Supabase refresh, Firebase/FCM setup and optional services are deliberately
  // started after the first frame. They never gate local catalog or gameplay.
  WidgetsBinding.instance.addPostFrameCallback((_) => AppBootstrap.start());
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
