import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:uqi_flutter/uqi_client.dart';

import '../core/local_progress_store.dart';
import '../core/models.dart';
import '../core/uqi_game_service.dart';
import '../core/theme.dart';

/// UQI stage player for newly published Little Genius levels. It is deliberately
/// separate from legacy GameScreen so the old local answer/reward pipeline is
/// never used for ticketed UQI questions.
class UqiGameScreen extends StatefulWidget {
  const UqiGameScreen({super.key, required this.level});

  final GameLevel level;

  @override
  State<UqiGameScreen> createState() => _UqiGameScreenState();
}

class _UqiGameScreenState extends State<UqiGameScreen> {
  final TextEditingController _answer = TextEditingController();
  final Stopwatch _stopwatch = Stopwatch();
  UqiStageBundle? _bundle;
  bool _loading = true;
  bool _busy = false;
  bool _completed = false;
  String? _error;
  String _feedback = '';
  int _questionIndex = 0;
  int _selectedOption = 0;
  int _hintOrder = 0;
  String _hintText = '';
  final Map<String, String> _matchingSelections = {};
  List<Map<String, dynamic>> _sequenceItems = [];

  int? get _stageNumber =>
      (widget.level.content['uqi_stage_number'] as num?)?.toInt();
  String? get _gameCode => widget.level.content['uqi_game_code']?.toString();

