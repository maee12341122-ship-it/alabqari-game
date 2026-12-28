import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/admin_access.dart';
import '../core/app_config.dart';
import '../core/theme.dart';

/// Native Flutter administration console. It intentionally does not open the
/// separate web console; every section is rendered and operated in-app.
class AdminMobileConsole extends StatefulWidget {
  const AdminMobileConsole({super.key});

  @override
  State<AdminMobileConsole> createState() => _AdminMobileConsoleState();
}

class _AdminMobileConsoleState extends State<AdminMobileConsole>
    with SingleTickerProviderStateMixin {
  static const _tabs = <String>[
    'نظرة عامة', 'العوالم', 'المراحل', 'الإشعارات', 'الإطلاق',
    'اللاعبون', 'المتجر', 'المهام', 'الوسائط', 'فريق الإدارة',
  ];

  late final TabController _controller = TabController(length: _tabs.length, vsync: this);
  bool _loading = true;
  String? _error;
  String? _role;
  String? _email;

  bool get _canEditContent => const {'owner', 'admin', 'content_editor'}.contains(_role);
  bool get _canManagePlayers => const {'owner', 'admin'}.contains(_role);

  @override
  void initState() {
    super.initState();
    unawaited(_verifyAdmin());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verifyAdmin() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      if (!AppConfig.supabaseConfigured) {
        throw StateError('إعداد Supabase غير مكتمل. تحقق من مجموعة ALABQARI_SUPABASE في Codemagic.');
      }
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) throw StateError('انتهت جلسة الدخول. سجّل الدخول بحساب المشرف.');
      final record = await client.from('admin_members')
          .select('role,is_active').eq('user_id', user.id).maybeSingle()
          .timeout(const Duration(seconds: 10));
      if (!isAuthorizedAdminRecord(record)) {
        throw StateError('هذا الحساب غير مخوّل لإدارة العبقري.');
      }
      if (!mounted) return;
      setState(() {
        _role = record?['role']?.toString();
        _email = user.email;
        _loading = false;
      });
    } on TimeoutException {
      if (mounted) setState(() { _loading = false; _error = 'تأخر الاتصال بقاعدة البيانات. أعد المحاولة.'; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = _friendlyError(error); });
    }
  }

  String _friendlyError(Object error) {
    final value = error.toString();
    if (value.startsWith('Bad state: ')) return value.substring(11);
    if (value.contains('42501')) return 'لا تسمح صلاحيات قاعدة البيانات بهذه العملية. راجع صلاحيات المشرف وRLS.';
    return value.replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('لوحة مشرف العبقري')),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.admin_panel_settings_rounded, size: 48, color: AbqariColors.purple),
            const SizedBox(height: 14),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 14),
            FilledButton.icon(onPressed: _verifyAdmin, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
          ]),
        )),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة العبقري'),
        actions: [
          IconButton(tooltip: 'تحديث الصلاحية', onPressed: _verifyAdmin, icon: const Icon(Icons.refresh_rounded)),
        ],
        bottom: TabBar(
          controller: _controller,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [for (final tab in _tabs) Tab(text: tab)],
        ),
      ),
      body: TabBarView(
        controller: _controller,
        children: [
          _AdminOverview(role: _role!, email: _email),
          _WorldsAdminTab(canEdit: _canEditContent),
          _LevelsAdminTab(canEdit: _canEditContent),
          _NotificationsAdminTab(
            canManage: _canManagePlayers,
            canViewDetails: const {'owner', 'admin', 'support', 'analyst'}.contains(_role),
          ),
          _ReleasesAdminTab(canManage: _canEditContent),
          _PlayersAdminTab(canManage: _canManagePlayers),
          _StoreAdminTab(canEdit: _canManagePlayers),
          _EngagementAdminTab(canEdit: _canEditContent),
          _MediaAdminTab(canEdit: _canEditContent, isOwner: _role == 'owner' || _role == 'admin'),
          _MembersAdminTab(canManage: _role == 'owner'),
        ],
      ),
    );
  }
}

class _AdminOverview extends StatefulWidget {
  const _AdminOverview({required this.role, this.email});
  final String role;
  final String? email;
  @override
  State<_AdminOverview> createState() => _AdminOverviewState();
}

class _AdminOverviewState extends State<_AdminOverview> {
  bool _loading = true;
  String? _error;
  Map<String, int?> _counts = {};
  List<Map<String, dynamic>> _audit = [];

  @override
  void initState() { super.initState(); unawaited(_load()); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final client = Supabase.instance.client;
    const tables = <String>['game_worlds','game_modes','game_levels','player_profiles','admin_media_assets','admin_release_items'];
    final values = await Future.wait<int?>(tables.map((table) async {
      try {
        final rows = await client.from(table).select('id').limit(1000);
        // This dashboard deliberately caps reads to protect mobile bandwidth.
        // Do not present the cap as an exact total.
        return rows.length == 1000 ? 1000 : rows.length;
      } catch (_) {
        // One optional migration/table must not hide the entire admin console.
        return null;
      }
    }));
    List<Map<String, dynamic>> audit = [];
    try {
      final logs = await client.from('admin_audit_logs')
          .select('action,entity_type,entity_id,created_at')
          .order('created_at', ascending: false).limit(8);
      audit = logs.map((row) => Map<String, dynamic>.from(row)).toList();
    } catch (_) {
      // Audit preview is supplemental; permissions are checked before this tab.
    }
    if (!mounted) return;
    setState(() {
      _counts = Map.fromIterables(
        const ['العوالم','أنماط اللعب','المراحل','ملفات اللاعبين','الوسائط','عمليات الإطلاق'],
        values,
      );
      _audit = audit;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AbqariColors.navy, AbqariColors.purple]),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('مركز التحكم داخل التطبيق', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(adminRoleLabel(widget.role), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          if (widget.email != null) Text(widget.email!, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 10),
          const Text('إدارة المحتوى واللاعبين والإشعارات من هذه الشاشة، دون الانتقال إلى موقع ويب.', style: TextStyle(color: Colors.white70, height: 1.45)),
        ]),
      ),
      const SizedBox(height: 16),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _InfoPanel(message: 'تعذر تحميل المؤشرات: $_error', warning: true),
      if (!_loading) Wrap(spacing: 9, runSpacing: 9, children: _counts.entries.map((entry) => SizedBox(
        width: (MediaQuery.sizeOf(context).width - 43) / 2,
        child: _MetricCard(label: entry.key, value: entry.value == null ? '—' : (entry.value == 1000 ? '1,000+' : entry.value.toString())),
      )).toList()),
      const SizedBox(height: 18),
      const _SectionHeading(title: 'آخر عمليات الإدارة', subtitle: 'سجل التدقيق المحفوظ في Supabase.'),
      if (_audit.isEmpty) const _InfoPanel(message: 'لا توجد عمليات مسجلة للعرض حالياً.'),
      ..._audit.map((row) => Card(child: ListTile(
        leading: const Icon(Icons.history_rounded, color: AbqariColors.purple),
        title: Text('${row['action'] ?? ''} · ${row['entity_type'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${row['entity_id'] ?? '—'}\n${_dateText(row['created_at'])}'),
        isThreeLine: true,
      ))),
    ]),
  );
}

class _WorldsAdminTab extends StatefulWidget {
  const _WorldsAdminTab({required this.canEdit});
  final bool canEdit;
  @override
  State<_WorldsAdminTab> createState() => _WorldsAdminTabState();
}

