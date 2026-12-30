import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/theme.dart';

class SpotDifferenceGamePanel extends StatefulWidget {
  const SpotDifferenceGamePanel({
    super.key,
    required this.content,
    required this.onComplete,
    this.hintStage = 0,
    this.onMistake,
    this.initialSelected = const <int>[],
    this.initialMistakes = 0,
    this.onDraftChanged,
  });

  final Map<String, dynamic> content;
  final int hintStage;
  final List<int> initialSelected;
  final int initialMistakes;
  final ValueChanged<Map<String, dynamic>>? onDraftChanged;
  final Future<void> Function(List<int> selected, int mistakes) onComplete;
  final Future<void> Function()? onMistake;

  @override
  State<SpotDifferenceGamePanel> createState() => _SpotDifferenceGamePanelState();
}

class _SpotDifferenceGamePanelState extends State<SpotDifferenceGamePanel> {
  final Set<int> _selected = <int>{};
  bool _checking = false;
  int _mistakes = 0;
  String? _message;

  @override
  void initState() {
    super.initState();
    final total = _size * _size;
    _selected.addAll(widget.initialSelected.where((index) => index >= 0 && index < total));
    _mistakes = widget.initialMistakes.clamp(0, 500);
  }

  void _notifyDraft() => widget.onDraftChanged?.call({
    'selected': _selected.toList()..sort(), 'mistakes': _mistakes,
  });

  List<String> get _reference => List<String>.from(widget.content['reference_tiles'] as List);
  List<String> get _target => List<String>.from(widget.content['target_tiles'] as List);
  Set<int> get _expected => Set<int>.from(widget.content['difference_indices'] as List);
  int get _size => (widget.content['grid_size'] as num).toInt();

  void _toggle(int index) {
    if (_checking) return;
    unawaited(AppFeedback.tap());
    setState(() {
      if (!_selected.add(index)) _selected.remove(index);
      _message = null;
    });
    _notifyDraft();
  }

  Future<void> _check() async {
    if (_checking || _selected.isEmpty) return;
    if (_selected.length == _expected.length && _selected.containsAll(_expected)) {
      setState(() {
        _checking = true;
        _message = 'أحسنت! اكتشفت جميع الاختلافات.';
      });
      unawaited(AppFeedback.success());
      await Future<void>.delayed(const Duration(milliseconds: 280));
      if (mounted) {
        await widget.onComplete((_selected.toList()..sort()), _mistakes);
      }
      return;
    }
    setState(() {
      _mistakes++;
      _selected.clear();
      _message = 'هناك خانة ناقصة أو اختيار غير صحيح. قارن الشبكتين مرة أخرى.';
    });
    _notifyDraft();
    unawaited(AppFeedback.error());
    await widget.onMistake?.call();
  }

  Widget _grid(List<String> tiles, {required bool selectable}) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _size,
        crossAxisSpacing: 5,
        mainAxisSpacing: 5,
        childAspectRatio: 1,
      ),
      itemBuilder: (context, index) {
        final selected = _selected.contains(index);
        return Material(
          color: selected ? const Color(0xFFD7F5F1) : const Color(0xFFF5F8FC),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: selectable ? () => _toggle(index) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? AbqariColors.turquoise : const Color(0xFFDCE5EC),
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: Text(tiles[index], style: const TextStyle(fontSize: 23)),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final expectedCount = _expected.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(child: _section('الشكل الأصلي', _grid(_reference, selectable: false))),
          const SizedBox(width: 10),
          Expanded(child: _section('الشكل الثاني', _grid(_target, selectable: true))),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF7F5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AbqariColors.border),
          ),
          child: Row(children: [
            const Icon(Icons.touch_app_rounded, color: AbqariColors.navy),
            const SizedBox(width: 8),
            Expanded(child: Text(
              'حدد الاختلافات: ${_selected.length} من $expectedCount',
              style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900),
            )),
          ]),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _checking || _selected.isEmpty ? null : _check,
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('تحقق من الاختيارات'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 10),
          Text(_message!, textAlign: TextAlign.center, style: TextStyle(
            color: _checking ? AbqariColors.success : AbqariColors.danger,
            fontWeight: FontWeight.w800,
            height: 1.5,
          )),
        ],
      ],
    );
  }

  Widget _section(String title, Widget child) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AbqariColors.border),
    ),
    child: Column(children: [
      Text(title, textAlign: TextAlign.center, style: const TextStyle(
        color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 12,
      )),
      const SizedBox(height: 8),
      child,
    ]),
  );
}

