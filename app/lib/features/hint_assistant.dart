import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/ads_service.dart';
import '../core/app_config.dart';
import '../core/engagement_api.dart';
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

class _HintAssistantState extends State<HintAssistant> {
  final _store = LocalProgressStore();
  final _api = EngagementApi();
  List<String>? _serverHints;
  bool _hintTwoUnlocked = false;
  String? _hintThreeUnlocked;

  @override
  void initState() {
    super.initState();
    _loadServerHints();
  }

  Future<void> _loadServerHints() async {
    try {
      if (!AppConfig.supabaseConfigured || !AppConfig.apiConfigured) return;
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      final playerId = await _store.activePlayerId();
      if (token == null || playerId == null) return;
      final response = await _api.hints(
        playerId: playerId,
        levelId: widget.levelId,
        accessToken: token,
      );
      final first = response['hintOne']?.toString();
      final second = response['hintTwo']?.toString();
      if (!mounted || first == null || second == null) return;
      setState(() => _serverHints = [first, second, _hints[2]]);
    } catch (_) {
      // The bundled/offline hint copy remains available.
    }
  }

  List<String> get _hints {
    if (_serverHints != null) return _serverHints!;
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

  Future<void> _openHints() async {
    var unlocked = _hintThreeUnlocked != null
        ? 3
        : (_hintTwoUnlocked ? 2 : 0);
    var busy = false;
    String? message;
    String? thirdHintText = _hintThreeUnlocked;
    final hints = _hints;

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
              if (unlocked > 0)
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(color: const Color(0xFFFFF8E8), borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    unlocked >= 3 ? (thirdHintText ?? hints[2]) : hints[unlocked - 1],
                    style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w700, height: 1.6),
                  ),
                )
              else
                const Text('ابدأ بتلميح بسيط، ثم اختر مساعدة إضافية عند الحاجة.', style: TextStyle(color: AbqariColors.muted)),
              if (message != null) Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(message!, style: const TextStyle(color: AbqariColors.muted, fontSize: 12)),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: busy || unlocked >= 1 ? null : () => setSheetState(() { unlocked = 1; message = null; }),
                icon: const Icon(Icons.lightbulb_outline),
                label: const Text('التلميح الأول · مجاني'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy || unlocked >= 2 || kIsWeb ? null : () async {
                  setSheetState(() { busy = true; message = null; });
                  String? rewardSessionId;
                  String? accessToken;
                  final playerId = await _store.activePlayerId();
                  if (kReleaseMode) {
                    if (!AppConfig.supabaseConfigured || !AppConfig.apiConfigured ||
                        playerId == null) {
                      if (!sheetContext.mounted) return;
                      setSheetState(() {
                        busy = false;
                        message = 'يتطلب التلميح الإعلاني حساباً متصلاً بالخادم.';
                      });
                      return;
                    }
                    accessToken = Supabase.instance.client.auth.currentSession?.accessToken;
                    if (accessToken == null) {
                      if (!sheetContext.mounted) return;
                      setSheetState(() {
                        busy = false;
                        message = 'سجّل الدخول أولاً لاستخدام التلميح الإعلاني.';
                      });
                      return;
                    }
                    try {
                      final session = await _api.createAdRewardSession(
                        playerId: playerId,
                        levelId: widget.levelId,
                        accessToken: accessToken,
                      );
                      rewardSessionId = session['sessionId']?.toString();
                      if (rewardSessionId == null || rewardSessionId.isEmpty) {
                        throw StateError('ad_reward_session_not_created');
                      }
                    } catch (error) {
                      if (!sheetContext.mounted) return;
                      setSheetState(() {
                        busy = false;
                        message = error.toString().contains('ads_disabled_for_child_profiles')
                            ? 'الإعلانات غير متاحة لملفات الأطفال.'
                            : 'تعذر تجهيز جلسة الإعلان. تحقق من الاتصال وإعداد AdMob.';
                      });
                      return;
                    }
                  }

                  final shown = await AdsService.instance.showRewardedHint(
                    ssvCustomData: rewardSessionId,
                  );
                  var earned = shown;
                  if (kReleaseMode && shown &&
                      rewardSessionId != null && playerId != null &&
                      accessToken != null) {
                    earned = false;
                    // Google SSV callbacks can arrive shortly after the video closes.
                    for (var attempt = 0; attempt < 15; attempt++) {
                      await Future.delayed(const Duration(seconds: 2));
                      try {
                        earned = await _api.isAdRewardConfirmed(
                          playerId: playerId,
                          sessionId: rewardSessionId,
                          accessToken: accessToken,
                        );
                        if (earned) break;
                      } catch (_) {
                        // Keep polling within the bounded confirmation window.
                      }
                      if (!sheetContext.mounted) return;
                    }
                  }
                  if (!sheetContext.mounted) return;
                  setSheetState(() {
                    busy = false;
                    if (earned) {
                      unlocked = 2;
                      _hintTwoUnlocked = true;
                    } else {
                      message = kReleaseMode
                          ? 'لم يصل تأكيد المكافأة من خادم الإعلانات بعد. لم يُفتح التلميح؛ يمكنك المتابعة أو استخدام التلميح الثالث بالعملات.'
                          : 'لا يتوفر إعلان مكافأة الآن. يمكنك المتابعة دون التلميح أو استخدام التلميح الثالث بالعملات.';
                    }
                  });
                },
                icon: const Icon(Icons.play_circle_outline),
                label: const Text(kIsWeb
                    ? 'التلميح الثاني · غير متاح عبر الويب'
                    : 'التلميح الثاني · شاهد إعلاناً اختيارياً'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy || unlocked >= 3 ? null : () async {
                  setSheetState(() { busy = true; message = null; });
                  final user = AppConfig.supabaseConfigured
                      ? Supabase.instance.client.auth.currentUser
                      : null;
                  final token = AppConfig.supabaseConfigured
                      ? Supabase.instance.client.auth.currentSession?.accessToken
                      : null;
                  final playerId = await _store.activePlayerId();
                  if (playerId == null) {
                    final spent = await _store.unlockGuestThirdHint(widget.levelId, 40);
                    if (!sheetContext.mounted) return;
                    setSheetState(() {
                      busy = false;
                      if (spent) {
                        unlocked = 3;
                        thirdHintText = hints[2];
                        _hintThreeUnlocked = hints[2];
                        message = 'تم فتح التلميح الثالث لهذا المستوى.';
                      } else {
                        message = 'رصيدك لا يكفي. تحتاج إلى 40 عملة.';
                      }
                    });
                    return;
                  }
                  if (user == null || token == null || !AppConfig.apiConfigured) {
                    setSheetState(() {
                      busy = false;
                      message = 'التلميح الثالث لهذا الحساب يتطلب اتصالاً بالخادم.';
                    });
                    return;
                  }
                  try {
                    final response = await _api.unlockThirdHint(
                      playerId: playerId,
                      levelId: widget.levelId,
                      accessToken: token,
                    );
                    final wallet = await _store.wallet();
                    await _store.setCloudWallet(
                      coins: (response['coins_balance'] as num?)?.toInt() ?? wallet['coins'] ?? 0,
                      xp: wallet['xp'] ?? 0,
                    );
                    if (!sheetContext.mounted) return;
                    final hint = response['hint_text']?.toString();
                    setSheetState(() {
                      busy = false;
                      if (hint != null && hint.isNotEmpty) {
                        unlocked = 3;
                        thirdHintText = hint;
                        _hintThreeUnlocked = hint;
                        message = 'تم فتح التلميح الثالث.';
                      } else {
                        message = 'تم فتح التلميح، لكن لم يصل نصه.';
                      }
                    });
                  } catch (error) {
                    if (!sheetContext.mounted) return;
                    setSheetState(() {
                      busy = false;
                      message = error.toString().contains('insufficient_coins')
                          ? 'رصيدك لا يكفي. تحتاج إلى 40 عملة.'
                          : 'تعذر فتح التلميح. تحقق من اتصالك ورصيدك.';
                    });
                  }
                },
                icon: const Icon(Icons.monetization_on_outlined),
                label: const Text('التلميح الثالث · 40 عملة'),
              ),
              const SizedBox(height: 4),
              const Text('الإعلان اختياري. لن يتوقف تقدمك إذا لم يتوفر إعلان.', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.muted, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _api.close();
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
