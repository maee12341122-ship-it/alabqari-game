import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/mascot_catalog.dart';
import '../core/mascot_selection.dart';
import '../core/api_client.dart';
import '../core/app_config.dart';
import '../core/auth_validation.dart';
import '../core/google_auth_service.dart';
import '../core/app_bootstrap.dart';
import '../core/app_settings.dart';
import '../core/hint_heart_service.dart';
import '../core/local_progress_store.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/mascot_3d_preview.dart';
import 'achievements_screen.dart';
import 'levels_screen.dart';
import 'settings_screen.dart';
import 'privacy_policy_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    this.autoStartGoogleSignIn = false,
  });

  final bool autoStartGoogleSignIn;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _store = LocalProgressStore();
  final _api = ApiClient();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpRequested = false;
  String? _pendingOtpEmail;
  StreamSubscription<AuthState>? _authSubscription;

  bool _busy = false;
  bool _autoGoogleSignInStarted = false;
  bool _loadingDashboard = true;
  bool _savingName = false;
  bool _syncPending = false;
  bool _cloudSnapshotLoaded = false;
  String? _message;
  bool _error = false;
  String? _accountEmail;
  String? _playerId;
  String? _playerName;
  String? _avatarKey;
  String? _activeCosmeticAvatarKey;
  Map<String, String> _activeCosmetics = const {};
  String? _resumeLevelId;
  GameCatalog? _catalog;
  Map<String, int> _worldCompleted = const {};
  int _totalLevels = 0;
  int _completedLevels = 0;
  int _totalStars = 0;
  int _xp = 0;
  int _coins = 0;
  int _streakDays = 0;

  SupabaseClient? get _client {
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
    AppBootstrap.revision.addListener(_onBootstrapChanged);
    _attachAuthListener();
    unawaited(_loadAccount());
    if (widget.autoStartGoogleSignIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && AppBootstrap.supabaseReady) {
          _startAutoGoogleSignIn();
        }
      });
    }
  }

  void _startAutoGoogleSignIn() {
    if (!mounted || _autoGoogleSignInStarted) return;
    if (!AppConfig.supabaseConfigured) return;
    // Do not replace an already active account when the welcome screen opens.
    if (_client?.auth.currentUser != null) return;
    _autoGoogleSignInStarted = true;
    unawaited(_signInWithGoogle());
  }

  void _attachAuthListener() {
    if (_authSubscription != null) return;
    final client = _client;
    if (client == null) return;
    _authSubscription = client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedIn) {
        final expectedEmail =
            (_pendingOtpEmail ?? _emailController.text).trim().toLowerCase();
        final signedInEmail =
            (client.auth.currentUser?.email ?? '').trim().toLowerCase();
        if (expectedEmail.isNotEmpty && expectedEmail != signedInEmail) {
          unawaited(_rejectMismatchedGoogleEmail());
          return;
        }
        if (mounted) {
          setState(() {
            _otpRequested = false;
            _pendingOtpEmail = null;
            _otpController.clear();
          });
        }
        unawaited(_loadAccount());
      }
      if (state.event == AuthChangeEvent.signedOut && mounted) {
        setState(() {
          _accountEmail = null;
          _playerId = null;
          _playerName = null;
          _avatarKey = null;
          _activeCosmeticAvatarKey = null;
          _activeCosmetics = const {};
          _cloudSnapshotLoaded = false;
          _syncPending = false;
          _otpRequested = false;
          _pendingOtpEmail = null;
          _otpController.clear();
        });
        unawaited(() async {
          await _store.setActivePlayerId(null);
          await _loadDashboard();
        }());
      }
    });
  }

  void _onBootstrapChanged() {
    if (!mounted || !AppBootstrap.supabaseReady) return;
    _attachAuthListener();
    unawaited(_loadAccount());
    if (widget.autoStartGoogleSignIn) _startAutoGoogleSignIn();
  }

  @override
  void dispose() {
    AppBootstrap.revision.removeListener(_onBootstrapChanged);
    unawaited(_authSubscription?.cancel());
    _emailController.dispose();
    _otpController.dispose();
    _api.close();
    super.dispose();
  }

  void _show(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _error = isError;
    });
  }

  Future<GameCatalog> _loadCatalog() async {
    final raw = await rootBundle.loadString('assets/content/levels.json');
    return GameCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> _loadDashboard() async {
    if (mounted) setState(() => _loadingDashboard = true);
    try {
      final catalog = _catalog ?? await _loadCatalog();
      final allProgress = await _store.allProgress();
      final current = <String, LevelProgress>{};
      final byWorld = <String, int>{};
      var levelCount = 0;
      var completedCount = 0;
      var stars = 0;

      for (final world in catalog.worlds) {
        var worldCompleted = 0;
        for (final level in world.levels) {
          levelCount++;
          final result = allProgress[level.id];
          // Keep historical completions visible when puzzle content is revised.
          // The saved score/stars remain attached to the stable level ID.
          if (result == null) continue;
          current[level.id] = result;
          if (result.completed) {
            completedCount++;
            worldCompleted++;
            stars += result.bestStars.clamp(0, 3).toInt();
          }
        }
        byWorld[world.slug] = worldCompleted;
      }

      final wallet = await _store.wallet();
      final streak = await _store.streakDays();
      final pending = await _store.hasPendingSync();
      final activeLevel = await _store.activeLevelId();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _worldCompleted = byWorld;
        _totalLevels = levelCount;
        _completedLevels = completedCount;
        _totalStars = stars;
        _xp = wallet['xp'] ?? 0;
        _coins = wallet['coins'] ?? 0;
        _streakDays = streak;
        _syncPending = pending;
        _resumeLevelId = activeLevel;
        _loadingDashboard = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingDashboard = false);
      _show('تعذر تحميل ملخص الحساب المحلي. ما زال بإمكانك اللعب ومتابعة تقدمك.');
    }
  }

  Future<void> _loadPlayerProfile(String playerId) async {
    final client = _client;
    if (client == null) return;
    try {
      final rows = await Future.wait<dynamic>([
        client.from('player_profiles')
            .select('display_name,avatar_key').eq('id', playerId).maybeSingle(),
        client.from('player_settings')
            .select('active_cosmetic_key,active_cosmetics').eq('player_id', playerId).maybeSingle(),
      ]).timeout(const Duration(seconds: 8));
      if (!mounted) return;
      final row = rows[0] is Map ? Map<String, dynamic>.from(rows[0] as Map) : null;
      final settings = rows[1] is Map ? Map<String, dynamic>.from(rows[1] as Map) : null;
      if (row == null) return;
      final displayName = row['display_name']?.toString();
      if (displayName != null && displayName.trim().isNotEmpty) {
        await _store.setDisplayName(displayName);
      }
      final selectedAvatar = settings?['active_cosmetic_key']?.toString() ??
          row['avatar_key']?.toString();
      if (selectedAvatar != null && selectedAvatar.trim().isNotEmpty) {
        await MascotSelectionController.instance.setActiveMascot(selectedAvatar);
      }
      setState(() {
        _playerName = displayName;
        _avatarKey = row['avatar_key']?.toString();
        _activeCosmeticAvatarKey = settings?['active_cosmetic_key']?.toString();
        _activeCosmetics = settings?['active_cosmetics'] is Map
            ? (settings!['active_cosmetics'] as Map).map((key, value) => MapEntry(key.toString(), value.toString()))
            : const {};
      });
    } catch (_) {
      // Profile details are optional; local game progress remains available.
    }
  }

  Future<void> _refreshCloudSnapshot(String playerId) async {
    final client = _client;
    final token = client?.auth.currentSession?.accessToken;
    if (client == null || token == null) return;

    try {
      Map<String, dynamic> cloud;
      if (AppConfig.apiConfigured) {
        cloud = await _api.getProgress(accessToken: token, playerId: playerId);
      } else {
        final results = await Future.wait<dynamic>([
          client
              .from('player_progress')
              .select('level_id,best_score,best_stars,completed,content_version,server_verified')
              .eq('player_id', playerId),
          client
              .from('player_wallets')
              .select('coins_balance,xp_balance')
              .eq('player_id', playerId)
              .maybeSingle(),
        ]).timeout(const Duration(seconds: 10));
        cloud = {
          'progress': results[0],
          'wallet': results[1] ?? {'coins_balance': 0, 'xp_balance': 0},
        };
      }

      final progress = cloud['progress'];
      if (progress is List) await _store.importCloudProgress(progress);
      final wallet = cloud['wallet'];
      if (wallet is Map) {
        await _store.setCloudWallet(
          coins: (wallet['coins_balance'] as num?)?.toInt() ?? 0,
          xp: (wallet['xp_balance'] as num?)?.toInt() ?? 0,
        );
      }
      if (mounted) setState(() => _cloudSnapshotLoaded = true);
    } catch (_) {
      // The dashboard deliberately falls back to the last locally saved view.
    }
  }

  Future<void> _loadAccount() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (user == null) {
      final guestName = await _store.displayName();
      if (mounted) setState(() { _playerName = guestName; _accountEmail = null; });
      await _loadDashboard();
      return;
    }

    if (mounted) {
      setState(() {
        _accountEmail = user.email;
        _message = null;
        _cloudSnapshotLoaded = false;
      });
    }

    // Resolve only the player previously linked to this auth identity. Never
    // reuse another account's active player when accounts are switched.
    var playerId = await _store.playerForUser(user.id);
    if (playerId != null && playerId.isNotEmpty) {
      await _store.setActivePlayerId(playerId);
      if (mounted) setState(() => _playerId = playerId);
    } else {
      await _store.setActivePlayerId(null);
      if (mounted) setState(() => _playerId = null);
    }

    try {
      final raw = await client!
          .rpc(
            'ensure_single_player_profile_secure',
            params: {'p_preferred_player_id': playerId},
          )
          .timeout(const Duration(seconds: 8));
      final resolved = raw?.toString() ?? '';
      if (resolved.isNotEmpty && resolved != 'null') {
        playerId = resolved;
        await _store.rememberPlayerForUser(
          userId: user.id,
          playerId: resolved,
        );
        await _store.setActivePlayerId(resolved);
        if (mounted) setState(() => _playerId = resolved);

        // Recover the guest's active stage and its saved board draft into the
        // authenticated player's local scope before any cloud progress fetch.
        // setActivePlayerId carries the resume pointer; gameSessionFor performs
        // the one-time, lossless guest-draft migration for that level.
        await _recoverGuestGameSession();

        // Only after local session recovery is complete do we reconcile guest
        // progress and refresh the cloud snapshot.
        await _syncGuestProgress(resolved);
        await _refreshCloudSnapshot(resolved);
        await _loadPlayerProfile(resolved);
      }
    } catch (_) {
      // A verified Supabase session is enough to continue playing locally.
      // Profile creation and guest-progress transfer retry on the next online
      // sync; do not sign the player out or force the OTP screen again.
      if (mounted) {
        _show('تم تسجيل الدخول. سنجهّز ملف اللاعب ونزامن تقدمك تلقائياً عند توفر الإنترنت.');
      }
    }
    await _loadDashboard();
  }

  Future<void> _recoverGuestGameSession() async {
    final activeLevelId = await _store.activeLevelId();
    if (activeLevelId == null || activeLevelId.trim().isEmpty) return;

    // gameSessionFor migrates the guest draft into the current authenticated
    // player scope without overwriting an existing account draft.
    await _store.gameSessionFor(levelId: activeLevelId);
  }

  Future<void> _rejectMismatchedGoogleEmail() async {
    try {
      await _client?.auth.signOut();
    } catch (_) {
      // Keep the local guest session and its saved progress available.
    }
    if (!mounted) return;
    setState(() {
      _otpRequested = false;
      _pendingOtpEmail = null;
      _otpController.clear();
    });
    _show(
      'بريد حساب Google مختلف عن البريد الذي أدخلته. اختر حساب Google المطابق أو غيّر البريد ثم حاول مجدداً.',
      isError: true,
    );
  }

  Future<void> _sendEmailOtp() async {
    final client = _client;
    if (client == null) {
      _show('خدمة الحساب غير مهيأة حالياً. تحقق من إعداد Supabase.', isError: true);
      return;
    }

    final email = _emailController.text.trim().toLowerCase();
    final validationError = AuthValidation.email(email);
    if (validationError != null) {
      _show(validationError, isError: true);
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await client.auth
          .signInWithOtp(email: email, shouldCreateUser: true)
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(() {
        _pendingOtpEmail = email;
        _otpRequested = true;
        _otpController.clear();
      });
      _show('أرسلنا رمز التحقق إلى $email. تستطيع أيضاً المتابعة بحساب Google من دون إدخال الرمز.');
    } on AuthException catch (error) {
      final message = error.message.toLowerCase();
      _show(
        message.contains('rate limit') || message.contains('too many')
            ? 'طلبات الرموز كثيرة. انتظر قليلاً ثم أعد المحاولة.'
            : 'تعذر إرسال رمز التحقق. تحقق من البريد والاتصال ثم حاول مجدداً.',
        isError: true,
      );
    } on TimeoutException {
      _show('تأخر إرسال الرمز بسبب الاتصال. تحقق من بريدك قبل طلب رمز آخر.', isError: true);
    } catch (_) {
      _show('تعذر إرسال رمز التحقق الآن. حاول مرة أخرى.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyEmailOtp() async {
    final client = _client;
    final email = _pendingOtpEmail;
    if (client == null || email == null || email.isEmpty) {
      _show('أدخل بريدك واطلب رمز تحقق جديداً أولاً.', isError: true);
      return;
    }

    final code = _otpController.text.trim();
    final validationError = AuthValidation.otp(code);
    if (validationError != null) {
      _show(validationError, isError: true);
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final response = await client.auth
          .verifyOTP(email: email, token: code, type: OtpType.email)
          .timeout(const Duration(seconds: 20));
      if (response.session == null && client.auth.currentSession == null) {
        throw StateError('email_verification_missing_session');
      }
      if (!mounted) return;
      setState(() {
        _otpRequested = false;
        _pendingOtpEmail = null;
        _otpController.clear();
      });
      _show('تم التحقق من البريد. جارٍ استعادة ملف اللاعب وتقدمك المحفوظ.');
    } on AuthException catch (error) {
      final message = error.message.toLowerCase();
      _show(
        message.contains('expired')
            ? 'انتهت صلاحية الرمز. اطلب رمزاً جديداً.'
            : 'الرمز غير صحيح أو لم يعد صالحاً. تحقق منه أو أعد إرسال الرمز.',
        isError: true,
      );
    } on TimeoutException {
      _show('تأخر التحقق بسبب الاتصال. أعد المحاولة مع الرمز نفسه ما دام صالحاً.', isError: true);
    } on StateError {
      _show('لم تكتمل جلسة الدخول. أعد إرسال الرمز ثم حاول مجدداً.', isError: true);
    } catch (_) {
      _show('تعذر التحقق من الرمز الآن. حاول مرة أخرى.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _changeOtpEmail() {
    setState(() {
      _otpRequested = false;
      _pendingOtpEmail = null;
      _otpController.clear();
      _message = null;
    });
  }

  Future<void> _signInWithGoogle() async {
    unawaited(AppFeedback.tap());
    final client = _client;
    if (client == null) {
      _show('خدمة الحساب غير مهيأة حالياً. تحقق من إعداد Supabase.', isError: true);
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final started = await GoogleAuthService.signIn(
        client,
        expectedEmail: _pendingOtpEmail ?? _emailController.text.trim(),
      );
      if (!mounted || !started) return;

      // The existing Supabase auth-state listener refreshes the player profile
      // and transfers the guest's pending progress after sign-in.
    } on AuthException catch (error) {
      _show(_friendlyGoogleError(error.message), isError: true);
    } on StateError catch (error) {
      final reason = error.message.toString();
      if (reason.contains('google_account_email_mismatch')) {
        _show(
          'البريد الذي اخترته في Google مختلف عن البريد الذي أدخلته. اختر حساب Google المطابق أو غيّر البريد أولاً.',
          isError: true,
        );
        return;
      }
      _show(
        reason.contains('GOOGLE_WEB_CLIENT_ID')
            ? 'إعداد Google غير مكتمل. أضف Web OAuth Client ID إلى متغيرات Codemagic ثم أعد البناء.'
            : 'تعذر تجهيز تسجيل الدخول باستخدام Google.',
        isError: true,
      );
    } catch (error) {
      final message = error.toString().toLowerCase();
      if (message.contains('canceled') || message.contains('cancelled')) {
        return;
      }
      _show(
        'تعذر تسجيل الدخول باستخدام Google. تحقق من إعداد Google Cloud '
        'ومزوّد Google في Supabase ثم حاول مجدداً.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyGoogleError(String raw) {
    final message = raw.toLowerCase();
    if (message.contains('provider is not enabled') ||
        message.contains('unsupported provider')) {
      return 'فعّل مزوّد Google من إعدادات Authentication في Supabase.';
    }
    if (message.contains('invalid') || message.contains('audience')) {
      return 'بيانات OAuth غير متطابقة. راجع Google Client IDs وبصمة SHA-1.';
    }
    if (message.contains('network') || message.contains('socket')) {
      return 'تعذر الاتصال. تحقق من الإنترنت ثم حاول مجدداً.';
    }
    return 'تعذر إكمال تسجيل الدخول باستخدام Google. حاول مرة أخرى.';
  }

  Future<void> _syncGuestProgress(String playerId) async {
    final client = _client;
    final token = client?.auth.currentSession?.accessToken;
    if (client == null ||
        token == null ||
        !AppConfig.apiConfigured ||
        !(await _store.hasPendingSync())) {
      return;
    }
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

  Future<void> _requestAccountDeletion() async {
    final client = _client;
    final user = client?.auth.currentUser;
    final email = user?.email?.trim().toLowerCase();
    if (client == null || user == null || email == null || email.isEmpty) {
      _show('يجب تسجيل الدخول إلى الحساب قبل طلب حذفه.', isError: true);
      return;
    }
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد حذف الحساب'),
        content: const Text('سيُحذف حساب الدخول وملف اللاعب والتقدم والإنجازات والبيانات المرتبطة به من الخادم. هذا الإجراء نهائي. سنرسل رمز تحقق جديداً إلى بريد الحساب قبل الحذف.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('متابعة إلى التحقق')),
        ],
      ),
    );
    if (!mounted || approved != true) return;
    final codeController = TextEditingController();
    try {
      setState(() { _busy = true; _message = null; });
      await client.auth.signInWithOtp(email: email, shouldCreateUser: false);
      if (!mounted) return;
      final code = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('تحقق من ملكية الحساب'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('أرسلنا رمزاً إلى $email.'),
            const SizedBox(height: 12),
            TextField(controller: codeController, keyboardType: TextInputType.number, textDirection: TextDirection.ltr, textAlign: TextAlign.center, maxLength: 8, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'رمز التحقق', counterText: '')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, codeController.text.trim()), child: const Text('تحقق واحذف الحساب')),
          ],
        ),
      );
      if (code == null) return;
      if (AuthValidation.otp(code) != null) {
        _show(AuthValidation.otp(code)!, isError: true);
        return;
      }
      final verified = await client.auth.verifyOTP(email: email, token: code, type: OtpType.email);
      if (verified.user?.id != user.id) throw StateError('verified_account_mismatch');
      final accessToken = verified.session?.accessToken ?? client.auth.currentSession?.accessToken;
      if (accessToken == null || accessToken.isEmpty) throw StateError('recent_authentication_required');
      final response = await http.delete(
        Uri.parse('${AppConfig.supabaseUrl.replaceFirst(RegExp(r'/+$'), '')}/functions/v1/alabqari-account-deletion'),
        headers: {'apikey': AppConfig.supabasePublishableKey, 'Authorization': 'Bearer $accessToken'},
      ).timeout(const Duration(seconds: 25));
      Map<String, dynamic> payload = <String, dynamic>{};
      if (response.body.isNotEmpty) {
        try { final decoded = jsonDecode(response.body); if (decoded is Map) payload = Map<String, dynamic>.from(decoded); } catch (_) {}
      }
      if (response.statusCode != 204) {
        final reason = payload['error']?.toString() ?? '';
        if (response.statusCode == 409 || reason == 'transfer_owner_role_before_deleting_account') throw StateError('transfer_owner_role_before_deleting_account');
        if (response.statusCode == 401 || reason == 'recent_authentication_required') throw StateError('recent_authentication_required');
        throw StateError('account_deletion_failed');
      }
      final playerId = _playerId ?? await _store.playerForUser(user.id);
      final levelIds = _catalog?.worlds.expand((world) => world.levels).map((level) => level.id) ?? const <String>[];
      if (playerId != null && playerId.isNotEmpty) {
        await HintHeartService.instance.clearPlayerData(playerId: playerId, levelIds: levelIds);
        await _store.clearAccountLocalData(userId: user.id, playerId: playerId, levelIds: levelIds);
      }
      await client.auth.signOut().catchError((_) {});
      try {
        await GoogleAuthService.signOut();
      } catch (_) {
        // Account deletion is already complete on the server.
      }
      if (!mounted) return;
      setState(() { _accountEmail = null; _playerId = null; _playerName = null; _avatarKey = null; _activeCosmeticAvatarKey = null; _activeCosmetics = const {}; _cloudSnapshotLoaded = false; });
      _show('تم حذف الحساب والبيانات المرتبطة به من الخادم. بقي تقدم الضيف مستقلاً على هذا الجهاز.');
      await _loadDashboard();
    } on AuthException catch (error) {
      final message = error.message.toLowerCase();
      _show(
        message.contains('rate limit') || message.contains('too many')
            ? 'طلبات تحقق حذف الحساب كثيرة. انتظر قليلاً ثم حاول مجدداً.'
            : message.contains('expired') || message.contains('invalid')
                ? 'رمز تأكيد حذف الحساب غير صحيح أو انتهت صلاحيته.'
                : 'تعذر إرسال أو التحقق من رمز تأكيد حذف الحساب. تحقق من البريد والاتصال ثم حاول مجدداً.',
        isError: true,
      );
    } on StateError catch (error) {
      final reason = error.message;
      _show(reason == 'transfer_owner_role_before_deleting_account' ? 'لا يمكن حذف حساب المالك الوحيد للمنصة. انقل صلاحية المالك أولاً.' : reason == 'recent_authentication_required' ? 'انتهت صلاحية التحقق. أعد طلب رمز جديد وحاول مرة أخرى.' : reason == 'verified_account_mismatch' ? 'رمز التحقق لا يخص الحساب المفتوح حالياً.' : 'تعذر إكمال حذف الحساب. حاول مرة أخرى أو تواصل مع الدعم.', isError: true);
    } catch (_) {
      _show('تعذر حذف الحساب بسبب مشكلة اتصال أو إعداد في خدمة الحذف. لم نعلن نجاح العملية.', isError: true);
    } finally {
      codeController.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editDisplayName() async {
    final client = _client;
    final playerId = _playerId;
    final isGuest = client?.auth.currentUser == null || playerId == null;
    final displayName = _playerName ?? await _store.displayName();
    if (!mounted) return;
    final controller = TextEditingController(text: displayName);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تعديل الاسم المستعار'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'الاسم الذي يظهر للاعبين'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    if (value.isEmpty || value.length > 40) {
      _show('يجب أن يكون الاسم بين حرف واحد و40 حرفاً.', isError: true);
      return;
    }

    setState(() => _savingName = true);
    try {
      if (isGuest) {
        await _store.setDisplayName(value);
      } else {
        await client!.from('player_profiles').update({'display_name': value}).eq('id', playerId).timeout(const Duration(seconds: 8));
        await _store.setDisplayName(value);
      }
      if (mounted) { setState(() => _playerName = value); _show('تم تحديث اسم اللاعب.'); }
    } catch (_) {
      _show('تعذر حفظ الاسم. تحقق من الاتصال وحاول مجدداً.', isError: true);
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  Future<void> _openResumeLevel() async {
    if (!mounted) return;
    final id = _resumeLevelId;
    final catalog = _catalog;
    if (id == null || catalog == null) return;
    final navigator = Navigator.of(context);
    for (final world in catalog.worlds) {
      for (final level in world.levels) {
        if (level.id != id) continue;
        final session = await _store.gameSessionFor(levelId: level.id);
        await navigator.push(
          MaterialPageRoute(builder: (_) => GameScreen(
            level: level,
            worldLevels: world.levels,
            friendChallengeId: session?['friend_challenge_id']?.toString(),
            dailyChallengeId: session?['daily_challenge_id']?.toString(),
            tournamentRoundId: session?['tournament_round_id']?.toString(),
          )),
        );
        if (!mounted) return;
        await _loadDashboard();
        return;
      }
    }
    _show('المرحلة المحفوظة لم تعد موجودة في الكتالوج الحالي.', isError: true);
  }

  Future<void> _signOut() async {
    unawaited(AppFeedback.back());
    try {
      await _client?.auth.signOut();
      try {
        await GoogleAuthService.signOut();
      } catch (_) {
        // Supabase sign-out and local guest access must work even if Google
        // cannot clear its cached app-level account selection.
      }
      await _store.setActivePlayerId(null);
      if (mounted) {
        setState(() {
          _accountEmail = null;
          _playerId = null;
          _playerName = null;
          _avatarKey = null;
          _activeCosmeticAvatarKey = null;
          _activeCosmetics = const {};
          _cloudSnapshotLoaded = false;
        });
        await _loadDashboard();
        _show('تم تسجيل الخروج. بقي تقدم الضيف محفوظاً على هذا الجهاز.');
      }
    } catch (_) {
      _show('تعذر تسجيل الخروج الآن.', isError: true);
    }
  }

  String? get _avatarAsset => AbqariMascotCatalog.assetForAvatar(_activeCosmeticAvatarKey ?? _avatarKey);

  String? get _avatarModel => AbqariMascotCatalog.modelForAvatar(_activeCosmeticAvatarKey ?? _avatarKey);

  Future<void> _previewEquippedCosmetic({
    required String label,
    required String cosmeticKey,
  }) async {
    final model = AbqariMascotCatalog.modelForCosmetic(cosmeticKey);
    if (model == null) {
      _show('لا تتوفر معاينة ثلاثية الأبعاد لهذا العنصر بعد.');
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('معاينة $label'),
        content: SizedBox(
          width: 260,
          height: 250,
          child: Mascot3DPreview(
            modelAsset: model,
            alt: label,
            backgroundColor: AbqariColors.sky,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _equippedCosmeticBadges() {
    const slots = <String, (String, String)>{
      'hat': ('القبعة', '🧢'),
      'glasses': ('النظارات', '🥽'),
      'outfit': ('الملابس', '🦺'),
      'frame': ('الإطار', '🖼️'),
      'background': ('الخلفية', '🪸'),
      'companion': ('المرافق', '🐠'),
      'win_effect': ('أثر الفوز', '✨'),
    };
    final equipped = _activeCosmetics.entries
        .where((entry) => entry.key != 'avatar' && slots.containsKey(entry.key))
        .toList(growable: false);
    if (equipped.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: equipped.map((entry) {
          final (label, emoji) = slots[entry.key]!;
          return ActionChip(
            visualDensity: VisualDensity.compact,
            avatar: Text(emoji, style: const TextStyle(fontSize: 14)),
            label: Text(label),
            backgroundColor: Colors.white.withValues(alpha: 0.14),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
            labelStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
            onPressed: () => _previewEquippedCosmetic(
              label: label,
              cosmeticKey: entry.value,
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  String get _avatarEmoji => switch (_activeCosmeticAvatarKey ?? _avatarKey) {
        'ocean_octopus' => '🐙',
        'ocean_turtle' => '🐢',
        'ocean_whale_pirate' => '🐳',
        'ocean_dragon' => '🐉',
        'ocean_phoenix' => '🔥',
        'bird' || 'cosmetic_bird_avatar' || 'bird_avatar' => '🐦',
        'fox' || 'cosmetic_fox_avatar' || 'fox_avatar' => '🦊',
        'owl' || 'owl_avatar' => '🦉',
        'robot' || 'cosmetic_robot_avatar' || 'robot_avatar' => '🤖',
        _ => '🧠',
      };

  Widget _metricCard({
    required String label,
    required String value,
    required IconData icon,
    required Color accent,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(height: 9),
          Text(value, style: TextStyle(color: colors.onSurface, fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, {String? subtitle}) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 2, bottom: 9, top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 17, fontWeight: FontWeight.w900)),
            if (subtitle != null) ...[
              const SizedBox(height: 3),
              Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12, height: 1.5)),
            ],
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final user = _client?.auth.currentUser;
    final progressRatio = _totalLevels == 0
        ? 0.0
        : (_completedLevels / _totalLevels).clamp(0.0, 1.0).toDouble();
    final resumeExists = _resumeLevelId != null &&
        (_catalog?.worlds.any((world) => world.levels.any((level) => level.id == _resumeLevelId)) ?? false);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('حسابي'),
        actions: [
          IconButton(
            tooltip: 'تحديث الحساب',
            onPressed: _loadingDashboard ? null : () => unawaited(_loadAccount()),
            icon: const Icon(Icons.refresh_rounded),
          ),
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
      body: RefreshIndicator(
        onRefresh: _loadAccount,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          children: [
            if (user == null) ...[
              _sectionHeading(
                'تسجيل الدخول أو إنشاء حساب',
                subtitle: 'استخدم بريدك ورمز التحقق، أو اختر حساب Google. يمكنك التبديل بينهما من دون حذف تقدم الضيف.',
              ),
              if (!AppConfig.supabaseConfigured)
                const _AccountMessage(
                  'خدمة الحساب غير متاحة حالياً. يمكنك اللعب وحفظ تقدمك على هذا الجهاز.',
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailController,
                enabled: !_busy && !_otpRequested && AppConfig.supabaseConfigured,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.start,
                textCapitalization: TextCapitalization.none,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  hintText: 'name@example.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              if (_otpRequested) ...[
                const SizedBox(height: 10),
                Text(
                  'أدخل الرمز الذي أرسلناه إلى ' + (_pendingOtpEmail ?? '') + '.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _otpController,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  maxLength: 8,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'رمز التحقق',
                    counterText: '',
                    prefixIcon: const Icon(Icons.password_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _verifyEmailOtp,
                        icon: const Icon(Icons.verified_user_rounded),
                        label: const Text('تأكيد الرمز'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: _busy ? null : _sendEmailOtp,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('إعادة الإرسال'),
                    ),
                  ],
                ),
                Align(
                  alignment: AlignmentDirectional.center,
                  child: TextButton(
                    onPressed: _busy ? null : _changeOtpEmail,
                    child: const Text('تغيير البريد الإلكتروني'),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _busy || !AppConfig.supabaseConfigured
                        ? null
                        : _sendEmailOtp,
                    icon: const Icon(Icons.mark_email_read_outlined),
                    label: const Text('إرسال رمز إلى البريد'),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('أو', style: TextStyle(color: colors.onSurfaceVariant)),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: _busy || !AppConfig.supabaseConfigured
                      ? null
                      : _signInWithGoogle,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF202124),
                    side: const BorderSide(color: Color(0xFFDADCE0)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_busy)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Text(
                          'G',
                          style: TextStyle(
                            color: Color(0xFF4285F4),
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      const SizedBox(width: 12),
                      Text(
                        _busy ? 'جارٍ فتح الحساب...' : 'المتابعة باستخدام Google',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'إذا طلبت رمز البريد ولم تدخله، اختر Google بنفس البريد الإلكتروني حتى يتمكن Supabase من ربط الهوية المؤكدة بالحساب نفسه. البريد المختلف يُعامل كحساب مستقل.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AbqariColors.muted, fontSize: 12, height: 1.5),
              ),
            ] else ...[
              OutlinedButton.icon(
                onPressed: _busy ? null : _signOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('تسجيل الخروج'),
              ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 12),
              _AccountMessage(_message!, isError: _error),
            ],
            Card(
              child: ListTile(
                leading: const Icon(Icons.privacy_tip_outlined, color: AbqariColors.turquoise),
                title: const Text('سياسة الخصوصية', style: TextStyle(fontWeight: FontWeight.w900)),
                subtitle: const Text('كيف نعالج بيانات حسابك وتقدمك.'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                ),
              ),
            ),
            if (user != null) ...[
              Card(
                child: ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: AbqariColors.coral),
                  title: const Text('حذف الحساب والبيانات', style: TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: const Text('أرسل رمز تحقق إلى بريدك ثم أكد الحذف النهائي.'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: _busy ? null : _requestAccountDeletion,
                ),
              ),
            ],
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [AbqariColors.navy, AbqariColors.turquoise],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: AbqariColors.navy.withValues(alpha: 0.16), blurRadius: 18, offset: const Offset(0, 8))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 82,
                        height: 82,
                        child: _avatarModel == null
                            ? CircleAvatar(
                                radius: 41,
                                backgroundColor: Colors.white.withValues(alpha: 0.16),
                                child: _avatarAsset == null
                                    ? Text(_avatarEmoji, style: const TextStyle(fontSize: 28))
                                    : Padding(
                                        padding: const EdgeInsets.all(3),
                                        child: Image.asset(
                                          _avatarAsset!,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, _, _) => Text(_avatarEmoji, style: const TextStyle(fontSize: 28)),
                                        ),
                                      ),
                              )
                            : Mascot3DPreview(
                                modelAsset: _avatarModel!,
                                alt: _playerName ?? 'شخصية اللاعب',
                                posterAsset: _avatarAsset,
                                backgroundColor: Colors.transparent,
                              ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user == null ? 'لاعب العبقري' : (_playerName?.trim().isNotEmpty == true ? _playerName! : 'لاعب العبقري'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user == null ? 'تلعب الآن بوضع الضيف' : (_accountEmail ?? user.email ?? ''),
                              textDirection: user == null ? TextDirection.rtl : TextDirection.ltr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 7),
                            Row(
                              children: [
                                Icon(user == null ? Icons.phone_android_rounded : Icons.verified_rounded, color: AbqariColors.gold, size: 15),
                                const SizedBox(width: 5),
                                Text(
                                  user == null ? 'تقدم محفوظ على الجهاز' : 'حساب متصل بالبريد',
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'تعديل الاسم',
                        onPressed: _savingName ? null : _editDisplayName,
                        icon: const Icon(Icons.edit_rounded, color: Colors.white),
                      ),
                    ],
                  ),
                  _equippedCosmeticBadges(),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loadingDashboard)
              const LinearProgressIndicator(minHeight: 3)
            else ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.5,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  _metricCard(label: 'نقاط الخبرة XP', value: _xp.toString(), icon: Icons.bolt_rounded, accent: AbqariColors.gold),
                  _metricCard(label: 'العملات', value: _coins.toString(), icon: Icons.monetization_on_rounded, accent: AbqariColors.coral),
                  _metricCard(label: 'النجوم المكتسبة', value: _totalStars.toString(), icon: Icons.star_rounded, accent: AbqariColors.gold),
                  _metricCard(label: 'مراحل مكتملة', value: '$_completedLevels / $_totalLevels', icon: Icons.flag_rounded, accent: AbqariColors.turquoise),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('تقدم رحلتك', style: TextStyle(color: colors.onSurface, fontSize: 16, fontWeight: FontWeight.w900))),
                          Text('${(progressRatio * 100).round()}%', style: const TextStyle(color: AbqariColors.turquoise, fontWeight: FontWeight.w900)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(value: progressRatio, minHeight: 11, backgroundColor: colors.surfaceContainerHighest, color: AbqariColors.turquoise),
                      ),
                      const SizedBox(height: 8),
                      Text('أكملت $_completedLevels مرحلة من أصل $_totalLevels مرحلة في ${_catalog?.worlds.length ?? 0} عوالم.', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              if (resumeExists) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: AbqariColors.sky, child: Icon(Icons.play_arrow_rounded, color: AbqariColors.navy)),
                    title: const Text('تابع مرحلتك الأخيرة', style: TextStyle(fontWeight: FontWeight.w900)),
                    subtitle: Text(_catalog!.worlds.expand((world) => world.levels).firstWhere((level) => level.id == _resumeLevelId).title),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: _openResumeLevel,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.local_fire_department_rounded, color: AbqariColors.coral),
                  title: const Text('أيام النشاط المتتالية', style: TextStyle(fontWeight: FontWeight.w900)),
                  trailing: Text('$_streakDays يوم', style: const TextStyle(color: AbqariColors.coral, fontWeight: FontWeight.w900)),
                ),
              ),
              _sectionHeading('العوالم', subtitle: 'تقدمك المحفوظ في كل عالم'),
              ...?_catalog?.worlds.map((world) {
                final completed = _worldCompleted[world.slug] ?? 0;
                final fraction = world.levels.isEmpty ? 0.0 : completed / world.levels.length;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(child: Text(world.title, style: const TextStyle(fontWeight: FontWeight.w900))),
                            Text('$completed / ${world.levels.length}', style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w800)),
                          ]),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: LinearProgressIndicator(value: fraction, minHeight: 7, backgroundColor: colors.surfaceContainerHighest, color: AbqariColors.turquoise),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.emoji_events_rounded, color: AbqariColors.gold),
                title: const Text('الإنجازات والجوائز', style: TextStyle(fontWeight: FontWeight.w900)),
                subtitle: const Text('اعرض الإنجازات التي فتحتها وما تبقى لك.'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AchievementsScreen())),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.tune_rounded, color: AbqariColors.turquoise),
                title: const Text('إعدادات التجربة', style: TextStyle(fontWeight: FontWeight.w900)),
                subtitle: const Text('المظهر، الصوت، الاهتزاز، حجم النص والتباين.'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(
                  _syncPending ? Icons.sync_problem_rounded : (user == null ? Icons.phone_android_rounded : Icons.cloud_done_rounded),
                  color: _syncPending ? AbqariColors.coral : AbqariColors.success,
                ),
                title: const Text('الحفظ والمزامنة', style: TextStyle(fontWeight: FontWeight.w900)),
                subtitle: Text(
                  _syncPending
                      ? 'توجد نتائج تنتظر المزامنة مع عودة الاتصال.'
                      : user == null
                          ? 'التقدم محفوظ محلياً على هذا الجهاز.'
                          : _cloudSnapshotLoaded
                              ? 'تم تحديث تقدم الحساب من السحابة.'
                              : 'تعذر الوصول للسحابة؛ نعرض آخر بيانات محلية محفوظة.',
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }
}

class _AccountMessage extends StatelessWidget {
  const _AccountMessage(this.text, {this.isError = false});
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isError ? const Color(0xFFFFE8E8) : const Color(0xFFE5F7EF),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isError ? const Color(0xFF9C2F39) : const Color(0xFF126B49),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