class _WorldsAdminTabState extends State<_WorldsAdminTab> with _AdminFeedback<_WorldsAdminTab> {
  bool _loading = true;
  String? _error;
  List<Map<String,dynamic>> _worlds = [];
  List<Map<String,dynamic>> _modes = [];
  @override
  void initState() { super.initState(); unawaited(_load()); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait([
        Supabase.instance.client.from('game_worlds').select('*').order('sort_order'),
        Supabase.instance.client.from('game_modes').select('*').order('sort_order'),
      ]);
      if (!mounted) return;
      setState(() {
        _worlds = (values[0] as List).map((e) => Map<String,dynamic>.from(e)).toList();
        _modes = (values[1] as List).map((e) => Map<String,dynamic>.from(e)).toList();
        _loading = false;
      });
    } catch (error) { if (mounted) setState(() { _loading = false; _error = error.toString(); }); }
  }

  Future<void> _createWorld() async {
    final values = await _showFields(context, title: 'إنشاء عالم جديد', fields: const [
      _FieldSpec('slug','المعرّف التقني (a-z و -)',required: true),
      _FieldSpec('title','اسم العالم بالعربية',required: true),
      _FieldSpec('description','وصف العالم'),
      _FieldSpec('cover','رابط HTTPS للغلاف'),
      _FieldSpec('sort','ترتيب العرض',initial: '10'),
    ]);
    if (values == null) return;
    final slug = values['slug']!.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9-]{2,60}$').hasMatch(slug)) { _message('صيغة المعرّف التقني غير صحيحة.', error: true); return; }
    final cover = values['cover']!.trim();
    if (cover.isNotEmpty && !cover.startsWith('https://')) { _message('رابط الغلاف يجب أن يبدأ بـ https://', error: true); return; }
    try {
      final client = Supabase.instance.client;
      final world = await client.from('game_worlds').insert({
        'slug': slug, 'title_ar': values['title']!.trim(),
        'description_ar': _nullIfEmpty(values['description']),
        'cover_asset_path': _nullIfEmpty(cover), 'sort_order': int.tryParse(values['sort']!) ?? 10,
        'status': 'draft', 'created_by': client.auth.currentUser!.id,
      }).select('id').single();
      try {
        await client.from('game_modes').insert({
          'world_id': world['id'], 'slug': slug, 'mode_key': slug.replaceAll('-', '_'),
          'title_ar': values['title']!.trim(), 'status': 'draft',
          'sort_order': int.tryParse(values['sort']!) ?? 10,
        });
      } catch (_) {
        _message('تم إنشاء العالم، لكن تعذّر إنشاء نمط اللعب التلقائي. أضف نمطاً من بطاقة العالم.', error: true);
      }
      await _load();
      _message('تم إنشاء العالم كمسودة. انشره بعد مراجعة محتواه.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _editWorld(Map<String,dynamic> world) async {
    final values = await _showFields(context, title: 'تعديل ${world['title_ar']}', fields: [
      _FieldSpec('title','اسم العالم',initial: '${world['title_ar'] ?? ''}',required: true),
      _FieldSpec('description','الوصف',initial: '${world['description_ar'] ?? ''}'),
      _FieldSpec('cover','رابط HTTPS للغلاف',initial: '${world['cover_asset_path'] ?? ''}'),
      _FieldSpec('sort','ترتيب العرض',initial: '${world['sort_order'] ?? 0}'),
    ]);
    if (values == null) return;
    final cover = values['cover']!.trim();
    if (cover.isNotEmpty && !cover.startsWith('https://')) { _message('رابط الغلاف يجب أن يبدأ بـ https://', error: true); return; }
    try {
      await Supabase.instance.client.from('game_worlds').update({
        'title_ar': values['title']!.trim(), 'description_ar': _nullIfEmpty(values['description']),
        'cover_asset_path': _nullIfEmpty(cover), 'sort_order': int.tryParse(values['sort']!) ?? 0,
      }).eq('id', world['id']);
      await _load();
      _message('تم تحديث العالم.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _createMode(Map<String,dynamic> world) async {
    final values = await _showFields(context, title: 'إضافة نمط إلى ${world['title_ar']}', fields: const [
      _FieldSpec('slug','المعرّف التقني',required: true),
      _FieldSpec('key','مفتاح المحرك (مثال memory)',required: true),
      _FieldSpec('title','اسم النمط',required: true),
      _FieldSpec('sort','ترتيب العرض',initial: '10'),
    ]);
    if (values == null) return;
    final slug = values['slug']!.trim().toLowerCase();
    final key = values['key']!.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9_-]{2,60}$').hasMatch(slug) || !RegExp(r'^[a-z0-9_]{2,60}$').hasMatch(key)) {
      _message('تحقق من صيغة slug ومفتاح المحرك.', error: true); return;
    }
    try {
      await Supabase.instance.client.from('game_modes').insert({
        'world_id': world['id'], 'slug': slug, 'mode_key': key,
        'title_ar': values['title']!.trim(), 'status': 'draft',
        'sort_order': int.tryParse(values['sort']!) ?? 10,
      });
      await _load();
      _message('تمت إضافة النمط كمسودة.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _editMode(Map<String, dynamic> mode) async {
    final values = await _showFields(context, title: 'تعديل نمط ${mode['title_ar']}', fields: [
      _FieldSpec('slug', 'المعرّف التقني', initial: '${mode['slug'] ?? ''}', required: true),
      _FieldSpec('key', 'مفتاح المحرك', initial: '${mode['mode_key'] ?? ''}', required: true),
      _FieldSpec('title', 'اسم النمط', initial: '${mode['title_ar'] ?? ''}', required: true),
      _FieldSpec('sort', 'ترتيب العرض', initial: '${mode['sort_order'] ?? 0}', required: true),
    ]);
    if (values == null) return;
    final slug = values['slug']!.trim().toLowerCase();
    final key = values['key']!.trim().toLowerCase();
    final sort = int.tryParse(values['sort']!.trim());
    if (!RegExp(r'^[a-z0-9_-]{2,60}$').hasMatch(slug) ||
        !RegExp(r'^[a-z0-9_]{2,60}$').hasMatch(key) || sort == null || sort < 0) {
      _message('تحقق من المعرّف ومفتاح المحرك وترتيب العرض.', error: true); return;
    }
    try {
      await Supabase.instance.client.from('game_modes').update({
        'slug': slug, 'mode_key': key, 'title_ar': values['title']!.trim(), 'sort_order': sort,
      }).eq('id', mode['id']);
      await _load();
      _message('تم تحديث نمط اللعب.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _toggleWorld(Map<String,dynamic> world) async {
    final next = world['status'] == 'published' ? 'draft' : 'published';
    if (next == 'draft') {
      final ok = await _confirm(context, 'إخفاء العالم؟', 'لن يتم حذف أي مرحلة. يجب إخفاء المراحل والأنماط التابعة أولاً.');
      if (!ok) return;
    }
    try {
      final result = await Supabase.instance.client.rpc('admin_set_world_publication', params: {'p_world_id': world['id'], 'p_status': next});
      if (result is! Map || result['ok'] != true) throw StateError('لم يتم تأكيد تغيير حالة النشر.');
      await _load();
      _message(next == 'published' ? 'تم نشر العالم وأنماطه التابعة.' : 'تم إخفاء العالم.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _toggleMode(Map<String,dynamic> mode) async {
    final next = mode['status'] == 'published' ? 'draft' : 'published';
    try {
      if (next == 'published') {
        final world = _firstOrNull(_worlds.where((w) => w['id'] == mode['world_id']));
        if (world == null || world['status'] != 'published') throw StateError('انشر العالم أولاً قبل نشر نمط اللعب.');
      } else {
        final children = await Supabase.instance.client.from('game_levels').select('id').eq('mode_id', mode['id']).eq('status','published').limit(1);
        if (children.isNotEmpty) throw StateError('أخفِ المراحل المنشورة التابعة لهذا النمط أولاً.');
      }
      await Supabase.instance.client.from('game_modes').update({'status': next}).eq('id', mode['id']);
      await _load();
    } catch (error) { _message(_friendly(error), error: true); }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      const _SectionHeading(title: 'العوالم وأنماط اللعب', subtitle: 'إنشاء العوالم وتعديلها ونشرها أو إخفاؤها مع الحفاظ على معرفات المراحل.'),
      if (widget.canEdit) Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: _createWorld, icon: const Icon(Icons.add), label: const Text('إنشاء عالم'))),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _InfoPanel(message: _error!, warning: true),
      ..._worlds.map((world) {
        final modes = _modes.where((m) => m['world_id'] == world['id']).toList();
        return Card(
          margin: const EdgeInsets.only(top: 10),
          child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('${world['title_ar'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy, fontSize: 16))),
              _StatusChip(status: '${world['status']}'),
            ]),
            Text('slug: ${world['slug']} · ${modes.length} أنماط', style: const TextStyle(color: AbqariColors.muted, fontSize: 11)),
            if ((world['description_ar'] ?? '').toString().isNotEmpty) Text('${world['description_ar']}', style: const TextStyle(color: AbqariColors.muted)),
            if (widget.canEdit) Wrap(spacing: 8, children: [
              TextButton.icon(onPressed: () => _editWorld(world), icon: const Icon(Icons.edit_outlined), label: const Text('تعديل')),
              TextButton.icon(onPressed: () => _toggleWorld(world), icon: const Icon(Icons.publish_rounded), label: Text(world['status'] == 'published' ? 'إخفاء' : 'نشر')),
              TextButton.icon(onPressed: () => _createMode(world), icon: const Icon(Icons.add), label: const Text('إضافة نمط')),
            ]),
            for (final mode in modes) ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.extension_rounded, color: AbqariColors.purple),
              title: Text('${mode['title_ar'] ?? mode['mode_key']}'),
              subtitle: Text('${mode['mode_key']} · ${mode['status']}'),
              trailing: widget.canEdit ? PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') unawaited(_editMode(mode));
                  if (value == 'toggle') unawaited(_toggleMode(mode));
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('تعديل النمط')),
                  PopupMenuItem(value: 'toggle', child: Text(mode['status'] == 'published' ? 'إخفاء النمط' : 'نشر النمط')),
                ],
              ) : _StatusChip(status: '${mode['status']}'),
            ),
          ])),
        );
      }),
    ]),
  );
}

class _LevelsAdminTab extends StatefulWidget {
  const _LevelsAdminTab({required this.canEdit});
  final bool canEdit;
  @override
  State<_LevelsAdminTab> createState() => _LevelsAdminTabState();
}