  UqiQuestion? get _question {
    final questions = _bundle?.questions;
    if (questions == null ||
        _questionIndex < 0 ||
        _questionIndex >= questions.length) {
      return null;
    }
    return questions[_questionIndex];
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _answer.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final stageNumber = _stageNumber;
    final gameCode = _gameCode;
    if (stageNumber == null || gameCode != 'little_genius') {
      setState(() {
        _loading = false;
        _error = 'تعريف المرحلة غير صالح.';
      });
      return;
    }
    try {
      final bundle = await UqiGameService.stage(stageNumber)
          .timeout(const Duration(seconds: 12));
      const supportedEngines = {
        'choice',
        'arithmetic',
        'deduction',
        'matching',
        'sequence',
        'word',
        'pattern',
      };
      if (bundle.gameCode != gameCode ||
          bundle.stageNumber != stageNumber ||
          bundle.status != 'published' ||
          bundle.questions.isEmpty ||
          (bundle.engine != null && !supportedEngines.contains(bundle.engine))) {
        throw StateError('stage_not_playable_or_engine_not_supported');
      }
      if (!mounted) return;
      setState(() {
        _bundle = bundle;
        _loading = false;
        _error = null;
      });
      _prepareInteraction(bundle.questions.first);
      _stopwatch.start();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذر تحميل المرحلة. تحقق من الاتصال ثم أعد المحاولة.';
      });
    }
  }

  Future<void> _submit() async {
    final question = _question;
    if (question == null || _busy || _completed) return;
    final mode = question.interactionMode ?? '';
    final isMatching = mode == 'matching';
    final isSequence = mode == 'sequence' || mode == 'word_order';
    final isChoice = !isMatching && !isSequence &&
        question.type == 'multiple_choice';
    String typed = _answer.text.trim();

    if (isMatching) {
      final leftItems = _payloadItems(question, 'leftItems');
      final rightItems = _payloadItems(question, 'rightItems');
      if (leftItems.length < 2 || rightItems.length != leftItems.length ||
          leftItems.any((item) => item['id'] == null) ||
          rightItems.any((item) => item['id'] == null) ||
          _matchingSelections.length != leftItems.length) {
        setState(() => _feedback = 'أكمل جميع المطابقات أولاً.');
        return;
      }
      typed = leftItems
          .map((item) => '${item['id']}=${_matchingSelections[item['id'].toString()]}')
          .join(',');
    } else if (isSequence) {
      if (_sequenceItems.length < 2 ||
          _sequenceItems.any((item) => item['id'] == null)) {
        setState(() => _feedback = 'ترتيب هذا السؤال غير مهيأ بشكل صحيح.');
        return;
      }
      typed = _sequenceItems.map((item) => item['id'].toString()).join(',');
    } else if (isChoice && _selectedOption == 0) {
      setState(() => _feedback = 'اختر إجابة أولاً.');
      return;
    } else if (!isChoice && typed.isEmpty) {
      setState(() => _feedback = 'اكتب إجابتك أولاً.');
      return;
    }
    setState(() {
      _busy = true;
      _feedback = '';
    });
    try {
      final result = await UqiGameService.answer(
        ticketId: question.ticketId,
        optionOrder: isChoice ? _selectedOption : null,
        answer: isChoice ? null : typed,
        responseMs: _stopwatch.elapsedMilliseconds.clamp(0, 3600000),
      ).timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if (!result.correct) {
        setState(() {
          _busy = false;
          _feedback = result.attemptsRemaining > 0
              ? 'ليست صحيحة. تبقّت ${result.attemptsRemaining} محاولة.'
              : 'انتهت المحاولات المتاحة لهذه البطاقة.';
        });
        return;
      }
      setState(() {
        _busy = false;
        _feedback = result.explanation?.trim().isNotEmpty == true
            ? 'إجابة صحيحة!\n${result.explanation}'
            : 'إجابة صحيحة!';
      });
      _stopwatch.stop();
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      if (_questionIndex + 1 < (_bundle?.questions.length ?? 0)) {
        final nextQuestion = _bundle!.questions[_questionIndex + 1];
        setState(() {
          _questionIndex++;
          _selectedOption = 0;
          _hintOrder = 0;
          _hintText = '';
          _feedback = '';
          _answer.clear();
          _matchingSelections.clear();
          _sequenceItems = [];
        });
        _prepareInteraction(nextQuestion);
        _stopwatch
          ..reset()
          ..start();
        return;
      }

      // Local completion unlocks subsequent UQI stages but carries no game
      // wallet reward. Game-specific XP/coins need a trusted cross-system claim.
      await LocalProgressStore().completeUqiStageLocally(widget.level.id);
      if (!mounted) return;
      setState(() {
        _completed = true;
        _feedback = 'اكتملت المرحلة. تم حفظ تقدمك على هذا الجهاز.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'تعذر التحقق من الإجابة الآن. حاول مجدداً.';
      });
    }
  }

  Future<void> _showHint() async {
    final question = _question;
    if (question == null || _busy || _completed) return;
    final nextOrder = _hintOrder + 1;
    if (nextOrder > question.hintCount || nextOrder > 3) return;
    setState(() {
      _busy = true;
      _feedback = '';
    });
    try {
      final hint = await UqiGameService.hint(
        ticketId: question.ticketId,
        hintOrder: nextOrder,
      ).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (hint.billingMode != 'free') {
        setState(() {
          _busy = false;
          _feedback = 'هذا التلميح غير مفعّل مجاناً بعد.';
        });
        return;
      }
      setState(() {
        _hintOrder = hint.hintOrder;
        _hintText = hint.hintText;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'تعذر تحميل التلميح. حاول مجدداً.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = _question;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.level.title),
        actions: [
          if (_bundle != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Center(
                child: Text(
                  '${_questionIndex + 1}/${_bundle!.questions.length}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _errorPanel()
                : question == null
                    ? _errorPanel(message: 'لا يوجد سؤال منشور في هذه المرحلة.')
                    : _questionPanel(question),
      ),
    );
  }

  Widget _errorPanel({String? message}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48),
              const SizedBox(height: 12),
              Text(message ?? _error ?? 'تعذر تحميل المرحلة.'),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _error = null;
                    _feedback = '';
                  });
                  _load();
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('إعادة المحاولة'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('العودة إلى المراحل'),
              ),
            ],
          ),
        ),
      );

  List<Map<String, dynamic>> _payloadItems(
    UqiQuestion question,
    String key,
  ) {
    final raw = question.payload[key];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  void _prepareInteraction(UqiQuestion question) {
    _matchingSelections.clear();
    final mode = question.interactionMode ?? '';
    if (mode == 'sequence' || mode == 'word_order') {
      _sequenceItems = _payloadItems(question, 'items');
    } else {
      _sequenceItems = [];
    }
  }

  Widget _matchingInteraction(UqiQuestion question) {
    final leftItems = _payloadItems(question, 'leftItems');
    final rightItems = _payloadItems(question, 'rightItems');
    if (leftItems.length < 2 || rightItems.length != leftItems.length) {
      return const Text('بيانات المطابقة غير مكتملة لهذه المرحلة.');
    }
    return Column(
      children: leftItems.map((left) {
        final leftId = left['id'].toString();
        final selected = _matchingSelections[leftId];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  left['text']?.toString() ?? '',
                  style: const TextStyle(
                    color: AbqariColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('match-$leftId-${selected ?? 'none'}'),
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    labelText: 'اختر المطابقة',
                  ),
                  items: rightItems.map((right) => DropdownMenuItem(
                    value: right['id'].toString(),
                    child: Text(right['text']?.toString() ?? ''),
                  )).toList(),
                  onChanged: _busy || _completed ? null : (value) {
                    if (value == null) return;
                    final usedByOther = _matchingSelections.entries.any(
                      (entry) => entry.key != leftId && entry.value == value,
                    );
                    if (usedByOther) {
                      setState(() => _feedback = 'استخدم كل عنصر مرة واحدة فقط.');
                      return;
                    }
                    setState(() {
                      _matchingSelections[leftId] = value;
                      _feedback = '';
                    });
                  },
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _sequenceInteraction(UqiQuestion question) {
    if (_sequenceItems.length < 2) {
      return const Text('بيانات الترتيب غير مكتملة لهذه المرحلة.');
    }
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _sequenceItems.length,
      onReorderItem: _busy || _completed ? (_, _) {} : (oldIndex, newIndex) {
        setState(() {
          final item = _sequenceItems.removeAt(oldIndex);
          _sequenceItems.insert(newIndex, item);
        });
      },
      itemBuilder: (context, index) {
        final item = _sequenceItems[index];
        final id = item['id'].toString();
        return Card(
          key: ValueKey('sequence-$id'),
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: const Icon(Icons.drag_handle),
            title: Text(
              item['text']?.toString() ?? '',
              style: const TextStyle(
                color: AbqariColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            trailing: Text('${index + 1}'),
          ),
        );
      },
    );
  }

  Widget _questionPanel(UqiQuestion question) {
    final mode = question.interactionMode ?? '';
    final isMatching = mode == 'matching';
    final isSequence = mode == 'sequence' || mode == 'word_order';
    final isChoice = !isMatching && !isSequence &&
        question.type == 'multiple_choice';
    final isTrueFalse = !isMatching && !isSequence &&
        question.type == 'true_false';
    final imageUrl = (question.payload['imageUrl'] ??
            question.payload['image_url'])
        ?.toString();
    final validImage = imageUrl != null &&
        Uri.tryParse(imageUrl)?.scheme == 'https';
    final instruction = question.payload['instructionAr'] ??
        question.payload['instruction_ar'] ??
        question.payload['description'];
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AbqariColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x120B2440),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                'المرحلة ${_stageNumber}',
                style: const TextStyle(
                  color: AbqariColors.turquoise,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                question.question,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AbqariColors.navy,
                  fontSize: 22,
                  height: 1.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (instruction != null &&
                  instruction.toString().trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  instruction.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AbqariColors.muted,
                    height: 1.5,
                  ),
                ),
              ],
              if (validImage) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    imageUrl,
                    height: 180,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (isMatching)
          _matchingInteraction(question)
        else if (isSequence)
          _sequenceInteraction(question)
        else if ((isChoice || isTrueFalse) && question.options.isNotEmpty)
          ...question.options.map((option) {
            final selected = _selectedOption == option.order;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: OutlinedButton(
                onPressed: _busy || _completed
                    ? null
                    : () {
                        if (isTrueFalse) {
                          _answer.text = option.text;
                          _submit();
                        } else {
                          setState(() => _selectedOption = option.order);
                        }
                      },
                style: OutlinedButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  backgroundColor:
                      selected ? AbqariColors.turquoise.withValues(alpha: .12) : null,
                  side: BorderSide(
                    color: selected ? AbqariColors.turquoise : AbqariColors.border,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Text(
                  option.text,
                  style: const TextStyle(
                    color: AbqariColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            );
          })
        else
          TextField(
            controller: _answer,
            enabled: !_busy && !_completed,
            minLines: 1,
            maxLines: 4,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              labelText: question.type == 'short_answer'
                  ? 'اكتب الإجابة'
                  : 'اكتب حلك أو النتيجة',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        if (!isMatching && !isSequence &&
            !(isTrueFalse && question.options.isNotEmpty)) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _busy || _completed ? null : _submit,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(_busy ? 'جارٍ التحقق...' : 'تحقق من الإجابة'),
          ),
        ],
        if (isMatching || isSequence) ...[
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _busy || _completed ? null : _submit,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_circle_outline),
            label: Text(_busy ? 'جارٍ التحقق...' : 'تحقق من الإجابة'),
          ),
        ],
        if (question.hintCount > _hintOrder && !_completed) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _showHint,
            icon: const Icon(Icons.lightbulb_outline),
            label: Text('التلميح ${_hintOrder + 1} من ${question.hintCount}'),
          ),
        ],
        if (_hintText.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AbqariColors.gold.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AbqariColors.gold.withValues(alpha: .35)),
            ),
            child: Text(
              _hintText,
              style: const TextStyle(color: AbqariColors.navy, height: 1.5),
            ),
          ),
        ],
        if (_feedback.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            _feedback,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AbqariColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
        if (_completed) ...[
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('العودة إلى العوالم'),
          ),
        ],
      ],
    );
  }
}
