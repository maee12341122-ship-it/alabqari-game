import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/widgets/game_mode_tutorial.dart';

void main() {
  const kinds = [
    'choice',
    'memory',
    'word',
    'sequence',
    'ordering',
    'matching',
    'arithmetic',
    'deduction',
    'pattern',
    'spot_difference',
    'code_breaker',
    'maze',
    'spatial',
  ];

  test('every supported game mode has a complete Arabic guide', () {
    for (final kind in kinds) {
      final guide = GameModeTutorial.guideFor(kind);
      expect(guide.title.trim(), isNotEmpty, reason: kind);
      expect(guide.goal.trim(), isNotEmpty, reason: kind);
      expect(guide.action.trim(), isNotEmpty, reason: kind);
    }
  });

  test('first-time tutorial completion is scoped by player and mode', () {
    final first = GameModeTutorial.storageKey(
      playerScope: 'player-a',
      kind: 'memory',
    );
    final anotherPlayer = GameModeTutorial.storageKey(
      playerScope: 'player-b',
      kind: 'memory',
    );
    final anotherMode = GameModeTutorial.storageKey(
      playerScope: 'player-a',
      kind: 'word',
    );

    expect(first, isNot(equals(anotherPlayer)));
    expect(first, isNot(equals(anotherMode)));
  });
}