class _LevelsAdminTabState extends State<_LevelsAdminTab> with _AdminFeedback<_LevelsAdminTab> {
  bool _loading = true;
  String? _error;
  List<Map<String,dynamic>> _modes = [];
  List<Map<String,dynamic>> _levels = [];
  String? _modeId;
  @override
  void initState() { super.initState(); unawaited(_load()); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final modes = await Supabase.instance.client.from('game_modes')
          .select('id,world_id,mode_key,title_ar,status,game_worlds(title_ar,status)')
          .order('sort_order');
      final parsed = modes.map((e) => Map<String,dynamic>.from(e)).toList();
      final selected = _modeId != null && parsed.any((e) => e['id'] == _modeId)
          ? _modeId : (parsed.isEmpty ? null : parsed.first['id'] as String);
      List<Map<String,dynamic>> levels = [];
      if (selected != null) {
        final rows = await Supabase.instance.client.from('game_levels')
            .select('id,mode_id,level_number,title_ar,difficulty,recommended_min_age,recommended_max_age,status,content_version')
            .eq('mode_id', selected).order('level_number').limit(300);
        levels = rows.map((e) => Map<String,dynamic>.from(e)).toList();
      }
      if (!mounted) return;
      setState(() { _modes = parsed; _modeId = selected; _levels = levels; _loading = false; });
    } catch (error) { if (mounted) setState(() { _loading = false; _error = error.toString(); }); }
  }

  Future<void> _selectMode(String? value) async { if (value == null) return; _modeId = value; await _load(); }

  Future<void> _editLevel([Map<String,dynamic>? existing]) async {
    if (_modeId == null) { _message('أنشئ نمط لعب أولاً من تبويب العوالم.', error: true); return; }
    List<dynamic> assetManifest = const [];
    Map<String,dynamic> content = {'kind':'choice','instruction_ar':'اختر الإجابة الصحيحة.','question':'سؤال جديد؟','options':['أ','ب','ج'],'answer':'أ','explanation_ar':'شرح الإجابة.'};
    if (existing != null) {
      final body = await Supabase.instance.client.from('level_content').select('content,asset_manifest').eq('level_id', existing['id']).maybeSingle();
      if (body?['content'] is Map) content = Map<String,dynamic>.from(body!['content'] as Map);
      if (body?['asset_manifest'] is List) assetManifest = List<dynamic>.from(body!['asset_manifest'] as List);
    }
    final values = await _showFields(context,
      title: existing == null ? 'إنشاء مرحلة' : 'تحرير محتوى المرحلة ${existing['level_number']}',
      fields: [
      if (existing == null)
        _FieldSpec('number','رقم المرحلة',initial: '${_levels.isEmpty ? 1 : ((_levels.last['level_number'] as num).toInt()+1)}',required: true),
      _FieldSpec('title','عنوان المرحلة',initial: '${existing?['title_ar'] ?? ''}'),
      _FieldSpec('difficulty','الصعوبة: easy / medium / hard / expert',initial: '${existing?['difficulty'] ?? 'easy'}',required: true),
      _FieldSpec('minAge','العمر الأدنى',initial: '${existing?['recommended_min_age'] ?? 6}'),
      _FieldSpec('maxAge','العمر الأعلى',initial: '${existing?['recommended_max_age'] ?? 12}'),
      _FieldSpec('content','محتوى المرحلة بصيغة JSON',initial: const JsonEncoder.withIndent('  ').convert(content),multiline: true,required: true),
    ]);
    if (values == null) return;
    // Level numbers are immutable for an existing record. Re-numbering a stage
    // can make saved progress appear to belong to a different position; create a
    // new stage instead and keep the original UUID/number pair intact.
    final number = existing == null
        ? int.tryParse(values['number']!.trim())
        : (existing['level_number'] as num).toInt();
    final minAge = int.tryParse(values['minAge']!.trim());
    final maxAge = int.tryParse(values['maxAge']!.trim());
    if (number == null || number < 1 || minAge == null || maxAge == null || minAge < 0 || maxAge > 120 || minAge > maxAge) {
      _message('رقم المرحلة أو نطاق العمر غير صحيح.', error: true); return;
    }
    final difficulty = values['difficulty']!.trim();
    if (!const {'easy','medium','hard','expert'}.contains(difficulty)) { _message('الصعوبة يجب أن تكون easy أو medium أو hard أو expert.', error: true); return; }
    Map<String,dynamic> parsed;
    try {
      final decoded = jsonDecode(values['content']!);
      if (decoded is! Map) throw const FormatException('يجب أن يكون محتوى JSON كائناً.');
      parsed = Map<String,dynamic>.from(decoded);
      _validateLevelContent(parsed);
    } catch (error) { _message('محتوى المرحلة غير صالح: $error', error: true); return; }

    try {
      final client = Supabase.instance.client;
      String id;
      if (existing == null) {
        final row = await client.from('game_levels').insert({
          'mode_id': _modeId, 'level_number': number,
          'title_ar': _nullIfEmpty(values['title']), 'difficulty': difficulty,
          'recommended_min_age': minAge, 'recommended_max_age': maxAge,
          'status': 'draft', 'content_version': 1,
        }).select('id').single();
        id = row['id'] as String;
      } else {
        id = existing['id'] as String;
        await client.from('game_levels').update({
          'title_ar': _nullIfEmpty(values['title']),
          'difficulty': difficulty, 'recommended_min_age': minAge,
          'recommended_max_age': maxAge, 'status': 'draft',
          'content_version': ((existing['content_version'] as num?)?.toInt() ?? 1) + 1,
        }).eq('id', id);
      }
      await client.from('level_content').upsert({
        'level_id': id, 'schema_version': 1, 'content': parsed, 'asset_manifest': assetManifest,
      }, onConflict: 'level_id');
      await _load();
      _message('تم حفظ المرحلة كمسودة. راجع المحتوى ثم انشرها.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  void _validateLevelContent(Map<String, dynamic> content) {
    const kinds = {'memory','choice','word','sequence','ordering','matching','arithmetic','spot_difference','code_breaker','deduction','pattern'};
    final kind = content['kind']?.toString();
    if (!kinds.contains(kind)) throw const FormatException('نوع محرك اللعب غير مدعوم.');

    bool textValue(dynamic value, {int max = 180}) => value is String && value.trim().isNotEmpty && value.length <= max;
    bool uniqueValues(Iterable<dynamic> values) => values.toSet().length == values.length;

    if (kind == 'choice') {
      final options = content['options'];
      if (!textValue(content['question']) || !textValue(content['answer']) ||
          options is! List || options.length < 3 || options.length > 6 ||
          options.any((v) => !textValue(v)) || !uniqueValues(options) || !options.contains(content['answer'])) {
        throw const FormatException('الاختيار يحتاج سؤالاً و3–6 خيارات نصية مختلفة والإجابة ضمنها.');
      }
    } else if (kind == 'word') {
      final answer = content['answer'];
      final letters = content['letters'];
      if (answer is! String || answer.runes.length < 3 || answer.runes.length > 8 ||
          letters is! List || letters.length != answer.runes.length ||
          letters.any((v) => v is! String || v.runes.length != 1) ||
          !textValue(content['clue_ar']) || !textValue(content['emoji'], max: 12)) {
        throw const FormatException('الكلمات تحتاج وصفاً ورمزاً وحروفاً تطابق الكلمة المستهدفة.');
      }
      final actualLetters = letters.map((v) => v as String).toList()..sort();
      final answerLetters = answer.runes.map(String.fromCharCode).toList()..sort();
      if (actualLetters.join() != answerLetters.join()) {
        throw const FormatException('حروف اللغز لا تطابق الكلمة المطلوبة.');
      }
    } else if (kind == 'memory') {
      final pairs = content['pairs'];
      if (pairs is! List || pairs.length < 3 || !uniqueValues(pairs) || pairs.any((v) => !textValue(v))) {
        throw const FormatException('الذاكرة تحتاج ثلاثة أزواج نصية مختلفة على الأقل.');
      }
    } else if (kind == 'sequence') {
      final sequence = content['sequence'];
      final options = content['options'];
      if (sequence is! List || sequence.length < 3 || sequence.length > 7 || sequence.any((v) => !textValue(v)) ||
          options is! List || options.length < 3 || options.length > 6 || options.any((v) => !textValue(v)) ||
          !uniqueValues(options) || !textValue(content['answer']) || !options.contains(content['answer'])) {
        throw const FormatException('المتتاليات تحتاج 3–7 عناصر و3–6 خيارات مختلفة وإجابة ضمنها.');
      }
    } else if (kind == 'ordering') {
      final items = content['items'];
      final answer = content['answer'];
      if (items is! List || items.length < 3 || items.length > 6 || items.any((v) => !textValue(v)) ||
          !uniqueValues(items) || answer is! List || answer.length != items.length ||
          answer.any((v) => !textValue(v)) || !uniqueValues(answer) ||
          (items.map((v) => v.toString()).toList()..sort()).join('\u0000') !=
              (answer.map((v) => v.toString()).toList()..sort()).join('\u0000')) {
        throw const FormatException('الترتيب يحتاج 3–6 عناصر مختلفة وإجابة تحتوي العناصر نفسها.');
      }
    } else if (kind == 'matching') {
      final pairs = content['pairs'];
      if (pairs is! List || pairs.length < 3 || pairs.length > 6 || pairs.any((v) => v is! Map ||
          !textValue(v['left'], max: 100) || !textValue(v['right'], max: 100))) {
        throw const FormatException('المطابقة تحتاج 3–6 أزواج نصية صحيحة.');
      }
      final left = pairs.map((v) => (v as Map)['left'].toString().trim()).toList();
      final right = pairs.map((v) => (v as Map)['right'].toString().trim()).toList();
      if (!uniqueValues(left) || !uniqueValues(right)) throw const FormatException('قيم المطابقة يجب أن تكون فريدة في الجانبين.');
    } else if (kind == 'arithmetic') {
      final expected = _evaluateArithmetic(content['expression']?.toString());
      final answer = double.tryParse(content['answer']?.toString() ?? '');
      if (expected == null || answer == null || !answer.isFinite || (expected - answer).abs() > 1e-9) {
        throw const FormatException('التعبير الحسابي غير صالح أو أن الإجابة لا تطابق الناتج.');
      }
    } else if (kind == 'spot_difference') {
      if (!_isValidSpotDifference(content)) throw const FormatException('اختلاف الصور يحتاج شبكتين متساويتين و2–4 اختلافات دقيقة.');
    } else if (kind == 'code_breaker') {
      if (!_isValidCodeBreaker(content)) throw const FormatException('شفرة الكنز تحتاج شفرة وحيدة من أربعة أرقام وأدلة صحيحة.');
    } else if (kind == 'pattern') {
      if (!_isValidPattern(content)) throw const FormatException('شبكة الأنماط أو الخانة الناقصة أو الإجابة غير متوافقة.');
    } else if (kind == 'deduction') {
      if (!_isValidDeduction(content)) throw const FormatException('مقدمات الاستنتاج لا تنتج إجابة وحيدة ضمن الخيارات.');
    }
  }

  double? _evaluateArithmetic(String? expression) {
    if (expression == null || expression.isEmpty || expression.length > 100) return null;
    final compact = expression.replaceAll(RegExp(r'\s+'), '');
    final tokens = RegExp(r'\d+(?:\.\d+)?|[()+\-*/]').allMatches(expression).map((m) => m.group(0)!).toList();
    if (tokens.isEmpty || tokens.length > 63 || tokens.join() != compact) return null;
    var index = 0;
    String? peek() => index < tokens.length ? tokens[index] : null;
    double primary() {
      if (peek() == '(') {
        index++;
        final value = parseExpression();
        if (peek() != ')') throw const FormatException('أقواس غير متطابقة.');
        index++;
        return value;
      }
      final token = peek();
      if (token == null || !RegExp(r'^\d+(?:\.\d+)?$').hasMatch(token)) throw const FormatException('رقم متوقع.');
      index++;
      final value = double.parse(token);
      if (!value.isFinite || value.abs() > 1000000000) throw const FormatException('رقم خارج النطاق.');
      return value;
    }
    double unary() {
      if (peek() == '+') { index++; return unary(); }
      if (peek() == '-') { index++; return -unary(); }
      return primary();
    }
    double term() {
      var value = unary();
      while (peek() == '*' || peek() == '/') {
        final operator = tokens[index++];
        final right = unary();
        if (operator == '/' && right.abs() < 1e-12) throw const FormatException('قسمة على صفر.');
        value = operator == '*' ? value * right : value / right;
      }
      return value;
    }
    double parseExpression() {
      var value = term();
      while (peek() == '+' || peek() == '-') {
        final operator = tokens[index++];
        final right = term();
        value = operator == '+' ? value + right : value - right;
      }
      return value;
    }
    try {
      final value = parseExpression();
      return index == tokens.length && value.isFinite && value.abs() <= 1000000000 ? value : null;
    } catch (_) { return null; }
  }

  bool _isValidSpotDifference(Map<String, dynamic> content) {
    final size = (content['grid_size'] as num?)?.toInt() ?? 0;
    final total = size * size;
    final left = content['reference_tiles'];
    final right = content['target_tiles'];
    final differences = content['difference_indices'];
    if (size < 3 || size > 4 || left is! List || right is! List ||
        left.length != total || right.length != total ||
        left.any((v) => !textValueForTile(v)) || right.any((v) => !textValueForTile(v)) ||
        differences is! List || differences.length < 2 || differences.length > 4 ||
        differences.any((v) => v is! int || v < 0 || v >= total) || differences.toSet().length != differences.length) return false;
    final actual = <int>[];
    for (var i = 0; i < total; i++) { if (left[i] != right[i]) actual.add(i); }
    actual.sort();
    final expected = differences.cast<int>().toList()..sort();
    return actual.length == expected.length && List.generate(actual.length, (i) => actual[i] == expected[i]).every((v) => v);
  }

  bool textValueForTile(dynamic value) => value is String && value.trim().isNotEmpty && value.length <= 12;

  bool _isValidCodeBreaker(Map<String, dynamic> content) {
    final answer = content['answer'];
    final clues = content['clues'];
    if (content['code_length'] != 4 || content['allow_repeated_digits'] != false ||
        answer is! String || !RegExp(r'^[1-9]\d{3}$').hasMatch(answer) || answer.split('').toSet().length != 4 ||
        clues is! List || clues.length < 2 || clues.length > 8) return false;
    final seen = <String>{};
    for (final clue in clues) {
      if (clue is! Map || clue['guess'] is! String || !RegExp(r'^\d{4}$').hasMatch(clue['guess'] as String) ||
          clue['exact'] is! int || clue['misplaced'] is! int ||
          (clue['exact'] as int) < 0 || (clue['misplaced'] as int) < 0 ||
          (clue['exact'] as int) + (clue['misplaced'] as int) > 4 || !seen.add(clue['guess'] as String)) return false;
    }
    var matches = 0;
    for (var a = 1; a <= 9; a++) {
      for (var b = 0; b <= 9; b++) {
        if (b == a) continue;
        for (var c = 0; c <= 9; c++) {
          if (c == a || c == b) continue;
          for (var d = 0; d <= 9; d++) {
            if (d == a || d == b || d == c) continue;
            final candidate = '$a$b$c$d';
            var valid = true;
            for (final raw in clues) {
              final clue = raw as Map;
              final guess = clue['guess'] as String;
              var exact = 0;
              for (var i = 0; i < 4; i++) {
                if (candidate[i] == guess[i]) exact++;
              }
              final common = candidate.split('').where(guess.contains).length;
              if (exact != clue['exact'] || common - exact != clue['misplaced']) { valid = false; break; }
            }
            if (valid) { matches++; if (matches > 1 || candidate != answer) return false; }
          }
        }
      }
    }
    return matches == 1;
  }

  bool _isValidPattern(Map<String, dynamic> content) {
    final size = (content['grid_size'] as num?)?.toInt() ?? 0;
    final symbols = content['symbols'], missing = content['missing'], grid = content['grid'], options = content['options'];
    final rowStep = (content['row_step'] as num?)?.toInt() ?? 0;
    final columnStep = (content['column_step'] as num?)?.toInt() ?? 0;
    final offset = (content['offset'] as num?)?.toInt() ?? -1;
    bool token(dynamic v) => v is String && v.trim().isNotEmpty && v.length <= 20;
    int gcd(int a, int b) => b == 0 ? a.abs() : gcd(b, a % b);
    if (size < 3 || size > 4 || symbols is! List || symbols.length != size || symbols.any((v) => !token(v)) ||
        symbols.toSet().length != size || rowStep < 1 || rowStep >= size || gcd(rowStep, size) != 1 ||
        columnStep < 1 || columnStep >= size || gcd(columnStep, size) != 1 || offset < 0 || offset >= size ||
        missing is! Map || missing['row'] is! int || missing['column'] is! int ||
        (missing['row'] as int) < 0 || (missing['row'] as int) >= size || (missing['column'] as int) < 0 || (missing['column'] as int) >= size ||
        grid is! List || grid.length != size || grid.any((r) => r is! List || r.length != size) ||
        options is! List || options.length < size + 1 || options.length > 6 || options.any((v) => !token(v)) || options.toSet().length != options.length ||
        !symbols.every((v) => options.contains(v))) return false;
    for (var row = 0; row < size; row++) {
      for (var column = 0; column < size; column++) {
        final expected = symbols[(row * rowStep + column * columnStep + offset) % size];
        final isMissing = row == missing['row'] && column == missing['column'];
        if (isMissing ? grid[row][column] != null : grid[row][column] != expected) return false;
      }
    }
    final answer = symbols[((missing['row'] as int) * rowStep + (missing['column'] as int) * columnStep + offset) % size];
    return content['answer'] == answer && options.contains(answer);
  }

  bool _isValidDeduction(Map<String, dynamic> content) {
    final premises = content['premises'], options = content['options'], data = content['deduction'];
    if (premises is! List || premises.length < 2 || premises.length > 4 || premises.any((v) => !textValueForLongText(v)) ||
        !textValueForLongText(content['question_ar']) || options is! List || options.length < 3 || options.length > 5 ||
        data is! Map || content['answer'] is! String) return false;
    final keys = <String>{};
    final texts = <String>{};
    for (final raw in options) {
      if (raw is! Map || raw['key'] is! String || (raw['key'] as String).trim().length != 1 || !textValueForLongText(raw['text'])) return false;
      if (!keys.add(raw['key'] as String) || !texts.add(_normalizeDeduction(raw['text'] as String))) return false;
    }
    String? conclusion;
    bool validTerm(dynamic value) => value is String && value.trim().isNotEmpty && value.length <= 100;
    switch (data['type']) {
      case 'syllogism':
        final rule = data['rule'], fact = data['fact'];
        if (rule is! Map || fact is! Map || !validTerm(rule['subject']) || !validTerm(rule['predicate']) ||
            !validTerm(fact['entity']) || !validTerm(fact['category']) || fact['category'] != rule['subject']) return false;
        conclusion = '${fact['entity']} ${rule['predicate']}';
        break;
      case 'transitive':
        final chain = data['chain'], facts = data['facts'];
        if (!validTerm(data['relation']) || chain is! List || chain.length != 3 || chain.any((v) => !validTerm(v)) ||
            chain.toSet().length != 3 || facts is! List || facts.length != 2 || facts.any((f) => f is! Map || !validTerm(f['left']) || !validTerm(f['right']) || f['relation'] != data['relation']) ||
            facts[0]['left'] != chain[0] || facts[0]['right'] != chain[1] || facts[1]['left'] != chain[1] || facts[1]['right'] != chain[2]) return false;
        conclusion = '${chain[0]} ${data['relation']} ${chain[2]}';
        break;
      case 'conditional':
        if (!validTerm(data['condition']) || !validTerm(data['observed']) || !validTerm(data['consequence']) || data['condition'] != data['observed']) return false;
        conclusion = data['consequence'] as String;
        break;
      case 'elimination':
        final candidates = data['candidates'], excluded = data['excluded'];
        if (candidates is! List || candidates.length < 3 || candidates.length > 6 || candidates.any((v) => !validTerm(v)) ||
            candidates.toSet().length != candidates.length || excluded is! List || excluded.length != candidates.length - 1 ||
            excluded.any((v) => !validTerm(v) || !candidates.contains(v)) || excluded.toSet().length != excluded.length) return false;
        final remaining = candidates.where((v) => !excluded.contains(v)).toList();
        if (remaining.length != 1) return false;
        conclusion = remaining.single as String;
        break;
      default: return false;
    }
    final matches = options.where((o) => _normalizeDeduction(o['text'] as String) == _normalizeDeduction(conclusion!)).toList();
    return matches.length == 1 && matches.single['key'] == content['answer'];
  }

  bool textValueForLongText(dynamic value) => value is String && value.trim().isNotEmpty && value.length <= 220;

  String _normalizeDeduction(String value) => value
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll(RegExp(r'[أإآ]'), 'ا').replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'\s+'), '').toLowerCase();

  Future<void> _publishLevel(Map<String,dynamic> level) async {
    final mode = _firstOrNull(_modes.where((m) => m['id'] == level['mode_id']));
    final world = mode?['game_worlds'];
    if (mode == null || mode['status'] != 'published' || world is! Map || world['status'] != 'published') {
      _message('انشر العالم ونمط اللعب قبل نشر المرحلة.', error: true); return;
    }
    try {
      final content = await Supabase.instance.client.from('level_content').select('content').eq('level_id', level['id']).maybeSingle();
      if (content?['content'] is! Map) throw StateError('لا يوجد محتوى محفوظ لهذه المرحلة.');
      _validateLevelContent(Map<String, dynamic>.from(content!['content'] as Map));
      await Supabase.instance.client.from('game_levels').update({'status':'published','published_at':DateTime.now().toUtc().toIso8601String()}).eq('id', level['id']);
      await _load();
      _message('تم نشر المرحلة للاعبين.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _hideLevel(Map<String,dynamic> level) async {
    final ok = await _confirm(context, 'إخفاء المرحلة؟', 'ستعود إلى مسودة ولن يتم حذف بياناتها أو تقدم اللاعبين.');
    if (!ok) return;
    try {
      await Supabase.instance.client.from('game_levels').update({'status':'draft'}).eq('id', level['id']);
      await _load();
    } catch (error) { _message(_friendly(error), error: true); }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      const _SectionHeading(title: 'إدارة المراحل', subtitle: 'تعديل محتوى المراحل بصيغة JSON مع الحفاظ على معرّف كل مرحلة.'),
      DropdownButtonFormField<String>(
        initialValue: _modeId,
        decoration: const InputDecoration(labelText: 'اختر نمط اللعب'),
        items: _modes.map((m) => DropdownMenuItem(value: m['id'] as String, child: Text('${m['title_ar']} · ${m['game_worlds']?['title_ar'] ?? ''}'))).toList(),
        onChanged: widget.canEdit ? _selectMode : null,
      ),
      const SizedBox(height: 12),
      if (widget.canEdit) Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: () => _editLevel(), icon: const Icon(Icons.add), label: const Text('مرحلة جديدة'))),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _InfoPanel(message: _error!, warning: true),
      ..._levels.map((level) => Card(child: ListTile(
        leading: CircleAvatar(child: Text('${level['level_number']}')),
        title: Text(level['title_ar']?.toString().isNotEmpty == true ? '${level['title_ar']}' : 'مرحلة ${level['level_number']}'),
        subtitle: Text('${level['difficulty']} · العمر ${level['recommended_min_age'] ?? '—'}–${level['recommended_max_age'] ?? '—'} · ${level['status']}'),
        trailing: widget.canEdit ? PopupMenuButton<String>(onSelected: (v) {
          if (v == 'edit') unawaited(_editLevel(level));
          if (v == 'publish') unawaited(_publishLevel(level));
          if (v == 'hide') unawaited(_hideLevel(level));
        }, itemBuilder: (_) => const [
          PopupMenuItem(value:'edit', child: Text('تحرير المحتوى')),
          PopupMenuItem(value:'publish', child: Text('نشر للاعبين')),
          PopupMenuItem(value:'hide', child: Text('إعادة إلى مسودة')),
        ]) : null,
      ))),
      if (!_loading && _levels.isEmpty) const _InfoPanel(message: 'لا توجد مراحل في هذا النمط بعد.'),
    ]),
  );
}

