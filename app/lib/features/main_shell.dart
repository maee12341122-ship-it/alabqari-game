import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_settings.dart';
import '../core/app_config.dart';
import 'account_screen.dart';
import 'achievements_screen.dart';
import 'engagement_hub_screen.dart';
import 'home_screen.dart';

/// Persistent four-tab navigation shell. Pages are created lazily and kept
/// alive after first visit, so switching tabs does not reset in-flight state.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _selectedIndex;
  StreamSubscription<AuthState>? _authSubscription;
  late final List<Widget?> _pages = [const HomeScreen(), null, null, null];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex.clamp(0, 3).toInt();
    if (_selectedIndex != 0) {
      _pages[_selectedIndex] = switch (_selectedIndex) {
        1 => const EngagementHubScreen(),
        2 => const AchievementsScreen(),
        3 => const AccountScreen(),
        _ => const HomeScreen(),
      };
    }
    if (AppConfig.supabaseConfigured) {
      try {
        final client = Supabase.instance.client;
        _authSubscription = client.auth.onAuthStateChange.listen((state) {
          if (state.event == AuthChangeEvent.signedIn && mounted) _select(0);
        });
        // Keep returning players on Home. A successful email OTP sign-in
        // always returns the player to the game.
      } catch (_) {
        // Supabase initialization may have timed out; guest play remains available.
        debugPrint('Supabase auth listener is unavailable; guest mode remains active.');
      }
    }
  }

  @override
  void dispose() {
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
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'حسابي'),
          ],
        ),
      );
}
