import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/api_client.dart';
import '../core/app_config.dart';
import '../core/ads_service.dart';
import '../core/local_progress_store.dart';
import '../core/theme.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _displayName = TextEditingController();
  final _playerName = TextEditingController();
  final _store = LocalProgressStore();
  final _api = ApiClient();
  bool _register = false;
  bool _busy = false;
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

  SupabaseClient? get _supabase => AppConfig.supabaseConfigured
      ? Supabase.instance.client
      : null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPlayers());
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _displayName.dispose();
    _playerName.dispose();
    _api.close();
    super.dispose();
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
    if (_email.text.trim().isEmpty || _password.text.length < 8) {
      _show('أدخل البريد وكلمة مرور لا تقل عن ٨ أحرف.', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      if (_register) {
        await client.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {'display_name': _displayName.text.trim()},
        );
        _show('تم إرسال طلب إنشاء الحساب. تحقق من بريدك إذا كان تأكيد البريد مفعّلاً.');
      } else {
        await client.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        _show('تم تسجيل الدخول بنجاح.');
        await _loadPlayers();
      }
    } on AuthException catch (error) {
      _show(error.message, isError: true);
    } catch (error) {
      _show('تعذر إكمال العملية: $error', isError: true);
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
      appBar: AppBar(title: const Text('الحساب وملفات اللاعبين')),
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
              body: 'لم تُضبط إعدادات Supabase بعد. اللعبة تعمل دون حساب، لكن تسجيل ولي الأمر ومزامنة السحابة غير متاحين حتى إعداد SUPABASE_URL وSUPABASE_PUBLISHABLE_KEY.',
            )
          else if (user == null) ...[
            Text(_register ? 'إنشاء حساب ولي الأمر' : 'تسجيل دخول ولي الأمر', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AbqariColors.navy)),
            const SizedBox(height: 8),
            const Text('حساب ولي الأمر يدير ملفات اللاعبين ويحفظ تقدمهم بين الأجهزة.', style: TextStyle(color: AbqariColors.muted, height: 1.5)),
            const SizedBox(height: 20),
            if (_register) ...[
              TextField(controller: _displayName, decoration: const InputDecoration(labelText: 'اسم ولي الأمر', border: OutlineInputBorder())),
              const SizedBox(height: 12),
            ],
            TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'البريد الإلكتروني', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور (٨ أحرف على الأقل)', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy ? null : _authenticate, child: Text(_busy ? 'جارٍ التنفيذ…' : (_register ? 'إنشاء الحساب' : 'تسجيل الدخول'))),
            TextButton(onPressed: _busy ? null : () => setState(() => _register = !_register), child: Text(_register ? 'لدي حساب بالفعل' : 'إنشاء حساب جديد')),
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