class _NotificationsAdminTab extends StatefulWidget {
  const _NotificationsAdminTab({required this.canManage, required this.canViewDetails});
  final bool canManage;
  final bool canViewDetails;
  @override
  State<_NotificationsAdminTab> createState() => _NotificationsAdminTabState();
}

class _NotificationsAdminTabState extends State<_NotificationsAdminTab> with _AdminFeedback<_NotificationsAdminTab> {
  bool _loading = true;
  List<Map<String,dynamic>> _rows = [];
  String? _error;
  @override
  void initState() { super.initState(); unawaited(_load()); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await Supabase.instance.client.from('admin_notification_jobs')
          .select('id,title_ar,body_ar,image_url,audience,scheduled_at,status,recipient_count,error_code,created_at')
          .order('created_at', ascending: false).limit(100);
      if (mounted) setState(() { _rows = rows.map((e) => Map<String,dynamic>.from(e)).toList(); _loading = false; });
    } catch (error) { if (mounted) setState(() { _loading = false; _error = error.toString(); }); }
  }
  Future<void> _showDeliveryDetails(Map<String, dynamic> row) async {
    try {
      final summary = await _adminApiGet('/api/v1/admin/notifications/${row['id']}/summary');
      final push = summary['push'] is Map
          ? Map<String, dynamic>.from(summary['push'] as Map)
          : <String, dynamic>{};
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('تفاصيل إرسال ${row['title_ar'] ?? 'الإشعار'}'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('حالة الحملة: ${summary['job'] is Map ? (summary['job'] as Map)['status'] ?? row['status'] : row['status']}'),
            Text('مستلمو صندوق اللعبة: ${summary['inboxRecipients'] ?? row['recipient_count'] ?? 0}'),
            const SizedBox(height: 8),
            Text('إرسال الأجهزة — بانتظار: ${push['pending'] ?? 0}'),
            Text('قيد الإرسال: ${push['sending'] ?? 0}'),
            Text('تم الإرسال: ${push['sent'] ?? 0}'),
            Text('فشل: ${push['failed'] ?? 0}'),
            Text('تم التجاوز: ${push['skipped'] ?? 0}'),
          ]),
          actions: [FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق'))],
        ),
      );
    } catch (error) {
      _message(_friendly(error), error: true);
    }
  }

  Future<void> _create() async {
    final fields = await _showFields(context, title: 'إنشاء إشعار للاعبين', fields: const [
      _FieldSpec('title','عنوان الإشعار (حتى 100 حرف)',required:true),
      _FieldSpec('body','نص الإشعار (حتى 1000 حرف)',required:true,multiline:true),
      _FieldSpec('image','رابط صورة HTTPS (اختياري)'),
      _FieldSpec('audience','الجمهور: all_active أو selected',initial:'all_active',required:true),
      _FieldSpec('players','معرفات اللاعبين UUID مفصولة بفواصل (عند selected)'),
    ]);
    if (fields == null) return;
    final title = fields['title']!.trim(), body = fields['body']!.trim();
    final image = fields['image']!.trim();
    final audience = fields['audience']!.trim();
    final playerIds = fields['players']!.split(RegExp(r'[\s,;]+')).where((v) => v.isNotEmpty).toList();
    if (title.isEmpty || title.length > 100 || body.isEmpty || body.length > 1000) { _message('تحقق من طول العنوان والنص.', error: true); return; }
    if (image.isNotEmpty && !image.startsWith('https://')) { _message('رابط الصورة يجب أن يبدأ بـ https://', error: true); return; }
    if (!const {'all_active','selected'}.contains(audience) ||
        (audience == 'selected' && (playerIds.isEmpty || playerIds.length > 1000 || playerIds.any((id) => !_isUuid(id)))) ) {
      _message('حدد جمهوراً صالحاً. عند اختيار لاعبين محددين أدخل UUID صحيحاً لكل لاعب (حتى 1000).', error: true);
      return;
    }
    final scheduled = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (scheduled == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(DateTime.now().add(const Duration(minutes: 2))));
    if (time == null) return;
    final scheduledAt = DateTime(scheduled.year,scheduled.month,scheduled.day,time.hour,time.minute).toUtc();
    if (scheduledAt.isBefore(DateTime.now().toUtc().subtract(const Duration(minutes: 1)))) { _message('موعد الإرسال في الماضي.', error: true); return; }
    try {
      final payload = {
        'title': title, 'body': body, 'imageUrl': image.isEmpty ? null : image,
        'audience': audience, 'selectedPlayerIds': audience == 'selected' ? playerIds : <String>[],
        'scheduledAt': scheduledAt.toIso8601String(), 'requestId': _newUuid(),
      };
      await _adminApiPost('/api/v1/admin/notifications', payload);
      await _load();
      _message('تم حفظ الإشعار في طابور الإرسال. يلزم أن يكون خادم الإشعارات يعمل لتنفيذه.');
    } catch (error) { _message(_friendly(error), error: true); }
  }
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      const _SectionHeading(title:'مركز الإشعارات', subtitle:'إنشاء رسائل داخل اللعبة وجدولتها للاعبين أو مجموعة محددة.'),
      if (widget.canManage) FilledButton.icon(onPressed: _create, icon: const Icon(Icons.add_alert), label: const Text('إنشاء حملة إشعار')),
      const SizedBox(height: 8),
      const _InfoPanel(message:'الإرسال إلى الأجهزة يعتمد على خادم Node.js وإعداد Firebase. حفظ الحملة لا يعني أن إشعار الهاتف أُرسل بالفعل.'),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _InfoPanel(message:_error!, warning:true),
      ..._rows.map((row) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children:[Expanded(child: Text('${row['title_ar']}',style:const TextStyle(fontWeight:FontWeight.w900))),_StatusChip(status:'${row['status']}')]),
        Text('${row['body_ar']}',style:const TextStyle(color:AbqariColors.muted)),
        const SizedBox(height:5),
        Text('${row['audience']=='all_active'?'جميع النشطين':'لاعبون محددون'} · المستلمون: ${row['recipient_count'] ?? 0}',style:const TextStyle(fontSize:11)),
        Text('الموعد: ${_dateText(row['scheduled_at'])}',style:const TextStyle(fontSize:11,color:AbqariColors.muted)),
        if (row['error_code'] != null) Text('الخطأ: ${row['error_code']}',style:const TextStyle(color:Colors.red,fontSize:11)),
        if (widget.canViewDetails) Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => _showDeliveryDetails(row),
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('تفاصيل التسليم'),
          ),
        ),
      ])))),
    ]),
  );
}

