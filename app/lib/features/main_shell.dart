import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_settings.dart';
import '../core/app_bootstrap.dart';
import '../core/app_config.dart';
import 'account_screen.dart';
import 'achievements_screen.dart';
import 'engagement_hub_screen.dart';
import 'home_screen.dart';

/// Persistent four-tab navigation shell. Pages are created lazily and kept
/// alive after first visit, so switching tabs does not reset in-flight state.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    this.initialIndex = 0,
    this.initialHomeSnapshot,
  });

  final int initialIndex;
  final HomeStartupSnapshot? initialHomeSnapshot;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _selectedIndex;
  StreamSubscription<AuthState>? _authSubscription;
  bool _authListenerAttached = false;
  late final List<Widget?> _pages = [
    HomeScreen(startupSnapshot: widget.initialHomeSnapshot),
    null,
    null,
    null,
  ];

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
    // Supabase is deliberately initialized after the first local screen.
    // Subscribe to bootstrap readiness so sign-in events are not missed when
    // the service becomes available after this shell has already opened.
    AppBootstrap.revision.addListener(_onBootstrapChanged);
    _onBootstrapChanged();
  }

  void _onBootstrapChanged() {
    if (AppBootstrap.supabaseReady) _attachAuthListener();
  }

  void _attachAuthListener() {
    if (_authListenerAttached || !AppBootstrap.supabaseReady || !AppConfig.supabaseConfigured) return;
    try {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.signedIn && mounted) _select(0);
      });
      _authListenerAttached = true;
    } catch (_) {
      debugPrint('Supabase auth listener is unavailable; guest play remains active.');
    }
  }

  @override
  void dispose() {
    AppBootstrap.revision.removeListener(_onBootstrapChanged);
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
