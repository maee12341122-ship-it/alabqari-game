import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_settings.dart';
import '../core/app_config.dart';
import '../core/auth_recovery.dart';
import '../core/theme.dart';
import 'account_screen.dart';
import 'achievements_screen.dart';
import 'engagement_hub_screen.dart';
import 'home_screen.dart';

/// Persistent four-tab navigation shell. Pages are created lazily and kept
/// alive after first visit, so switching tabs does not reset in-flight state.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  StreamSubscription<AuthState>? _authSubscription;
  late final List<Widget?> _pages = [const HomeScreen(), null, null, null];

  @override
  void initState() {
    super.initState();
    AuthRecoveryStatus.pending.addListener(_openRecoveryTab);
    if (AuthRecoveryStatus.pending.value) _select(3);
    if (AppConfig.supabaseConfigured) {
      try {
        final client = Supabase.instance.client;
        _authSubscription = client.auth.onAuthStateChange.listen((state) {
          if (state.event == AuthChangeEvent.signedIn && mounted) _select(3);
        });
        // Keep returning players on Home. Active sign-in events and password
        // recovery links still open the account tab when user action is needed.
      } catch (_) {
        // Supabase initialization may have timed out; guest play remains available.
        debugPrint('Supabase auth listener is unavailable; guest mode remains active.');
      }
    }
  }

  void _openRecoveryTab() {
    if (AuthRecoveryStatus.pending.value && mounted) _select(3);
  }

  @override
  void dispose() {
    AuthRecoveryStatus.pending.removeListener(_openRecoveryTab);
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }

  void _select(int index) {
    if (index < 0 || index >= _pages.length) return;
    unawaited(AppFeedback.tap());
    setState(() {
      _selectedIndex = index;
      _pages[index] ??= switch (index) {
        1 => const EngagementHubScreen(),
        2 => const AchievementsScreen(),
        3 => const AccountScreen(),
        _ => const HomeScreen(),
      };
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            for (final page in _pages) page ?? const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _select,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events_rounded), label: 'المنافسة'),
            NavigationDestination(icon: Icon(Icons.military_tech_outlined), selectedIcon: Icon(Icons.military_tech_rounded), label: 'الإنجازات'),
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'ملفي'),
          ],
        ),
      );
}
