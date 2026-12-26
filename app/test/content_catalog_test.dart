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

  test('release catalog has ten worlds and 1,000 playable levels', () {
    expect(catalog.worlds.length, 10);
    expect(catalog.worlds.map((world) => world.slug).toSet().length, 10);
    expect(catalog.worlds.fold<int>(0, (sum, world) => sum + world.levels.length), 1000);
    expect(catalog.worlds.map((world) => world.levels.length), List<int>.filled(10, 100));
  });

  test('achievement catalogue contains all 15 release achievements', () async {
    final raw = await rootBundle.loadString('assets/content/achievements.json');
    final achievements = jsonDecode(raw) as List;
    expect(achievements.length, 15);
    expect(achievements.map((item) => item['code']).toSet().length, 15);
  });

  test('every world keeps levels in ascending playable order', () {
    for (final world in catalog.worlds) {
      expect(
        world.levels.map((level) => level.number).toList(),
        List<int>.generate(world.levels.length, (index) => index + 1),
        reason: '${world.slug} must start at level 1 and increase',
      );
    }
  });

  test('catalog parser sorts unsorted levels without changing their IDs', () {
    final unsorted = GameCatalog.fromJson({
      'worlds': [
        {
          'id': 'world',
          'slug': 'world',
          'title_ar': 'عالم',
          'description_ar': '',
          'mode_key': 'choice',
          'levels': [
            {'id': 'level-3', 'level_number': 3, 'title_ar': '3', 'difficulty': 'easy', 'content': {'kind': 'choice'}},
            {'id': 'level-1', 'level_number': 1, 'title_ar': '1', 'difficulty': 'easy', 'content': {'kind': 'choice'}},
            {'id': 'level-2', 'level_number': 2, 'title_ar': '2', 'difficulty': 'easy', 'content': {'kind': 'choice'}},
          ],
        },
      ],
    });
    expect(unsorted.worlds.single.levels.map((level) => level.number), [1, 2, 3]);
    expect(unsorted.worlds.single.levels.map((level) => level.id), ['level-1', 'level-2', 'level-3']);
  });

  test('every level has a stable id, sequential number and supported engine kind', () {
    for (final world in catalog.worlds) {
      final numbers = world.levels.map((level) => level.number).toList()..sort();
      expect(numbers, List<int>.generate(world.levels.length, (index) => index + 1));
      for (final level in world.levels) {
        expect(level.id, isNotEmpty);
        expect(['memory', 'choice', 'word', 'sequence', 'ordering', 'matching', 'arithmetic', 'spatial', 'maze', 'deduction', 'pattern'], contains(level.content['kind']));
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


test('matching stages contain unique left and right values in complete pairs', () {
  final logicWorld = catalog.worlds.firstWhere((world) => world.slug == 'logic');
  for (final level in logicWorld.levels) {
    if (level.content['kind'] == 'matching') {
      final pairs = (level.content['pairs'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final left = pairs.map((pair) => pair['left'] as String).toList();
      final right = pairs.map((pair) => pair['right'] as String).toList();
      expect(pairs.length, inInclusiveRange(3, 6), reason: 'level ${level.number}');
      expect(left.every((item) => item.trim().isNotEmpty && item.length <= 100), isTrue);
      expect(right.every((item) => item.trim().isNotEmpty && item.length <= 100), isTrue);
      expect(left.map((item) => item.trim()).toSet().length, left.length, reason: 'duplicate left value in level ${level.number}');
      expect(right.map((item) => item.trim()).toSet().length, right.length, reason: 'duplicate right value in level ${level.number}');
    }
  }
});


test('arithmetic stages contain bounded expressions and numeric answers', () {
  final mathWorld = catalog.worlds.firstWhere((world) => world.slug == 'math');
  final arithmeticLevels = mathWorld.levels.where((level) => level.content['kind'] == 'arithmetic').toList();
  expect(arithmeticLevels.length, 70);
  expect(arithmeticLevels.map((level) => level.number), List<int>.generate(70, (index) => index + 31));
  for (final level in arithmeticLevels) {
    final expression = level.content['expression'] as String;
    final answer = level.content['answer'] as String;
    expect(expression.length, inInclusiveRange(1, 100));
    expect(RegExp(r'^[0-9\s()+\-*/.]+$').hasMatch(expression), isTrue, reason: 'level ${level.number}');
    expect(double.tryParse(answer), isNotNull, reason: 'level ${level.number}');
  }
});


test('spatial stages contain valid grids and four unique rotation options', () {
  final logicWorld = catalog.worlds.firstWhere((world) => world.slug == 'logic');
  final spatialLevels = logicWorld.levels.where((level) => level.content['kind'] == 'spatial').toList();
  expect(spatialLevels.length, 10);
  expect(spatialLevels.map((level) => level.number), List<int>.generate(10, (index) => index + 71));

  List<int> rotate(List<int> cells, int size, int steps) {
    var current = List<int>.from(cells);
    for (var turn = 0; turn < steps; turn++) {
      current = current.map((cell) {
        final row = cell ~/ size;
        final column = cell % size;
        return column * size + (size - 1 - row);
      }).toList();
    }
    return current..sort();
  }

  for (final level in spatialLevels) {
    final content = level.content;
    final size = (content['grid_size'] as num).toInt();
    final source = List<int>.from(content['source_cells'] as List);
    final steps = (content['rotation_steps'] as num).toInt();
    final options = (content['options'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map)).toList();
    expect(size, inInclusiveRange(3, 4), reason: 'level ${level.number}');
    expect(source.length, inInclusiveRange(3, 8), reason: 'level ${level.number}');
    expect(source.toSet().length, source.length, reason: 'level ${level.number}');
    expect(source.every((cell) => cell >= 0 && cell < size * size), isTrue);
    expect(steps, inInclusiveRange(1, 3));
    expect(options.length, 4);
    expect(options.map((option) => option['key']).toSet().length, 4);
    final expected = rotate(source, size, steps);
    final correct = options.where((option) {
      final cells = List<int>.from(option['cells'] as List)..sort();
      return cells.toString() == expected.toString();
    }).toList();
    expect(correct.length, 1, reason: 'level ${level.number}');
    expect(correct.single['key'], content['answer'], reason: 'level ${level.number}');
  }
});


test('deduction stages contain complete premises and a uniquely derived answer', () {
  final logicWorld = catalog.worlds.firstWhere((world) => world.slug == 'logic');
  final stages = logicWorld.levels.where((level) => level.content['kind'] == 'deduction').toList();
  expect(stages.length, 10);
  expect(stages.map((level) => level.number), List<int>.generate(10, (index) => index + 81));
  for (final level in stages) {
    final content = level.content;
    final premises = List<String>.from(content['premises'] as List);
    final options = (content['options'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map)).toList();
    final deduction = Map<String, dynamic>.from(content['deduction'] as Map);
    expect(premises.length, inInclusiveRange(2, 4), reason: 'level ${level.number}');
    expect(premises.every((item) => item.trim().isNotEmpty), isTrue);
    expect(options.length, inInclusiveRange(3, 5));
    expect(options.map((item) => item['key']).toSet().length, options.length);
    expect(options.map((item) => item['text']).toSet().length, options.length);
    expect(options.any((item) => item['key'] == content['answer']), isTrue);
    final type = deduction['type'];
    expect(['syllogism', 'transitive', 'conditional', 'elimination'], contains(type));
    String conclusion;
    if (type == 'syllogism') {
      final rule = Map<String, dynamic>.from(deduction['rule'] as Map);
      final fact = Map<String, dynamic>.from(deduction['fact'] as Map);
      expect(fact['category'], rule['subject']);
      conclusion = '${fact['entity']} ${rule['predicate']}';
    } else if (type == 'transitive') {
      final chain = List<String>.from(deduction['chain'] as List);
      final facts = (deduction['facts'] as List).map((item) => Map<String, dynamic>.from(item as Map)).toList();
      expect(chain.length, 3);
      expect(facts.length, 2);
      expect(facts[0]['left'], chain[0]);
      expect(facts[0]['right'], chain[1]);
      expect(facts[1]['left'], chain[1]);
      expect(facts[1]['right'], chain[2]);
      conclusion = '${chain[0]} ${deduction['relation']} ${chain[2]}';
    } else if (type == 'conditional') {
      expect(deduction['observed'], deduction['condition']);
      conclusion = deduction['consequence'] as String;
    } else {
      final candidates = List<String>.from(deduction['candidates'] as List);
      final excluded = List<String>.from(deduction['excluded'] as List);
      final remaining = candidates.where((item) => !excluded.contains(item)).toList();
      expect(remaining.length, 1);
      conclusion = remaining.single;
    }
    final key = options.singleWhere((item) => item['key'] == content['answer']);
    expect(key['text'], conclusion, reason: 'level ${level.number}');
  }
});


test('pattern-discovery stages have one valid missing cell and a unique derived answer', () {
  final logicWorld = catalog.worlds.firstWhere((world) => world.slug == 'logic');
  final stages = logicWorld.levels.where((level) => level.content['kind'] == 'pattern').toList();
  expect(stages.length, 10);
  expect(stages.map((level) => level.number), List<int>.generate(10, (index) => index + 91));

  int gcd(int left, int right) {
    var a = left.abs();
    var b = right.abs();
    while (b != 0) {
      final next = a % b;
      a = b;
      b = next;
    }
    return a;
  }

  for (final level in stages) {
    final content = level.content;
    final size = (content['grid_size'] as num).toInt();
    final symbols = List<String>.from(content['symbols'] as List);
    final grid = (content['grid'] as List).map((row) => List<dynamic>.from(row as List)).toList();
    final missing = Map<String, dynamic>.from(content['missing'] as Map);
    final missingRow = (missing['row'] as num).toInt();
    final missingColumn = (missing['column'] as num).toInt();
    final rowStep = (content['row_step'] as num).toInt();
    final columnStep = (content['column_step'] as num).toInt();
    final offset = (content['offset'] as num).toInt();
    expect(size, inInclusiveRange(3, 4), reason: 'level ${level.number}');
    expect(symbols.length, size);
    expect(symbols.toSet().length, size);
    expect(gcd(rowStep, size), 1);
    expect(gcd(columnStep, size), 1);
    expect(grid.length, size);
    expect(grid.every((row) => row.length == size), isTrue);
    for (var row = 0; row < size; row++) {
      for (var column = 0; column < size; column++) {
        final expected = symbols[(row * rowStep + column * columnStep + offset) % size];
        if (row == missingRow && column == missingColumn) {
          expect(grid[row][column], isNull, reason: 'level ${level.number}');
        } else {
          expect(grid[row][column], expected, reason: 'level ${level.number}, cell $row/$column');
        }
      }
    }
    final answer = symbols[(missingRow * rowStep + missingColumn * columnStep + offset) % size];
    final options = List<String>.from(content['options'] as List);
    expect(options.length, greaterThanOrEqualTo(size + 1));
    expect(options.toSet().length, options.length);
    expect(options, contains(answer));
    expect(content['answer'], answer);
  }
  });

  test('focus world has 100 progressively harder, unique memory stages', () {
    final focusWorld = catalog.worlds.singleWhere((world) => world.slug == 'focus');
    expect(focusWorld.modeKey, 'focus');
    expect(focusWorld.levels.length, 100);
    final signatures = <String>{};
    for (final level in focusWorld.levels) {
      final content = level.content;
      expect(content['kind'], 'memory', reason: 'level ${level.number}');
      final pairs = List<String>.from(content['pairs'] as List);
      final expectedPairs = level.number <= 20 ? 3
          : level.number <= 40 ? 4
          : level.number <= 60 ? 5
          : level.number <= 80 ? 6 : 8;
      expect(pairs.length, expectedPairs, reason: 'level ${level.number}');
      expect(pairs.toSet().length, pairs.length, reason: 'level ${level.number}');
      expect(content['world_slug'], 'focus');
      expect((content['hints'] as List).length, 3);
      final signature = (pairs..sort()).join('|');
      expect(signatures.add(signature), isTrue, reason: 'duplicate set at ${level.number}');
    }
    expect(signatures.length, 100);
  });


  test('knowledge world has 100 unique, valid four-option questions', () {
    final knowledgeWorld = catalog.worlds.singleWhere((world) => world.slug == 'knowledge');
    expect(knowledgeWorld.modeKey, 'knowledge');
    expect(knowledgeWorld.levels.length, 100);
    final questionTexts = <String>{};
    final categoryCounts = <String, int>{};
    for (final level in knowledgeWorld.levels) {
      final content = level.content;
      expect(content['kind'], 'choice', reason: 'level ${level.number}');
      final question = content['question'] as String;
      expect(question.trim(), isNotEmpty);
      expect(questionTexts.add(question), isTrue, reason: 'duplicate question at ${level.number}');
      final options = List<String>.from(content['options'] as List);
      expect(options.length, 4, reason: 'level ${level.number}');
      expect(options.toSet().length, 4, reason: 'level ${level.number}');
      expect(options, contains(content['answer']), reason: 'level ${level.number}');
      expect(content['explanation_ar'], isA<String>());
      expect((content['hints'] as List).length, 3);
      expect(content['world_slug'], 'knowledge');
      final category = content['category_ar'] as String;
      categoryCounts.update(category, (count) => count + 1, ifAbsent: () => 1);
    }
    expect(categoryCounts.length, 10);
    expect(categoryCounts.values.every((count) => count == 10), isTrue);
  });


  test('vocabulary world has 100 unique, valid scrambled-word stages', () {
    final vocabulary = catalog.worlds.singleWhere((world) => world.slug == 'vocabulary');
    expect(vocabulary.modeKey, 'vocabulary');
    expect(vocabulary.levels.length, 100);
    final answers = <String>{};
    final categories = <String, int>{};
    for (final level in vocabulary.levels) {
      final content = level.content;
      expect(content['kind'], 'word', reason: 'level ${level.number}');
      final answer = content['answer'] as String;
      expect(answer.runes.length, inInclusiveRange(3, 8), reason: 'level ${level.number}');
      expect(answers.add(answer), isTrue, reason: 'duplicate answer at ${level.number}');
      final letters = List<String>.from(content['letters'] as List);
      expect(letters.length, answer.runes.length, reason: 'level ${level.number}');
      expect(letters.every((letter) => letter.runes.length == 1), isTrue, reason: 'level ${level.number}');
      final sortedLetters = [...letters]..sort();
      final sortedAnswer = answer.split('')..sort();
      expect(sortedLetters, sortedAnswer, reason: 'level ${level.number}');
      expect((content['clue_ar'] as String).trim(), isNotEmpty);
      expect((content['emoji'] as String).trim(), isNotEmpty);
      expect((content['hints'] as List).length, 3);
      expect(content['world_slug'], 'vocabulary');
      final category = content['category_ar'] as String;
      categories.update(category, (count) => count + 1, ifAbsent: () => 1);
    }
    expect(categories.length, 10);
    expect(categories.values.every((count) => count == 10), isTrue);
  });

  test('maze, classification and adventure worlds use supported engines and contain one hundred levels each', () {
  final maze = catalog.worlds.firstWhere((world) => world.slug == 'maze');
  final classification = catalog.worlds.firstWhere((world) => world.slug == 'classification');
  final adventure = catalog.worlds.firstWhere((world) => world.slug == 'adventure');
  expect(maze.levels.length, 100);
  expect(maze.modeKey, 'maze');
  expect(maze.levels.every((level) => level.content['kind'] == 'maze'), isTrue);
  expect(classification.levels.length, 100);
  expect(classification.levels.every((level) => level.content['kind'] == 'matching'), isTrue);
  expect(adventure.levels.length, 100);
  expect(adventure.levels.every((level) => level.content['kind'] == 'ordering'), isTrue);
  expect(classification.levels.every((level) => (level.content['pairs'] as List).length >= 3), isTrue);
  expect(adventure.levels.every((level) => (level.content['answer'] as List).length == (level.content['items'] as List).length), isTrue);
});



test('all maze stages have connected, bounded paths and stable world metadata', () {
  final maze = catalog.worlds.firstWhere((world) => world.slug == 'maze');
  expect(maze.modeKey, 'maze');
  expect(maze.levels.length, 100);
  for (final level in maze.levels) {
    final content = level.content;
    final size = (content['grid_size'] as num).toInt();
    final total = size * size;
    final start = (content['start_cell'] as num).toInt();
    final goal = (content['goal_cell'] as num).toInt();
    final blocked = (content['blocked_edges'] as List)
        .map((edge) => List<int>.from(edge as List))
        .toList();
    final solution = List<int>.from(content['solution'] as List);
    expect(size, inInclusiveRange(5, 9), reason: 'maze ${level.number}');
    final expectedDifficulty = level.number <= 20
        ? 'easy'
        : level.number <= 40
            ? 'medium'
            : level.number <= 60
                ? 'hard'
                : level.number <= 80
                    ? 'expert'
                    : 'master';
    expect(level.difficulty, expectedDifficulty, reason: 'maze ${level.number} difficulty');
    expect(start, 0);
    expect(goal, total - 1);
    expect(blocked.isNotEmpty, isTrue);
    final edgeKeys = <String>{};
    for (final edge in blocked) {
      expect(edge.length, 2);
      expect(edge.every((cell) => cell >= 0 && cell < total), isTrue);
      final a = edge[0], b = edge[1];
      final adjacent = ((a ~/ size) - (b ~/ size)).abs() + ((a % size) - (b % size)).abs();
      expect(adjacent, 1, reason: 'maze ${level.number} has a non-adjacent wall');
      final key = a < b ? '$a-$b' : '$b-$a';
      expect(edgeKeys.add(key), isTrue, reason: 'maze ${level.number} has duplicate walls');
    }
    expect(solution.length, greaterThan(1));
    expect(solution.first, start);
    expect(solution.last, goal);
    expect(solution.toSet().length, solution.length, reason: 'maze ${level.number} path revisits cells');
    final blockedKeys = edgeKeys;
    for (var index = 1; index < solution.length; index++) {
      final a = solution[index - 1], b = solution[index];
      final adjacent = ((a ~/ size) - (b ~/ size)).abs() + ((a % size) - (b % size)).abs();
      expect(adjacent, 1, reason: 'maze ${level.number} path jumps cells');
      final key = a < b ? '$a-$b' : '$b-$a';
      expect(blockedKeys.contains(key), isFalse, reason: 'maze ${level.number} path crosses a wall');
    }
    expect(content['world_slug'], 'maze');
    expect(content['level_number'], level.number);
    expect((content['hints'] as List).length, 3);
  }
});

test('every world has exactly one hundred stages and world identity keys are unique', () {
  final slugs = catalog.worlds.map((world) => world.slug).toSet();
  final modeKeys = catalog.worlds.map((world) => world.modeKey).toSet();
  expect(slugs.length, 10);
  expect(modeKeys.length, 10);
  for (final world in catalog.worlds) {
    expect(world.levels.length, 100, reason: world.slug);
    expect(world.levels.map((level) => level.id).toSet().length, 100, reason: world.slug);
  }
});
}