class _ReleasesAdminTab extends StatefulWidget {
  const _ReleasesAdminTab({required this.canManage});
  final bool canManage;
  @override
  State<_ReleasesAdminTab> createState() => _ReleasesAdminTabState();
}

class _ReleasesAdminTabState extends State<_ReleasesAdminTab> with _AdminFeedback<_ReleasesAdminTab> {
  bool _loading = true;
  String? _error;
  List<Map<String,dynamic>> _releases = [];
  List<Map<String,dynamic>> _worlds = [];
  List<Map<String,dynamic>> _modes = [];
  List<Map<String,dynamic>> _levels = [];
  String _targetType = 'world';
  String _targetId = '';
  String _targetStatus = 'published';
  final _title = TextEditingController(text:'إطلاق محتوى جديد');
  @override
  void initState() { super.initState(); unawaited(_load()); }
  @override
  void dispose(){ _title.dispose(); super.dispose(); }
  Future<void> _load() async {
    setState(() { _loading=true; _error=null; });
    try {
      final client=Supabase.instance.client;
      final results=await Future.wait([
        client.from('admin_release_items').select('*').order('scheduled_at',ascending:false).limit(100),
        client.from('game_worlds').select('id,title_ar,status').order('sort_order'),
        client.from('game_modes').select('id,world_id,title_ar,status').order('sort_order'),
        client.from('game_levels').select('id,mode_id,level_number,title_ar,status').order('level_number').limit(1500),
      ]);
      if(!mounted)return;
      setState(() {
        _releases=(results[0] as List).map((e)=>Map<String,dynamic>.from(e)).toList();
        _worlds=(results[1] as List).map((e)=>Map<String,dynamic>.from(e)).toList();
        _modes=(results[2] as List).map((e)=>Map<String,dynamic>.from(e)).toList();
        _levels=(results[3] as List).map((e)=>Map<String,dynamic>.from(e)).toList();
        _loading=false;
      });
      if(!_targetOptions.any((e)=>e['id']==_targetId)) _targetId=_targetOptions.isEmpty?'':_targetOptions.first['id'] as String;
    }catch(error){if(mounted)setState(() {_loading=false;_error=error.toString();});}
  }
  List<Map<String,dynamic>> get _targetOptions => switch(_targetType){
    'world'=>_worlds,'mode'=>_modes,'level'=>_levels,_=>[],
  };
  String _targetLabel(Map<String,dynamic> row) => _targetType=='level'?'مرحلة ${row['level_number']} · ${row['title_ar']??''}':'${row['title_ar']??row['id']}';
  Future<void> _schedule() async {
    if (_targetId.isEmpty) { _message('لا يوجد عنصر من هذا النوع.', error: true); return; }
    final values=await _showFields(context,title:'جدولة إطلاق المحتوى',fields:[
      _FieldSpec('title','اسم عملية الإطلاق',initial:_title.text,required:true),
      const _FieldSpec('notes','ملاحظات داخلية'),
    ]);
    if(values==null)return;
    final date=await showDatePicker(context:context,initialDate:DateTime.now(),firstDate:DateTime.now(),lastDate:DateTime.now().add(const Duration(days:365)));
    if(date==null||!mounted)return;
    final time=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(DateTime.now().add(const Duration(minutes:3))));
    if(time==null)return;
    final when=DateTime(date.year,date.month,date.day,time.hour,time.minute).toUtc();
    if (when.isBefore(DateTime.now().toUtc().subtract(const Duration(minutes: 1)))) { _message('موعد الإطلاق في الماضي.', error: true); return; }
    try{
      await Supabase.instance.client.from('admin_release_items').insert({
        'title_ar':values['title']!.trim(),'notes':_nullIfEmpty(values['notes']),
        'target_type':_targetType,'target_id':_targetId,'target_status':_targetStatus,
        'scheduled_at':when.toIso8601String(),'status':'scheduled',
        'created_by':Supabase.instance.client.auth.currentUser!.id,
      });
      await _load();_message('تمت جدولة العملية. سينفذها خادم النشر عند الموعد.');
    }catch(error){_message(_friendly(error),error:true);}
  }
  Future<void> _cancel(Map<String,dynamic> row) async {
    if(!await _confirm(context,'إلغاء عملية الإطلاق؟','ستبقى العملية في السجل بحالة ملغاة.'))return;
    try{await Supabase.instance.client.from('admin_release_items').update({'status':'cancelled'}).eq('id',row['id']).eq('status','scheduled');await _load();}
    catch(error){_message(_friendly(error),error:true);}
  }
  @override
  Widget build(BuildContext context)=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
    const _SectionHeading(title:'جدولة نشر المحتوى',subtitle:'نشر أو إخفاء عالم أو نمط أو مرحلة في موعد تختاره.'),
    if(widget.canManage) ...[
      TextField(controller:_title,decoration:const InputDecoration(labelText:'اسم العملية')),
      const SizedBox(height:10),
      DropdownButtonFormField<String>(initialValue:_targetType,decoration:const InputDecoration(labelText:'نوع المحتوى'),items:const [DropdownMenuItem(value:'world',child:Text('عالم')),DropdownMenuItem(value:'mode',child:Text('نمط لعب')),DropdownMenuItem(value:'level',child:Text('مرحلة'))],onChanged:(v)=>setState(() {_targetType=v??'world';_targetId=_targetOptions.isEmpty?'':_targetOptions.first['id'] as String;})),
      const SizedBox(height:10),
      DropdownButtonFormField<String>(initialValue:_targetId.isEmpty?null:_targetId,decoration:const InputDecoration(labelText:'العنصر'),items:_targetOptions.map((r)=>DropdownMenuItem(value:r['id'] as String,child:Text(_targetLabel(r),overflow:TextOverflow.ellipsis))).toList(),onChanged:(v)=>setState(() {_targetId=v??'';})),
      const SizedBox(height:10),
      DropdownButtonFormField<String>(initialValue:_targetStatus,decoration:const InputDecoration(labelText:'الإجراء'),items:const [DropdownMenuItem(value:'published',child:Text('نشر للاعبين')),DropdownMenuItem(value:'draft',child:Text('إخفاء / مسودة'))],onChanged:(v)=>setState(() {_targetStatus=v??'published';})),
      const SizedBox(height:10),
      FilledButton.icon(onPressed:_schedule,icon:const Icon(Icons.schedule),label:const Text('اختيار الموعد وحفظ الجدولة')),
    ],
    const SizedBox(height:14),const _InfoPanel(message:'تنفيذ الإطلاقات المجدولة يحتاج خادم Node.js يعمل ومطبقاً عليه Migration 0046. لا تُحذف المراحل عند إخفائها.'),
    if(_loading)const LinearProgressIndicator(),if(_error!=null)_InfoPanel(message:_error!,warning:true),
    ..._releases.map((r)=>Card(child:ListTile(title:Text('${r['title_ar']}',style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('${r['target_type']} · ${r['target_status']} · ${_dateText(r['scheduled_at'])}\n${r['error_code']??''}'),isThreeLine:true,trailing:Column(mainAxisAlignment:MainAxisAlignment.center,children:[_StatusChip(status:'${r['status']}'),if(widget.canManage&&r['status']=='scheduled')TextButton(onPressed:()=>_cancel(r),child:const Text('إلغاء'))])))),
  ]));
}

class _PlayersAdminTab extends StatefulWidget {
  const _PlayersAdminTab({required this.canManage});
  final bool canManage;
  @override
  State<_PlayersAdminTab> createState()=>_PlayersAdminTabState();
}
class _PlayersAdminTabState extends State<_PlayersAdminTab> with _AdminFeedback<_PlayersAdminTab>{
  bool _loading=true;String? _error;String _search='';List<Map<String,dynamic>> _players=[];Map<String,Map<String,dynamic>> _wallets={};
  @override void initState(){super.initState();unawaited(_load());}
  Future<void> _load() async {
    setState(() { _loading=true; _error=null; });
    try {
      final client=Supabase.instance.client;
      final players=await client.from('player_profiles')
          .select('id,display_name,player_kind,is_active,age_band,created_at')
          .order('created_at',ascending:false).limit(300);
      final ids=players.map((e)=>e['id'] as String).toList();
      final wallets=ids.isEmpty ? <dynamic>[] : await client.from('player_wallets')
          .select('player_id,coins_balance,gems_balance,xp_balance').inFilter('player_id',ids);
      if(!mounted)return;
      setState(() {
        _players=players.map((e)=>Map<String,dynamic>.from(e)).toList();
        _wallets={for(final w in wallets) w['player_id'] as String:Map<String,dynamic>.from(w)};
        _loading=false;
      });
    } catch(error) {
      if(mounted)setState(() {_loading=false;_error=error.toString();});
    }
  }

  Future<void> _setActive(Map<String,dynamic> p)async{final active=p['is_active']!=true;final reason=await _showFields(context,title:active?'إعادة تفعيل اللاعب':'تعطيل اللاعب',fields:const [_FieldSpec('reason','سبب التغيير (3–250 حرفاً)',required:true,multiline:true)]);if(reason==null)return;final value=reason['reason']!.trim();if (value.length < 3 || value.length > 250) { _message('اكتب سبباً بين 3 و250 حرفاً.', error: true); return; }try{await _adminApiPost('/api/v1/admin/players/status',{'playerId':p['id'],'isActive':active,'reason':value});await _load();_message(active?'تم تفعيل الملف.':'تم تعطيل الملف مع الاحتفاظ بتقدمه.');}catch(error){_message(_friendly(error),error:true);}}
  Future<void> _adjust(Map<String,dynamic> p)async{final fields=await _showFields(context,title:'تعديل رصيد ${p['display_name']}',fields:const [_FieldSpec('currency','نوع الرصيد: coins / gems / xp',initial:'coins',required:true),_FieldSpec('amount','القيمة: موجب للمنح وسالب للخصم',initial:'100',required:true),_FieldSpec('reason','سبب التعديل (3–250 حرفاً)',required:true,multiline:true)]);if(fields==null)return;final currency=fields['currency']!.trim();final amount=int.tryParse(fields['amount']!.trim());final reason=fields['reason']!.trim();if (!const {'coins', 'gems', 'xp'}.contains(currency) || amount == null || amount == 0 || amount.abs() > 1000000 || reason.length < 3 || reason.length > 250) { _message('راجع نوع الرصيد والقيمة والسبب.', error: true); return; }try{await _adminApiPost('/api/v1/admin/wallet/adjust',{'playerId':p['id'],'currency':currency,'amount':amount,'reason':reason,'requestId':_newUuid()});await _load();_message('تم تعديل الرصيد وتسجيل العملية.');}catch(error){_message(_friendly(error),error:true);}}
  @override Widget build(BuildContext context)=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[const _SectionHeading(title:'ملفات اللاعبين',subtitle:'عرض الملفات والأرصدة. إجراءات التعديل تمر عبر الخادم وتُسجّل في سجل التدقيق.'),TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),labelText:'بحث باسم اللاعب'),onChanged:(v)=>setState(() {_search=v.trim().toLowerCase();})),if(_loading)const LinearProgressIndicator(),if(_error!=null)_InfoPanel(message:_error!,warning:true),..._players.where((p)=>'${p['display_name']}'.toLowerCase().contains(_search)).map((p){final w=_wallets[p['id']]??{};return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text('${p['display_name']}',style:const TextStyle(fontWeight:FontWeight.w900))),_StatusChip(status:p['is_active']==true?'نشط':'معطل')]),Text('${p['player_kind']=='child'?'ملف طفل':'ملف بالغ'} · العمر: ${p['age_band']??'غير محدد'} · ${('${p['id']}').substring(0,8)}',style:const TextStyle(color:AbqariColors.muted,fontSize:11)),Wrap(spacing:12,children:[Text('🪙 ${w['coins_balance']??0}'),Text('💎 ${w['gems_balance']??0}'),Text('XP ${w['xp_balance']??0}')]),if(widget.canManage)Wrap(children:[TextButton(onPressed:()=>_setActive(p),child:Text(p['is_active']==true?'تعطيل':'إعادة تفعيل')),TextButton(onPressed:()=>_adjust(p),child:const Text('تعديل الرصيد'))])])));} ),const _InfoPanel(message:'تعطيل ملف اللاعب لا يحذف تقدمه أو محفظته. تعديل الرصيد يحتاج API_BASE_URL وخادم Node.js متاحاً.') ]));
}

