import 'package:material_ui/material_ui.dart';

import '../core/mascot_catalog.dart';

class GameModeGuide {
  const GameModeGuide({
    required this.title,
    required this.goal,
    required this.action,
    required this.gestureIcon,
    required this.isDrag,
  });

  final String title;
  final String goal;
  final String action;
  final IconData gestureIcon;
  final bool isDrag;
}

class GameModeTutorial {
  GameModeTutorial._();

  static String storageKey({
    required String playerScope,
    required String kind,
  }) =>
      'alabqari.tutorial.first_seen.v1.$playerScope.$kind';

  static GameModeGuide guideFor(String kind) {
    return _guides[kind] ?? _guides['choice']!;
  }

  static const Map<String, GameModeGuide> _guides = {
    'choice': GameModeGuide(
      title: 'لعبة الاختيار',
      goal: 'اقرأ السؤال جيداً ولاحظ الصورة أو الخيارات المعروضة أمامك.',
      action: 'اضغط على الإجابة التي تعتقد أنها صحيحة، ثم راجع النتيجة.',
      gestureIcon: Icons.touch_app_rounded,
      isDrag: false,
    ),
    'memory': GameModeGuide(
      title: 'لعبة الذاكرة',
      goal: 'ابحث عن البطاقات المتشابهة وحاول تذكر أماكن الصور التي شاهدتها.',
      action: 'اقلب بطاقتين في كل محاولة. عندما تتطابقان سيبقى الزوج مكشوفاً.',
      gestureIcon: Icons.flip_rounded,
      isDrag: false,
    ),
    'word': GameModeGuide(
      title: 'لعبة تكوين الكلمات',
      goal: 'اقرأ التلميح وانظر إلى الحروف المتاحة لتعرف الكلمة المطلوبة.',
      action: 'اختر الحروف بالترتيب لتكوين الكلمة، ثم أكد إجابتك.',
      gestureIcon: Icons.sort_by_alpha_rounded,
      isDrag: false,
    ),
    'sequence': GameModeGuide(
      title: 'لعبة التسلسل',
      goal: 'لاحظ الأرقام أو الأشكال وابحث عن القاعدة التي تربط بينها.',
      action: 'حدد العنصر الذي يكمل التسلسل وفق القاعدة التي اكتشفتها.',
      gestureIcon: Icons.touch_app_rounded,
      isDrag: false,
    ),
    'ordering': GameModeGuide(
      title: 'لعبة الترتيب',
      goal: 'شاهد العناصر وحدد الترتيب الصحيح الذي يطلبه السؤال.',
      action: 'اسحب العناصر إلى مواقعها بالترتيب، ثم راجع ترتيبك.',
      gestureIcon: Icons.swipe_rounded,
      isDrag: true,
    ),
    'matching': GameModeGuide(
      title: 'لعبة التوصيل',
      goal: 'ابحث عن العلاقة بين عناصر العمودين.',
      action: 'اختر العنصر ثم اختر العنصر الذي يناسبه لتكوين زوج صحيح.',
      gestureIcon: Icons.touch_app_rounded,
      isDrag: false,
    ),
    'arithmetic': GameModeGuide(
      title: 'لعبة الحساب',
      goal: 'اقرأ العملية الحسابية وحدد الأرقام والعلامات المطلوبة.',
      action: 'احسب الناتج ثم أدخل الإجابة أو اخترها من الخيارات.',
      gestureIcon: Icons.calculate_rounded,
      isDrag: false,
    ),
    'deduction': GameModeGuide(
      title: 'لعبة الاستنتاج',
      goal: 'اقرأ الأدلة واحدة تلو الأخرى واستبعد الاحتمالات غير المناسبة.',
      action: 'اجمع الأدلة معاً ثم اختر النتيجة التي تدعمها جميع المعلومات.',
      gestureIcon: Icons.lightbulb_outline_rounded,
      isDrag: false,
    ),
    'pattern': GameModeGuide(
      title: 'لعبة الأنماط',
      goal: 'راقب ترتيب الأشكال أو الأرقام وابحث عن الشيء الذي يتكرر.',
      action: 'اكتشف القاعدة ثم اختر الشكل أو الرقم الذي يكمل النمط.',
      gestureIcon: Icons.touch_app_rounded,
      isDrag: false,
    ),
    'spot_difference': GameModeGuide(
      title: 'لعبة اكتشاف الاختلاف',
      goal: 'قارن الأشكال أو الخانات ولاحظ ما تغيّر بينها.',
      action: 'اضغط على مواضع الاختلاف التي تلاحظها حتى تكتمل الإجابة.',
      gestureIcon: Icons.touch_app_rounded,
      isDrag: false,
    ),
    'code_breaker': GameModeGuide(
      title: 'لعبة تركيب الصورة',
      goal: 'انظر إلى الصورة المرجعية ولاحظ أماكن القطع التي تكوّنها.',
      action: 'اسحب القطعة إلى مكانها الصحيح. ابدأ بالقطع الواضحة ثم أكمل الصورة.',
      gestureIcon: Icons.swipe_rounded,
      isDrag: true,
    ),
    'maze': GameModeGuide(
      title: 'لعبة المتاهة',
      goal: 'ابحث بعينيك عن الطريق الذي يصل نقطة البداية بالهدف.',
      action: 'تحرك عبر الخانات المتصلة خطوة بخطوة، وابتعد عن الطرق المسدودة.',
      gestureIcon: Icons.route_rounded,
      isDrag: true,
    ),
    'spatial': GameModeGuide(
      title: 'لعبة التفكير المكاني',
      goal: 'لاحظ شكل القطعة واتجاهها ومكانها بالنسبة إلى بقية الأشكال.',
      action: 'قارن الخيارات واختر الشكل الذي يطابق المطلوب.',
      gestureIcon: Icons.view_in_ar_rounded,
      isDrag: false,
    ),
  };

