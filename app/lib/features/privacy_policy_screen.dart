import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'المعلومات التي نعالجها',
      'عند ربط الحساب نعالج البريد الإلكتروني ومعرّف المصادقة. ويشمل ملف اللاعب اسم العرض والشخصية والإكسسوارات وإعدادات اللعب. وتشمل بيانات اللعب المرحلة والنتيجة والنجوم والخبرة والعملات والإنجازات والمهام والتحديات وبيانات الأصدقاء عند استخدام ميزاتها. في وضع الضيف تحفظ بيانات التقدم والإعدادات محلياً على الجهاز.'
    ),
    (
      'التخزين ومزودو الخدمة',
      'تستخدم الخدمة Supabase للمصادقة وقاعدة البيانات والتخزين ووظائف الخادم والمزامنة والإشعارات داخل التطبيق عبر Realtime. يحتفظ الجهاز ببيانات الضيف وجلسات اللعب المحلية. لا تتطلب الإشعارات الحالية خدمة Firebase أو FCM خارج التطبيق.'
    ),
    (
      'الإعلانات والمشتريات',
      'الإعلانات معطلة في إصدار التطبيق الحالي، والتلميح الثاني غير متاح حتى تجهيز إعلان مكافأة متوافق والتحقق من مكافأته. لا يوجد تكامل إنتاجي مكتمل مع Google Play Billing أو الاشتراكات حالياً؛ لا تنفذ عمليات شراء مدفوعة في هذا الإصدار.'
    ),
    (
      'استخدام المعلومات وحمايتها',
      'نستخدم البيانات لتشغيل الحساب واللعبة وحفظ التقدم ومزامنته وعرض الإنجازات والتحديات وتقديم الدعم وحماية الحسابات ومنع التلاعب وتكرار المكافآت. لا نبيع بيانات اللاعب. تُحمى صلاحيات الوصول من خلال سياسات قاعدة البيانات ووظائف الخادم المصادق عليها.'
    ),
    (
      'الأطفال والجمهور العمري',
      'يجب على مشغل التطبيق تحديد الجمهور العمري وأسواق النشر بدقة، واستكمال الموافقات وضوابط المحتوى والإعلانات المناسبة للعمر قبل تفعيل أي إعلانات أو نشر عام.'
    ),
    (
      'الاحتفاظ والحذف',
      'يمكن لصاحب الحساب طلب حذف حسابه من صفحة الحساب بعد إعادة التحقق من البريد، أو عبر صفحة طلب حذف الحساب المنشورة على موقع العبقري. يؤدي الحذف الناجح إلى حذف حساب المصادقة والملف والبيانات التابعة، وقد يُحتفظ بسجل معاملة محدود ومجهّل عند الحاجة النظامية مع إزالة ربطه بالحساب. يحذف التطبيق الذاكرة المحلية المرتبطة بالحساب على الجهاز الحالي، ولا يمسح تقدم الضيف المستقل.'
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('سياسة الخصوصية')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [AbqariColors.navy, AbqariColors.turquoise],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'العبقري الصغير',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'توضح هذه الصفحة البيانات التي يعالجها التطبيق وكيفية استخدامها وحفظها وطلب حذفها.',
                    style: TextStyle(color: Colors.white70, height: 1.6),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _PolicyNotice(
              'بيانات المشغّل وبريد الخصوصية وتاريخ النفاذ يجب استكمالها في النسخة المنشورة على الموقع قبل إرسال التطبيق للمراجعة.',
            ),
            for (final section in _sections)
              Card(
                margin: const EdgeInsets.only(top: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.$1,
                        style: const TextStyle(
                          color: AbqariColors.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        section.$2,
                        style: const TextStyle(
                          color: AbqariColors.muted,
                          height: 1.7,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            const _PolicyNotice(
              'المشغّل القانوني: يجب إدخال الاسم القانوني للمالك أو المنشأة.\nبريد الخصوصية والدعم: يجب إدخال بريد فعلي مراقب.\nتاريخ النفاذ: يحدد عند اعتماد السياسة.',
            ),
          ],
        ),
      );
}

class _PolicyNotice extends StatelessWidget {
  const _PolicyNotice(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5DC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5CC8A)),
        ),
        child: Text(
          message,
          style: const TextStyle(
            color: Color(0xFF684D16),
            height: 1.7,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
