import 'package:material_ui/material_ui.dart';

import '../core/hint_heart_service.dart';
import '../core/local_progress_store.dart';
import '../core/theme.dart';

class HintAssistant extends StatefulWidget {
  const HintAssistant({
    super.key,
    required this.levelId,
    required this.content,
  });

  final String levelId;
  final Map<String, dynamic> content;

  @override
  State<HintAssistant> createState() => _HintAssistantState();
}

class _HintCard extends StatelessWidget {
  const _HintCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E8),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: AbqariColors.purple, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text(value, style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w700, height: 1.6)),
          ],
        ),
      );
}

class _HintAssistantState extends State<HintAssistant> {
  final _store = LocalProgressStore();
  final _heartHints = HintHeartService.instance;
  bool _loadingHintState = true;
  String? _secondHintText;

  @override
  void initState() {
    super.initState();
    _loadHintState();
  }

  Future<void> _loadHintState() async {
    try {
      final playerId = await _store.activePlayerId();
      await _heartHints.wallet(playerId: playerId);
      if (!mounted) return;
      setState(() => _loadingHintState = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingHintState = false);
    }
  }

  List<String> get _hints {
    final supplied = widget.content['hints'];
    if (supplied is List && supplied.length >= 3) {
      return supplied.take(3).map((value) => value.toString()).toList();
    }
    final kind = widget.content['kind']?.toString() ?? 'choice';
    if (kind == 'word') {
      final answer = widget.content['answer']?.toString() ?? '';
      final first = answer.isEmpty ? '؟' : String.fromCharCode(answer.runes.first);
      return [
        'اربط معنى الصورة والوصف بالكلمة قبل ترتيب الحروف.',
        'تبدأ الكلمة بحرف: $first',
        answer.isEmpty ? 'راجع الحروف المتاحة.' : 'الإجابة: $answer',
      ];
    }
    if (kind == 'memory') {
      return const [
        'ركز على مواقع البطاقات والرموز التي تظهر أمامك.',
        'حاول تذكر كل بطاقة قبل أن تقلب البطاقة التالية.',
        'ابحث عن الأزواج المتطابقة وأكملها بالتتابع.',
      ];
    }
    if (kind == 'pattern') {
      final answer = widget.content['answer']?.toString() ?? '';
      return [
        'راقب تغير الرمز من اليسار إلى اليمين، ثم قارن ذلك بتغير الصفوف.',
        widget.content['explanation_ar']?.toString() ??
            'ابحث عن قاعدة ثابتة تربط موقع الرمز برقم الصف والعمود.',
        answer.isEmpty ? 'اختر الرمز الذي يحافظ على تكرار القاعدة.' : 'الرمز الذي يكمل النمط هو: $answer',
      ];
    }
    if (kind == 'deduction') {
      final deduction = widget.content['deduction'];
      final type = deduction is Map ? deduction['type']?.toString() : '';
      final second = switch (type) {
        'syllogism' => 'ابحث عن الفئة المشتركة بين القاعدة والشخص أو الشيء المذكور.',
        'transitive' => 'اربط العلاقتين عبر الاسم المشترك، ثم قارن الطرفين المتبقيين.',
        'conditional' => 'تأكد أن الشرط المذكور تحقق بالفعل، ثم اقرأ النتيجة المرتبطة به.',
        'elimination' => 'اشطب الاحتمالات التي تنفيها المقدمات واحدة بعد الأخرى.',
        _ => 'قارن المقدمات، وحدد النتيجة التي تتبع منها بالضرورة.',
      };
      return [
        'اقرأ كل مقدمة كما هي، ولا تفترض معلومة لم تذكر في السؤال.',
        second,
        'اختر النتيجة التي لا تتعارض مع أي مقدمة وتلزم من جميع المعطيات.',
      ];
    }
    if (kind == 'arithmetic') {
      final answer = widget.content['answer']?.toString();
      return [
        'احسب ما داخل الأقواس أولاً، ثم الضرب والقسمة قبل الجمع والطرح.',
        widget.content['explanation_ar']?.toString() ??
            'نفّذ العمليات حسب الأولوية، وسجّل الناتج بعد كل خطوة.',
        answer == null || answer.isEmpty
            ? 'راجع خطوات الحساب ثم اكتب الناتج النهائي.'
            : 'الناتج الصحيح: $answer',
      ];
    }
    if (kind == 'sequence') {
      final answer = widget.content['answer']?.toString() ?? '';
      return [
        'قارن بين كل عدد والذي يليه، ولاحظ مقدار التغير أو النمط المتكرر.',
        widget.content['explanation_ar']?.toString() ??
            'ابحث عن قاعدة واحدة تفسر انتقال الأعداد من خطوة إلى التالية.',
        answer.isEmpty ? 'راجع الخيارات وابحث عن العدد الذي يكمل القاعدة.' : 'الإجابة الصحيحة: $answer',
      ];
    }
    if (kind == 'ordering') {
      final answer = widget.content['answer'] is List
          ? List<String>.from(widget.content['answer'] as List).join(' ← ')
          : '';
      return [
        'اقرأ المطلوب جيداً: هل الترتيب زمني، أم من الأصغر إلى الأكبر، أم العكس؟',
        widget.content['explanation_ar']?.toString() ??
            'قارن العناصر اثنين اثنين، وثبّت أول عنصر وآخر عنصر قبل إكمال الترتيب.',
        answer.isEmpty ? 'راجع العناصر التي رتبتها وابحث عن موضع البداية الصحيح.' : 'الترتيب الصحيح: $answer',
      ];
    }
    if (kind == 'spatial') {
      final steps = (widget.content['rotation_steps'] as num?)?.toInt() ?? 1;
      final degrees = steps * 90;
      return [
        'تخيّل الشبكة كأنها مربعات ثابتة؛ حرّك كل مربع مشغول إلى موضعه الجديد دون تغيير عدد المربعات.',
        widget.content['explanation_ar']?.toString() ??
            'في كل ربع دورة باتجاه عقارب الساعة يتحول الصف إلى عمود، وتتغير جهة انتقال الخلايا.',
        'المطلوب تدوير الشكل $degrees درجة باتجاه عقارب الساعة. قارن مواقع الزوايا قبل اختيار الشكل.',
      ];
    }
    if (kind == 'matching') {
      final pairs = (widget.content['pairs'] as List? ?? [])
          .whereType<Map>()
          .map((pair) => '${pair['left']} ↔ ${pair['right']}')
          .join('، ');
      return [
        'اقرأ عناصر العمودين أولاً، وابحث عن العلاقة الواضحة بين كل عنصرين.',
        widget.content['explanation_ar']?.toString() ??
            'ابدأ بالمطابقات التي تعرفها، ثم استبعد الخيارات التي استخدمتها.',
        pairs.isEmpty ? 'تأكد من أن كل عنصر ارتبط بعنصر واحد فقط.' : 'المطابقات الصحيحة: $pairs',
      ];
    }
    return [
      'حدد المطلوب أولاً، ثم استبعد الخيار الذي لا يطابق المعطيات.',
      widget.content['explanation_ar']?.toString() ??
          'قارن الخيارات واستبعد ما لا يطابق المعطيات.',
      'راجع القاعدة خطوة بخطوة ثم اختر الإجابة الأقرب للمعطيات.',
    ];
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

  Future<String?> _requestParentPassword(BuildContext dialogContext) async {
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: dialogContext,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('موافقة ولي الأمر'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'لإظهار المساعدة الإضافية، يجب على ولي الأمر تأكيد هويته بكلمة مرور الحساب. لا يتم حفظ كلمة المرور.',
                style: TextStyle(height: 1.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة مرور ولي الأمر',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('تأكيد الموافقة'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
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
    var secondHintText = _secondHintText ?? (_hints.length > 1 ? _hints[1] : '');
    final hints = _hints;

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Container(
          padding: EdgeInsets.fromLTRB(
            20, 18, 20, 24 + MediaQuery.of(sheetContext).viewInsets.bottom,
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
                const Expanded(child: Text('مساعد العبقري', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AbqariColors.navy))),
                IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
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
                        Text('$hearts من ${HintHeartService.maxHearts} قلوب', style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                        Text(_heartCountdown(nextHeartAt, hearts), style: const TextStyle(color: AbqariColors.muted, fontSize: 11)),
                      ],
                    ),
                  ),
                  Text('❤️' * hearts + '♡' * (HintHeartService.maxHearts - hearts), style: const TextStyle(fontSize: 15)),
                ]),
              ),
              const SizedBox(height: 12),
              if (firstUnlocked)
                _HintCard(title: 'التلميح الأول', value: hints.isNotEmpty ? hints[0] : 'راجع عناصر المرحلة وحاول اكتشاف العلاقة.'),
              if (secondUnlocked)
                _HintCard(title: 'مساعدة ولي الأمر', value: secondHintText),
              if (!firstUnlocked && !secondUnlocked)
                const Text('استخدم قلباً واحداً لفتح التلميح الأول. أما المساعدة الإضافية فتحتاج موافقة ولي الأمر.', style: TextStyle(color: AbqariColors.muted, height: 1.5)),
              if (_loadingHintState)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (message != null) Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(message!, style: const TextStyle(color: AbqariColors.muted, fontSize: 12, height: 1.5)),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: busy || firstUnlocked || _loadingHintState || hearts <= 0
                    ? null
                    : () async {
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
                              firstUnlocked = true;
                              message = 'تم فتح التلميح لهذا المستوى. لن يُخصم قلب مرة أخرى عند إعادة المرحلة.';
                            } else {
                              message = hearts <= 0
                                  ? 'لا توجد قلوب متاحة الآن. سيُستعاد قلب كل 30 دقيقة.'
                                  : 'تعذر فتح التلميح الآن. حاول مرة أخرى عند توفر الاتصال.';
                            }
                          });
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
                onPressed: busy || secondUnlocked || playerId == null || _loadingHintState || !firstUnlocked
                    ? null
                    : () async {
                        final password = await _requestParentPassword(sheetContext);
                        if (!sheetContext.mounted || password == null || password.isEmpty) return;
                        setSheetState(() { busy = true; message = null; });
                        try {
                          final hint = await _heartHints.approveSecondHint(
                            levelId: widget.levelId,
                            playerId: playerId,
                            parentPassword: password,
                          );
                          if (!sheetContext.mounted) return;
                          setSheetState(() {
                            busy = false;
                            if (hint != null) {
                              secondUnlocked = true;
                              secondHintText = hint;
                              message = 'تم تأكيد موافقة ولي الأمر وفتح المساعدة الإضافية.';
                            } else {
                              message = 'تعذر التحقق من موافقة ولي الأمر أو لم يتوفر نص المساعدة.';
                            }
                          });
                          if (hint != null) _secondHintText = hint;
                        } catch (_) {
                          if (!sheetContext.mounted) return;
                          setSheetState(() {
                            busy = false;
                            message = 'لم تُفتح المساعدة. تأكد من كلمة مرور ولي الأمر والاتصال.';
                          });
                        }
                      },
                icon: const Icon(Icons.family_restroom_rounded),
                label: Text(
                  secondUnlocked
                      ? 'تمت موافقة ولي الأمر'
                      : firstUnlocked
                          ? 'المساعدة الإضافية · موافقة ولي الأمر'
                          : 'افتح التلميح الأول أولاً',
                ),
              ),
              if (playerId == null)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('اربط ملف الطفل بحساب ولي الأمر لطلب المساعدة الإضافية.', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.muted, fontSize: 11)),
                ),
              const SizedBox(height: 5),
              const Text('لا توجد إعلانات أو مشتريات لفتح التلميحات. القلوب لا تُخصم مرة ثانية للمستوى نفسه.', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.muted, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.center,
    child: OutlinedButton.icon(
      onPressed: _openHints,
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
