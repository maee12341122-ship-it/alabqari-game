import 'dart:async';
import 'dart:math';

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
  });

  final Map<String, dynamic> content;
  final int hintStage;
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

/// A child-friendly picture puzzle used for all former treasure-code stages.
/// The stored `code_breaker` payload is intentionally retained as a legacy
/// server-evaluation contract; the player never sees numbers, clues or codes.
class JigsawGamePanel extends StatefulWidget {
  const JigsawGamePanel({
    super.key,
    required this.content,
    required this.levelNumber,
    required this.difficulty,
    required this.onComplete,
    this.hintStage = 0,
  });

  final Map<String, dynamic> content;
  final int levelNumber;
  final String difficulty;
  final int hintStage;
  final Future<void> Function(String completionToken, int mistakes, int moves) onComplete;

  @override
  State<JigsawGamePanel> createState() => _JigsawGamePanelState();
}

class _JigsawGamePanelState extends State<JigsawGamePanel> {
  static const List<String> _allScenes = [
    'assets/images/mascots/pirate_whale.png',
    'assets/images/mascots/turtle.png',
    'assets/images/mascots/octopus.png',
    'assets/images/mascots/sea_dragon.png',
    'assets/images/mascots/robot_ocean.png',
    'assets/images/mascots/fox_ocean.png',
    'assets/images/mascots/owl_ocean.png',
    'assets/images/mascots/bird.png',
    'assets/images/mascots/phoenix.png',
    'assets/images/mascots/robot.png',
    'assets/images/mascots/fox.png',
    'assets/images/mascots/owl.png',
  ];

  late final int _gridSize = switch (widget.difficulty.toLowerCase()) {
    'easy' => 2,
    'medium' => 3,
    'hard' => 3,
    'expert' => 4,
    'master' => 4,
    _ => 2,
  };
  late final String _sceneAsset = _selectSceneAsset();
  late List<int> _tiles;
  int _moves = 0;
  int _mistakes = 0;
  int _appliedHintStage = 0;
  bool _finishing = false;

  int get _pieceCount => _gridSize * _gridSize;
  int get _placedCount => List<int>.generate(_pieceCount, (index) => index)
      .where((index) => _tiles[index] == index).length;
  bool get _isSolved => _placedCount == _pieceCount;

  @override
  void initState() {
    super.initState();
    final worldSlug = widget.content['world_slug']?.toString() ?? '';
    final worldSeed = worldSlug.codeUnits.fold<int>(0, (sum, value) => sum + value);
    _tiles = List<int>.generate(_pieceCount, (index) => index)
      ..shuffle(Random(widget.levelNumber * 7919 + worldSeed));
    if (_isSolved && _tiles.length > 1) {
      final first = _tiles[0];
      _tiles[0] = _tiles[1];
      _tiles[1] = first;
    }
    _appliedHintStage = 0;
  }

