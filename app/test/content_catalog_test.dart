import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameCatalog catalog;
  setUpAll(() async {
    final raw = await rootBundle.loadString('assets/content/levels.json');
    catalog = GameCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  });

  test('release catalog has four worlds and 160 playable levels', () {
    expect(catalog.worlds.length, 4);
    expect(catalog.worlds.map((world) => world.slug).toSet().length, 4);
    expect(catalog.worlds.fold<int>(0, (sum, world) => sum + world.levels.length), 160);
    expect(catalog.worlds.map((world) => world.levels.length), [30, 30, 60, 40]);
  });

  test('achievement catalogue contains all 15 release achievements', () async {
    final raw = await rootBundle.loadString('assets/content/achievements.json');
    final achievements = jsonDecode(raw) as List;
    expect(achievements.length, 15);
    expect(achievements.map((item) => item['code']).toSet().length, 15);
  });

  test('every level has a stable id, sequential number and supported engine kind', () {
    for (final world in catalog.worlds) {
      final numbers = world.levels.map((level) => level.number).toList()..sort();
      expect(numbers, List<int>.generate(world.levels.length, (index) => index + 1));
      for (final level in world.levels) {
        expect(level.id, isNotEmpty);
        expect(['memory', 'choice', 'word', 'sequence', 'ordering'], contains(level.content['kind']));
      }
    }
  });

  test('choice answers occur in their option list', () {
    for (final world in catalog.worlds) {
      for (final level in world.levels) {
        if (level.content['kind'] == 'choice') {
          expect((level.content['options'] as List).map((value) => value.toString()),
              contains(level.content['answer'].toString()),
              reason: '${world.slug} level ${level.number}');
        }
      }
    }
  });

  test('word letter tiles contain exactly the target letters', () {
    for (final world in catalog.worlds) {
      for (final level in world.levels) {
        if (level.content['kind'] == 'word') {
          final letters = List<String>.from(level.content['letters'] as List)..sort();
          final answer = (level.content['answer'] as String).split('')..sort();
          expect(letters, answer, reason: '${world.slug} level ${level.number}');
        }
      }
    }
  });

  test('sequence stages have a valid answer and distinct options', () {
    for (final world in catalog.worlds) {
      for (final level in world.levels) {
        if (level.content['kind'] == 'sequence') {
          final sequence = List<String>.from(level.content['sequence'] as List);
          final options = List<String>.from(level.content['options'] as List);
          expect(sequence.length, inInclusiveRange(3, 7), reason: '${world.slug} level ${level.number}');
          expect(options.length, inInclusiveRange(3, 6), reason: '${world.slug} level ${level.number}');
          expect(options.toSet().length, options.length, reason: '${world.slug} level ${level.number}');
          expect(options, contains(level.content['answer']), reason: '${world.slug} level ${level.number}');
        }
      }
    }
  });

  test('memory stages have at least three unique matching pairs', () {
    final memoryWorld = catalog.worlds.firstWhere((world) => world.modeKey == 'memory');
    for (final level in memoryWorld.levels) {
      final pairs = List<String>.from(level.content['pairs'] as List);
      expect(pairs.length, greaterThanOrEqualTo(3));
      expect(pairs.toSet().length, pairs.length);
    }
  });
}


test('ordering stages contain unique items and a complete answer permutation', () {
  final logicWorld = catalog.worlds.firstWhere((world) => world.slug == 'logic');
  for (final level in logicWorld.levels) {
    if (level.content['kind'] == 'ordering') {
      final items = List<String>.from(level.content['items'] as List);
      final answer = List<String>.from(level.content['answer'] as List);
      expect(items.length, inInclusiveRange(3, 6), reason: 'level ${level.number}');
      expect(items.toSet().length, items.length, reason: 'level ${level.number}');
      expect(answer.length, items.length, reason: 'level ${level.number}');
      expect(answer.toSet(), items.toSet(), reason: 'level ${level.number}');
    }
  }
});
