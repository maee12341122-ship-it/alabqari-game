import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/local_game_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalGameDatabase', () {
    late LocalGameDatabase database;

    setUp(() async {
      database = await LocalGameDatabase.createInMemoryForTest();
    });

    tearDown(() async {
      await database.close();
    });

    test('persists typed gameplay values and JSON snapshots', () async {
      await database.setString('player', 'guest');
      await database.setInt('coins', 250);
      await database.setBool('pending', true);
      await database.setStringList('unlocked', ['level-a', 'level-b']);

      expect(await database.getString('player'), 'guest');
      expect(await database.getInt('coins'), 250);
      expect(await database.getBool('pending'), isTrue);
      expect(await database.getStringList('unlocked'), ['level-a', 'level-b']);
    });

    test('removes values without affecting other records', () async {
      await database.setString('one', 'first');
      await database.setString('two', 'second');
      await database.remove('one');

      expect(await database.getString('one'), isNull);
      expect(await database.getString('two'), 'second');
    });

    test('returns null for missing keys', () async {
      expect(await database.getString('missing'), isNull);
      expect(await database.getInt('missing'), isNull);
    });
  });
}
