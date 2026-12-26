import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  Future<int?> _count(SupabaseClient client, String table) async {
    try {
      final rows = await client.from(table).select('id').limit(1000);
      return rows.length;
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    if (!AppConfig.supabaseConfigured) {
      if (mounted) setState(() { _loading = false; _error = 'إعداد الاتصال بقاعدة البيانات غير مكتمل.'; });
      return;
    }

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        if (mounted) setState(() { _loading = false; _error = 'سجّل الدخول بحساب المشرف أولاً.'; });
        return;
      }

      final access = await client
          .from('admin_members')
          .select('role,is_active')
          .eq('user_id', user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));

      if (!isAuthorizedAdminRecord(access)) {
        if (mounted) setState(() { _loading = false; _error = 'هذا الحساب غير مخوّل للوصول إلى لوحة الإدارة.'; });
        return;
      }

      final results = await Future.wait<int?>([
        _count(client, 'game_worlds'),
        _count(client, 'game_levels'),
        _count(client, 'player_profiles'),
        _count(client, 'admin_audit_logs'),
      ]).timeout(const Duration(seconds: 12));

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
        // The overview remains available if the optional audit preview is unavailable.
      }

      if (!mounted) return;
      setState(() {
        _role = access?['role']?.toString();
        _email = user.email;
        _counts = {
          'العوالم': results[0],
          'المراحل': results[1],
          'ملفات اللاعبين': results[2],
          'سجلات الإدارة': results[3],
        };
        _audit = audit;
        _loading = false;
      });
    } on TimeoutException {
      if (mounted) setState(() { _loading = false; _error = 'تأخر الاتصال. تحقق من الإنترنت ثم أعد المحاولة.'; });
    } on PostgrestException catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.code == '42501' ? 'صلاحية قاعدة البيانات لا تسمح بقراءة سجل المشرف. راجع سياسة RLS.' : 'تعذر تحميل بيانات الإدارة.'; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'تعذر التحقق من صلاحية المشرف. حاول مرة أخرى.'; });
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Widget _statCard(String title, int? value, IconData icon) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AbqariColors.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: AbqariColors.purple, size: 23),
            const SizedBox(height: 9),
            Text(value == null ? '—' : (value >= 1000 ? '1,000+' : value.toString()),
                style: const TextStyle(color: AbqariColors.navy, fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(title, style: const TextStyle(color: AbqariColors.muted, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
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
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [AbqariColors.navy, AbqariColors.purple]),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(children: [
                            const Icon(Icons.verified_user_rounded, color: AbqariColors.gold, size: 34),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('تم التحقق من صلاحية الإدارة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                              const SizedBox(height: 5),
                              Text(adminRoleLabel(_role ?? ''), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                              if (_email != null) Text(_email!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            ])),
                          ]),
                        ),
                        const SizedBox(height: 18),
                        const Text('ملخص المنصة', style: TextStyle(color: AbqariColors.navy, fontSize: 19, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 10),
                        Row(children: [
                          _statCard('العوالم', _counts['العوالم'], Icons.public_rounded),
                          const SizedBox(width: 9),
                          _statCard('المراحل', _counts['المراحل'], Icons.extension_rounded),
                        ]),
                        const SizedBox(height: 9),
                        Row(children: [
                          _statCard('ملفات اللاعبين', _counts['ملفات اللاعبين'], Icons.people_alt_rounded),
                          const SizedBox(width: 9),
                          _statCard('سجلات الإدارة', _counts['سجلات الإدارة'], Icons.history_rounded),
                        ]),
                        const SizedBox(height: 22),
                        const Text('آخر عمليات الإدارة', style: TextStyle(color: AbqariColors.navy, fontSize: 18, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 9),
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
                                    Text(entry['entity_id']?.toString() ?? '—', style: const TextStyle(color: AbqariColors.muted, fontSize: 11)),
                                  ])),
                                  Text(_formatDate(entry['created_at']), style: const TextStyle(color: AbqariColors.muted, fontSize: 10)),
                                ]),
                              )),
                        const SizedBox(height: 10),
                        const Text(
                          'تُحمى عمليات الإدارة من خلال صلاحيات Supabase وسياسات RLS. لا تمنح هذه الشاشة صلاحيات إضافية للحساب.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AbqariColors.muted, fontSize: 12, height: 1.5),
                        ),
                      ],
                    ),
                  ),
      );

  String _formatDate(Object? raw) {
    final value = raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
    if (value == null) return '';
    return '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')}';
  }
}
