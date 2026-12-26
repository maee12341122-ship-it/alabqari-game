import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/api_client.dart';
import '../core/app_settings.dart';
import '../core/app_config.dart';
import '../core/local_progress_store.dart';
import '../core/theme.dart';
import 'settings_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _store = LocalProgressStore();
  final _api = ApiClient();
  StreamSubscription<AuthState>? _authSubscription;
  bool _codeSent = false;
  bool _busy = false;
  String? _message;
  bool _error = false;
  String? _accountEmail;
  String? _playerId;

  SupabaseClient? get _client {
    if (!AppConfig.supabaseConfigured) return null;
    try { return Supabase.instance.client; } catch (_) { return null; }
  }

  @override
  void initState() {
    super.initState();
    final client = _client;
    if (client != null) {
      _authSubscription = client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.signedIn) unawaited(_loadAccount());
        if (state.event == AuthChangeEvent.signedOut && mounted) {
          setState(() { _accountEmail = null; _playerId = null; });
        }
      });
    }
    unawaited(_loadAccount());
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    unawaited(_authSubscription?.cancel());
    _api.close();
    super.dispose();
  }

  void _show(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() { _message = message; _error = isError; });
  }

  Future<void> _loadAccount() async {
    final user = _client?.auth.currentUser;
    if (user == null) return;
    if (mounted) setState(() => _accountEmail = user.email);
    try {
      final preferred = await _store.activePlayerId();
      final raw = await _client!.rpc(
        'ensure_single_player_profile_secure',
        params: {'p_preferred_player_id': preferred},
      ).timeout(const Duration(seconds: 8));
      final id = raw?.toString() ?? '';
      if (id.isNotEmpty && id != 'null') {
        await _store.setActivePlayerId(id);
        if (mounted) setState(() => _playerId = id);
        await _syncGuestProgress(id);
      }
    } catch (_) {
      // Keep the authenticated session and local data available. The profile
      // RPC can be retried after Migration 0027 is applied or connectivity returns.
      if (mounted) _show('تم التحقق من بريدك. يمكنك اللعب الآن، وسيُربط تقدمك بالحساب عند اكتمال الاتصال.');
    }
  }

  Future<void> _sendCode() async {
    unawaited(AppFeedback.tap());
    final client = _client;
    final email = _email.text.trim().toLowerCase();
    if (client == null) {
      _show('الاتصال بالحساب غير مهيأ حالياً.', isError: true);
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _show('أدخل بريداً إلكترونياً صحيحاً.', isError: true);
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      await client.auth.signInWithOtp(
        email: email,
        shouldCreateUser: true,
        data: {'display_name': email.split('@').first},
      );
      if (!mounted) return;
      setState(() { _codeSent = true; _email.text = email; });
      _show('أرسلنا رمزاً من 6 أرقام إلى بريدك الإلكتروني.');
    } on AuthException catch (error) {
      _show(_friendlyAuthError(error.message), isError: true);
    } catch (_) {
      _show('تعذر إرسال الرمز. تحقق من الاتصال وحاول مجدداً.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyCode() async {
    unawaited(AppFeedback.tap());
    final client = _client;
    final email = _email.text.trim().toLowerCase();
    final token = _code.text.trim();
    if (client == null) return;
    if (!RegExp(r'^\d{6}$').hasMatch(token)) {
      _show('أدخل رمز التحقق المكوّن من 6 أرقام.', isError: true);
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      await client.auth.verifyOTP(email: email, token: token, type: OtpType.email);
      await _loadAccount();
      if (!mounted) return;
      _code.clear();
      setState(() => _codeSent = false);
      _show('تم التحقق. يمكنك اللعب الآن.');
    } on AuthException catch (error) {
      _show(_friendlyAuthError(error.message), isError: true);
    } catch (_) {
      _show('الرمز غير صالح أو انتهت صلاحيته. أرسل رمزاً جديداً.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyAuthError(String raw) {
    final message = raw.toLowerCase();
    if (message.contains('rate limit') || message.contains('too many')) return 'أرسلت طلبات كثيرة. انتظر قليلاً ثم حاول مجدداً.';
    if (message.contains('expired') || message.contains('invalid')) return 'الرمز غير صحيح أو انتهت صلاحيته.';
    if (message.contains('smtp') || message.contains('email')) return 'لم تصل رسالة التحقق. راجع إعدادات البريد في Supabase أو حاول لاحقاً.';
    return 'تعذر إكمال التحقق. حاول مرة أخرى.';
  }

  Future<void> _resendCode() async {
    _code.clear();
    await _sendCode();
  }

  Future<void> _syncGuestProgress(String playerId) async {
    final client = _client;
    final token = client?.auth.currentSession?.accessToken;
    if (client == null || token == null || !AppConfig.apiConfigured || !(await _store.hasPendingSync())) return;
    try {
      final revision = await _store.pendingSyncRevision();
      final rows = await _store.exportSyncProgress();
      if (rows.isEmpty) {
        await _store.markPendingSyncCompleted(syncedRevision: revision);
        return;
      }
      await _api.claimGuestProgress(
        accessToken: token,
        playerId: playerId,
        claimId: await _store.pendingSyncOperationId(playerId: playerId),
        progress: rows,
      );
      final cloud = await _api.getProgress(accessToken: token, playerId: playerId);
      final progress = cloud['progress'];
      if (progress is List) await _store.importCloudProgress(progress);
      final wallet = cloud['wallet'];
      if (wallet is Map) {
        await _store.setCloudWallet(
          coins: (wallet['coins_balance'] as num?)?.toInt() ?? 0,
          xp: (wallet['xp_balance'] as num?)?.toInt() ?? 0,
        );
      }
      await _store.markPendingSyncCompleted(syncedRevision: revision);
    } catch (_) {
      // Pending local progress is retained and retried from HomeScreen.
    }
  }

  Future<void> _signOut() async {
    unawaited(AppFeedback.back());
    try {
      await _client?.auth.signOut();
      if (mounted) {
        setState(() { _accountEmail = null; _playerId = null; _codeSent = false; });
        _show('تم تسجيل الخروج.');
      }
    } catch (_) {
      _show('تعذر تسجيل الخروج الآن.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _client?.auth.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الحساب'),
        actions: [
          IconButton(
            tooltip: 'الإعدادات',
            onPressed: () {
              unawaited(AppFeedback.tap());
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [AbqariColors.purple, AbqariColors.navy]),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(children: [
              const Icon(Icons.verified_rounded, color: Color(0xFFFFD36A), size: 38),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('حساب العبقري', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 5),
                Text(user == null ? 'ادخل برمز يصل إلى بريدك' : 'حسابك متصل', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ])),
            ]),
          ),
          const SizedBox(height: 22),
          if (!AppConfig.supabaseConfigured)
            const _AccountMessage('خدمة الحساب غير مهيأة. يمكنك اللعب محلياً حتى إعداد Supabase.'),
          if (user != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AbqariColors.border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(Icons.check_circle_rounded, color: AbqariColors.green), SizedBox(width: 8), Text('تم التحقق', style: TextStyle(color: AbqariColors.green, fontWeight: FontWeight.w900))]),
                const SizedBox(height: 12),
                Text(_accountEmail ?? user.email ?? '', textDirection: TextDirection.ltr, style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(_playerId == null ? 'يتم تجهيز تقدمك...' : 'تقدمك مرتبط بهذا الحساب.', style: const TextStyle(color: AbqariColors.muted, fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _busy ? null : _signOut,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('تسجيل الخروج'),
              style: OutlinedButton.styleFrom(foregroundColor: AbqariColors.navy),
            ),
          ] else ...[
            TextField(
              controller: _email,
              enabled: !_busy && !_codeSent,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email_outlined)),
            ),
            if (_codeSent) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _code,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) { unawaited(_verifyCode()); },
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'رمز التحقق', counterText: '', prefixIcon: Icon(Icons.pin_outlined)),
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 16),
            SizedBox(
              height: 56,
              child: FilledButton.icon(
                onPressed: _busy ? null : (_codeSent ? _verifyCode : _sendCode),
                icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Icon(_codeSent ? Icons.verified_rounded : Icons.mark_email_read_rounded),
                label: Text(_busy ? 'جارٍ التنفيذ...' : (_codeSent ? 'تحقق من الرمز' : 'إرسال رمز التحقق')),
              ),
            ),
            if (_codeSent) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: _busy ? null : _resendCode, child: const Text('إعادة إرسال الرمز')),
              TextButton(onPressed: _busy ? null : () => setState(() { _codeSent = false; _code.clear(); }), child: const Text('تغيير البريد الإلكتروني')),
            ],
          ],
          if (_message != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(color: _error ? const Color(0xFFFFE8E8) : const Color(0xFFE5F7EF), borderRadius: BorderRadius.circular(14)),
              child: Text(_message!, style: TextStyle(color: _error ? const Color(0xFF9C2F39) : const Color(0xFF126B49), fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountMessage extends StatelessWidget {
  const _AccountMessage(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFFFFF2D7), borderRadius: BorderRadius.circular(14)),
    child: Text(text, style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w700)),
  );
}
