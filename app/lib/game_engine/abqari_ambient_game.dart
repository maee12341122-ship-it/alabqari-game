import 'dart:ui' as ui;

import 'package:flame/game.dart';

/// Small Flame-rendered decorative stage backdrop. Gameplay state stays in
/// deterministic Flutter widgets so it remains accessible and testable.
class AbqariAmbientGame extends FlameGame {
  AbqariAmbientGame({required this.seed});
  final int seed;

  @override
  ui.Color backgroundColor() => const ui.Color(0xFF172554);

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    final paint = ui.Paint()..style = ui.PaintingStyle.fill;
    for (var index = 0; index < 7; index++) {
      final x = ((seed * (index + 3) * 17) % 97) / 97 * w;
      final y = ((seed * (index + 5) * 11) % 83) / 83 * h;
      final radius = 5.0 + ((seed + index * 7) % 10);
      paint.color = const ui.Color(0x337A67D6);
      canvas.drawCircle(ui.Offset(x, y), radius, paint);
    }
    paint.color = const ui.Color(0x66F2B84B);
    canvas.drawCircle(ui.Offset(w * 0.86, h * 0.5), h * 0.27, paint);
    paint.color = const ui.Color(0x3342C6BC);
    canvas.drawCircle(ui.Offset(w * 0.13, h * 0.68), h * 0.32, paint);
  }
}