class CodeBreakerGamePanel extends StatefulWidget {
  const CodeBreakerGamePanel({
    super.key,
    required this.content,
    required this.onComplete,
    this.onMistake,
  });

  final Map<String, dynamic> content;
  final Future<void> Function(String code, int mistakes) onComplete;
  final Future<void> Function()? onMistake;

  @override
  State<CodeBreakerGamePanel> createState() => _CodeBreakerGamePanelState();
}

class _CodeBreakerGamePanelState extends State<CodeBreakerGamePanel> {
  final TextEditingController _controller = TextEditingController();
  bool _checking = false;
  int _mistakes = 0;
  String? _message;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_checking) return;
    final code = _controller.text.trim().replaceAllMapped(
      RegExp(r'[٠-٩۰-۹]'),
      (match) {
        final digit = match[0]!.codeUnitAt(0);
        final western = digit >= 0x06F0 ? digit - 0x06F0 : digit - 0x0660;
        return String.fromCharCode(0x30 + western);
      },
    );
    if (!RegExp(r'^[1-9][0-9]{3}$').hasMatch(code)) {
      setState(() => _message = 'أدخل أربعة أرقام، ويجب ألا يبدأ الرمز بصفر.');
      return;
    }
    if (code.split('').toSet().length != 4) {
      setState(() => _message = 'استخدم أربعة أرقام مختلفة دون تكرار.');
      return;
    }
    if (code == widget.content['answer']?.toString()) {
      setState(() {
        _checking = true;
        _message = 'رائع! فتحت شفرة الكنز.';
      });
      unawaited(AppFeedback.success());
      await Future<void>.delayed(const Duration(milliseconds: 280));
      if (mounted) await widget.onComplete(code, _mistakes);
      return;
    }
    setState(() {
      _mistakes++;
      _message = 'هذه ليست الشفرة. ارجع إلى الأدلة وحاول من جديد.';
    });
    unawaited(AppFeedback.error());
    await widget.onMistake?.call();
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final clues = (widget.content['clues'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFECF8F6), Color(0xFFFFF7E6)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AbqariColors.border),
          ),
          child: const Column(children: [
            Icon(Icons.lock_open_rounded, color: AbqariColors.purple, size: 32),
            SizedBox(height: 7),
            Text('شفرة الكنز', style: TextStyle(color: AbqariColors.navy, fontSize: 19, fontWeight: FontWeight.w900)),
            SizedBox(height: 4),
            Text('كل شفرة تتكون من 4 أرقام مختلفة.', textAlign: TextAlign.center,
              style: TextStyle(color: AbqariColors.muted, height: 1.5)),
          ]),
        ),
        const SizedBox(height: 12),
        const Text('أدلة الشفرة', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 8),
        ...clues.asMap().entries.map((entry) {
          final clue = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 7),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AbqariColors.border),
            ),
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFF0EAFE), borderRadius: BorderRadius.circular(10)),
                child: Text('${entry.key + 1}', style: const TextStyle(color: AbqariColors.purple, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text((clue['guess'] ?? '').toString().split('').join('  '),
                style: const TextStyle(letterSpacing: 2, fontSize: 18, fontWeight: FontWeight.w900, color: AbqariColors.navy))),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('في مكانه: ${clue['exact']}', style: const TextStyle(color: AbqariColors.success, fontWeight: FontWeight.w800, fontSize: 11)),
                Text('في مكان آخر: ${clue['misplaced']}', style: const TextStyle(color: AbqariColors.purple, fontWeight: FontWeight.w800, fontSize: 11)),
              ]),
            ]),
          );
        }),
        const SizedBox(height: 10),
        TextField(
          controller: _controller,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, letterSpacing: 12, color: AbqariColors.navy, fontWeight: FontWeight.w900),
          decoration: const InputDecoration(
            labelText: 'أدخل الشفرة المكوّنة من أربعة أرقام',
            counterText: '',
            prefixIcon: Icon(Icons.password_rounded),
          ),
          onChanged: (_) { if (_message != null) setState(() => _message = null); },
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _checking ? null : _submit,
          icon: const Icon(Icons.lock_open_rounded),
          label: const Text('افتح الكنز'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 10),
          Text(_message!, textAlign: TextAlign.center, style: TextStyle(
            color: _checking ? AbqariColors.success : AbqariColors.danger,
            fontWeight: FontWeight.w800,
            height: 1.5,
          )),
        ],
      ],
    );
  }
}


