import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/world_unlock_policy.dart';

void main() {
  test('only the first world is open for a new player', () {
    final states = calculateWorldUnlockStates(
      const [
        ['w1-l1', 'w1-l2'],
        ['w2-l1', 'w2-l2'],
        ['w3-l1'],
      ],
      <String>{},
    );

    expect(states, [true, false, false]);
  });

  test('next world opens only after every stage in previous world is complete', () {
    final states = calculateWorldUnlockStates(
      const [
        ['w1-l1', 'w1-l2'],
        ['w2-l1', 'w2-l2'],
        ['w3-l1'],
      ],
      {'w1-l1', 'w1-l2', 'w2-l1'},
    );

    expect(states, [true, true, false]);
  });

  test('old progress in a later world does not skip the sequence', () {
    final states = calculateWorldUnlockStates(
      const [
        ['w1-l1', 'w1-l2'],
        ['w2-l1', 'w2-l2'],
        ['w3-l1'],
      ],
      {'w3-l1'},
    );

    expect(states, [true, false, false]);
  });

  test('an empty previous world cannot unlock the next world', () {
    final states = calculateWorldUnlockStates(
      const [
        ['w1-l1'],
        <String>[],
        ['w3-l1'],
      ],
      {'w1-l1'},
    );

    expect(states, [true, true, false]);
  });
}
