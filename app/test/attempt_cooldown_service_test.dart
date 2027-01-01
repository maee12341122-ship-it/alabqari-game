import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/attempt_cooldown_service.dart';
import 'package:alabqari/core/local_game_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await LocalGameDatabase.installInMemoryForTest();
    // ignore: avoid_print
    print('[attempt-cooldown] in-memory database ready');
  });

  group('Attempt cooldown service', () {
    test('two failed actions start a 10-second level cooldown', () async {
    final service = AttemptCooldownService.instance;

    // ignore: avoid_print
    print('[attempt-cooldown] first register start');
    final first = await service.registerMistake(
      playerId: 'guest',
      levelId: 'level-1',
    );
    // ignore: avoid_print
    print('[attempt-cooldown] first register complete');
    expect(first, 0);

    final second = await service.registerMistake(
      playerId: 'guest',
      levelId: 'level-1',
    );
    // ignore: avoid_print
    print('[attempt-cooldown] second register complete');
    expect(second, 10);

    final remaining = await service.remainingSeconds(
      playerId: 'guest',
      levelId: 'level-1',
    );
    expect(remaining, inInclusiveRange(1, 10));
    }, timeout: const Timeout(Duration(minutes: 2)));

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
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('successful local completion resets the mistake counter for that level', () async {
    final service = AttemptCooldownService.instance;
    await service.registerMistake(playerId: 'player-a', levelId: 'level-reset');
    await service.reset(playerId: 'player-a', levelId: 'level-reset');

    expect(
      await service.registerMistake(playerId: 'player-a', levelId: 'level-reset'),
      0,
    );
    }, timeout: const Timeout(Duration(minutes: 2)));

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
    expect(second.remainingSeconds, 10);
    expect(second.requestId, isNot(first.requestId));
  
    final blocked = await service.registerMistakeWithReceipt(
      playerId: 'player-a',
      levelId: 'level-queue',
    );
    expect(blocked.remainingSeconds, inInclusiveRange(1, 10));
    expect(blocked.requestId, isNull);
  
    var pending = await service.pendingEventsFor('player-a');
    expect(pending, hasLength(2));
    expect(pending.first['status'], 'pending');
    expect(pending.first['attempts'], 0);
  
    await service.markEventRetry(first.requestId!);
    final historyAfterRetry = await service.eventsFor('player-a');
    final retried = historyAfterRetry.firstWhere((row) => row['request_id'] == first.requestId);
    expect(retried['attempts'], 1);
    expect(retried['last_attempt_at'], isNotNull);
    expect(
      DateTime.parse(retried['next_attempt_at'] as String)
          .isAfter(DateTime.now().toUtc()),
      isTrue,
    );

    // The retry remains pending but is not eligible until its backoff elapses.
    pending = await service.pendingEventsFor('player-a');
    expect(pending, hasLength(1));
    expect(pending.single['request_id'], second.requestId);

    await service.markEventSynced(first.requestId!);
    final historyAfterSync = await service.eventsFor('player-a');
    expect(historyAfterSync.firstWhere((row) => row['request_id'] == first.requestId)['status'], 'synced');
    pending = await service.pendingEventsFor('player-a');
    expect(pending, hasLength(1));
    expect(pending.single['request_id'], second.requestId);

    await service.markEventFailed(second.requestId!, reason: 'http_422');
    final failed = await service.eventsFor('player-a');
    expect(failed.firstWhere((row) => row['request_id'] == second.requestId)['status'], 'failed');
    expect(await service.pendingEventsFor('player-a'), isEmpty);
    await service.retryFailedEvent(second.requestId!);
    final resetRetry = await service.eventsFor('player-a');
    expect(resetRetry.firstWhere((row) => row['request_id'] == second.requestId)['status'], 'pending');
      }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
