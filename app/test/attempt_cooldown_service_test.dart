import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/attempt_cooldown_service.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('two failed actions start a 30-second level cooldown', () async {
    final service = AttemptCooldownService.instance;

    final first = await service.registerMistake(
      playerId: 'guest',
      levelId: 'level-1',
    );
    expect(first, 0);

    final second = await service.registerMistake(
      playerId: 'guest',
      levelId: 'level-1',
    );
    expect(second, 30);

    final remaining = await service.remainingSeconds(
      playerId: 'guest',
      levelId: 'level-1',
    );
    expect(remaining, inInclusiveRange(1, 30));
  });

  test('cooldown state is isolated by player and level', () async {
    final service = AttemptCooldownService.instance;
    await service.registerMistake(playerId: 'player-a', levelId: 'level-1');
    await service.registerMistake(playerId: 'player-a', levelId: 'level-1');

    expect(
      await service.remainingSeconds(playerId: 'player-b', levelId: 'level-1'),
      0,
    );
    expect(
      await service.remainingSeconds(playerId: 'player-a', levelId: 'level-2'),
      0,
    );
  });
}
