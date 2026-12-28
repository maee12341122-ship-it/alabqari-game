import 'package:flutter_test/flutter_test.dart';
import 'package:alabqari/core/local_game_database.dart';
import 'package:alabqari/core/local_progress_store.dart';
import 'package:alabqari/core/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalProgressStore store;

  setUp(() async {
    await LocalGameDatabase.installInMemoryForTest();
    store = LocalProgressStore();
    await store.setActivePlayerId(null);
  });

  test('guest session survives account linking with puzzle state and challenge context', () async {
    final started = DateTime.now().toUtc().subtract(const Duration(minutes: 2));
    await store.saveGameSession(
      levelId: 'level-5',
      contentVersion: 3,
      startedAt: started,
      hintStage: 1,
      engineState: {'tiles': [1, 0, 3, 2], 'moves': 7},
      friendChallengeId: 'challenge-1',
    );

    expect(await store.activeLevelId(), 'level-5');
    await store.setActivePlayerId('account-player');
    expect(await store.activeLevelId(), 'level-5');

    final restored = await store.gameSessionFor(levelId: 'level-5');
    expect(restored?['content_version'], 3);
    expect(restored?['hint_stage'], 1);
    expect((restored?['engine_state'] as Map)['moves'], 7);
    expect(restored?['friend_challenge_id'], 'challenge-1');
  });

  test('offline attempt outbox is idempotent and isolated by authenticated owner', () async {
    final row = <String, dynamic>{
      'request_id': 'request-1',
      'owner_user_id': 'user-a',
      'level_id': 'level-1',
      'content_version': 1,
      'elapsed_seconds': 60,
      'answers': {'answer': 'yes'},
      'status': 'pending',
    };
    await store.enqueueOfflineAttempt(row);
    await store.enqueueOfflineAttempt(row);

    expect(await store.pendingOfflineAttempts(userId: 'user-a'), hasLength(1));
    expect(await store.pendingOfflineAttempts(userId: 'user-b'), isEmpty);

    await store.markOfflineAttemptSynced('request-1');
    expect(await store.pendingOfflineAttempts(userId: 'user-a'), isEmpty);
  });

  test('completed stage updates local progress and wallet without any cloud client', () async {
    const level = GameLevel(
      id: 'offline-level',
      number: 1,
      title: 'مرحلة محلية',
      difficulty: 'easy',
      content: {'kind': 'choice'},
      contentVersion: 1,
    );
    final result = await store.recordResult(
      level: level,
      score: 700,
      stars: 2,
      awardLocalCurrency: true,
    );

    final progress = await store.progressFor(level.id);
    final wallet = await store.wallet();
    expect(progress?.completed, isTrue);
    expect(progress?.bestScore, 700);
    expect(result['coins_earned'], greaterThan(0));
    expect(wallet['coins'], greaterThan(0));
    expect(await store.hasPendingSync(), isTrue);
  });
}
