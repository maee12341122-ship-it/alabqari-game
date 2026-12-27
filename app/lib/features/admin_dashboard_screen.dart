import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/admin_access.dart';
import '../core/app_config.dart';
import '../core/theme.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _loading = true;
  String? _error;
  String? _role;
  String? _email;
  Map<String, int?> _counts = const {};
  List<Map<String, dynamic>> _audit = const [];
  List<int> _dailyActivity = const [];
  int _queuedNotifications = 0;
  int _failedNotifications = 0;
  int _sentNotifications = 0;

  Future<int?> _count(SupabaseClient client, String table,
      {String? filter, Object? equals}) async {
    try {
      var query = client.from(table).select('id');
      if (filter != null) query = query.eq(filter, equals as dynamic);
      final rows = await query.limit(1000);
      return rows.length;
    } catch (_) {
      return null;
    }
  }

  Future<List<int>> _loadDailyActivity(SupabaseClient client) async {
    try {
      final today = DateTime.now();
      final firstDay = DateTime(today.year, today.month, today.day)
          .subtract(const Duration(days: 6));
      final rows = await client
          .from('player_daily_activity')
          .select('player_id,activity_date')
          .gte('activity_date', _dateKey(firstDay))
          .order('activity_date')
          .limit(7000);
      final daily = <String, Set<String>>{};
      for (var offset = 0; offset < 7; offset++) {
        final date = firstDay.add(Duration(days: offset));
        daily[_dateKey(date)] = <String>{};
      }
      for (final row in rows) {
        final key = row['activity_date']?.toString();
        final playerId = row['player_id']?.toString();
        if (key != null && playerId != null) daily[key]?.add(playerId);
      }
      return daily.values.map((players) => players.length).toList();
    } catch (_) {
      return List<int>.filled(7, 0);
    }
  }

  String _dateKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    if (!AppConfig.supabaseConfigured) {
      if (mounted) setState(() {
        _loading = false;
        _error = 'إعداد الاتصال بقاعدة البيانات غير مكتمل.';
      });
      return;
    }

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        if (mounted) setState(() {
          _loading = false;
          _error = 'سجّل الدخول بحساب المشرف أولاً.';
        });
        return;
      }

      final access = await client
          .from('admin_members')
          .select('role,is_active')
          .eq('user_id', user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));

      if (!isAuthorizedAdminRecord(access)) {
        if (mounted) setState(() {
          _loading = false;
          _error = 'هذا الحساب غير مخوّل للوصول إلى لوحة الإدارة.';
        });
        return;
      }

      final results = await Future.wait<int?>([
        _count(client, 'game_worlds'),
        _count(client, 'game_modes'),
        _count(client, 'game_levels'),
        _count(client, 'game_levels', filter: 'status', equals: 'published'),
        _count(client, 'player_profiles'),
        _count(client, 'player_profiles', filter: 'is_active', equals: true),
        _count(client, 'admin_audit_logs'),
        _count(client, 'admin_media_assets', filter: 'status', equals: 'active'),
        _count(client, 'admin_release_items', filter: 'status', equals: 'scheduled'),
      ]).timeout(const Duration(seconds: 15));

      final dailyActivity = await _loadDailyActivity(client);
      List<Map<String, dynamic>> audit = const [];
      try {
        final rows = await client
            .from('admin_audit_logs')
            .select('action,entity_type,entity_id,created_at')
            .order('created_at', ascending: false)
            .limit(8)
            .timeout(const Duration(seconds: 8));
        audit = rows.map((row) => Map<String, dynamic>.from(row)).toList(growable: false);
      } catch (_) {
        // The dashboard remains useful when audit preview access is unavailable.
      }

      var queuedNotifications = 0;
      var failedNotifications = 0;
      var sentNotifications = 0;
      try {
        final jobs = await client
            .from('admin_notification_jobs')
            .select('status')
            .order('created_at', ascending: false)
            .limit(1000);
        for (final job in jobs) {
          switch (job['status']) {
            case 'queued':
              queuedNotifications++;
              break;
            case 'failed':
              failedNotifications++;
              break;
            case 'sent':
              sentNotifications++;
              break;
          }
        }
      } catch (_) {
        // Notification counts are supplemental; the main admin check remains authoritative.
      }

      if (!mounted) return;
      setState(() {
        _role = access?['role']?.toString();
        _email = user.email;
        _counts = {
          'العوالم': results[0],
          'أنماط اللعب': results[1],
          'كل المراحل': results[2],
          'المراحل المنشورة': results[3],
          'ملفات اللاعبين': results[4],
          'اللاعبون النشطون': results[5],
          'سجلات الإدارة': results[6],
          'الوسائط النشطة': results[7],
          'الإطلاقات المجدولة': results[8],
        };
        _dailyActivity = dailyActivity;
        _audit = audit;
        _queuedNotifications = queuedNotifications;
        _failedNotifications = failedNotifications;
        _sentNotifications = sentNotifications;
        _loading = false;
      });
    } on TimeoutException {
      if (mounted) setState(() {
        _loading = false;
        _error = 'تأخر الاتصال. تحقق من الإنترنت ثم أعد المحاولة.';
      });
    } on PostgrestException catch (error) {
      if (mounted) setState(() {
        _loading = false;
        _error = error.code == '42501'
            ? 'صلاحية قاعدة البيانات لا تسمح بقراءة بيانات لوحة المشرف. راجع سياسات RLS.'
            : 'تعذر تحميل بيانات الإدارة.';
      });
    } catch (_) {
      if (mounted) setState(() {
        _loading = false;
        _error = 'تعذر التحقق من صلاحية المشرف. حاول مرة أخرى.';
      });
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  String _countLabel(int? value) =>
      value == null ? '—' : value >= 1000 ? '1,000+' : value.toString();

  Widget _statCard(String title, int? value, IconData icon,
      {Color? accent}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AbqariColors.border),
          boxShadow: const [
            BoxShadow(color: Color(0x0B16495B), blurRadius: 15, offset: Offset(0, 5)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: accent ?? AbqariColors.purple, size: 23),
          const SizedBox(height: 9),
          Text(_countLabel(value),
              style: const TextStyle(color: AbqariColors.navy, fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(color: AbqariColors.muted, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _sectionTitle(String title, String subtitle, {Widget? trailing}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: AbqariColors.navy, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: AbqariColors.muted, fontSize: 11, height: 1.4)),
          ])),
          if (trailing != null) trailing,
        ]),
      );

  Widget _activityChart() {
    final maxValue = _dailyActivity.fold<int>(1, (max, value) => value > max ? value : max);
    final today = DateTime.now();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 17, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AbqariColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(7, (index) {
          final value = index < _dailyActivity.length ? _dailyActivity[index] : 0;
          final date = DateTime(today.year, today.month, today.day)
              .subtract(Duration(days: 6 - index));
          final height = (78.0 * (value / maxValue).clamp(0.0, 1.0)).toDouble();
          const days = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
          return Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(value.toString(), style: const TextStyle(color: AbqariColors.muted, fontSize: 10, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Container(
                height: height < 5 ? 5 : height,
                decoration: BoxDecoration(
                  color: index == 6 ? AbqariColors.turquoise : AbqariColors.purple.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 7),
              Text(days[date.weekday - 1], style: const TextStyle(color: AbqariColors.muted, fontSize: 10)),
            ]),
          ));
        }),
      ),
    );
  }

  Future<void> _openAdminModule(String tab) async {
    final base = AppConfig.adminConsoleUri;
    if (base == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اربط رابط لوحة الإدارة في ADMIN_CONSOLE_URL داخل Codemagic ثم أعد بناء التطبيق.')),
      );
      return;
    }
    final query = Map<String, String>.from(base.queryParameters)..['tab'] = tab;
    final target = base.replace(queryParameters: query);
    try {
      final opened = await launchUrl(target, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح مركز الإدارة. تحقق من رابط النشر.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح مركز الإدارة حالياً.')),
        );
      }
    }
  }

  Widget _moduleCard({
    required IconData icon,
    required VoidCallback onTap,
    required String title,
    required String description,
    required String status,
    Color accent = AbqariColors.purple,
  }) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AbqariColors.border),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: accent, size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 13)),
            const SizedBox(height: 4),
            Text(description, style: const TextStyle(color: AbqariColors.muted, fontSize: 11, height: 1.45)),
            const SizedBox(height: 7),
            Text(status, style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w900)),
          ])),
        ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('لوحة المشرف'),
          actions: [IconButton(tooltip: 'تحديث', onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded))],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.admin_panel_settings_outlined, color: AbqariColors.purple, size: 46),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w700, height: 1.5)),
                      const SizedBox(height: 14),
                      FilledButton(onPressed: _load, child: const Text('إعادة المحاولة')),
                    ]),
                  ))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [AbqariColors.navy, AbqariColors.purple]),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(children: [
                            const Icon(Icons.verified_user_rounded, color: AbqariColors.gold, size: 36),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('تم التحقق من صلاحية الإدارة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                              const SizedBox(height: 5),
                              Text(adminRoleLabel(_role ?? ''), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                              if (_email != null) Text(_email!, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                            ])),
                          ]),
                        ),
                        const SizedBox(height: 20),
                        _sectionTitle('مؤشرات المنصة', 'أرقام مباشرة من قاعدة بيانات العبقري. القيم المعروضة 1,000+ عند بلوغ حد القراءة الحالي.'),
                        GridView.count(
                          crossAxisCount: 2,
                          crossAxisSpacing: 9,
                          mainAxisSpacing: 9,
                          childAspectRatio: 1.48,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            _statCard('العوالم', _counts['العوالم'], Icons.public_rounded),
                            _statCard('أنماط اللعب', _counts['أنماط اللعب'], Icons.grid_view_rounded),
                            _statCard('كل المراحل', _counts['كل المراحل'], Icons.extension_rounded),
                            _statCard('مراحل منشورة', _counts['المراحل المنشورة'], Icons.rocket_launch_rounded, accent: AbqariColors.turquoise),
                            _statCard('ملفات اللاعبين', _counts['ملفات اللاعبين'], Icons.people_alt_rounded),
                            _statCard('لاعبون نشطون', _counts['اللاعبون النشطون'], Icons.person_pin_circle_rounded, accent: AbqariColors.green),
                            _statCard('وسائط نشطة', _counts['الوسائط النشطة'], Icons.perm_media_rounded),
                            _statCard('إطلاقات مجدولة', _counts['الإطلاقات المجدولة'], Icons.schedule_rounded, accent: AbqariColors.turquoise),
                          ],
                        ),
                        const SizedBox(height: 21),
                        _sectionTitle('نشاط اللاعبين خلال ٧ أيام', 'عدد ملفات اللاعبين التي سجلت نشاطاً في كل يوم.'),
                        _activityChart(),
                        const SizedBox(height: 21),
                        _sectionTitle('مركز الإشعارات', 'حالة حملات الرسائل المجدولة والمنفذة.'),
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: AbqariColors.border)),
                          child: Row(children: [
                            Expanded(child: _notificationMetric('بانتظار الإرسال', _queuedNotifications, AbqariColors.purple)),
                            Expanded(child: _notificationMetric('تم إنشاؤها', _sentNotifications, AbqariColors.green)),
                            Expanded(child: _notificationMetric('فشلت', _failedNotifications, const Color(0xFFB94343))),
                          ]),
                        ),
                        const SizedBox(height: 21),
                        _sectionTitle('وحدات الإدارة', 'الأقسام المتاحة في مركز إدارة الويب المرتبط بالمستودع.'),
                        _moduleCard(
                          icon: Icons.public_rounded,
                          onTap: () => _openAdminModule('worlds'),
                          title: 'العوالم والمراحل ومحركات اللعب',
                          description: 'إنشاء العوالم، تحرير بيانات المراحل، التحقق من المحتوى وحالات النشر.',
                          status: 'مركز المحتوى',
                        ),
                        const SizedBox(height: 8),
                        _moduleCard(
                          icon: Icons.photo_library_outlined,
                          onTap: () => _openAdminModule('media'),
                          title: 'الصور والوسائط',
                          description: 'رفع أغلفة العوالم والشخصيات والخلفيات والبنرات والأصوات ومعاينتها.',
                          status: 'مكتبة الوسائط',
                          accent: AbqariColors.turquoise,
                        ),
                        const SizedBox(height: 8),
                        _moduleCard(
                          icon: Icons.rocket_launch_rounded,
                          onTap: () => _openAdminModule('releases'),
                          title: 'إطلاق المحتوى',
                          description: 'جدولة نشر أو إخفاء العوالم والأنماط والمراحل، مع التحقق والتراجع الإداري.',
                          status: '${_counts['الإطلاقات المجدولة'] ?? 0} عملية مجدولة',
                          accent: AbqariColors.green,
                        ),
                        const SizedBox(height: 8),
                        _moduleCard(
                          icon: Icons.notifications_active_outlined,
                          onTap: () => _openAdminModule('notifications'),
                          title: 'الإشعارات والحملات',
                          description: 'استهداف اللاعبين، الجدولة، الصور، ومتابعة تسليم إشعارات الأجهزة.',
                          status: 'بانتظار: $_queuedNotifications · فشل: $_failedNotifications',
                          accent: const Color(0xFFC58A16),
                        ),
                        const SizedBox(height: 8),
                        _moduleCard(
                          icon: Icons.people_alt_rounded,
                          onTap: () => _openAdminModule('players'),
                          title: 'اللاعبون والاقتصاد والمتجر',
                          description: 'ملفات اللاعبين والمحافظ والمكافآت والمهام والإنجازات والمنتجات.',
                          status: 'إدارة الحسابات والعمليات الموثقة',
                        ),
                        const SizedBox(height: 8),
                        _moduleCard(
                          icon: Icons.emoji_events_rounded,
                          onTap: () => _openAdminModule('tournaments'),
                          title: 'البطولات والتحديات ولوحات الصدارة',
                          description: 'البطولات متعددة الجولات والتحديات اليومية والأصدقاء والمواسم.',
                          status: 'مركز المنافسات',
                          accent: AbqariColors.green,
                        ),
                        const SizedBox(height: 21),
                        _sectionTitle('آخر عمليات الإدارة', 'أحدث العمليات المسجلة في سجل التدقيق.'),
                        if (_audit.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AbqariColors.border)),
                            child: const Text('لا توجد عمليات مسجلة للعرض حالياً.', style: TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w700)),
                          )
                        else
                          ..._audit.map((entry) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: AbqariColors.border)),
                                child: Row(children: [
                                  const Icon(Icons.history_rounded, color: AbqariColors.purple),
                                  const SizedBox(width: 10),
                                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('${entry['action'] ?? ''} · ${entry['entity_type'] ?? ''}', style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                                    Text(entry['entity_id']?.toString() ?? '—', style: const TextStyle(color: AbqariColors.muted, fontSize: 10)),
                                  ])),
                                  Text(_formatDate(entry['created_at']), style: const TextStyle(color: AbqariColors.muted, fontSize: 10)),
                                ]),
                              )),
                        const SizedBox(height: 12),
                        const Text(
                          'هذه الشاشة تعرض مؤشرات الإدارة. إنشاء المحتوى والوسائط والإطلاقات وإدارة الحملات تتم من مركز إدارة الويب، وتبقى صلاحيات كل عملية محمية على الخادم وقاعدة البيانات.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AbqariColors.muted, fontSize: 11, height: 1.55),
                        ),
                      ],
                    ),
                  ),
      );

  Widget _notificationMetric(String label, int value, Color color) => Column(children: [
        Text(value.toString(), style: TextStyle(color: color, fontSize: 21, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.muted, fontSize: 10, fontWeight: FontWeight.w700)),
      ]);

  String _formatDate(Object? raw) {
    final value = raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
    if (value == null) return '';
    return '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')}';
  }
}
