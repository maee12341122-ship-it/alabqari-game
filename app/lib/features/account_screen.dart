import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/api_client.dart';
import '../core/auth_validation.dart';
import '../core/auth_recovery.dart';
import '../core/app_config.dart';
import '../core/ads_service.dart';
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
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _displayName = TextEditingController();
  final _playerName = TextEditingController();
  final _store = LocalProgressStore();
  final _api = ApiClient();
  StreamSubscription<AuthState>? _authSubscription;
  bool _register = false;
  bool _busy = false;
  bool _passwordObscured = true;
  bool _verificationPending = false;
  bool _passwordRecovery = false;
  String _playerKind = 'child';
  String _ageBand = 'early_school';
  List<Map<String, dynamic>> _players = [];
  String? _activePlayer;
  String? _message;
  bool _error = false;
  bool _socialEnabled = false;
  String? _activeCosmeticKey;

  String? _mascotAssetForCosmetic(String? key) => switch (key) {
        'owl_avatar' => 'assets/images/mascots/owl.png',
        'robot_avatar' => 'assets/images/mascots/robot.png',
        'fox_avatar' => 'assets/images/mascots/fox.png',
        'bird_avatar' => 'assets/images/mascots/bird.png',
        _ => null,
      };

  SupabaseClient? get _supabase {
    if (!AppConfig.supabaseConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _passwordRecovery = AuthRecoveryStatus.pending.value;
    AuthRecoveryStatus.pending.addListener(_onPasswordRecoveryChanged);
    final client = _supabase;
    if (client != null) {
      _authSubscription = client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.signedIn && mounted) {
          unawaited(_loadPlayers());
        }
      });
    }
    unawaited(_loadPlayers());
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    AuthRecoveryStatus.pending.removeListener(_onPasswordRecoveryChanged);
    unawaited(_authSubscription?.cancel());
    _displayName.dispose();
    _playerName.dispose();
    _api.close();
    super.dispose();
  }

  void _onPasswordRecoveryChanged() {
    if (!mounted || !AuthRecoveryStatus.pending.value) return;
    setState(() => _passwordRecovery = true);
    _show('أدخل كلمة مرور جديدة لحسابك.');
  }

  Future<void> _loadPlayers() async {
    final saved = await _store.activePlayerId();
    final client = _supabase;
    if (client == null || client.auth.currentUser == null) {
      if (mounted) setState(() => _activePlayer = saved);
      return;
    }
    try {
      final rows = await client
          .from('player_profiles')
          .select('id,display_name,player_kind,age_band,is_active')
          .eq('is_active', true)
          .order('created_at');
      if (!mounted) return;
      final loaded = List<Map<String, dynamic>>.from(rows);
      final savedExists = loaded.any((player) => player['id'] == saved);
      final selected = savedExists ? saved : (loaded.isEmpty ? null : loaded.first['id'] as String);
      setState(() {
        _players = loaded;
        _activePlayer = selected;
      });
      if (selected != null) {
        await _store.setActivePlayerId(selected);
        await _loadParentalSettings(selected);
        await _syncLocalProgress(selected);
        await _loadCloudProgress(selected);
      }
    } catch (error) {
      _show('تعذر تحميل ملفات اللاعبين: $error', isError: true);
    }
  }

  void _show(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _error = isError;
    });
  }

  Future<void> _authenticate() async {
    final client = _supabase;
    if (client == null) return;
    final emailError = AuthValidation.email(_email.text);
    final passwordError = AuthValidation.password(_password.text);
    if (emailError != null || passwordError != null) {
      _show(emailError ?? passwordError!, isError: true);
      return;
    }
    if (_register) {
      final nameError = AuthValidation.displayName(_displayName.text);
      final confirmError = AuthValidation.confirmPassword(
        _password.text,
        _confirmPassword.text,
      );
      if (nameError != null || confirmError != null) {
        _show(nameError ?? confirmError!, isError: true);
        return;
      }
    }

    setState(() => _busy = true);
    try {
      if (_register) {
        final response = await client.auth.signUp(
          email: _email.text.trim().toLowerCase(),
          password: _password.text,
          emailRedirectTo: AppConfig.authRedirectUrl,
          data: {'display_name': _displayName.text.trim()},
        );
        if (response.session == null) {
          if (mounted) setState(() => _verificationPending = true);
          _show('أرسلنا رابط التحقق إلى بريدك. افتح الرسالة لتفعيل الحساب، ثم سجّل الدخول.');
        } else {
          _show('تم إنشاء الحساب وتسجيل الدخول. يمكنك الآن إنشاء ملف اللاعب.');
        }
      } else {
        await client.auth.signInWithPassword(
          email: _email.text.trim().toLowerCase(),
          password: _password.text,
        );
        if (mounted) setState(() => _verificationPending = false);
        _show('تم تسجيل الدخول بنجاح.');
      }
    } on AuthException catch (error) {
      _show(error.message, isError: true);
    } catch (error) {
      _show('تعذر إكمال العملية: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final client = _supabase;
    if (client == null) return;
    setState(() => _busy = true);
    try {
      final launched = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppConfig.authRedirectUrl,
      );
      if (!launched) {
        _show('تعذر فتح صفحة تسجيل الدخول باستخدام Google.', isError: true);
        return;
      }
      _show('أكمل تسجيل الدخول في صفحة Google، وسيعود التطبيق تلقائياً بعد الموافقة.');
    } on AuthException catch (error) {
      _show(error.message, isError: true);
    } catch (_) {
      _show('تعذر بدء تسجيل الدخول باستخدام Google. تحقق من إعداد المزود والاتصال.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    final client = _supabase;
    if (client == null) return;
    final emailError = AuthValidation.email(_email.text);
    if (emailError != null) {
      _show(emailError, isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await client.auth.resetPasswordForEmail(
        _email.text.trim().toLowerCase(),
        redirectTo: AppConfig.authRedirectUrl,
      );
      _show('إذا كان البريد مسجلاً، فستصلك رسالة لاستعادة كلمة المرور. تحقق من صندوق الوارد والرسائل غير المرغوبة.');
    } on AuthException catch (error) {
      _show(error.message, isError: true);
    } catch (_) {
      _show('تعذر إرسال رابط الاستعادة. تحقق من الاتصال وحاول مجدداً.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resendVerification() async {
    final client = _supabase;
    if (client == null) return;
    final emailError = AuthValidation.email(_email.text);
    if (emailError != null) {
      _show(emailError, isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await client.auth.resend(
        type: OtpType.signup,
        email: _email.text.trim().toLowerCase(),
        emailRedirectTo: AppConfig.authRedirectUrl,
      );
      _show('تم طلب إرسال رسالة تحقق جديدة.');
    } on AuthException catch (error) {
      _show(error.message, isError: true);
    } catch (_) {
      _show('تعذر إعادة إرسال رسالة التحقق. حاول لاحقاً.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveRecoveredPassword() async {
    final client = _supabase;
    if (client == null) return;
    final passwordError = AuthValidation.password(_password.text);
    final confirmError = AuthValidation.confirmPassword(
      _password.text,
      _confirmPassword.text,
    );
    if (passwordError != null || confirmError != null) {
      _show(passwordError ?? confirmError!, isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await client.auth.updateUser(UserAttributes(password: _password.text));
      _password.clear();
      _confirmPassword.clear();
      AuthRecoveryStatus.clear();
      if (mounted) setState(() => _passwordRecovery = false);
      _show('تم تحديث كلمة المرور بنجاح.');
    } on AuthException catch (error) {
      _show(error.message, isError: true);
    } catch (_) {
      _show('تعذر تحديث كلمة المرور. افتح رابط استعادة صالحاً وحاول مجدداً.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createPlayer() async {
    final client = _supabase;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    final name = _playerName.text.trim();
    if (name.isEmpty || name.length > 40) {
      _show('اكتب اسماً من حرف إلى ٤٠ حرفاً.', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final row = await client.from('player_profiles').insert({
        'parent_user_id': user.id,
        'player_kind': _playerKind,
        'display_name': name,
        'age_band': _ageBand,
      }).select('id,display_name,player_kind,age_band,is_active').single();
      if (!mounted) return;
      setState(() => _players = [..._players, Map<String, dynamic>.from(row)]);
      await _selectPlayer(row['id'] as String);
      if (!mounted) return;
      _playerName.clear();
      _show('تم إنشاء ملف اللاعب.');
    } on PostgrestException catch (error) {
      _show(error.message, isError: true);
    } catch (error) {
      _show('تعذر إنشاء الملف: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectPlayer(String id) async {
    await _store.setActivePlayerId(id);
    if (mounted) setState(() => _activePlayer = id);
    await _loadParentalSettings(id);
    await _syncLocalProgress(id);
    await _loadCloudProgress(id);
  }

  Future<Map<String, dynamic>?> _syncLocalProgress(String playerId, {bool force = false}) async {
    final client = _supabase;
    final token = client?.auth.currentSession?.accessToken;
    if (client == null || token == null || !AppConfig.apiConfigured) return null;
    if (!force && !(await _store.hasPendingSync())) return null;
    try {
      // Capture the snapshot revision before exporting. If the player records
      // more progress while the request is in flight, the store keeps the
      // outbox dirty and rotates its idempotency key for the next snapshot.
      final syncedRevision = await _store.pendingSyncRevision();
      final rows = await _store.exportSyncProgress();
      if (rows.isEmpty) {
        await _store.markPendingSyncCompleted(syncedRevision: syncedRevision);
        return {'importedLevels': 0};
      }
      final result = await _api.claimGuestProgress(
        accessToken: token,
        playerId: playerId,
        claimId: await _store.pendingSyncOperationId(playerId: playerId),
        progress: rows,
      );

      // Do not close the local outbox merely because the claim request returned.
      // First refresh server-verified progress and wallet; if this fails, retry
      // the same claim id safely on the next connection.
      final cloud = await _api.getProgress(accessToken: token, playerId: playerId);
      final cloudProgress = cloud['progress'];
      if (cloudProgress is List) {
        await _store.importCloudProgress(cloudProgress);
      }
      final wallet = cloud['wallet'];
      if (wallet is Map) {
        await _store.setCloudWallet(
          coins: (wallet['coins_balance'] as num?)?.toInt() ?? 0,
          xp: (wallet['xp_balance'] as num?)?.toInt() ?? 0,
        );
      }
      await _store.markPendingSyncCompleted(syncedRevision: syncedRevision);
      return result;
    } catch (_) {
      // Keep the local queue pending and retry after the next successful connection.
      return null;
    }
  }

  Future<void> _loadCloudProgress(String playerId) async {
    final client = _supabase;
    final token = client?.auth.currentSession?.accessToken;
    if (client == null || token == null || !AppConfig.apiConfigured) return;
    try {
      final data = await _api.getProgress(accessToken: token, playerId: playerId);
      final progress = data['progress'];
      if (progress is List) await _store.importCloudProgress(progress);
      final wallet = data['wallet'];
      if (wallet is Map) {
        await _store.setCloudWallet(
          coins: (wallet['coins_balance'] as num?)?.toInt() ?? 0,
          xp: (wallet['xp_balance'] as num?)?.toInt() ?? 0,
        );
      }
    } catch (_) {
      // Keep the cached local progress available when offline.
    }
  }

  Future<void> _loadParentalSettings(String playerId) async {
    final client = _supabase;
    if (client == null || client.auth.currentUser == null) {
      if (mounted) setState(() => _socialEnabled = false);
      return;
    }
    try {
      final results = await Future.wait([
        client.from('parental_settings')
            .select('social_features_disabled')
            .eq('player_id', playerId)
            .maybeSingle(),
        client.from('player_profiles')
            .select('player_kind')
            .eq('id', playerId)
            .maybeSingle(),
        client.from('player_settings')
            .select('active_cosmetic_key')
            .eq('player_id', playerId)
            .maybeSingle(),
      ]);
      final settings = results[0];
      final profile = results[1];
      final cosmetics = results[2];
      if (mounted) {
        // Missing settings mean social features remain disabled by default.
        setState(() {
          _socialEnabled = settings?['social_features_disabled'] == false;
          _activeCosmeticKey = cosmetics?['active_cosmetic_key'] as String?;
        });
      }
      if (profile?['player_kind'] == 'adult') {
        unawaited(AdsService.instance.initialize().whenComplete(() {
          if (mounted) setState(() {});
        }));
      }
    } catch (_) {
      if (mounted) setState(() => _socialEnabled = false);
    }
  }

  Future<void> _setSocialFeatures(bool enabled) async {
    final client = _supabase;
    final playerId = _activePlayer;
    if (client == null || playerId == null || client.auth.currentUser == null) return;
    setState(() => _busy = true);
    try {
      await client.from('parental_settings').upsert({
        'player_id': playerId,
        'social_features_disabled': !enabled,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      if (mounted) {
        setState(() => _socialEnabled = enabled);
        _show(enabled ? 'تم السماح بتحديات الأصدقاء لهذا الملف.' : 'تم إيقاف تحديات الأصدقاء.');
      }
    } catch (_) {
      _show('تعذر تحديث إعدادات ولي الأمر.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _claimGuestProgress() async {
    final playerId = _activePlayer;
    final user = _supabase?.auth.currentUser;
    if (user == null || playerId == null) {
      _show('سجّل الدخول واختر ملف لاعب أولاً.', isError: true);
      return;
    }
    if (_supabase?.auth.currentSession?.accessToken == null) {
      _show('انتهت جلسة الدخول. سجّل الدخول مجدداً.', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await _syncLocalProgress(playerId, force: true);
      if (response == null) {
        _show('تعذر الاتصال بالخادم. بقي تقدم الجهاز محفوظاً وسيُعاد إرساله عند عودة الاتصال.', isError: true);
      } else {
        await _loadCloudProgress(playerId);
        _show('تمت مزامنة تقدم الجهاز. المراحل المدمجة: ${response['importedLevels'] ?? 0}. لا تُنقل العملات المحلية إلى المحفظة السحابية.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    await _supabase?.auth.signOut();
    await _store.setActivePlayerId(null);
    if (!mounted) return;
    setState(() {
      _players = [];
      _activePlayer = null;
    });
    _show('تم تسجيل الخروج. يمكنك مواصلة اللعب كضيف.');
  }

  @override
  Widget build(BuildContext context) {
    final client = _supabase;
    final user = client?.auth.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الحساب وملفات اللاعبين'),
        actions: [
          IconButton(
            tooltip: 'الإعدادات',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (AppConfig.supabaseConfigured && !AppConfig.apiConfigured)
            const _Notice(
              title: 'الخادم غير مهيأ بعد',
              body: 'تسجيل الدخول وملفات اللاعبين قد تعمل، لكن التحقق السحابي من نتائج المراحل ومزامنة المحفظة غير متاحين حتى ضبط API_BASE_URL ونشر خادم Node.js. التقدم سيبقى محلياً في هذه الحالة.',
            ),
          if (!AppConfig.supabaseConfigured)
            const _Notice(
              title: 'وضع الضيف متاح',
              body: 'اللعب دون حساب متاح. لتسجيل ولي الأمر وربط التقدم، أعد إعداد SUPABASE_URL وSUPABASE_PUBLISHABLE_KEY في Codemagic.',
            )
          else if (client == null)
            const _Notice(
              title: 'الخدمة السحابية غير متاحة مؤقتاً',
              body: 'يمكنك متابعة اللعب كضيف. تعذر تهيئة اتصال الحساب الآن؛ تحقق من الإنترنت وإعدادات Supabase ثم أعد فتح التطبيق.',
            )
          else if (_passwordRecovery) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AbqariColors.navy, AbqariColors.purple]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.lock_reset_rounded, color: AbqariColors.gold, size: 38),
                SizedBox(height: 10),
                Text('تعيين كلمة مرور جديدة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                SizedBox(height: 5),
                Text('اختر كلمة مرور جديدة لحماية حساب ولي الأمر.', style: TextStyle(color: Colors.white70, height: 1.5)),
              ]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _password,
              obscureText: _passwordObscured,
              decoration: InputDecoration(
                labelText: 'كلمة المرور الجديدة',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _passwordObscured = !_passwordObscured),
                  icon: Icon(_passwordObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmPassword,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور', prefixIcon: Icon(Icons.lock_reset_rounded)),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _saveRecoveredPassword,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(_busy ? 'جارٍ الحفظ…' : 'حفظ كلمة المرور الجديدة'),
            ),
          ] else if (user == null) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [AbqariColors.navy, AbqariColors.purple]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.verified_user_rounded, color: AbqariColors.gold, size: 38),
                const SizedBox(height: 10),
                Text(_register ? 'أنشئ حساب ولي الأمر' : 'مرحباً بعودتك', style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                const Text('احفظ تقدم العائلة وانتقل بين أجهزتك بأمان.', style: TextStyle(color: Colors.white70, height: 1.5)),
              ]),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (_register) ...[
                      TextField(
                        controller: _displayName,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'اسم ولي الأمر', prefixIcon: Icon(Icons.person_outline_rounded)),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email_outlined)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _password,
                      obscureText: _passwordObscured,
                      autofillHints: _register ? const [AutofillHints.newPassword] : const [AutofillHints.password],
                      textInputAction: _register ? TextInputAction.next : TextInputAction.done,
                      onSubmitted: (_) { if (!_register && !_busy) unawaited(_authenticate()); },
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور (8 أحرف على الأقل)',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _passwordObscured ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                          onPressed: () => setState(() => _passwordObscured = !_passwordObscured),
                          icon: Icon(_passwordObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                    ),
                    if (_register) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmPassword,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور', prefixIcon: Icon(Icons.lock_reset_rounded)),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _authenticate,
                        icon: Icon(_register ? Icons.person_add_alt_1_rounded : Icons.login_rounded),
                        label: Text(_busy ? 'جارٍ التنفيذ…' : (_register ? 'إنشاء حساب ولي الأمر' : 'تسجيل الدخول')),
                      ),
                    ),
                    if (!_register) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _signInWithGoogle,
                          icon: const Icon(Icons.account_circle_outlined),
                          label: const Text('المتابعة باستخدام Google'),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: _busy ? null : _sendPasswordReset,
                          icon: const Icon(Icons.lock_reset_rounded, size: 18),
                          label: const Text('نسيت كلمة المرور؟'),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _busy ? null : _resendVerification,
                        icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
                        label: const Text('إعادة إرسال رسالة التحقق'),
                      ),
                    ],
                    if (_verificationPending) ...[
                      const Divider(height: 20),
                      TextButton.icon(
                        onPressed: _busy ? null : _resendVerification,
                        icon: const Icon(Icons.mark_email_unread_outlined),
                        label: const Text('إعادة إرسال رسالة التحقق'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: _busy ? null : () => setState(() {
                  _register = !_register;
                  _verificationPending = false;
                  _message = null;
                  _password.clear();
                  _confirmPassword.clear();
                }),
                child: Text(_register ? 'لدي حساب بالفعل — تسجيل الدخول' : 'ليس لديك حساب؟ إنشاء حساب جديد'),
              ),
            ),
            const SizedBox(height: 8),
            const Text('يمكنك متابعة اللعب كضيف دون تسجيل. ربط الحساب اختياري لحفظ التقدم بين الأجهزة.', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.muted, fontSize: 12, height: 1.6)),
          ] else ...[
            _Notice(title: 'مرحباً بك', body: user.email ?? 'حساب ولي الأمر مسجل الدخول.'),
            const SizedBox(height: 18),
            const Text('ملفات اللاعبين', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AbqariColors.navy)),
            const SizedBox(height: 8),
            if (_players.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('لا توجد ملفات بعد. أضف ملفاً للبدء.', style: TextStyle(color: AbqariColors.muted)))
            else
              RadioGroup<String>(
                groupValue: _activePlayer,
                onChanged: (value) {
                  if (value != null) {
                    unawaited(_selectPlayer(value));
                  }
                },
                child: Column(
                  children: _players.map((player) {
                    final id = player['id'] as String;
                    return Card(
                      child: RadioListTile<String>(
                        value: id,
                        title: Text(
                          player['display_name'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          player['player_kind'] == 'child' ? 'ملف طفل' : 'ملف بالغ',
                        ),
                        secondary: CircleAvatar(
                          backgroundColor: _activeCosmeticKey == 'gold_frame'
                              ? const Color(0xFFFFE8A3)
                              : _activeCosmeticKey == 'purple_theme'
                                  ? const Color(0xFFE8D9FF)
                                  : const Color(0xFFE8EDF4),
                          child: _mascotAssetForCosmetic(_activeCosmeticKey) == null
                              ? Icon(
                                  Icons.face_rounded,
                                  color: _activeCosmeticKey == 'gold_frame'
                                      ? const Color(0xFF9A6810)
                                      : _activeCosmeticKey == 'purple_theme'
                                          ? const Color(0xFF7546C8)
                                          : AbqariColors.navy,
                                )
                              : Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: Image.asset(
                                    _mascotAssetForCosmetic(_activeCosmeticKey)!,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Icon(Icons.face_rounded),
                                  ),
                                ),
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ),
            const SizedBox(height: 12),
            if (_activePlayer != null && _players.any((player) =>
                player['id'] == _activePlayer && player['player_kind'] == 'child'))
              Card(
                child: SwitchListTile(
                  value: _socialEnabled,
                  onChanged: _busy ? null : _setSocialFeatures,
                  title: const Text('السماح بتحديات الأصدقاء'),
                  subtitle: const Text('يظل هذا الخيار مغلقاً افتراضياً لملفات الأطفال حتى يسمح ولي الأمر به.'),
                  secondary: const Icon(Icons.group_rounded),
                ),
              ),
            TextField(controller: _playerName, decoration: const InputDecoration(labelText: 'اسم اللاعب الجديد', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _playerKind,
              decoration: const InputDecoration(labelText: 'نوع الملف', border: OutlineInputBorder()),
              items: const [DropdownMenuItem(value: 'child', child: Text('طفل')), DropdownMenuItem(value: 'adult', child: Text('بالغ'))],
              onChanged: (value) => setState(() {
                _playerKind = value ?? 'child';
                if (_playerKind == 'adult') {
                  _ageBand = 'adult';
                } else if (_ageBand == 'adult') {
                  _ageBand = 'early_school';
                }
              }),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _ageBand,
              decoration: const InputDecoration(labelText: 'الفئة العمرية (اختيارية بحسب الملف)', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'preschool', child: Text('٣–٥ سنوات')),
                DropdownMenuItem(value: 'early_school', child: Text('٦–٩ سنوات')),
                DropdownMenuItem(value: 'preteen', child: Text('١٠–١٢ سنة')),
                DropdownMenuItem(value: 'teen', child: Text('١٣–١٧ سنة')),
                DropdownMenuItem(value: 'adult', child: Text('بالغ')),
              ],
              onChanged: (value) => setState(() => _ageBand = value ?? 'early_school'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(onPressed: _busy ? null : _createPlayer, icon: const Icon(Icons.person_add_alt_1), label: const Text('إضافة ملف لاعب')),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(onPressed: _busy ? null : _claimGuestProgress, icon: const Icon(Icons.cloud_upload_outlined), label: const Text('ربط تقدم هذا الجهاز بالحساب')),
            const SizedBox(height: 10),
            TextButton(onPressed: _signOut, child: const Text('تسجيل الخروج')),
          ],
          if (_message != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: _error ? const Color(0xFFFFE8E8) : const Color(0xFFE5F6EE), borderRadius: BorderRadius.circular(14)),
              child: Text(_message!, style: TextStyle(color: _error ? Colors.red.shade800 : Colors.green.shade900, height: 1.5)),
            ),
          ],
          const SizedBox(height: 20),
          FutureBuilder<bool>(
            future: AdsService.instance.privacyOptionsRequired,
            builder: (context, snapshot) {
              if (snapshot.data != true) return const SizedBox.shrink();
              return ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('خيارات الخصوصية للإعلانات'),
                onTap: () async {
                  final ok = await AdsService.instance.showPrivacyOptions();
                  if (mounted && !ok) _show('تعذر فتح خيارات الخصوصية. حاول مجدداً.', isError: true);
                },
              );
            },
          ),
          const Text('حماية الأطفال: لا نطلب تاريخ ميلاد دقيقاً أو بريداً إلكترونياً للطفل. ملفات اللاعبين تدار من حساب ولي الأمر.', style: TextStyle(color: AbqariColors.muted, fontSize: 12, height: 1.5)),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.body});
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFFECE6FF), borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 7),
          Text(body, style: const TextStyle(color: AbqariColors.text, height: 1.55)),
        ]),
      );
}
