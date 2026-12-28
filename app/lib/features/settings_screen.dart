import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_settings.dart';
import '../core/app_config.dart';
import '../core/local_progress_store.dart';
import '../core/theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('الإعدادات'),
          leading: IconButton(
            tooltip: 'رجوع',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              Navigator.of(context).maybePop();
            },
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [AbqariColors.navy, AbqariColors.purple],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Row(
                children: [
                  Icon(Icons.tune_rounded, color: AbqariColors.gold, size: 36),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('إعدادات اللعب', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                        SizedBox(height: 5),
                        Text('الألوان والصوت والحركة', style: TextStyle(color: Colors.white70, height: 1.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _SettingsSectionTitle(title: 'المظهر والقراءة'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('مظهر التطبيق', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: settings.themePreference,
                      style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w800, fontSize: 15),
                      dropdownColor: Colors.white,
                      decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                      items: const [
                        DropdownMenuItem(value: 'light', child: Text('فاتح — موحّد في كل التطبيق')),
                      ],
                      onChanged: (value) {
                        unawaited(AppFeedback.tap());
                        if (value != null) unawaited(settings.setThemePreference(value));
                      },
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(child: Text('حجم النص', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy))),
                        Text('${(settings.textScale * 100).round()}%', style: const TextStyle(color: AbqariColors.purple, fontWeight: FontWeight.w900)),
                      ],
                    ),
                    Slider(
                      value: settings.textScale,
                      min: 0.9,
                      max: 1.3,
                      divisions: 4,
                      label: '${(settings.textScale * 100).round()}%',
                      onChanged: (value) => unawaited(settings.setTextScale(value)),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: settings.highContrast,
                    onChanged: (value) { unawaited(AppFeedback.tap()); unawaited(settings.setHighContrast(value)); },
                    secondary: const Icon(Icons.contrast_rounded, color: AbqariColors.purple),
                    title: const Text('تباين أوضح', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                    subtitle: const Text('تقوية تباين الألوان وحدود العناصر.', style: TextStyle(color: AbqariColors.muted, height: 1.4)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: settings.reduceMotion,
                    onChanged: (value) { unawaited(AppFeedback.tap()); unawaited(settings.setReduceMotion(value)); },
                    secondary: const Icon(Icons.motion_photos_off_rounded, color: AbqariColors.purple),
                    title: const Text('تقليل الحركة', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                    subtitle: const Text('تقليل الاهتزازات والتأثيرات الحركية غير الضرورية.', style: TextStyle(color: AbqariColors.muted, height: 1.4)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _SettingsSectionTitle(title: 'الأسرة والحماية'),
            const _ParentalSocialSettings(),
            const SizedBox(height: 18),
            const _SettingsSectionTitle(title: 'الصوت والتفاعل'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: settings.soundEnabled,
                    onChanged: (value) { unawaited(settings.setSoundEnabled(value)); if (value) unawaited(AppFeedback.tap()); },
                    secondary: const Icon(Icons.volume_up_rounded, color: AbqariColors.turquoise),
                    title: const Text('الأصوات', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                    subtitle: const Text('نغمات خفيفة أثناء اللعب.', style: TextStyle(color: AbqariColors.muted, height: 1.4)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: settings.hapticsEnabled,
                    onChanged: (value) { unawaited(AppFeedback.tap()); unawaited(settings.setHapticsEnabled(value)); },
                    secondary: const Icon(Icons.vibration_rounded, color: AbqariColors.turquoise),
                    title: const Text('الاهتزاز اللمسي', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                    subtitle: const Text('استجابة لمسية عند الاختيار وإكمال المرحلة.', style: TextStyle(color: AbqariColors.muted, height: 1.4)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  const _SettingsSectionTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
        child: Text(title, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16, fontWeight: FontWeight.w900)),
      );
}


class _ParentalSocialSettings extends StatefulWidget {
  const _ParentalSocialSettings();
  @override
  State<_ParentalSocialSettings> createState() => _ParentalSocialSettingsState();
}

class _ParentalSocialSettingsState extends State<_ParentalSocialSettings> {
  bool _loading = true, _saving = false, _isChild = false, _socialDisabled = true;
  String? _message;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    if (!AppConfig.supabaseConfigured) { if (mounted) setState(() { _loading=false; _message='إعداد الحماية يتطلب اتصالاً بالإنترنت وتسجيل الدخول.'; }); return; }
    try {
      final client=Supabase.instance.client; final user=client.auth.currentUser;
      final playerId=await LocalProgressStore().activePlayerId();
      if (user==null || playerId==null) { if (mounted) setState(() { _loading=false; _message='اربط حساب ولي الأمر أولاً لإدارة صلاحيات اللعب الاجتماعي.'; }); return; }
      final profile=await client.from('player_profiles').select('player_kind').eq('id',playerId).maybeSingle().timeout(const Duration(seconds:8));
      if ((profile?['player_kind']?.toString() ?? 'child')!='child') { if(mounted) setState(() { _isChild=false; _loading=false; _message='هذا الملف مصنف كبالغ؛ لا يحتاج موافقة ولي الأمر لتحديات الأصدقاء.'; }); return; }
      final settings=await client.from('parental_settings').select('social_features_disabled').eq('player_id',playerId).maybeSingle().timeout(const Duration(seconds:8));
      if(mounted) setState(() { _isChild=true; _socialDisabled=settings?['social_features_disabled']!=false; _loading=false; _message=null; });
    } catch (_) { if(mounted) setState(() { _loading=false; _message='تعذر تحميل إعدادات الحماية. ستبقى تحديات الأصدقاء مغلقة حتى التحقق من الموافقة.'; }); }
  }
  Future<void> _setAllowed(bool allowed) async {
    if (_saving || !_isChild || !AppConfig.supabaseConfigured) return;
    final playerId=await LocalProgressStore().activePlayerId(); if(playerId==null) return;
    setState(()=>_saving=true);
    try {
      await Supabase.instance.client.from('parental_settings').upsert({
        'player_id': playerId,
        'social_features_disabled': !allowed,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'player_id').timeout(const Duration(seconds: 8));
      if(mounted) setState(() { _socialDisabled=!allowed; _message=allowed?'تم حفظ موافقة ولي الأمر. أعد فتح مركز التحديات لتحديث الصلاحيات.':'تم إيقاف طلبات الصداقة وتحديات الأصدقاء.'; });
    } catch (_) { if(mounted) setState(()=>_message='لم يتم حفظ الموافقة. تحقق من اتصال الإنترنت وحاول مجدداً.'); }
    finally { if(mounted) setState(()=>_saving=false); }
  }
  @override
  Widget build(BuildContext context) {
    if(_loading) return const Card(child:ListTile(leading:Icon(Icons.shield_outlined,color:AbqariColors.purple),title:Text('إعدادات حماية الأسرة'),subtitle:Text('جارٍ التحقق من إعدادات الملف...')));
    return Card(child:Column(children:[
      if(_isChild) SwitchListTile(value:!_socialDisabled,onChanged:_saving?null:_setAllowed,secondary:const Icon(Icons.people_alt_outlined,color:AbqariColors.purple),title:const Text('السماح بطلبات الصداقة وتحديات الأصدقاء',style:TextStyle(color:AbqariColors.navy,fontWeight:FontWeight.w900)),subtitle:const Text('يتطلب هذا الخيار موافقة ولي الأمر. عند إيقافه لا يمكن للملف إرسال أو قبول طلبات الصداقة.',style:TextStyle(color:AbqariColors.muted,height:1.4)))
      else const ListTile(leading:Icon(Icons.verified_user_outlined,color:AbqariColors.success),title:Text('قيود اللعب الاجتماعي'),subtitle:Text('لا ينطبق قفل موافقة ولي الأمر على هذا الملف البالغ.')),
      if(_saving) const LinearProgressIndicator(),
      if(_message!=null) Padding(padding:const EdgeInsets.fromLTRB(16,0,16,14),child:Text(_message!,style:const TextStyle(color:AbqariColors.muted,fontSize:12,height:1.5))),
      if(_message!=null&&!_isChild) Align(alignment:AlignmentDirectional.centerEnd,child:TextButton.icon(onPressed:_load,icon:const Icon(Icons.refresh_rounded),label:const Text('إعادة التحقق'))),
    ]));
  }
}
