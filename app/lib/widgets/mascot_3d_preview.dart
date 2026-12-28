import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../core/app_settings.dart';
import '../core/mascot_catalog.dart';
import '../core/mascot_selection.dart';

/// Uses one consistent 3D character presentation everywhere. The PNG is only
/// a loading poster/fallback; the GLB is the actual character shown in-app.
class Mascot3DPreview extends StatelessWidget {
  const Mascot3DPreview({
    required this.modelAsset,
    required this.alt,
    this.posterAsset,
    this.backgroundColor = const Color(0xFFF3F9F8),
    this.animationName = 'Idle',
    super.key,
  });

  final String modelAsset;
  final String alt;
  final String? posterAsset;
  final Color backgroundColor;
  final String animationName;

  @override
  Widget build(BuildContext context) {
    // model_viewer_plus uses a native WebView on Android/iOS and a web
    // component in browsers. Desktop and widget-test environments do not
    // provide that platform implementation, so keep the same character
    // visible through its bundled poster instead of throwing during startup.
    final supportsModelViewer = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!supportsModelViewer) {
      final poster = posterAsset;
      return ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: poster == null
            ? const SizedBox.shrink()
            : Image.asset(poster, fit: BoxFit.contain),
      );
    }

    final reduceMotion = AppSettingsController.instance.reduceMotion;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: ModelViewer(
        key: ValueKey(modelAsset),
        src: modelAsset,
        alt: alt,
        poster: posterAsset,
        backgroundColor: backgroundColor,
        ar: false,
        autoPlay: !reduceMotion,
        animationName: animationName,
        animationCrossfadeDuration: 420,
        autoRotate: true,
        autoRotateDelay: 0,
        rotationPerSecond: '13deg',
        cameraControls: true,
        disableZoom: false,
        disablePan: false,
        cameraOrbit: '0deg 72deg auto',
        cameraTarget: 'auto auto auto',
        shadowIntensity: 0.8,
        shadowSoftness: 0.9,
        exposure: 1.05,
        debugLogging: false,
      ),
    );
  }
}

/// A player's active companion, visible in the home screen, store and gameplay.
/// Tapping it gives a small, context-sensitive tip without revealing answers.
class MascotCompanionPanel extends StatefulWidget {
  const MascotCompanionPanel({
    this.levelKind,
    this.initialMessage = 'أنا رفيقك في المغامرة! اضغط عليّ لنصيحة سريعة.',
    this.compact = false,
    this.showTapHint = true,
    this.celebrating = false,
    super.key,
  });

  final String? levelKind;
  final String initialMessage;
  final bool compact;
  final bool showTapHint;
  final bool celebrating;

  @override
  State<MascotCompanionPanel> createState() => _MascotCompanionPanelState();
}

class _MascotCompanionPanelState extends State<MascotCompanionPanel> {
  int _messageIndex = 0;
  int _cheerGeneration = 0;
  bool _cheering = false;

  @override
  void initState() {
    super.initState();
    _cheering = widget.celebrating;
  }