/// Offline-first image puzzle. Its permutation can be checkpointed locally so
/// a player returning to the same stage keeps the arrangement already made.
class JigsawGamePanel extends StatefulWidget {
  const JigsawGamePanel({
    super.key,
    required this.content,
    required this.onComplete,
    this.initialTiles = const <int>[],
    this.initialMoves = 0,
    this.hintStage = 0,
    this.initialHintApplied = false,
    this.onBoardChanged,
  });

  final Map<String, dynamic> content;
  final List<int> initialTiles;
  final int initialMoves;
  final int hintStage;
  final bool initialHintApplied;
  final ValueChanged<Map<String, dynamic>>? onBoardChanged;
  final Future<void> Function(String compatibilityToken, int moves) onComplete;

  @override
  State<JigsawGamePanel> createState() => _JigsawGamePanelState();
}

class _JigsawGamePanelState extends State<JigsawGamePanel> {
  static const int _pieceCount = 4;
  static const String _sceneAsset = 'assets/images/mascots/octopus.png';
  late List<int> _tiles;
  int _moves = 0;
  int _selectedSlot = -1;
  bool _finishing = false;
  bool _hintApplied = false;

  bool get _isSolved =>
      _tiles.length == _pieceCount &&
      List<int>.generate(_pieceCount, (index) => index)
          .every((index) => _tiles[index] == index);

  int get _placedCount => List<int>.generate(_pieceCount, (index) => index)
      .where((index) => _tiles[index] == index).length;

