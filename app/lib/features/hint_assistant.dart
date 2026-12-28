import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/hint_heart_service.dart';
import '../core/local_progress_store.dart';
import '../core/theme.dart';

class HintAssistant extends StatefulWidget {
  const HintAssistant({
    super.key,
    required this.levelId,
    required this.content,
    this.onHintApplied,
  });

  final String levelId;
  final Map<String, dynamic> content;
  final ValueChanged<int>? onHintApplied;

  @override
  State<HintAssistant> createState() => _HintAssistantState();
}

class _HintAssistantState extends State<HintAssistant> {
  final _store = LocalProgressStore();
  final _heartHints = HintHeartService.instance;
  bool _loadingHintState = true;

  @override
  void initState() {
    super.initState();
    _loadHintState();
  }

  Future<void> _loadHintState() async {
    try {
      final playerId = await _store.activePlayerId();
      await _heartHints.wallet(playerId: playerId);
      final firstUnlocked = await _heartHints.hasFirstHint(
        widget.levelId,
        playerId: playerId,
      );
      final secondUnlocked = await _heartHints.hasSecondHint(
        widget.levelId,
        playerId: playerId,
      );
      if (!mounted) return;
      if (secondUnlocked) {
        widget.onHintApplied?.call(2);
      } else if (firstUnlocked) {
        widget.onHintApplied?.call(1);
      }
      setState(() => _loadingHintState = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingHintState = false);
    }
  }

  String _hintActionDescription(int stage) {
    final kind = widget.content['kind']?.toString() ?? 'choice';
    switch (kind) {
      case 'word':
        return stage == 1
            ? 'تم كشف حرف صحيح في مكانه. أكمل بقية الكلمة.'
            : 'تم كشف حرفين صحيحين في موضعيهما. أكمل الكلمة بنفسك.';
      case 'memory':
        return stage == 1
            ? 'تم إظهار زوج واحد من البطاقات لتتعرف على مكانهما.'
            : 'تم إظهار زوجين من البطاقات. ابحث عن بقية الأزواج.';
      case 'maze':
        return 'تم إضاءة جزء من الطريق الصحيح. اتبع المسار بنفسك.';
      case 'spot_difference':
        return stage == 1
            ? 'ركز على الرموز في الصف الأول وقارن مواضعها.'
            : 'قارن الشبكتين خانة بخانة، وابدأ بالاختلافات الأوضح.';
      case 'code_breaker':
        return stage == 1
            ? 'شاهد الصورة الكاملة، ثم ابحث عن القطع التي تحمل الألوان أو الملامح نفسها.'
            : 'تم تثبيت قطعة صحيحة في مكانها. أكمل تركيب بقية الصورة.';
      case 'ordering':
        return stage == 1
            ? 'تم تثبيت أول خطوة صحيحة في الترتيب.'
            : 'تم تثبيت أول خطوتين صحيحتين في الترتيب.';
      case 'matching':
        return stage == 1
            ? 'تم كشف مطابقة صحيحة واحدة.'
            : 'تم كشف مطابقتين صحيحتين.';
      case 'arithmetic':
        return 'تم إظهار بداية الناتج. أكمل بقية الحل.';
      case 'choice':
      case 'pattern':
      case 'deduction':
      case 'sequence':
      case 'spatial':
        return stage == 1
            ? 'تم استبعاد اختيار خاطئ واحد.'
            : 'تم استبعاد اختيارين خاطئين.';
      default:
        return 'تم تطبيق مساعدة داخل اللغز. أكمل الحل بنفسك.';
    }
  }

