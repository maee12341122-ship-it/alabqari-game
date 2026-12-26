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

  test('successful local completion resets the mistake counter for that level', () async {
    final service = AttemptCooldownService.instance;
    await service.registerMistake(playerId: 'player-a', levelId: 'level-reset');
    await service.reset(playerId: 'player-a', levelId: 'level-reset');

    expect(
      await service.registerMistake(playerId: 'player-a', levelId: 'level-reset'),
      0,
    );
  });

  test('offline failed answers are queued once with stable request IDs until acknowledged', () async {
    final service = AttemptCooldownService.instance;
  
    final first = await service.registerMistakeWithReceipt(
      playerId: 'player-a',
      levelId: 'level-queue',
    );
    expect(first.remainingSeconds, 0);
    expect(first.requestId, matches(RegExp(r'^[0-9a-f-]{36}$')));
    expect(first.occurredAt, isNotNull);
  
    final second = await service.registerMistakeWithReceipt(
      playerId: 'player-a',
      levelId: 'level-queue',
    );
    expect(second.remainingSeconds, 30);
    expect(second.requestId, isNot(first.requestId));
  
    final blocked = await service.registerMistakeWithReceipt(
      playerId: 'player-a',
      levelId: 'level-queue',
    );
    expect(blocked.remainingSeconds, inInclusiveRange(1, 30));
    expect(blocked.requestId, isNull);
  
    var pending = await service.pendingEventsFor('player-a');
    expect(pending, hasLength(2));
    expect(pending.first['status'], 'pending');
    expect(pending.first['attempts'], 0);
  
    await service.markEventRetry(first.requestId!);
    pending = await service.pendingEventsFor('player-a');
    expect(pending.first['attempts'], 1);
    expect(pending.first['last_attempt_at'], isNotNull);
  
    await service.markEventSynced(first.requestId!);
    pending = await service.pendingEventsFor('player-a');
    expect(pending, hasLength(1));
    expect(pending.single['request_id'], second.requestId);
  });
}
