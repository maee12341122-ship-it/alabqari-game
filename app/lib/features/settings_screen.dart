import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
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
                        Text('اجعل العبقري مناسباً لك', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                        SizedBox(height: 5),
                        Text('تُحفظ هذه الخيارات على جهازك ولا تؤثر في تقدمك أو حسابك.', style: TextStyle(color: Colors.white70, height: 1.5)),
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
                      decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                      items: const [
                        DropdownMenuItem(value: 'system', child: Text('حسب إعداد الجهاز')),
                        DropdownMenuItem(value: 'light', child: Text('فاتح')),
                        DropdownMenuItem(value: 'dark', child: Text('داكن')),
                      ],
                      onChanged: (value) {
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
                    onChanged: (value) => unawaited(settings.setHighContrast(value)),
                    secondary: const Icon(Icons.contrast_rounded, color: AbqariColors.purple),
                    title: const Text('تباين أوضح'),
                    subtitle: const Text('تقوية تباين الألوان وحدود العناصر.'),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: settings.reduceMotion,
                    onChanged: (value) => unawaited(settings.setReduceMotion(value)),
                    secondary: const Icon(Icons.motion_photos_off_rounded, color: AbqariColors.purple),
                    title: const Text('تقليل الحركة'),
                    subtitle: const Text('تقليل الاهتزازات والتأثيرات الحركية غير الضرورية.'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _SettingsSectionTitle(title: 'الصوت والتفاعل'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: settings.soundEnabled,
                    onChanged: (value) => unawaited(settings.setSoundEnabled(value)),
                    secondary: const Icon(Icons.volume_up_rounded, color: AbqariColors.turquoise),
                    title: const Text('أصوات الواجهة'),
                    subtitle: const Text('تشغيل نقرات النظام عند التفاعل والنجاح.'),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: settings.hapticsEnabled,
                    onChanged: (value) => unawaited(settings.setHapticsEnabled(value)),
                    secondary: const Icon(Icons.vibration_rounded, color: AbqariColors.turquoise),
                    title: const Text('الاهتزاز اللمسي'),
                    subtitle: const Text('استجابة لمسية عند الاختيار وإكمال المرحلة.'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _SettingsSectionTitle(title: 'الخصوصية والحساب'),
            const Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.lock_outline_rounded, color: AbqariColors.purple),
                    title: Text('حماية الحساب'),
                    subtitle: Text('تُدار ملفات الأطفال من حساب ولي الأمر.'),
                  ),
                  Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.cloud_off_rounded, color: AbqariColors.purple),
                    title: Text('العمل دون إنترنت'),
                    subtitle: Text('تظل المراحل والتقدم المحلي متاحين عند انقطاع الاتصال.'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'خيارات الخصوصية المتقدمة وحذف الحساب وتصدير البيانات تُستكمل بعد ربط مساراتها الخادمية واختبارها على بيئة Staging.',
              style: TextStyle(color: AbqariColors.muted, fontSize: 12, height: 1.6),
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
