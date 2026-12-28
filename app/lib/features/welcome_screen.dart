import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_bootstrap.dart';
import '../core/app_config.dart';
import '../core/app_settings.dart';
import '../core/local_progress_store.dart';
import '../core/mascot_catalog.dart';
import '../core/mascot_selection.dart';
import '../core/push_notification_service.dart';
import '../widgets/mascot_3d_preview.dart';
import 'main_shell.dart';

/// First screen: Supabase email OTP sign-in, with an offline guest path.
/// The game always opens on the Home tab; Account is available from navigation.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final LocalProgressStore _store = LocalProgressStore();
  StreamSubscription<AuthState>? _authSubscription;
  bool _codeSent = false;
  bool _busy = false;
  bool _opening = false;
  bool _activatingAccount = false;
  String? _message;
  bool _messageIsError = false;

  SupabaseClient? get _client {
    if (!AppConfig.supabaseConfigured || !AppBootstrap.supabaseReady) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    AppBootstrap.revision.addListener(_onBootstrapChanged);
    _onBootstrapChanged();
  }

  @override
  void dispose() {
    AppBootstrap.revision.removeListener(_onBootstrapChanged);
    unawaited(_authSubscription?.cancel());
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  void _onBootstrapChanged() {
    if (!mounted || !AppBootstrap.supabaseReady) return;
    final client = _client;
    if (client == null) return;
    _authSubscription ??= client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedIn && mounted) {
        unawaited(_activateSignedInPlayer());
      }
    });
    if (client.auth.currentSession != null) {
      unawaited(_activateSignedInPlayer());
    }
    setState(() {});
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _messageIsError = isError;
    });
  }

  Future<void> _sendCode() async {
    unawaited(AppFeedback.tap());
    final client = _client;
    final email = _email.text.trim().toLowerCase();
    if (client == null) {
      _showMessage(
        AppConfig.supabaseConfigured
            ? 'خدمة الحساب قيد الاتصال. حاول بعد لحظات.'
            : 'إعدادات Supabase غير مكتملة. يمكنك المتابعة كضيف.',
        isError: true,
      );
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)) {
      _showMessage('أدخل بريداً إلكترونياً صحيحاً.', isError: true);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await client.auth.signInWithOtp(
        email: email,
        shouldCreateUser: true,
        data: {'display_name': email.split('@').first},
      ).timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(() {
        _email.text = email;
        _codeSent = true;
      });
      _showMessage('أرسلنا رمز تحقق من 6 أرقام إلى بريدك الإلكتروني.');
    } on AuthException catch (error) {
      _showMessage(_friendlyAuthError(error.message), isError: true);
    } catch (_) {
      _showMessage('تعذر إرسال الرمز. تحقق من الاتصال ثم حاول مجدداً.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyCode() async {
    unawaited(AppFeedback.tap());
    final client = _client;
    final email = _email.text.trim().toLowerCase();
    final token = _code.text.trim();
    if (client == null) {
      _showMessage('خدمة الحساب غير متاحة حالياً.', isError: true);
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(token)) {
      _showMessage('أدخل رمز التحقق المكوّن من 6 أرقام.', isError: true);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await client.auth.verifyOTP(email: email, token: token, type: OtpType.email);
      await _activateSignedInPlayer();
    } on AuthException catch (error) {
      _showMessage(_friendlyAuthError(error.message), isError: true);
    } catch (_) {
      _showMessage('الرمز غير صالح أو انتهت صلاحيته. أرسل رمزاً جديداً.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _activateSignedInPlayer() async {
    if (_activatingAccount || _opening || !mounted) return;
    final client = _client;
    final session = client?.auth.currentSession;
    if (client == null || session == null) return;
    _activatingAccount = true;
    if (mounted) setState(() => _busy = true);
    try {
      final preferredPlayerId = await _store.activePlayerId();
      final rawPlayerId = await client.rpc(
        'ensure_single_player_profile_secure',
        params: {'p_preferred_player_id': preferredPlayerId},
      ).timeout(const Duration(seconds: 12));
      final playerId = rawPlayerId?.toString() ?? '';
      if (playerId.isEmpty || playerId == 'null') {
        throw const FormatException('تعذر تجهيز ملف اللاعب.');
      }
      await _store.setActivePlayerId(playerId);
      final accessToken = client.auth.currentSession?.accessToken;
      if (accessToken != null && accessToken.isNotEmpty) {
        unawaited(() async {
          await PushNotificationService.instance.bind(
            playerId: playerId,
            accessToken: accessToken,
            deviceId: await _store.installationId(),
            requestPermission: true,
          );
        }());
      }
      if (!mounted) return;
      _code.clear();
      await _openGame();
    } on AuthException catch (error) {
      _showMessage(_friendlyAuthError(error.message), isError: true);
    } catch (_) {
      _showMessage(
        'تم التحقق من البريد، لكن تعذر تجهيز ملف اللاعب الآن. تحقق من اتصال Supabase ثم أعد المحاولة.',
        isError: true,
      );
    } finally {
      _activatingAccount = false;
      if (mounted && !_opening) setState(() => _busy = false);
    }
  }

  String _friendlyAuthError(String raw) {
    final message = raw.toLowerCase();
    if (message.contains('rate limit') || message.contains('too many')) {
      return 'أرسلت طلبات كثيرة. انتظر قليلاً ثم حاول مجدداً.';
    }
    if (message.contains('expired') || message.contains('invalid')) {
      return 'رمز التحقق غير صحيح أو انتهت صلاحيته.';
    }
    if (message.contains('smtp') || message.contains('email')) {
      return 'تعذر إرسال رسالة التحقق. راجع إعدادات البريد في Supabase.';
    }
    return 'تعذر إكمال تسجيل الدخول. تحقق من الاتصال وحاول مرة أخرى.';
  }

  Future<void> _resendCode() async {
    _code.clear();
    await _sendCode();
  }

  Future<void> _continueAsGuest() async {
    if (_busy || _opening) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final client = _client;
      if (client?.auth.currentSession != null) {
        await PushNotificationService.instance.unbind();
        await client!.auth.signOut();
      }
      // Guest progress remains in its own durable local scope; nothing is deleted.
      await _store.setActivePlayerId(null);
      await _openGame();
    } catch (_) {
      _showMessage('تعذر بدء وضع الضيف. حاول مرة أخرى.', isError: true);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openGame() async {
    if (_opening || !mounted) return;
    _opening = true;
    unawaited(AppFeedback.tap());
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const MainShell(initialIndex: 0),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final letters = 'العبقري'.split('');
    const tileColors = <Color>[
      Color(0xFFFFC94F), Color(0xFFFFD66B), Color(0xFFFFB84D),
      Color(0xFFFFD66B), Color(0xFFFFC94F), Color(0xFFFFB84D),
      Color(0xFFFFD66B),
    ];
    final authReady = _client != null;
    final authConfigured = AppConfig.supabaseConfigured;
    final hasSession = _client?.auth.currentSession != null;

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
              const Positioned(bottom: 100, right: -90, child: _GlowCircle(size: 260, color: Color(0xFF714BD4))),
              const Positioned(top: 78, right: 25, child: _Sparkle(color: Color(0xFFFFD36A), size: 22)),
              const Positioned(top: 250, left: 36, child: _Sparkle(color: Color(0xFF76E7DF), size: 16)),
              ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                children: [
                  const Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text('AL ABQARI', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w900, letterSpacing: 2.4, fontSize: 12)),
                  ),
                  const SizedBox(height: 20),
                  const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD36A), size: 30),
                  const SizedBox(height: 12),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 5,
                      children: List<Widget>.generate(letters.length, (index) => Transform.rotate(
                        angle: (index.isEven ? -1 : 1) * (index % 3 + 1) * .018,
                        child: Container(
                          width: 38,
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: tileColors[index],
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: const Color(0xFFFFE9A6), width: 1.5),
                            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 6))],
                          ),
                          child: Text(letters[index], style: const TextStyle(color: Color(0xFF4B2A12), fontSize: 29, fontWeight: FontWeight.w900)),
                        ),
                      )),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('العبقري', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  const Text('ألغاز • ذاكرة • تحديات', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFCDEFF2), fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 104,
                    child: ValueListenableBuilder<String>(
                      valueListenable: MascotSelectionController.instance.activeKey,
                      builder: (context, mascotKey, _) {
                        final model = AbqariMascotCatalog.modelForAvatar(mascotKey);
                        final poster = AbqariMascotCatalog.assetForAvatar(mascotKey);
                        return model == null
                            ? (poster == null
                                ? const Center(child: Icon(Icons.pets_rounded, color: Colors.white, size: 54))
                                : Image.asset(poster, fit: BoxFit.contain))
                            : Mascot3DPreview(modelAsset: model, alt: 'رفيق العبقري', posterAsset: poster, backgroundColor: Colors.transparent);
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .96),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFB7F1D6), width: 1.5),
                      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 8))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('أهلاً بك في مغامرة العبقري!', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF123E52), fontSize: 19, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 5),
                        const Text('سجّل دخولك لحفظ تقدمك ومتابعته على أجهزتك.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF607783), height: 1.4)),
                        const SizedBox(height: 15),
                        TextField(
                          controller: _email,
                          enabled: !_busy && !_codeSent && authReady,
                          keyboardType: TextInputType.emailAddress,
                          textDirection: TextDirection.ltr,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email_outlined), filled: true),
                        ),
                        if (_codeSent) ...[
                          const SizedBox(height: 10),
                          TextField(
                            controller: _code,
                            enabled: !_busy,
                            keyboardType: TextInputType.number,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            maxLength: 6,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onSubmitted: (_) => unawaited(_verifyCode()),
                            decoration: const InputDecoration(labelText: 'رمز التحقق المرسل إلى بريدك', counterText: '', prefixIcon: Icon(Icons.pin_outlined), filled: true),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: _busy || !authReady ? null : (_codeSent ? _verifyCode : _sendCode),
                            icon: _busy
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Icon(_codeSent ? Icons.verified_rounded : Icons.mark_email_read_rounded),
                            label: Text(_busy ? 'جارٍ التنفيذ...' : (_codeSent ? 'تحقق وابدأ اللعب' : 'إرسال رمز تسجيل الدخول')),
                          ),
                        ),
                        if (_codeSent) ...[
                          TextButton(onPressed: _busy ? null : _resendCode, child: const Text('إعادة إرسال الرمز')),
                          TextButton(onPressed: _busy ? null : () => setState(() { _codeSent = false; _code.clear(); _message = null; }), child: const Text('تغيير البريد الإلكتروني')),
                        ],
                        if (!authConfigured)
                          const Padding(
                            padding: EdgeInsets.only(top: 9),
                            child: Text('تسجيل الدخول السحابي يحتاج إعداد مفاتيح Supabase في Codemagic. وضع الضيف متاح الآن.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF9A5B25), fontSize: 12, height: 1.4)),
                          )
                        else if (!authReady)
                          const Padding(
                            padding: EdgeInsets.only(top: 9),
                            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 8), Text('جارٍ الاتصال بخدمة الحساب...', style: TextStyle(color: Color(0xFF607783), fontSize: 12))]),
                          ),
                        if (_message != null) ...[
                          const SizedBox(height: 10),
                          Text(_message!, textAlign: TextAlign.center, style: TextStyle(color: _messageIsError ? const Color(0xFFB3261E) : const Color(0xFF167B58), fontWeight: FontWeight.w700, height: 1.4)),
                        ],
                        if (hasSession && !_opening) ...[
                          const SizedBox(height: 5),
                          TextButton.icon(
                            onPressed: _busy ? null : _activateSignedInPlayer,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('إعادة المحاولة والمتابعة بالحساب'),
                          ),
                        ],
                        const SizedBox(height: 11),
                        const Row(children: [Expanded(child: Divider()), Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('أو', style: TextStyle(color: Color(0xFF82939A)))), Expanded(child: Divider())]),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _continueAsGuest,
                          icon: const Icon(Icons.sports_esports_rounded),
                          label: const Text('العب كضيف دون إنشاء حساب'),
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: const Color(0xFF0D5B62), side: const BorderSide(color: Color(0xFF64C9BF), width: 1.5)),
                        ),
                        const SizedBox(height: 5),
                        const Text('تقدم الضيف يُحفظ على هذا الجهاز، ويمكن ربطه بحساب لاحقاً.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF71848C), fontSize: 11, height: 1.4)),
                      ],
                    ),
                  ),
                ],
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
