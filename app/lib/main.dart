import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/local_game_database.dart';
import 'core/app_bootstrap.dart';
import 'core/app_settings.dart';
import 'core/theme.dart';
import 'core/push_notification_service.dart';
import 'core/mascot_selection.dart';
import 'widgets/floating_mascot_companion.dart';
import 'features/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Open the durable local database and migrate gameplay records from the old
  // SharedPreferences store before constructing any player-facing screens.
  // Local storage is prepared before the first frame when possible. A
  // settings migration error must never prevent the player opening the game.
  await LocalGameDatabase.instance;
  await MascotSelectionController.instance.load();
  try {
    await AppSettingsController.instance
        .load()
        .timeout(const Duration(seconds: 2), onTimeout: () {});
  } catch (error) {
    debugPrint('Settings are unavailable at startup; using defaults: $error');
  }
  runApp(const ProviderScope(child: AbqariApp()));
  // Supabase Realtime and optional cloud services start after the first frame.
  // They never gate the local catalog or offline gameplay.
  WidgetsBinding.instance.addPostFrameCallback((_) => AppBootstrap.start());
}

class AbqariApp extends StatelessWidget {
  const AbqariApp({
    super.key,
    this.startupEntryFuture,
    this.persistWelcomeEntryState,
  });

  /// Optional pre-resolved entry state for widget tests. The production app
  /// leaves this null so StartupScreen reads the durable local state itself.
  final Future<bool>? startupEntryFuture;
  final Future<void> Function()? persistWelcomeEntryState;

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) => MaterialApp(
        title: 'العبقري الصغير | AL ABQARI',
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        navigatorKey: PushNotificationService.navigatorKey,
        navigatorObservers: [AppFeedbackNavigatorObserver(), appRouteObserver],
        theme: buildAbqariTheme(highContrast: settings.highContrast),
        darkTheme: buildAbqariDarkTheme(highContrast: settings.highContrast),
        themeMode: settings.themeMode,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(textScaler: TextScaler.linear(settings.textScale)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                child ?? const SizedBox.shrink(),
                // Keep the companion as a transparent app-level layer.
                // Its hint uses Semantics, so it does not need a separate Overlay
                // that could cover dialogs and other modal routes.
                const FloatingMascotCompanion(),
              ],
            ),
          );
        },
        home: StartupScreen(
          entryStateFuture: startupEntryFuture,
          persistEntryState: persistWelcomeEntryState,
        ),
      ),
    );
  }
}