class _StoreAdminTab extends StatefulWidget{const _StoreAdminTab({required this.canEdit});final bool canEdit;@override State<_StoreAdminTab> createState()=>_StoreAdminTabState();}
class _StoreAdminTabState extends State<_StoreAdminTab> with _AdminFeedback<_StoreAdminTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() { super.initState(); unawaited(_load()); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await Supabase.instance.client.from('store_products')
          .select('id,product_key,product_type,title_ar,description_ar,is_active,grants')
          .order('product_key');
      if (mounted) setState(() {
        _items = rows.map((e) => Map<String, dynamic>.from(e)).toList();
        _loading = false;
      });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _createProduct() async {
    final values = await _showFields(context, title: 'إضافة منتج إلى المتجر', fields: const [
      _FieldSpec('key', 'معرف المنتج التقني (مثل cosmetic_new_mascot)', required: true),
      _FieldSpec('type', 'نوع المنتج (المتجر الحالي يدعم العناصر التجميلية فقط)', initial: 'cosmetic', required: true),
      _FieldSpec('title', 'الاسم العربي', required: true),
      _FieldSpec('description', 'الوصف'),
      _FieldSpec('grants', 'بيانات المنتج والأسعار بصيغة JSON', initial: '{"coins_cost":500,"cosmetic_key":"new_mascot","slot_key":"avatar"}', multiline: true, required: true),
    ]);
    if (values == null) return;
    final key = values['key']!.trim().toLowerCase();
    final type = values['type']!.trim();
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]{2,79}$').hasMatch(key) ||
        type != 'cosmetic') {
      _message('تحقق من معرف المنتج ونوعه.', error: true);
      return;
    }
    try {
      final decoded = jsonDecode(values['grants']!);
      if (decoded is! Map) throw const FormatException('بيانات grants يجب أن تكون كائناً JSON.');
      final cost = (decoded['coins_cost'] as num?)?.toInt() ?? 0;
      final cosmeticKey = decoded['cosmetic_key']?.toString().trim() ?? '';
      final slotKey = decoded['slot_key']?.toString().trim() ?? 'avatar';
      if (cost < 1 || cost > 20000 || !RegExp(r'^[a-z0-9_]{2,32}$').hasMatch(cosmeticKey) ||
          !const {'avatar', 'hat', 'glasses', 'outfit', 'frame', 'background', 'companion', 'win_effect'}.contains(slotKey)) {
        throw const FormatException('العنصر التجميلي يحتاج سعراً بين 1 و20000 ومفتاح عنصر وخانة مدعومة.');
      }
      await Supabase.instance.client.from('store_products').insert({
        'product_key': key,
        'product_type': type,
        'title_ar': values['title']!.trim(),
        'description_ar': _nullIfEmpty(values['description']),
        'grants': decoded,
        'platform_product_ids': <String, dynamic>{},
        'is_active': true,
      });
      await _load();
      _message('تمت إضافة المنتج إلى المتجر.');
    } catch (error) {
      _message(_friendly(error), error: true);
    }
  }

  Future<void> _edit(Map<String, dynamic> row) async {
    final initialGrants = row['grants'] is Map
        ? JsonEncoder.withIndent('  ').convert(row['grants']) : '{}';
    final values = await _showFields(context, title: 'تعديل ${row['title_ar']}', fields: [
      _FieldSpec('title', 'العنوان العربي', initial: '${row['title_ar'] ?? ''}', required: true),
      _FieldSpec('description', 'الوصف', initial: '${row['description_ar'] ?? ''}'),
      _FieldSpec('grants', 'بيانات العنصر والأسعار JSON', initial: initialGrants, multiline: true, required: true),
    ]);
    if (values == null) return;
    try {
      final decoded = jsonDecode(values['grants']!);
      if (decoded is! Map) throw const FormatException('grants يجب أن يكون كائناً.');
      final cost = (decoded['coins_cost'] as num?)?.toInt() ?? 0;
      final cosmeticKey = decoded['cosmetic_key']?.toString().trim() ?? '';
      final slotKey = decoded['slot_key']?.toString().trim() ?? 'avatar';
      if (cost < 1 || cost > 20000 || !RegExp(r'^[a-z0-9_]{2,32}$').hasMatch(cosmeticKey) ||
          !const {'avatar', 'hat', 'glasses', 'outfit', 'frame', 'background', 'companion', 'win_effect'}.contains(slotKey)) {
        throw const FormatException('العنصر التجميلي يحتاج سعراً بين 1 و20000 ومفتاح عنصر وخانة مدعومة.');
      }
      await Supabase.instance.client.from('store_products').update({
        'title_ar': values['title']!.trim(),
        'description_ar': _nullIfEmpty(values['description']),
        'grants': decoded,
      }).eq('id', row['id']);
      await _load();
      _message('تم تحديث بيانات المنتج.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _toggle(Map<String, dynamic> row) async {
    try {
      await Supabase.instance.client.from('store_products')
          .update({'is_active': row['is_active'] != true}).eq('id', row['id']);
      await _load();
    } catch (error) { _message(_friendly(error), error: true); }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      const _SectionHeading(title: 'المتجر والاقتصاد', subtitle: 'إضافة المنتجات وتعديل الأسعار وتشغيلها أو إيقافها. لا تعدّل سجلات المشتريات السابقة.'),
      if (widget.canEdit) Align(alignment: Alignment.centerLeft, child: FilledButton.icon(onPressed: _createProduct, icon: const Icon(Icons.add_shopping_cart_rounded), label: const Text('إضافة منتج'))),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _InfoPanel(message: _error!, warning: true),
      ..._items.map((row) => Card(child: ListTile(
        title: Text('${row['title_ar']}', style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text('${row['product_key']} · ${row['product_type']} · ${row['grants'] is Map ? (row['grants']['coins_cost'] ?? 0) : 0} عملة'),
        trailing: widget.canEdit
            ? PopupMenuButton<String>(
                onSelected: (v) { if (v == 'edit') unawaited(_edit(row)); if (v == 'toggle') unawaited(_toggle(row)); },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('تعديل الاسم والسعر')),
                  PopupMenuItem(value: 'toggle', child: Text(row['is_active'] == true ? 'إيقاف المنتج' : 'تفعيل المنتج')),
                ],
              )
            : _StatusChip(status: row['is_active'] == true ? 'نشط' : 'موقوف'),
      ))),
      const _InfoPanel(message: 'تعديل grants يغير بيانات المنتج الحالية فقط؛ لا يغير المعاملات السابقة أو مشتريات اللاعبين.'),
    ]),
  );
}

class _EngagementAdminTab extends StatefulWidget{const _EngagementAdminTab({required this.canEdit});final bool canEdit;@override State<_EngagementAdminTab> createState()=>_EngagementAdminTabState();}
class _EngagementAdminTabState extends State<_EngagementAdminTab> with _AdminFeedback<_EngagementAdminTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _tasks = [];
  List<Map<String, dynamic>> _levels = [];
  List<Map<String, dynamic>> _challenges = [];

  @override
  void initState() { super.initState(); unawaited(_load()); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait([
        Supabase.instance.client.from('task_definitions').select('*').order('period').order('task_key'),
        Supabase.instance.client.from('game_levels').select('id,mode_id,level_number,title_ar,game_modes(title_ar)').eq('status', 'published').order('level_number').limit(1000),
        Supabase.instance.client.from('daily_challenges').select('*').order('challenge_date', ascending: false).limit(14),
      ]);
      if (mounted) setState(() {
        _tasks = (values[0] as List).map((e) => Map<String, dynamic>.from(e)).toList();
        _levels = (values[1] as List).map((e) => Map<String, dynamic>.from(e)).toList();
        _challenges = (values[2] as List).map((e) => Map<String, dynamic>.from(e)).toList();
        _loading = false;
      });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _toggleTask(Map<String, dynamic> task) async {
    final next = task['status'] == 'published' ? 'draft' : 'published';
    try {
      await Supabase.instance.client.from('task_definitions').update({'status': next}).eq('id', task['id']);
      await _load();
      _message(next == 'published' ? 'تم تفعيل المهمة.' : 'تم إيقاف المهمة.');
    } catch (error) { _message(_friendly(error), error: true); }
  }


  Future<void> _editTask(Map<String, dynamic> task) async {
    final values = await _showFields(context, title: 'تعديل ${task['title_ar']}', fields: [
      _FieldSpec('title', 'العنوان', initial: '${task['title_ar'] ?? ''}', required: true),
      _FieldSpec('description', 'الوصف', initial: '${task['description_ar'] ?? ''}'),
      _FieldSpec('period', 'period: daily أو weekly', initial: '${task['period'] ?? 'daily'}', required: true),
      _FieldSpec('target', 'العدد المطلوب', initial: '${task['target_count'] ?? 1}', required: true),
      _FieldSpec('coins', 'مكافأة العملات', initial: '${task['reward_coins'] ?? 0}', required: true),
      _FieldSpec('xp', 'مكافأة XP', initial: '${task['reward_xp'] ?? 0}', required: true),
    ]);
    if (values == null) return;
    final period = values['period']!.trim();
    final target = int.tryParse(values['target']!.trim());
    final coins = int.tryParse(values['coins']!.trim());
    final xp = int.tryParse(values['xp']!.trim());
    final title = values['title']!.trim();
    if (title.isEmpty || title.length > 120 ||
        !const {'daily', 'weekly'}.contains(period) ||
        target == null || target < 1 || target > 100 ||
        coins == null || coins < 0 || coins > 5000 ||
        xp == null || xp < 0 || xp > 10000) {
      _message('تحقق من العنوان والفترة والهدف والمكافآت.', error: true);
      return;
    }
    try {
      await Supabase.instance.client.from('task_definitions').update({
        'title_ar': title,
        'description_ar': _nullIfEmpty(values['description']),
        'period': period,
        'target_count': target,
        'reward_coins': coins,
        'reward_xp': xp,
      }).eq('id', task['id']);
      await _load();
      _message('تم تحديث المهمة مع الحفاظ على معرّفها وتقدم اللاعبين.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _toggleChallenge(Map<String, dynamic> challenge) async {
    final next = challenge['status'] == 'published' ? 'draft' : 'published';
    try {
      await Supabase.instance.client.from('daily_challenges').update({'status': next}).eq('id', challenge['id']);
      await _load();
      _message(next == 'published' ? 'تم نشر التحدي اليومي.' : 'تم إخفاء التحدي اليومي.');
    } catch (error) { _message(_friendly(error), error: true); }
  }


  Future<void> _editDailyChallenge(Map<String, dynamic> challenge) async {
    final values = await _showFields(context, title: 'تعديل التحدي اليومي', fields: [
      _FieldSpec('date', 'التاريخ YYYY-MM-DD', initial: '${challenge['challenge_date'] ?? ''}', required: true),
      _FieldSpec('level', 'معرّف المرحلة المنشورة', initial: '${challenge['level_id'] ?? ''}', required: true),
      _FieldSpec('title', 'العنوان', initial: '${challenge['title_ar'] ?? ''}', required: true),
      _FieldSpec('coins', 'مكافأة العملات', initial: '${challenge['reward_coins'] ?? 0}', required: true),
    ]);
    if (values == null) return;
    final dateText = values['date']!.trim();
    final date = DateTime.tryParse(dateText);
    final level = _firstOrNull(_levels.where((row) => row['id'] == values['level']!.trim()));
    final title = values['title']!.trim();
    final coins = int.tryParse(values['coins']!.trim());
    if (date == null || dateText.length != 10 ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateText) ||
        level == null || title.isEmpty || title.length > 120 ||
        coins == null || coins < 0) {
      _message('تحقق من التاريخ والمرحلة والعنوان والمكافأة.', error: true);
      return;
    }
    try {
      await Supabase.instance.client.from('daily_challenges').update({
        'challenge_date': dateText,
        'mode_id': level['mode_id'],
        'level_id': level['id'],
        'title_ar': title,
        'reward_coins': coins,
      }).eq('id', challenge['id']);
      await _load();
      _message('تم تحديث التحدي اليومي مع الحفاظ على معرّفه.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _newTask() async {
    final values = await _showFields(context, title: 'إنشاء مهمة', fields: const [
      _FieldSpec('key', 'معرف المهمة', required: true),
      _FieldSpec('title', 'العنوان', required: true),
      _FieldSpec('description', 'الوصف'),
      _FieldSpec('period', 'period: daily أو weekly', initial: 'daily', required: true),
      _FieldSpec('target', 'العدد المطلوب', initial: '4', required: true),
      _FieldSpec('coins', 'مكافأة العملات', initial: '20', required: true),
      _FieldSpec('xp', 'مكافأة XP', initial: '35', required: true),
    ]);
    if (values == null) return;
    final period = values['period']!.trim();
    final target = int.tryParse(values['target']!);
    final coins = int.tryParse(values['coins']!);
    final xp = int.tryParse(values['xp']!);
    final taskKey = values['key']!.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]{2,59}$').hasMatch(taskKey) ||
        !const {'daily', 'weekly'}.contains(period) || target == null || target < 1 || target > 100 ||
        coins == null || coins < 0 || coins > 5000 || xp == null || xp < 0 || xp > 10000) {
      _message('تحقق من معرف المهمة والفترة والهدف (1–100) والمكافآت (حتى 5000 عملة و10000 XP).', error: true); return;
    }
    try {
      await Supabase.instance.client.from('task_definitions').insert({
        'task_key': taskKey, 'title_ar': values['title']!.trim(),
        'description_ar': _nullIfEmpty(values['description']), 'period': period,
        'target_count': target, 'reward_coins': coins, 'reward_xp': xp,
        'metric': 'complete_unique_levels', 'status': 'published',
      });
      await _load();
      _message('تم نشر المهمة.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _newDaily() async {
    if (_levels.isEmpty) { _message('لا توجد مراحل منشورة لاختيار تحدٍ يومي.', error: true); return; }
    final values = await _showFields(context, title: 'نشر التحدي اليومي', fields: [
      _FieldSpec('date', 'التاريخ YYYY-MM-DD', initial: DateTime.now().toIso8601String().substring(0, 10), required: true),
      _FieldSpec('level', 'معرّف المرحلة', initial: '${_levels.first['id']}', required: true),
      const _FieldSpec('title', 'العنوان', initial: 'تحدي العبقري اليومي'),
      const _FieldSpec('coins', 'مكافأة العملات', initial: '25', required: true),
    ]);
    if (values == null) return;
    final level = _firstOrNull(_levels.where((e) => e['id'] == values['level']!.trim()));
    final coins = int.tryParse(values['coins']!);
    final date = DateTime.tryParse(values['date']!);
    final dateText = values['date']!.trim();
    if (level == null || coins == null || coins < 0 || coins > 500 || date == null ||
        dateText.length != 10 || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateText)) {
      _message('تحقق من التاريخ بصيغة YYYY-MM-DD ومعرف المرحلة والمكافأة.', error: true); return;
    }
    try {
      await Supabase.instance.client.from('daily_challenges').upsert({
        'challenge_date': dateText, 'mode_id': level['mode_id'], 'level_id': level['id'],
        'title_ar': values['title'], 'reward_coins': coins,
        'rules': {'rule': 'complete_level'}, 'status': 'published',
      }, onConflict: 'challenge_date,mode_id');
      await _load();
      _message('تم نشر التحدي اليومي.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      const _SectionHeading(title: 'المهام والتحديات', subtitle: 'إنشاء المهام اليومية والأسبوعية وتحديد التحدي اليومي من المراحل المنشورة.'),
      if (widget.canEdit) Wrap(spacing: 8, children: [
        FilledButton.icon(onPressed: _newTask, icon: const Icon(Icons.add_task), label: const Text('مهمة جديدة')),
        OutlinedButton.icon(onPressed: _newDaily, icon: const Icon(Icons.today), label: const Text('نشر تحدٍ يومي')),
      ]),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _InfoPanel(message: _error!, warning: true),
      const SizedBox(height: 8),
      const Text('المهام الحالية', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      ..._tasks.map((t) => Card(child: ListTile(
        title: Text('${t['title_ar']}'),
        subtitle: Text('${t['period']} · الهدف ${t['target_count']} · ${t['reward_coins']} عملة · ${t['reward_xp']} XP'),
        trailing: widget.canEdit ? PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') unawaited(_editTask(t));
            if (value == 'toggle') unawaited(_toggleTask(t));
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('تعديل المهمة')),
            PopupMenuItem(value: 'toggle', child: Text(t['status'] == 'published' ? 'إيقاف المهمة' : 'تفعيل المهمة')),
          ],
        ) : _StatusChip(status: '${t['status']}'),
      ))),
      const SizedBox(height: 12),
      const Text('التحديات اليومية', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      ..._challenges.map((c) => Card(child: ListTile(
        title: Text('${c['title_ar']}'),
        subtitle: Text('${c['challenge_date']} · ${c['reward_coins']} عملة'),
        trailing: widget.canEdit ? PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') unawaited(_editDailyChallenge(c));
            if (value == 'toggle') unawaited(_toggleChallenge(c));
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('تعديل التحدي')),
            PopupMenuItem(value: 'toggle', child: Text(c['status'] == 'published' ? 'إخفاء التحدي' : 'نشر التحدي')),
          ],
        ) : _StatusChip(status: '${c['status']}'),
      ))),
    ]),
  );
}

