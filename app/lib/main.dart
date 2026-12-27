import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/local_game_database.dart';
import 'core/app_bootstrap.dart';
import 'core/mascot_selection.dart';
import 'core/push_notification_service.dart';
import 'core/app_settings.dart';
import 'core/theme.dart';
import 'features/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Only durable local storage is prepared before the first screen. This keeps
  // offline startup deterministic without waiting for Firebase or Supabase.
  await LocalGameDatabase.instance;
  await MascotSelectionController.instance.load();
  runApp(const ProviderScope(child: AbqariApp()));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    AppBootstrap.start();
  });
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