  static Future<void> show(
    BuildContext context, {
    required String kind,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => GameModeTutorialDialog(guide: guideFor(kind)),
    );
  }
}

class GameModeTutorialDialog extends StatefulWidget {
  const GameModeTutorialDialog({required this.guide, super.key});

  final GameModeGuide guide;

  @override
  State<GameModeTutorialDialog> createState() => _GameModeTutorialDialogState();
}

class _GameModeTutorialDialogState extends State<GameModeTutorialDialog> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final isLastPage = _page == 1;
    final mascot = AbqariMascotCatalog.assetForAvatar('owl_avatar');

    return PopScope(
      canPop: false,
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(
          children: [
            if (mascot != null)
              SizedBox(
                width: 54,
                height: 54,
                child: Image.asset(
                  mascot,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text('🦉'),
                ),
              )
            else
              const Text('🦉', style: TextStyle(fontSize: 38)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'رفيقك يشرح لك',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    guide.title,
                    style: const TextStyle(
                      color: Color(0xFF269D99),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _stepDot(active: _page == 0),
                  const SizedBox(width: 5),
                  _stepDot(active: _page == 1),
                  const Spacer(),
                  Text(
                    'الخطوة ' + (_page + 1).toString() + ' من 2',
                    style: const TextStyle(
                      color: Color(0xFF73878B),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: Container(
                  key: ValueKey(_page),
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF8F6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFBDE9E3)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _page == 0 ? 'ما المطلوب منك؟' : 'كيف تلعب؟',
                        style: const TextStyle(
                          color: Color(0xFF174B58),
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _page == 0 ? guide.goal : guide.action,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF416B73),
                          height: 1.55,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_page == 1) ...[
                        const SizedBox(height: 16),
                        _TutorialGestureDemo(guide: guide),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'يمكنك إعادة هذا الشرح لاحقاً من زر المساعدة أعلى المرحلة.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF7B8D91), fontSize: 10),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('تخطي الشرح'),
          ),
          FilledButton.icon(
            onPressed: () {
              if (isLastPage) {
                Navigator.of(context).pop();
              } else {
                setState(() => _page = 1);
              }
            },
            icon: Icon(
              isLastPage ? Icons.play_arrow_rounded : Icons.arrow_back_rounded,
            ),
            label: Text(isLastPage ? 'ابدأ اللعب' : 'التالي'),
          ),
        ],
      ),
    );
  }

  Widget _stepDot({required bool active}) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: active ? 22 : 8,
        height: 8,
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF25AFA5)
              : const Color(0xFFD5E3E1),
          borderRadius: BorderRadius.circular(8),
        ),
      );
}

class _TutorialGestureDemo extends StatelessWidget {
  const _TutorialGestureDemo({required this.guide});

  final GameModeGuide guide;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(guide.gestureIcon, color: const Color(0xFF6C4BC2), size: 28),
          const SizedBox(width: 10),
          if (guide.isDrag) ...[
            const Icon(Icons.arrow_forward_rounded, color: Color(0xFFFFB82E)),
            const SizedBox(width: 10),
            const Icon(Icons.pan_tool_alt_rounded,
                color: Color(0xFF279E99), size: 26),
          ] else
            const Text(
              'اضغط للتحديد',
              style: TextStyle(
                color: Color(0xFF416B73),
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}
