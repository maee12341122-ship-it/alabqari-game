import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_config.dart';
import 'core/theme.dart';
import 'features/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.supabaseConfigured) {
    try {
      // Startup must not depend on network or remote storage availability.
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabasePublishableKey,
      ).timeout(const Duration(seconds: 8));
    } on TimeoutException {
      debugPrint('Supabase initialization timed out; starting in offline mode.');
    } catch (error) {
      debugPrint('Supabase initialization failed; starting in offline mode: $error');
    }
  }
  runApp(const ProviderScope(child: AbqariApp()));
}

class AbqariApp extends StatelessWidget {
  const AbqariApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'العبقري | AL ABQARI',
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        debugShowCheckedModeBanner: false,
        theme: buildAbqariTheme(),
        home: const HomeScreen(),
      );
}