class _MembersAdminTab extends StatefulWidget {
  const _MembersAdminTab({required this.canManage});
  final bool canManage;
  @override
  State<_MembersAdminTab> createState() => _MembersAdminTabState();
}

class _MembersAdminTabState extends State<_MembersAdminTab> with _AdminFeedback<_MembersAdminTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _members = [];

  @override
  void initState() { super.initState(); unawaited(_load()); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await Supabase.instance.client.from('admin_members')
          .select('user_id,role,is_active,created_at')
          .order('created_at');
      if (!mounted) return;
      setState(() {
        _members = rows.map((row) => Map<String, dynamic>.from(row)).toList();
        _loading = false;
      });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = _friendly(error); });
    }
  }

  Future<void> _manage([Map<String, dynamic>? existing]) async {
    if (!widget.canManage) { _message('إدارة فريق المشرفين متاحة لمالك النظام فقط.', error: true); return; }
    final values = await _showFields(context,
      title: existing == null ? 'إضافة مشرف موجود' : 'تعديل صلاحية المشرف',
      fields: [
        _FieldSpec('userId', 'معرّف مستخدم Supabase Auth (UUID)', initial: '${existing?['user_id'] ?? ''}', required: true),
        _FieldSpec('role', 'الدور: owner / admin / content_editor / support / analyst', initial: '${existing?['role'] ?? 'content_editor'}', required: true),
        _FieldSpec('active', 'الحالة: true أو false', initial: '${existing?['is_active'] ?? true}', required: true),
      ],
    );
    if (values == null) return;
    final userId = values['userId']!.trim();
    final role = values['role']!.trim();
    final activeText = values['active']!.trim().toLowerCase();
    final isActive = activeText == 'true';
    if (!_isUuid(userId) || !const {'owner', 'admin', 'content_editor', 'support', 'analyst'}.contains(role) ||
        !const {'true', 'false'}.contains(activeText)) {
      _message('تحقق من UUID والدور والحالة. لم يتم إنشاء حساب Auth جديد.', error: true); return;
    }
    try {
      final result = await Supabase.instance.client.rpc('admin_manage_member', params: {
        'p_target_user_id': userId,
        'p_role': role,
        'p_is_active': isActive,
      });
      if (result is! Map || result['ok'] != true) throw StateError('لم يؤكد الخادم حفظ صلاحيات المشرف.');
      await _load();
      _message('تم حفظ صلاحيات عضو الإدارة وتسجيل العملية في سجل التدقيق.');
    } catch (error) {
      _message(_friendly(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      const _SectionHeading(title: 'فريق الإدارة والصلاحيات', subtitle: 'إضافة أو تعديل أعضاء الإدارة الموجودين في Supabase Auth. هذا القسم لمالك النظام فقط.'),
      if (widget.canManage) FilledButton.icon(onPressed: () => _manage(), icon: const Icon(Icons.person_add_alt_1), label: const Text('إضافة عضو إدارة')),
      const _InfoPanel(message: 'أدخل UUID لمستخدم موجود مسبقاً في Supabase Auth. لا ينشئ هذا القسم حساب تسجيل دخول جديداً، ولا يسمح بتعطيل آخر مالك نشط.'),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _InfoPanel(message: _error!, warning: true),
      ..._members.map((member) => Card(child: ListTile(
        leading: const Icon(Icons.admin_panel_settings_rounded, color: AbqariColors.purple),
        title: Text('${member['user_id']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
        subtitle: Text('${adminRoleLabel('${member['role']}')} · ${member['role']}'),
        trailing: widget.canManage
            ? PopupMenuButton<String>(
                onSelected: (value) { if (value == 'edit') unawaited(_manage(member)); },
                itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('تعديل الدور والحالة'))],
              )
            : _StatusChip(status: member['is_active'] == true ? 'active' : 'inactive'),
      ))),
    ]),
  );
}

bool _isUuid(String value) => RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(value);

