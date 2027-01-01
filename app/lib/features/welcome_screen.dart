import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/local_game_database.dart';
import '../core/local_progress_store.dart';
import 'main_shell.dart';
import 'home_screen.dart';
import 'account_screen.dart';

class StartupScreen extends StatefulWidget {
  const StartupScreen({
    super.key,
    this.entryStateFuture,
    this.initialHomeSnapshot,
    this.persistEntryState,
  });

  static const hasEnteredGameKey = 'alabqari.has_entered_game.v1';

  /// Optional pre-resolved state for widget tests. The production app leaves
  /// this null and performs the same local check during normal startup.
  final Future<bool>? entryStateFuture;
  final HomeStartupSnapshot? initialHomeSnapshot;
  final Future<void> Function()? persistEntryState;

  /// Determines whether this installation has already entered the game.
  /// Kept in one place so startup and widget tests exercise identical logic.
  static Future<bool> resolveEntryState() async {
    debugPrint('[cold-resume] StartupScreen: checking local entry state');
    try {
      if (await LocalGameKeyValueStore.instance
              .getBool(StartupScreen.hasEnteredGameKey) ==
          true) {
        return true;
      }
      final store = LocalProgressStore();
      debugPrint('[cold-resume] StartupScreen: checking active level');
      final activeLevel = await store.activeLevelId();
      debugPrint('[cold-resume] StartupScreen: active level ${activeLevel == null ? 'absent' : 'present'}');
      if (activeLevel != null && activeLevel.isNotEmpty) return true;
      // Existing installations that predate the welcome flag should not be
      // sent back through onboarding when they already have saved progress.
      debugPrint('[cold-resume] StartupScreen: checking saved progress');
      final hasProgress = (await store.allProgress()).isNotEmpty;
      debugPrint('[cold-resume] StartupScreen: progress check complete');
      return hasProgress;
    } catch (error) {
      debugPrint('[cold-resume] StartupScreen: local entry check failed: $error');
      return false;
    }
  }

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  late final Future<bool> _hasEnteredGame =
      widget.entryStateFuture ?? StartupScreen.resolveEntryState();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _hasEnteredGame,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return snapshot.data!
              ? MainShell(
                  initialIndex: 0,
                  initialHomeSnapshot: widget.initialHomeSnapshot,
                )
              : WelcomeScreen(persistEntryState: widget.persistEntryState);
        },
      );
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.persistEntryState});

  final Future<void> Function()? persistEntryState;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _logoController;
  late final Animation<double> _logoFloat;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _logoFloat = Tween<double>(begin: -7, end: 7).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    super.dispose();
  }

  Future<void> _openGame(BuildContext context) async {
    unawaited(AppFeedback.tap());
    // Remember that onboarding is complete so the next cold launch opens the
    // playable Home directly instead of showing the welcome page again.
    try {
      if (widget.persistEntryState != null) {
        await widget.persistEntryState!();
      } else {
        await LocalGameKeyValueStore.instance.setBool(
          StartupScreen.hasEnteredGameKey,
          true,
        );
      }
    } catch (_) {
      // A local-storage hiccup must never prevent guest play.
    }
    if (!context.mounted) return;
    const tab = 0;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const MainShell(initialIndex: tab),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  void _openAccount(BuildContext context) {
    unawaited(AppFeedback.tap());
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AccountScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF071B3B), Color(0xFF0E5970), Color(0xFF102B59)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              const Positioned(top: -70, left: -55, child: _GlowCircle(size: 240, color: Color(0xFF17B7B0))),
              const Positioned(bottom: 100, right: -90, child: _GlowCircle(size: 260, color: Color(0xFF176CC0))),
              const Positioned(top: 78, right: 25, child: _Sparkle(color: Color(0xFFFFD36A), size: 22)),
              const Positioned(top: 250, left: 36, child: _Sparkle(color: Color(0xFF76E7DF), size: 16)),
              const Positioned(bottom: 180, right: 52, child: _Sparkle(color: Color(0xFFFFD36A), size: 18)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
                child: Column(
                  children: [
                    const Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text('AL ABQARI', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w900, letterSpacing: 2.4, fontSize: 12)),
                    ),
                    const Spacer(flex: 2),
                    AnimatedBuilder(
                      animation: _logoFloat,
                      builder: (context, child) {
                        final reduceMotion =
                            AppSettingsController.instance.reduceMotion ||
                            MediaQuery.of(context).disableAnimations;
                        if (reduceMotion) {
                          return child ?? const SizedBox.shrink();
                        }
                        return Transform.translate(
                          offset: Offset(0, _logoFloat.value),
                          child: Transform.rotate(
                            angle: _logoFloat.value * .0018,
                            child: child,
                          ),
                        );
                      },
                      child: Container(
                        width: 184,
                        height: 184,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(38),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x5500C8C2),
                              blurRadius: 34,
                              spreadRadius: 2,
                              offset: Offset(0, 12),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(38),
                          child: Image.asset(
                            'assets/images/brand/app_icon.png',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                              color: const Color(0xFF075A9E),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.psychology_alt_rounded,
                                color: Color(0xFFFFD36A),
                                size: 76,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('العبقري الصغير', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: .3)),
                    const SizedBox(height: 8),
                    const Text('ألغاز • ذاكرة • تحديات', style: TextStyle(color: Color(0xFFCDEFF2), fontSize: 15, fontWeight: FontWeight.w700)),
                    const Spacer(flex: 3),
                    Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), shape: BoxShape.circle, border: Border.all(color: Colors.white24, width: 2)),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Image.asset('assets/images/mascots/owl.png', fit: BoxFit.contain),
                      ),
                    ),
                    const Spacer(flex: 2),
                    SizedBox(
                      width: double.infinity,
                      height: 66,
                      child: FilledButton(
                        onPressed: () => _openGame(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF20B979),
                          foregroundColor: Colors.white,
                          elevation: 8,
                          shadowColor: const Color(0xAA031B34),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0xFFB7F1D6), width: 2)),
                        ),
                        child: const Text('ابدأ اللعب', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () => _openAccount(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF9ADFD8), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        icon: const Icon(Icons.login_rounded),
                        label: const Text('تسجيل الدخول أو إنشاء حساب', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'تقدمك محفوظ على هذا الجهاز، واختر طريقة الدخول أو اربطه بحسابك لاحقاً.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFCDEFF2), fontSize: 11, height: 1.4),
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size, required this.color});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: .13), boxShadow: [BoxShadow(color: color.withValues(alpha: .20), blurRadius: 55, spreadRadius: 18)]),
  );
}

class _Sparkle extends StatelessWidget {
  const _Sparkle({required this.color, required this.size});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Icon(Icons.auto_awesome_rounded, color: color, size: size);
}