  String _heartCountdown(DateTime? nextHeartAt, int hearts) {
    if (hearts >= HintHeartService.maxHearts) return 'مخزون القلوب مكتمل';
    if (nextHeartAt == null) return 'القلب التالي سيُستعاد بعد 30 دقيقة';
    final remaining = nextHeartAt.difference(DateTime.now());
    if (remaining <= Duration.zero) return 'قلب جديد متاح الآن';
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;
    return 'القلب التالي بعد ${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _openHints() async {
    final playerId = await _store.activePlayerId();
    final wallet = await _heartHints.wallet(playerId: playerId);
    var firstUnlocked = await _heartHints.hasFirstHint(
      widget.levelId,
      playerId: playerId,
    );
    var secondUnlocked = await _heartHints.hasSecondHint(
      widget.levelId,
      playerId: playerId,
    );
    var hearts = wallet.hearts;
    var nextHeartAt = wallet.nextHeartAt;
    var busy = false;
    String? message;

    if (secondUnlocked) {
      widget.onHintApplied?.call(2);
    } else if (firstUnlocked) {
      widget.onHintApplied?.call(1);
    }
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Container(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            24 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const Icon(Icons.lightbulb_rounded, color: AbqariColors.gold, size: 27),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'مساعد العبقري',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: AbqariColors.navy,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close),
                ),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E8),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(children: [
                  const Icon(Icons.favorite_rounded, color: Color(0xFFE45B70)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$hearts من ${HintHeartService.maxHearts} قلوب',
                          style: const TextStyle(
                            color: AbqariColors.navy,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          _heartCountdown(nextHeartAt, hearts),
                          style: const TextStyle(
                            color: AbqariColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '❤️' * hearts + '♡' * (HintHeartService.maxHearts - hearts),
                    style: const TextStyle(fontSize: 15),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              if (firstUnlocked || secondUnlocked)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF6EF),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFB9E5CD)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AbqariColors.green),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _hintActionDescription(secondUnlocked ? 2 : 1),
                          style: const TextStyle(
                            color: AbqariColors.navy,
                            fontWeight: FontWeight.w800,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                const Text(
                  'التلميح يغيّر اللغز نفسه: يكشف حرفاً أو خطوة أو يستبعد اختياراً خاطئاً حسب نوع المرحلة.',
                  style: TextStyle(color: AbqariColors.muted, height: 1.5),
                ),
              if (_loadingHintState)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    message!,
                    style: const TextStyle(
                      color: AbqariColors.muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: busy || firstUnlocked || _loadingHintState || hearts <= 0
                    ? null
                    : () async {
                        unawaited(AppFeedback.tap());
                        setSheetState(() { busy = true; message = null; });
                        try {
                          final ok = await _heartHints.unlockFirstHint(
                            levelId: widget.levelId,
                            playerId: playerId,
                          );
                          final updatedWallet = await _heartHints.wallet(playerId: playerId);
                          if (!sheetContext.mounted) return;
                          setSheetState(() {
                            busy = false;
                            hearts = updatedWallet.hearts;
                            nextHeartAt = updatedWallet.nextHeartAt;
                            if (ok) {
                              unawaited(AppFeedback.success());
                              firstUnlocked = true;
                              message = 'تم تطبيق التلميح الأول داخل اللغز.';
                            } else {
                              message = hearts <= 0
                                  ? 'لا توجد قلوب متاحة الآن. سيُستعاد قلب كل 30 دقيقة.'
                                  : 'تعذر فتح التلميح الآن. حاول مرة أخرى عند توفر الاتصال.';
                            }
                          });
                          if (ok) widget.onHintApplied?.call(1);
                        } catch (_) {
                          if (!sheetContext.mounted) return;
                          setSheetState(() {
                            busy = false;
                            message = 'تعذر استخدام القلب. لم يتم خصم أي قلب عند فشل العملية.';
                          });
                        }
                      },
                icon: const Icon(Icons.favorite_border_rounded),
                label: Text(
                  firstUnlocked
                      ? 'تم استخدام التلميح الأول'
                      : hearts <= 0
                          ? 'لا توجد قلوب متاحة الآن'
                          : 'استخدم قلباً واحداً للتلميح الأول',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy || secondUnlocked || _loadingHintState || !firstUnlocked
                    ? null
                    : () async {
                        unawaited(AppFeedback.tap());
                        setSheetState(() { busy = true; message = null; });
                        try {
                          final hint = await _heartHints.approveSecondHint(
                            levelId: widget.levelId,
                            playerId: playerId,
                          );
                          if (!sheetContext.mounted) return;
                          setSheetState(() {
                            busy = false;
                            if (hint != null) {
                              unawaited(AppFeedback.success());
                              secondUnlocked = true;
                              message = 'تم تطبيق التلميح الثاني داخل اللغز.';
                            } else {
                              message = 'تعذر فتح التلميح الآن. حاول مرة أخرى.';
                            }
                          });
                          if (hint != null) {
                            widget.onHintApplied?.call(2);
                          }
                        } catch (_) {
                          if (!sheetContext.mounted) return;
                          setSheetState(() {
                            busy = false;
                            message = 'تعذر فتح التلميح الآن.';
                          });
                        }
                      },
                icon: const Icon(Icons.lightbulb_circle_rounded),
                label: Text(
                  secondUnlocked
                      ? 'تم فتح التلميح الثاني'
                      : (firstUnlocked ? 'فتح التلميح الثاني' : 'افتح التلميح الأول أولاً'),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'القلب لا يُخصم مرة ثانية عند إعادة المرحلة.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AbqariColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.center,
        child: OutlinedButton.icon(
          onPressed: _loadingHintState ? null : _openHints,
          icon: const Icon(Icons.lightbulb_rounded, color: AbqariColors.gold),
          label: const Text('تلميحات تساعدك'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AbqariColors.navy,
            backgroundColor: Colors.white,
            side: const BorderSide(color: AbqariColors.border),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            minimumSize: const Size.fromHeight(48),
          ),
        ),
      );
}