class _MediaAdminTab extends StatefulWidget{const _MediaAdminTab({required this.canEdit,required this.isOwner});final bool canEdit;final bool isOwner;@override State<_MediaAdminTab> createState()=>_MediaAdminTabState();}
class _MediaAdminTabState extends State<_MediaAdminTab> with _AdminFeedback<_MediaAdminTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _assets = [];

  @override
  void initState() { super.initState(); unawaited(_load()); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await Supabase.instance.client.from('admin_media_assets')
          .select('*').order('created_at', ascending: false).limit(200);
      if (mounted) setState(() { _assets = rows.map((e) => Map<String, dynamic>.from(e)).toList(); _loading = false; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _upload() async {
    if (!widget.canEdit) { _message('رفع الوسائط متاح لمحرر المحتوى أو أعلى.', error: true); return; }
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'gif', 'mp3', 'ogg', 'wav'],
      );
      if (file == null) return;
      final length = file.lengthSync() ?? await file.length() ?? 0;
      if (length < 1 || length > 10 * 1024 * 1024) {
        _message('حجم الملف يجب أن يكون بين 1 بايت و10 ميجابايت.', error: true); return;
      }
      final extension = (file.extension ?? file.name.split('.').last).toLowerCase();
      const mimeTypes = <String, String>{
        'png': 'image/png', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg',
        'webp': 'image/webp', 'gif': 'image/gif',
        'mp3': 'audio/mpeg', 'ogg': 'audio/ogg', 'wav': 'audio/wav',
      };
      final mimeType = mimeTypes[extension];
      if (mimeType == null) { _message('نوع الملف غير مدعوم.', error: true); return; }
      final category = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          var selectedCategory = mimeType.startsWith('audio/') ? 'audio' : 'other';
          return StatefulBuilder(builder: (context, updateDialog) => AlertDialog(
            title: const Text('تصنيف الوسيط'),
            content: DropdownButtonFormField<String>(
              initialValue: selectedCategory,
              items: const [
                DropdownMenuItem(value: 'world-covers', child: Text('أغلفة العوالم')),
                DropdownMenuItem(value: 'characters', child: Text('الشخصيات')),
                DropdownMenuItem(value: 'level-images', child: Text('صور المراحل')),
                DropdownMenuItem(value: 'backgrounds', child: Text('الخلفيات')),
                DropdownMenuItem(value: 'banners', child: Text('البنرات')),
                DropdownMenuItem(value: 'icons', child: Text('الأيقونات')),
                DropdownMenuItem(value: 'audio', child: Text('الصوتيات')),
                DropdownMenuItem(value: 'other', child: Text('أخرى')),
              ],
              onChanged: (value) { if (value != null) updateDialog(() => selectedCategory = value); },
              decoration: const InputDecoration(labelText: 'القسم'),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, selectedCategory), child: const Text('متابعة')),
            ],
          ));
        },
      );
      if (category == null || !mounted) return;
      final description = await _showFields(context, title: 'بيانات الوسيط', fields: const [
        _FieldSpec('alt', 'وصف مختصر (اختياري)'),
      ]);
      if (description == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (bytes.length != length) {
        _message('تعذر قراءة الملف كاملاً. اختره مرة أخرى.', error: true); return;
      }
      final client = Supabase.instance.client;
      final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final storedName = file.name.length <= 240 ? file.name : file.name.substring(file.name.length - 240);
      final objectPath = '$category/${_newUuid()}_$safeName';
      await client.storage.from('alabqari-public-media').uploadBinary(
        objectPath,
        bytes,
        fileOptions: FileOptions(contentType: mimeType, upsert: false),
      );
      try {
        await client.from('admin_media_assets').insert({
          'bucket_id': 'alabqari-public-media',
          'object_path': objectPath,
          'file_name': storedName,
          'category': category,
          'mime_type': mimeType,
          'file_size': bytes.length,
          'alt_text': _nullIfEmpty(description['alt']),
          'status': 'active',
          'created_by': client.auth.currentUser!.id,
        });
      } catch (_) {
        // Avoid leaving an untracked object if metadata insert is rejected.
        await client.storage.from('alabqari-public-media').remove([objectPath]);
        rethrow;
      }
      await _load();
      _message('تم رفع الملف وإضافته إلى مكتبة الوسائط.');
    } catch (error) {
      _message(_friendly(error), error: true);
    }
  }

  Future<void> _copyPublicUrl(Map<String, dynamic> row) async {
    try {
      final url = Supabase.instance.client.storage.from('alabqari-public-media')
          .getPublicUrl('${row['object_path']}');
      await Clipboard.setData(ClipboardData(text: url));
      _message('تم نسخ رابط الوسيط. يمكنك لصقه في غلاف العالم أو صورة المرحلة.');
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _edit(Map<String, dynamic> row) async {
    final values = await _showFields(context, title: 'تعديل وصف ${row['file_name']}', fields: [
      _FieldSpec('alt', 'النص البديل', initial: '${row['alt_text'] ?? ''}'),
    ]);
    if (values == null) return;
    try {
      await Supabase.instance.client.from('admin_media_assets')
          .update({'alt_text': _nullIfEmpty(values['alt'])}).eq('id', row['id']);
      await _load();
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _archive(Map<String, dynamic> row) async {
    final next = row['status'] == 'active' ? 'archived' : 'active';
    try {
      await Supabase.instance.client.from('admin_media_assets').update({'status': next}).eq('id', row['id']);
      await _load();
    } catch (error) { _message(_friendly(error), error: true); }
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    if (!widget.isOwner) { _message('الحذف النهائي متاح للمالك أو المشرف الأعلى فقط.', error: true); return; }
    if (!await _confirm(context, 'حذف سجل الوسيط؟', 'سيتم حذف ملف التخزين المرتبط ثم سجل البيانات.')) return;
    try {
      await Supabase.instance.client.storage.from('alabqari-public-media').remove(['${row['object_path']}']);
      await Supabase.instance.client.from('admin_media_assets').delete().eq('id', row['id']);
      await _load();
    } catch (error) { _message(_friendly(error), error: true); }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      const _SectionHeading(title: 'مكتبة الوسائط', subtitle: 'إدارة الأصول المنشورة وأوصافها وأرشفتها من داخل التطبيق.'),
      if (widget.canEdit) ...[
        FilledButton.icon(onPressed: _upload, icon: const Icon(Icons.upload_file_rounded), label: const Text('رفع صورة أو صوت من الجهاز')),
        const _InfoPanel(message: 'الحد الأقصى 10 ميجابايت. الملفات المدعومة: PNG وJPG وWebP وGIF وMP3 وOGG وWAV.'),
      ],
      if (_loading) const LinearProgressIndicator(),
      if (_error != null) _InfoPanel(message: _error!, warning: true),
      ..._assets.map((asset) => Card(child: ListTile(
        leading: const Icon(Icons.perm_media_rounded, color: AbqariColors.turquoise),
        title: Text('${asset['file_name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${asset['category']} · ${asset['mime_type']} · ${_formatBytes(asset['file_size'])}\n${asset['status']}'),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'copy') unawaited(_copyPublicUrl(asset));
            if (v == 'edit') unawaited(_edit(asset));
            if (v == 'archive') unawaited(_archive(asset));
            if (v == 'delete') unawaited(_delete(asset));
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'copy', child: Text('نسخ الرابط العام')),
            if (widget.canEdit) const PopupMenuItem(value: 'edit', child: Text('تعديل النص البديل')),
            if (widget.canEdit) PopupMenuItem(value: 'archive', child: Text(asset['status'] == 'active' ? 'أرشفة' : 'إعادة تنشيط')),
            if (widget.isOwner) const PopupMenuItem(value: 'delete', child: Text('حذف نهائي')),
          ],
        ),
      ))),
    ]),
  );
}

// ---------- Shared form, API and visual helpers ----------

class _FieldSpec{const _FieldSpec(this.keyName,this.label,{this.initial='',this.required=false,this.multiline=false});final String keyName,label,initial;final bool required,multiline;}
Future<Map<String,String>?> _showFields(BuildContext context,{required String title,required List<_FieldSpec> fields})async{
  final controllers={for(final f in fields)f.keyName:TextEditingController(text:f.initial)};
  final formKey=GlobalKey<FormState>();
  try{
    return await showDialog<Map<String,String>>(context:context,builder:(dialogContext)=>AlertDialog(
      title:Text(title),
      content:SizedBox(width:480,child:Form(key:formKey,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final f in fields)Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(
          controller:controllers[f.keyName],minLines:f.multiline?3:1,maxLines:f.multiline?12:1,
          keyboardType:f.multiline?TextInputType.multiline:TextInputType.text,
          decoration:InputDecoration(labelText:f.label,alignLabelWithHint:f.multiline),
          validator:(v)=>f.required&&(v==null||v.trim().isEmpty)?'هذا الحقل مطلوب.':null,
        )),
      ])))),
      actions:[TextButton(onPressed:()=>Navigator.pop(dialogContext),child:const Text('إلغاء')),FilledButton(onPressed:(){if(formKey.currentState?.validate()!=true)return;Navigator.pop(dialogContext,{for(final entry in controllers.entries)entry.key:entry.value.text});},child:const Text('حفظ'))],
    ));
  }finally{for(final c in controllers.values){c.dispose();}}
}

Future<bool> _confirm(BuildContext context,String title,String message)async=>await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(title),content:Text(message),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تأكيد'))]))??false;

Future<Map<String, dynamic>> _adminApiGet(String path) async {
  // The app sends only the active user's short-lived Supabase access token.
  // Privileged API authorization and database access remain server-side.
  final base = AppConfig.apiBaseUrl.trim();
  final baseUri = Uri.tryParse(base);
  if (baseUri == null || baseUri.scheme != 'https' || baseUri.host.isEmpty) {
    throw StateError('أضف رابط خادم Node.js الصحيح عبر HTTPS في API_BASE_URL داخل Codemagic.');
  }
  final token = Supabase.instance.client.auth.currentSession?.accessToken;
  if (token == null) throw StateError('انتهت جلسة المشرف. سجّل الدخول مجدداً.');
  final uri = Uri.parse('${base.replaceFirst(RegExp(r'/+$'), '')}$path');
  final response = await http.get(
    uri,
    headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
  ).timeout(const Duration(seconds: 20));
  Map<String, dynamic> body;
  try {
    body = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  } catch (_) {
    body = {};
  }
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw StateError(body['error']?.toString() ?? 'فشل الخادم برمز ${response.statusCode}.');
  }
  return body;
}

Future<Map<String,dynamic>> _adminApiPost(String path,Map<String,dynamic> payload)async{
  // API_BASE_URL is intentionally retained for sensitive admin actions only;
  // the app never sends a service-role key from the client.
  // ignore: deprecated_member_use
  final base=AppConfig.apiBaseUrl.trim();
  final baseUri=Uri.tryParse(base);
  if(baseUri==null||baseUri.scheme!='https'||baseUri.host.isEmpty)throw StateError('أضف رابط خادم Node.js الصحيح عبر HTTPS في API_BASE_URL داخل Codemagic.');
  final token=Supabase.instance.client.auth.currentSession?.accessToken;
  if(token==null)throw StateError('انتهت جلسة المشرف. سجّل الدخول مجدداً.');
  final uri=Uri.parse('${base.replaceFirst(RegExp(r'/+$'),'')}$path');
  final response=await http.post(uri,headers:{'Authorization':'Bearer $token','Content-Type':'application/json'},body:jsonEncode(payload)).timeout(const Duration(seconds:20));
  Map<String,dynamic> body;
  try{body=Map<String,dynamic>.from(jsonDecode(response.body) as Map);}catch(_){body={};}
  if(response.statusCode<200||response.statusCode>=300)throw StateError(body['error']?.toString()??'فشل الخادم برمز ${response.statusCode}.');
  return body;
}

String _newUuid(){final r=math.Random.secure();final b=List<int>.generate(16,(_)=>r.nextInt(256));b[6]=(b[6]&0x0f)|0x40;b[8]=(b[8]&0x3f)|0x80;final h=b.map((v)=>v.toRadixString(16).padLeft(2,'0')).join();return '${h.substring(0,8)}-${h.substring(8,12)}-${h.substring(12,16)}-${h.substring(16,20)}-${h.substring(20)}';}
T? _firstOrNull<T>(Iterable<T> values) { for (final value in values) { return value; } return null; }
String? _nullIfEmpty(String? value){final v=value?.trim()??'';return v.isEmpty?null:v;}
String _friendly(Object error){final raw=error.toString();if(raw.startsWith('Bad state: '))return raw.substring(11);if(raw.contains('42501'))return 'العملية غير مسموحة لصلاحية هذا الحساب.';if(raw.contains('23505'))return 'هذا المعرّف أو رقم المرحلة مستخدم مسبقاً.';if(raw.contains('PGRST')||raw.contains('42P01'))return 'تعذّر الوصول إلى البيانات. تحقق من تطبيق ترحيلات Supabase المطلوبة.';if(raw.contains('bucket_not_found'))return 'مخزن الوسائط غير موجود. طبّق ترحيل مكتبة الوسائط أولاً.';return raw;}
String _dateText(Object? raw){final date=raw is String?DateTime.tryParse(raw)?.toLocal():null;if(date==null)return '—';return '${date.year}/${date.month.toString().padLeft(2,'0')}/${date.day.toString().padLeft(2,'0')} ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}';}
String _formatBytes(Object? raw){final n=(raw as num?)?.toInt()??0;if(n<1024)return '$n B';if(n<1024*1024)return '${(n/1024).toStringAsFixed(1)} KB';return '${(n/1024/1024).toStringAsFixed(1)} MB';}
mixin _AdminFeedback<T extends StatefulWidget> on State<T> {
  void _message(String message, {bool error = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? const Color(0xFFB94343) : AbqariColors.navy,
      behavior: SnackBarBehavior.floating,
    ));
  }
}

class _SectionHeading extends StatelessWidget{const _SectionHeading({required this.title,required this.subtitle});final String title,subtitle;@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:AbqariColors.navy,fontWeight:FontWeight.w900,fontSize:19)),const SizedBox(height:4),Text(subtitle,style:const TextStyle(color:AbqariColors.muted,height:1.45,fontSize:12))]));}
class _InfoPanel extends StatelessWidget{const _InfoPanel({required this.message,this.warning=false});final String message;final bool warning;@override Widget build(BuildContext context)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:warning?const Color(0xFFFFF5DF):const Color(0xFFEAF8F6),borderRadius:BorderRadius.circular(14),border:Border.all(color:warning?const Color(0xFFE7CF8B):const Color(0xFFBFE5DF))),child:Text(message,style:const TextStyle(height:1.45,fontSize:12)));}
class _MetricCard extends StatelessWidget{const _MetricCard({required this.label,required this.value});final String label,value;@override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:AbqariColors.border),borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w900,color:AbqariColors.navy)),const SizedBox(height:3),Text(label,style:const TextStyle(fontSize:11,color:AbqariColors.muted))]));}
class _StatusChip extends StatelessWidget{const _StatusChip({required this.status});final String status;@override Widget build(BuildContext context){final good={'published','sent','completed','active','نشط'}.contains(status);return Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:good?const Color(0xFFE5F6ED):const Color(0xFFFFF1DA),borderRadius:BorderRadius.circular(20)),child:Text(status,style:TextStyle(fontSize:10,fontWeight:FontWeight.w800,color:good?const Color(0xFF268356):const Color(0xFF986515))));}}