  @override
  void didUpdateWidget(covariant JigsawGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintStage > oldWidget.hintStage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyHint(widget.hintStage);
      });
    }
  }

  String _selectSceneAsset() {
    final slug = widget.content['world_slug']?.toString() ?? '';
    final sceneIndexes = switch (slug) {
      'memory' => const [1, 2, 0],
      'adventure' => const [0, 3, 8],
      'technology' || 'tech' => const [4, 9],
      'focus' => const [6, 10, 11],
      'classification' => const [1, 2, 7],
      'words' || 'vocabulary' => const [5, 6, 7],
      _ => const [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    };
    final index = sceneIndexes[(widget.levelNumber - 1).abs() % sceneIndexes.length];
    return _allScenes[index];
  }

  void _applyHint(int requestedStage) {
    if (_finishing || requestedStage <= _appliedHintStage) return;
    setState(() {
      while (_appliedHintStage < requestedStage.clamp(0, 2)) {
        _appliedHintStage++;
        // The first hint displays the completed picture. The second places
        // one correctly located piece to make the next move easier.
        if (_appliedHintStage >= 2) {
          // Find the first slot that does not yet contain its own piece.
          var slot = -1;
          for (var index = 0; index < _tiles.length; index++) {
            if (_tiles[index] != index) {
              slot = index;
              break;
            }
          }
          if (slot >= 0) {
            final source = _tiles.indexOf(slot);
            if (source >= 0) {
              final value = _tiles[slot];
              _tiles[slot] = _tiles[source];
              _tiles[source] = value;
            }
          }
        }
      }
    });
    if (_isSolved) unawaited(_complete());
  }

  void _movePiece(int sourceSlot, int targetSlot) {
    if (_finishing || sourceSlot == targetSlot ||
        sourceSlot < 0 || targetSlot < 0 ||
        sourceSlot >= _tiles.length || targetSlot >= _tiles.length) {
      return;
    }
    unawaited(AppFeedback.tap());
    setState(() {
      final value = _tiles[sourceSlot];
      _tiles[sourceSlot] = _tiles[targetSlot];
      _tiles[targetSlot] = value;
      _moves++;
    });
    if (_isSolved) unawaited(_complete());
  }

  Future<void> _complete() async {
    if (_finishing) return;
    _finishing = true;
    unawaited(AppFeedback.success());
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;
    // `answer` remains a private compatibility token for the existing
    // authenticated Supabase evaluator. It is never rendered in the UI.
    final token = widget.content['answer']?.toString() ?? '';
    final idealMoves = _pieceCount;
    _mistakes = max(0, _moves - idealMoves).toInt();
    await widget.onComplete(token, _mistakes, _moves);
  }

  Widget _pieceArt(int pieceIndex, double pieceSide) {
    final row = pieceIndex ~/ _gridSize;
    final column = pieceIndex % _gridSize;
    final boardSide = pieceSide * _gridSize;
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: SizedBox.square(
        dimension: pieceSide,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: -column * pieceSide,
              top: -row * pieceSide,
              width: boardSide,
              height: boardSide,
              child: Image.asset(
                _sceneAsset,
                width: boardSide,
                height: boardSide,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Color(0xFFE6F5F2),
                  child: Center(child: Icon(Icons.pets_rounded, color: AbqariColors.turquoise, size: 30)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPiece(int slot, double pieceSide) {
    final pieceIndex = _tiles[slot];
    final correct = pieceIndex == slot;
    Widget tile({required bool faded}) => AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7F5),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: correct ? AbqariColors.turquoise : const Color(0xFFD5E3E2),
          width: correct ? 2.5 : 1.2,
        ),
        boxShadow: const [BoxShadow(color: Color(0x120A3140), blurRadius: 5, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Opacity(opacity: faded ? .22 : 1, child: _pieceArt(pieceIndex, pieceSide)),
    );

    return DragTarget<int>(
      onWillAcceptWithDetails: (details) => !_finishing && details.data != slot,
      onAcceptWithDetails: (details) => _movePiece(details.data, slot),
      builder: (context, candidates, rejected) {
        final highlighted = candidates.isNotEmpty;
        return LongPressDraggable<int>(
          data: slot,
          maxSimultaneousDrags: _finishing ? 0 : 1,
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox.square(
              dimension: pieceSide,
              child: DecoratedBox(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(11), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)]),
                child: _pieceArt(pieceIndex, pieceSide),
              ),
            ),
          ),
          childWhenDragging: tile(faded: true),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: highlighted ? Border.all(color: AbqariColors.gold, width: 3) : null,
            ),
            padding: highlighted ? const EdgeInsets.all(2) : EdgeInsets.zero,
            child: tile(faded: false),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE8F8F5), Color(0xFFFFF6E4)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AbqariColors.border),
          ),
          child: const Column(children: [
            Icon(Icons.extension_rounded, color: AbqariColors.turquoise, size: 34),
            SizedBox(height: 7),
            Text('ركّب الصورة', style: TextStyle(color: AbqariColors.navy, fontSize: 20, fontWeight: FontWeight.w900)),
            SizedBox(height: 4),
            Text('اسحب كل قطعة إلى مكانها لتكتمل صورة صديقك.', textAlign: TextAlign.center,
              style: TextStyle(color: AbqariColors.muted, height: 1.5)),
          ]),
        ),
        if (widget.hintStage > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFFF8E8), borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFF0D89E))),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(9), child: Image.asset(_sceneAsset, width: 70, height: 70, fit: BoxFit.contain)),
              const SizedBox(width: 10),
              const Expanded(child: Text('هذه هي الصورة التي نريد تركيبها. ابحث عن القطع التي تكمل الوجه والألوان.', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w700, height: 1.4))),
            ]),
          ),
        ],
        const SizedBox(height: 13),
        Row(children: [
          const Icon(Icons.touch_app_rounded, color: AbqariColors.turquoise),
          const SizedBox(width: 7),
          Expanded(child: Text('القطع الصحيحة: $_placedCount من $_pieceCount', style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900))),
          Text('الحركات: $_moves', style: const TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, constraints) {
          final boardSide = min(constraints.maxWidth, 430.0).toDouble();
          final gap = _gridSize == 4 ? 3.0 : 5.0;
          final pieceSide = (boardSide - gap * (_gridSize - 1)) / _gridSize;
          return Center(
            child: SizedBox(
              width: boardSide,
              height: boardSide,
              child: GridView.builder(
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _pieceCount,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _gridSize,
                  crossAxisSpacing: gap,
                  mainAxisSpacing: gap,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) => _buildPiece(index, pieceSide),
              ),
            ),
          );
        }),
        const SizedBox(height: 11),
        if (_isSolved)
          const Text('رائع! اكتملت الصورة بنجاح.', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.success, fontWeight: FontWeight.w900)),
        if (!_finishing)
          Text('تلميح: اضغط مطولاً على القطعة ثم اسحبها إلى مكانها.', textAlign: TextAlign.center,
            style: const TextStyle(color: AbqariColors.muted, fontSize: 12, height: 1.4)),
      ],
    );
  }
}