  @override
  void didUpdateWidget(covariant MascotCompanionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.celebrating != widget.celebrating) {
      _cheerGeneration++;
      _cheering = widget.celebrating;
    }
  }

  List<String> get _messages {
    final kind = widget.levelKind;
    switch (kind) {
      case 'memory':
        return const [
          'راقب أماكن البطاقات بهدوء، وحاول تذكر كل رمز قبل قلب التالي.',
          'ابدأ بالأزواج التي تتذكر مواقعها، ولا تتسرع في الاختيار.',
          'قسّم اللوحة إلى أجزاء صغيرة حتى يسهل عليك تذكر المواقع.',
        ];
      case 'word':
        return const [
          'اقرأ الوصف أولاً، ثم رتّب الحروف لتكوين الكلمة.',
          'جرّب تحديد أول حرف وآخر حرف قبل ترتيب بقية الحروف.',
          'استفد من الرمز والوصف معاً، ولا تستخدم حرفاً مرتين.',
        ];
      case 'sequence':
      case 'pattern':
        return const [
          'قارن كل عنصر بالذي قبله، وابحث عن قاعدة تتكرر.',
          'افحص الفروق بين الأرقام أو الأشكال، فقد تكون القاعدة بسيطة.',
          'اختبر القاعدة على أكثر من خطوة قبل اختيار الإجابة.',
        ];
      case 'ordering':
        return const [
          'حدد ما الذي يجب أن يأتي أولاً، ثم ابنِ الترتيب خطوة خطوة.',
          'ابحث عن علاقة كل عنصر بالعنصر الذي يسبقه.',
          'راجع الترتيب كاملاً قبل التأكيد.',
        ];
      case 'matching':
        return const [
          'ابحث عن العلاقة التي تربط كل عنصر بنظيره.',
          'ابدأ بالأزواج الواضحة واترك المتشابهة حتى النهاية.',
          'تأكد من عدم استخدام العنصر نفسه أكثر من مرة.',
        ];
      case 'spot_difference':
        return const [
          'قارن الصفوف واحداً واحداً، ولا تنسَ الزوايا.',
          'امسح الشبكة من اليمين إلى اليسار حتى لا تفوتك خانة.',
          'ركز على الخانات التي تغير فيها الرمز فقط.',
        ];
      case 'code_breaker':
        return const [
          'ابحث عن القطع التي تتصل ألوانها ورسومها ببعضها.',
          'ابدأ بقطع الزوايا ثم أكمل الحواف والوسط.',
          'جرّب تبديل القطعتين حتى تكتمل صورة صديقك.',
        ];
      case 'deduction':
        return const [
          'استخدم كل دليل لاستبعاد الاحتمالات غير الصحيحة.',
          'لا تعتمد على دليل واحد؛ اجمع المعلومات كلها قبل القرار.',
          'دوّن ما تعرفه أولاً، ثم اختبر الاحتمالات المتبقية.',
        ];
      default:
        return const [
          'اقرأ المطلوب جيداً، ثم استبعد الخيارات التي لا تناسبه.',
          'خذ وقتك وفكّر خطوة خطوة؛ الحل يبدأ بملاحظة صغيرة.',
          'راجع اختيارك مع التعليمات قبل تأكيد الإجابة.',
        ];
    }
  }

  void _onTap() {
    final generation = ++_cheerGeneration;
    setState(() {
      _messageIndex = (_messageIndex + 1) % (_messages.length + 1);
      _cheering = true;
    });
    Future<void>.delayed(const Duration(milliseconds: 2400), () {
      if (!mounted || widget.celebrating || generation != _cheerGeneration) return;
      setState(() => _cheering = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    return ValueListenableBuilder<String>(
      valueListenable: MascotSelectionController.instance.activeKey,
      builder: (context, mascotKey, _) {
        final model = AbqariMascotCatalog.modelForAvatar(mascotKey);
        final poster = AbqariMascotCatalog.assetForAvatar(mascotKey);
        final size = compact ? 82.0 : 104.0;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _onTap,
            child: Container(
              constraints: BoxConstraints(minHeight: size + 18),
              padding: EdgeInsets.all(compact ? 8 : 12),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF9F7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFBCEBE5)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: size,
                    height: size,
                    child: model != null
                        ? Mascot3DPreview(
                            modelAsset: model,
                            alt: 'رفيق العبقري',
                            posterAsset: poster,
                            backgroundColor: const Color(0xFFEAF9F7),
                            animationName: _cheering ? 'Cheer' : 'Idle',
                          )
                        : poster != null
                            ? Image.asset(poster, fit: BoxFit.contain)
                            : const Center(child: Text('🦉', style: TextStyle(fontSize: 42))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          compact ? 'رفيقك معك' : 'مرافقك في مغامرة المحيط',
                          style: const TextStyle(
                            color: Color(0xFF174B58),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            _messageIndex == 0
                                ? widget.initialMessage
                                : _messages[_messageIndex - 1],
                            key: ValueKey('$_messageIndex:${_cheering ? 1 : 0}'),
                            maxLines: compact ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF416B73),
                              fontSize: 12,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (widget.showTapHint) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'اضغط عليّ لنصيحة أو تشجيع',
                            style: TextStyle(
                              color: Color(0xFF2AAFA7),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(Icons.touch_app_rounded, color: const Color(0xFF27B8AE).withValues(alpha: 0.72), size: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
