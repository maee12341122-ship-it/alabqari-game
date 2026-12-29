import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/local_game_database.dart';
import '../core/local_progress_store.dart';
import '../core/mascot_catalog.dart';
import '../core/mascot_selection.dart';

/// A draggable, account-scoped companion that stays above every app route.
class FloatingMascotCompanion extends StatefulWidget {
  const FloatingMascotCompanion({super.key});

  @override
  State<FloatingMascotCompanion> createState() =>
      _FloatingMascotCompanionState();
}

class _FloatingMascotCompanionState extends State<FloatingMascotCompanion>
    with SingleTickerProviderStateMixin {
  static const String _activePlayerKey = 'alabqari.active_player.v1';
  static const String _positionPrefix = 'alabqari.companion.position.v1.';
  static const double _mascotSize = 72;

  late final AnimationController _floatController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat(reverse: true);

  Offset _position = const Offset(0.82, 0.56);
  bool _showBubble = false;
  int _messageIndex = -1;
  int _playerXp = 0;
  int _loadGeneration = 0;
  Timer? _bubbleTimer;

  int get _companionLevel {
    if (_playerXp < 100) return 1;
    if (_playerXp < 300) return 2;
    if (_playerXp < 700) return 3;
    if (_playerXp < 1500) return 4;
    if (_playerXp < 3000) return 5;
    return 6;
  }

  String get _companionRank => switch (_companionLevel) {
        1 => 'مبتدئ',
        2 => 'مستكشف',
        3 => 'مغامر',
        4 => 'بحّار',
        5 => 'قبطان',
        _ => 'أسطورة',
      };

  List<String> get _messages => [
        'أنا رفيقك! اسحبني بإصبعك إلى أي مكان في التطبيق.',
        'أنا الآن في المستوى $_companionLevel: $_companionRank. أكمل المراحل وارفع XP لنتطور معاً.',
        'اضغط عليّ وقتما تحتاج نصيحة أو تشجيعاً. لن أكشف لك الحل!',
      ];

  @override
  void initState() {
    super.initState();
    LocalProgressStore.activePlayerRevision.addListener(_onPlayerChanged);
    LocalProgressStore.mascotProgressRevision.addListener(_onProgressChanged);
    unawaited(MascotSelectionController.instance.load());
    unawaited(_loadPlayerData());
  }

  @override
  void dispose() {
    LocalProgressStore.activePlayerRevision.removeListener(_onPlayerChanged);
    LocalProgressStore.mascotProgressRevision.removeListener(_onProgressChanged);
    _bubbleTimer?.cancel();
    _floatController.dispose();
    super.dispose();
  }

  void _onPlayerChanged() {
    unawaited(MascotSelectionController.instance.load());
    unawaited(_loadPlayerData());
  }

  void _onProgressChanged() {
    unawaited(_loadPlayerData());
  }

  Future<void> _loadPlayerData() async {
    final generation = ++_loadGeneration;
    try {
      final database = LocalGameKeyValueStore.instance;
      final scope = (await database.getString(_activePlayerKey)) ?? 'guest';
      final storedPosition = await database.getString('$_positionPrefix$scope');
      Offset? savedPosition;
      if (storedPosition != null && storedPosition.isNotEmpty) {
        final decoded = jsonDecode(storedPosition);
        if (decoded is Map) {
          final x = (decoded['x'] as num?)?.toDouble();
          final y = (decoded['y'] as num?)?.toDouble();
          if (x != null && y != null) {
            savedPosition = Offset(
              x.clamp(0.0, 1.0).toDouble(),
              y.clamp(0.0, 1.0).toDouble(),
            );
          }
        }
      }
      final wallet = await LocalProgressStore().wallet();
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _position = savedPosition ?? const Offset(0.82, 0.56);
        _playerXp = wallet['xp'] ?? 0;
      });
    } catch (_) {
      // The companion remains usable at its default position if local storage
      // is temporarily unavailable.
    }
  }

  Future<void> _savePosition() async {
    try {
      final database = LocalGameKeyValueStore.instance;
      final scope = (await database.getString(_activePlayerKey)) ?? 'guest';
      await database.setString(
        '$_positionPrefix$scope',
        jsonEncode({'x': _position.dx, 'y': _position.dy}),
      );
    } catch (_) {
      // Movement stays responsive even if persisting the optional position fails.
    }
  }

  void _onTap() {
    _bubbleTimer?.cancel();
    setState(() {
      _messageIndex = (_messageIndex + 1) % _messages.length;
      _showBubble = true;
    });
    _bubbleTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _showBubble = false);
    });
  }

  double _fraction(double value, double min, double max) {
    if (max <= min) return 0;
    return ((value - min) / (max - min)).clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final media = MediaQuery.of(context);
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final minLeft = media.padding.left + 8.0;
        final minTop = media.padding.top + 12.0;
        final maxLeft = math.max(
          minLeft,
          width - media.padding.right - _mascotSize - 8.0,
        );
        final maxTop = math.max(
          minTop,
          height - media.padding.bottom - _mascotSize - 12.0,
        );
        final left = minLeft + _position.dx * (maxLeft - minLeft);
        final top = minTop + _position.dy * (maxTop - minTop);
        const bubbleWidth = 190.0;
        final bubbleLeft = (left + _mascotSize / 2 - bubbleWidth / 2)
            .clamp(8.0, math.max(8.0, width - bubbleWidth - 8.0))
            .toDouble();
        final proposedBubbleTop = top > minTop + 86
            ? top - 82
            : top + _mascotSize + 6;
        final bubbleTop = proposedBubbleTop
            .clamp(8.0, math.max(8.0, height - 74.0))
            .toDouble();

        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (_showBubble)
              Positioned(
                left: bubbleLeft,
                top: bubbleTop,
                child: IgnorePointer(
                  child: Container(
                    width: bubbleWidth,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF26316B),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: const Color(0xFFFFD166),
                        width: 1.4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Text(
                      _messages[_messageIndex.clamp(0, _messages.length - 1)],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        height: 1.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: left,
              top: top,
              child: ValueListenableBuilder<String>(
                valueListenable: MascotSelectionController.instance.activeKey,
                builder: (context, mascotKey, _) {
                  final image = AbqariMascotCatalog.assetForAvatar(mascotKey);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) {
                      _bubbleTimer?.cancel();
                      if (_showBubble) setState(() => _showBubble = false);
                    },
                    onPanUpdate: (details) {
                      final currentLeft =
                          minLeft + _position.dx * (maxLeft - minLeft);
                      final currentTop =
                          minTop + _position.dy * (maxTop - minTop);
                      final nextLeft = (currentLeft + details.delta.dx)
                          .clamp(minLeft, maxLeft)
                          .toDouble();
                      final nextTop = (currentTop + details.delta.dy)
                          .clamp(minTop, maxTop)
                          .toDouble();
                      setState(() {
                        _position = Offset(
                          _fraction(nextLeft, minLeft, maxLeft),
                          _fraction(nextTop, minTop, maxTop),
                        );
                      });
                    },
                    onPanEnd: (_) => unawaited(_savePosition()),
                    onTap: _onTap,
                    child: Semantics(
                      button: true,
                      label: 'اسحب رفيقك لأي مكان واضغط عليه للتفاعل',
                      child: AnimatedBuilder(
                        animation: _floatController,
                        builder: (context, child) {
                          final reduceMotion =
                              AppSettingsController.instance.reduceMotion;
                          final bob = reduceMotion
                              ? 0.0
                              : math.sin(_floatController.value * math.pi) * 4;
                          return Transform.translate(
                            offset: Offset(0, -bob),
                            child: child,
                          );
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: _mascotSize,
                              height: _mascotSize,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FFFF),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFFFD166),
                                  width: 2.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x440D5264),
                                    blurRadius: 13,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: image == null
                                  ? const Center(
                                      child: Text(
                                        '🦉',
                                        style: TextStyle(fontSize: 38),
                                      ),
                                    )
                                  : Image.asset(
                                      image,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) =>
                                          const Center(
                                        child: Text(
                                          '🦉',
                                          style: TextStyle(fontSize: 38),
                                        ),
                                      ),
                                    ),
                            ),
                            Positioned(
                              bottom: -3,
                              left: -4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6A45B9),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white, width: 1.2),
                                ),
                                child: Text(
                                  'م$_companionLevel',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            const Positioned(
                              top: 0,
                              right: 0,
                              child: Icon(
                                Icons.auto_awesome,
                                size: 15,
                                color: Color(0xFFFFB82E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
