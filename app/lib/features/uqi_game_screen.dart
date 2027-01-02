import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uqi_flutter/uqi_client.dart';

import '../core/local_progress_store.dart';
import '../core/models.dart';
import '../core/uqi_game_service.dart';
import '../core/uqi_hint_action.dart';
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
  final Set<int> _eliminatedOptionOrders = <int>{};
  final Set<String> _highlightedItemIds = <String>{};
  final Map<String, Set<String>> _restrictedMatchingCandidates =
      <String, Set<String>>{};
  final List<String> _orderedItemIds = <String>[];
  final Map<String, String> _matchingSelections = <String, String>{};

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
      if (bundle.gameCode != gameCode ||
          bundle.stageNumber != stageNumber ||
          bundle.status != 'published' ||
          bundle.questions.isEmpty) {
        throw StateError('stage_not_playable');
      }
      if (!mounted) return;
      setState(() {
        _bundle = bundle;
        _loading = false;
        _error = null;
        _resetQuestionInteraction(bundle.questions.first);
      });
      _stopwatch.start();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذر تحميل المرحلة. تحقق من الاتصال ثم أعد المحاولة.';
      });
    }
  }


  String _interactionMode(UqiQuestion question) =>
      question.interactionMode ??
      question.payload['interactionMode']?.toString() ??
      (question.type == 'multiple_choice' ? 'multiple_choice' : question.type);

  List<Map<String, dynamic>> _items(UqiQuestion question, String key) {
    final raw = question.payload[key];
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .where((item) =>
            (item['id']?.toString().trim().isNotEmpty ?? false) &&
            (item['text']?.toString().trim().isNotEmpty ?? false))
        .toList(growable: false);
  }

  void _resetQuestionInteraction(UqiQuestion question) {
    _eliminatedOptionOrders.clear();
    _highlightedItemIds.clear();
    _restrictedMatchingCandidates.clear();
    _orderedItemIds
      ..clear()
      ..addAll(_items(question, 'items').map((item) => item['id'].toString()));
    _matchingSelections.clear();
  }

  String? _interactionAnswer(UqiQuestion question) {
    final mode = _interactionMode(question);
    if (mode == 'sequence' || mode == 'word_order') {
      final items = _items(question, 'items');
      final ids = items.map((item) => item['id'].toString()).toSet();
      if (ids.length < 2 ||
          _orderedItemIds.length != ids.length ||
          _orderedItemIds.toSet().length != ids.length ||
          !_orderedItemIds.toSet().containsAll(ids)) {
        return null;
      }
      return _orderedItemIds.join(',');
    }
    if (mode == 'matching') {
      final left = _items(question, 'leftItems');
      final right = _items(question, 'rightItems');
      final leftIds = left.map((item) => item['id'].toString()).toList();
      final rightIds = right.map((item) => item['id'].toString()).toSet();
      if (leftIds.length < 2 ||
          leftIds.toSet().length != leftIds.length ||
          rightIds.length != right.length ||
          _matchingSelections.length != leftIds.length) {
        return null;
      }
      final selected = leftIds.map((id) => _matchingSelections[id]).toList();
      if (selected.any((id) => id == null || !rightIds.contains(id)) ||
          selected.toSet().length != rightIds.length) {
        return null;
      }
      return [
        for (var index = 0; index < leftIds.length; index++)
          '${leftIds[index]}=${selected[index]}',
      ].join(',');
    }
    return null;
  }

  void _applyHintEffect(UqiHintEffect effect) {
    _eliminatedOptionOrders.addAll(effect.eliminatedOptionOrders);
    _highlightedItemIds.addAll(effect.highlightedItemIds);
    for (final entry in effect.restrictedMatchingCandidates.entries) {
      _restrictedMatchingCandidates[entry.key] = entry.value;
      final selected = _matchingSelections[entry.key];
      if (selected != null && !entry.value.contains(selected)) {
        _matchingSelections.remove(entry.key);
      }
    }
    if (_eliminatedOptionOrders.contains(_selectedOption)) {
      _selectedOption = 0;
    }
  }

  Widget _sequenceInteraction(UqiQuestion question) {
    final items = _items(question, 'items');
    final byId = <String, Map<String, dynamic>>{
      for (final item in items) item['id'].toString(): item,
    };
    if (items.length < 2 || _orderedItemIds.length != items.length) {
      return const Text('بيانات الترتيب غير مكتملة.');
    }
    return ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: true,
      onReorder: _busy || _completed
          ? (_, __) {}
          : (oldIndex, newIndex) {
              setState(() {
                if (newIndex > oldIndex) newIndex--;
                final item = _orderedItemIds.removeAt(oldIndex);
                _orderedItemIds.insert(newIndex, item);
              });
            },
      children: [
        for (final id in _orderedItemIds)
          Card(
            key: ValueKey('uqi-sequence-$id'),
            color: _highlightedItemIds.contains(id)
                ? AbqariColors.gold.withValues(alpha: .24)
                : Colors.white,
            child: ListTile(
              leading: const Icon(Icons.drag_handle_rounded),
              title: Text(
                byId[id]?['text']?.toString() ?? '',
                style: const TextStyle(
                  color: AbqariColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              trailing: _highlightedItemIds.contains(id)
                  ? const Icon(Icons.auto_awesome, color: AbqariColors.gold)
                  : null,
            ),
          ),
      ],
    );
  }

  Widget _matchingInteraction(UqiQuestion question) {
    final left = _items(question, 'leftItems');
    final right = _items(question, 'rightItems');
    if (left.length < 2 || left.length != right.length) {
      return const Text('بيانات المطابقة غير مكتملة.');
    }
    final rightIds = right.map((item) => item['id'].toString()).toSet();
    return Column(
      children: [
        for (final item in left) ...[
          Builder(builder: (context) {
            final leftId = item['id'].toString();
            final allowed = _restrictedMatchingCandidates[leftId] ?? rightIds;
            final current = _matchingSelections[leftId];
            final value = current != null && allowed.contains(current)
                ? current
                : null;
            return Card(
              color: _highlightedItemIds.contains(leftId)
                  ? AbqariColors.gold.withValues(alpha: .18)
                  : Colors.white,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item['text'].toString(),
                        style: const TextStyle(
                          color: AbqariColors.navy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: value,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                        ),
                        hint: const Text('اختر المطابقة'),
                        items: [
                          for (final candidate in right.where(
                            (row) => allowed.contains(row['id'].toString()),
                          ))
                            DropdownMenuItem<String>(
                              value: candidate['id'].toString(),
                              child: Text(candidate['text'].toString()),
                            ),
                        ],
                        onChanged: _busy || _completed
                            ? null
                            : (next) {
                                if (next == null) return;
                                setState(() => _matchingSelections[leftId] = next);
                              },
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }


  Future<void> _submit() async {
    final question = _question;
    if (question == null || _busy || _completed) return;
    final mode = _interactionMode(question);
    final isChoice = mode == 'multiple_choice' || question.type == 'multiple_choice';
    final isSequence = mode == 'sequence' || mode == 'word_order';
    final isMatching = mode == 'matching';
    final typed = _answer.text.trim();
    final interactionAnswer = (isSequence || isMatching)
        ? _interactionAnswer(question)
        : null;
    if (isChoice && (_selectedOption == 0 || _eliminatedOptionOrders.contains(_selectedOption))) {
      setState(() => _feedback = 'اختر إجابة أولاً.');
      return;
    }
    if (isSequence && (interactionAnswer == null || interactionAnswer.isEmpty)) {
      setState(() => _feedback = 'أكمل ترتيب العناصر أولاً.');
      return;
    }
    if (isMatching && (interactionAnswer == null || interactionAnswer.isEmpty)) {
      setState(() => _feedback = 'أكمل جميع المطابقات دون تكرار.');
      return;
    }
    if (!isChoice && !isSequence && !isMatching && typed.isEmpty) {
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
        answer: isChoice ? null : (interactionAnswer ?? typed),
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
        setState(() {
          _questionIndex++;
          _selectedOption = 0;
          _hintOrder = 0;
          _feedback = '';
          _answer.clear();
          _resetQuestionInteraction(_question!);
        });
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
      final mode = _interactionMode(question);
      final leftItems = _items(question, 'leftItems');
      final rightItems = _items(question, 'rightItems');
      final itemIds = <String>{
        ..._items(question, 'items').map((item) => item['id'].toString()),
        ...leftItems.map((item) => item['id'].toString()),
        ...rightItems.map((item) => item['id'].toString()),
      };
      final effect = UqiHintAction.decode(
        payload: hint.payload,
        interactionMode: mode,
        availableOptionOrders: question.options.map((option) => option.order).toSet(),
        availableItemIds: itemIds,
        availableLeftIds: leftItems.map((item) => item['id'].toString()).toSet(),
        availableRightIds: rightItems.map((item) => item['id'].toString()).toSet(),
      );
      setState(() {
        _hintOrder = hint.hintOrder;
        _busy = false;
        if (effect == null || effect.isEmpty) {
          _feedback = 'هذا التلميح لم يُجهز كحركة تفاعلية لهذه البطاقة بعد.';
        } else {
          _applyHintEffect(effect);
          _feedback = 'تم تطبيق التلميح داخل اللغز.';
        }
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

  Widget _questionPanel(UqiQuestion question) {
    final mode = _interactionMode(question);
    final isChoice = mode == 'multiple_choice' || question.type == 'multiple_choice';
    final isTrueFalse = question.type == 'true_false';
    final isSequence = mode == 'sequence' || mode == 'word_order';
    final isMatching = mode == 'matching';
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
        if ((isChoice || isTrueFalse) && question.options.isNotEmpty)
          ...question.options.where((option) => !_eliminatedOptionOrders.contains(option.order)).map((option) {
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
        else if (isSequence)
          _sequenceInteraction(question)
        else if (isMatching)
          _matchingInteraction(question)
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
        if (!(isTrueFalse && question.options.isNotEmpty)) ...[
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
        if (_hintOrder > 0) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AbqariColors.gold.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AbqariColors.gold.withValues(alpha: .35)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AbqariColors.gold),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'تم تطبيق $_hintOrder من 3 تلميحات كإجراء داخل اللغز.',
                    style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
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