  @override
  void initState() {
    super.initState();
    final saved = widget.initialTiles;
    if (saved.length == _pieceCount &&
        saved.toSet().length == _pieceCount &&
        saved.every((value) => value >= 0 && value < _pieceCount)) {
      _tiles = List<int>.from(saved);
    } else {
      // Start from a visibly mixed, valid permutation. This avoids a board
      // that looks nearly assembled while still reporting zero placed pieces.
      // The same fallback is deterministic for offline resumes.
      _tiles = <int>[2, 0, 3, 1];
    }
    _moves = widget.initialMoves.clamp(0, 5000);
    _hintApplied = widget.initialHintApplied;
    _publishBoard();
    if (widget.hintStage > 0 && !_hintApplied) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applySingleHintPiece();
      });
    }
  }

  @override
  void didUpdateWidget(covariant JigsawGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintStage > oldWidget.hintStage && widget.hintStage > 0 && !_hintApplied) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applySingleHintPiece();
      });
    }
  }

  void _publishBoard() => widget.onBoardChanged?.call({
    'tiles': List<int>.from(_tiles),
    'moves': _moves,
    'hint_applied': _hintApplied,
  });

  void _applySingleHintPiece() {
    if (_hintApplied || _isSolved || _finishing) return;
    final targetSlot = List<int>.generate(_pieceCount, (index) => index)
        .firstWhere((index) => _tiles[index] != index, orElse: () => -1);
    if (targetSlot < 0) return;
    final sourceSlot = _tiles.indexOf(targetSlot);
    if (sourceSlot < 0 || sourceSlot == targetSlot) return;
    setState(() {
      final value = _tiles[targetSlot];
      _tiles[targetSlot] = _tiles[sourceSlot];
      _tiles[sourceSlot] = value;
      _moves++;
      _hintApplied = true;
      _selectedSlot = -1;
    });
    _publishBoard();
  }

  void _movePiece(int sourceSlot, int targetSlot) {
    if (_finishing || sourceSlot == targetSlot ||
        sourceSlot < 0 || sourceSlot >= _pieceCount ||
        targetSlot < 0 || targetSlot >= _pieceCount) {
      return;
    }
    unawaited(AppFeedback.tap());
    setState(() {
      final value = _tiles[sourceSlot];
      _tiles[sourceSlot] = _tiles[targetSlot];
      _tiles[targetSlot] = value;
      _moves++;
      _selectedSlot = -1;
    });
    _publishBoard();
  }

  Future<void> _complete() async {
    if (_finishing || !_isSolved) return;
    setState(() => _finishing = true);
    unawaited(AppFeedback.success());
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;
    final token = widget.content['answer']?.toString() ?? '';
    await widget.onComplete(token, _moves);
  }

  Widget _pieceArt(int pieceIndex, double side) {
    final row = pieceIndex ~/ 2;
    final column = pieceIndex % 2;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: side,
        height: side,
        child: ColoredBox(
          color: const Color(0xFFEAF7F5),
          child: OverflowBox(
            alignment: Alignment(column == 0 ? -1 : 1, row == 0 ? -1 : 1),
            minWidth: side * 2,
            maxWidth: side * 2,
            minHeight: side * 2,
            maxHeight: side * 2,
            child: Image.asset(
              _sceneAsset,
              width: side * 2,
              height: side * 2,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(Icons.image_not_supported_outlined, size: 38),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _slot(int slot, double side) {
    final selected = _selectedSlot == slot;
    return DragTarget<int>(
      onWillAcceptWithDetails: (details) =>
          !_finishing && details.data != slot,
      onAcceptWithDetails: (details) => _movePiece(details.data, slot),
      builder: (context, candidates, rejected) {
        final content = GestureDetector(
          onTap: () {
            if (_selectedSlot < 0) {
              setState(() => _selectedSlot = slot);
            } else {
              _movePiece(_selectedSlot, slot);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: side,
            height: side,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: selected || candidates.isNotEmpty
                    ? AbqariColors.turquoise
                    : AbqariColors.border,
                width: selected || candidates.isNotEmpty ? 3 : 1.5,
              ),
              boxShadow: const [BoxShadow(
                color: Color(0x120A3440), blurRadius: 5, offset: Offset(0, 2),
              )],
            ),
            child: _pieceArt(_tiles[slot], side - 6),
          ),
        );
        return LongPressDraggable<int>(
          data: slot,
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox(width: side, height: side, child: _pieceArt(_tiles[slot], side)),
          ),
          childWhenDragging: Opacity(opacity: .28, child: content),
          child: content,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final boardSide = math.min(constraints.maxWidth, 430.0).toDouble();
      const gap = 8.0;
      final tileSide = (boardSide - gap) / 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'القطع الصحيحة: $_placedCount من $_pieceCount',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AbqariColors.navy,
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            // Piece indices describe a left-to-right image grid. Keep the
            // board LTR even when the surrounding Arabic screen is RTL.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(
                width: boardSide,
                height: boardSide,
                child: Column(children: [
                  Expanded(child: Row(children: [
                    _slot(0, tileSide),
                    SizedBox(width: gap),
                    _slot(1, tileSide),
                  ])),
                  SizedBox(height: gap),
                  Expanded(child: Row(children: [
                    _slot(2, tileSide),
                    SizedBox(width: gap),
                    _slot(3, tileSide),
                  ])),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_isSolved) ...[
            Text(
              _finishing ? 'اكتملت الصورة! جارٍ حفظ نتيجتك...' : 'اكتملت الصورة! راجعها ثم أكد للمتابعة.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AbqariColors.success, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            if (_finishing)
              const Center(child: CircularProgressIndicator())
            else
              FilledButton.icon(
                onPressed: _complete,
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('تأكيد الصورة والمتابعة'),
              ),
          ] else
            const Text(
              'اسحب القطع إلى أماكنها أو اضغط قطعتين للتبديل. بعد ترتيب القطع الأربع اضغط زر التأكيد للمتابعة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AbqariColors.muted, fontSize: 12, height: 1.5),
            ),
        ],
      );
    });
  }
}
