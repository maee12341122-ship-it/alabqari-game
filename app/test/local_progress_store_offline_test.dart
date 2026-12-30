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

  test('guest display name is stored locally', () async {
    await store.setDisplayName('العبقري الصغير');
    expect(await store.displayName(), 'العبقري الصغير');
  });

  test('guest name and mission progress survive account linking', () async {
    await store.setDisplayName('لاعب الضيف');
    const level = GameLevel(
      id: 'guest-mission-level',
      number: 1,
      title: 'مرحلة الضيف',
      difficulty: 'easy',
      content: {'kind': 'choice'},
    );
    await store.recordResult(level: level, score: 500, stars: 1);
    await store.setActivePlayerId('linked-player');
    expect(await store.displayName(), 'لاعب الضيف');
    final tasks = await store.localTaskSnapshot();
    expect(tasks.firstWhere((row) => row['task_key'] == 'daily_3_levels')['progressCount'], 1);
  });

  test('offline task rewards are local, period-scoped, and claimed once', () async {
    for (var index = 0; index < 3; index++) {
      final level = GameLevel(id: 'task-level-$index', number: index + 1, title: 'مرحلة $index', difficulty: 'easy', content: const {'kind': 'choice'});
      await store.recordResult(level: level, score: 500, stars: 1);
    }
    final tasks = await store.localTaskSnapshot();
    final task = tasks.firstWhere((row) => row['task_key'] == 'daily_3_levels');
    expect(task['progressCount'], 3);
    expect(task['completed'], isTrue);
    expect(await store.claimLocalTask(task), isTrue);
    expect(await store.claimLocalTask(task), isFalse);
    final updated = await store.localTaskSnapshot();
    expect(updated.firstWhere((row) => row['task_key'] == 'daily_3_levels')['claimed'], isTrue);
  });

  test('companion progression refreshes when a player earns XP', () async {
    final before = LocalProgressStore.mascotProgressRevision.value;
    const level = GameLevel(
      id: 'companion-xp-level',
      number: 2,
      title: 'مرحلة الرفيق',
      difficulty: 'easy',
      content: {'kind': 'choice'},
    );

    await store.recordResult(level: level, score: 600, stars: 2);

    expect(LocalProgressStore.mascotProgressRevision.value, before + 1);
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
  test('deleting an account purges only its local cache and preserves guest progress', () async {
    const guestLevel = GameLevel(id: 'guest-level', number: 1, title: 'ضيف', difficulty: 'easy', content: {'kind': 'choice'});
    const accountLevel = GameLevel(id: 'account-level', number: 2, title: 'حساب', difficulty: 'easy', content: {'kind': 'choice'});
    await store.setDisplayName('لاعب الضيف');
    await store.recordResult(level: guestLevel, score: 250, stars: 1);
    await store.setActivePlayerId('account-player');
    await store.setDisplayName('صاحب الحساب');
    await store.recordResult(level: accountLevel, score: 900, stars: 3);
    await store.saveGameSession(levelId: accountLevel.id, contentVersion: 1, startedAt: DateTime.now());
    final localDb = LocalGameKeyValueStore.instance;
    await localDb.setBool('alabqari.local_task_claim.v1.account-player.daily_3_levels.2026-12-30', true);
    await localDb.setString('alabqari.hints.v1.account-player.wallet', '{"hearts":2}');
    await localDb.setString('alabqari.attempt_guard.v1.account-player.account-level', '{"mistakes":1}');
    await localDb.setString('alabqari.active_mascot.v1.account-player', 'ocean_owl');
    await localDb.setString('alabqari.attempt_guard_outbox.v1',
      '[{"request_id":"account-failure","player_id":"account-player"},{"request_id":"guest-failure","player_id":"guest"}]');
    await store.enqueueOfflineAttempt({
      'request_id': 'account-request',
      'owner_user_id': 'user-a',
      'level_id': accountLevel.id,
      'content_version': 1,
      'elapsed_seconds': 60,
      'answers': const {'answer': 'ok'},
      'status': 'pending',
    });

    await store.clearAccountLocalData(
      userId: 'user-a',
      playerId: 'account-player',
      levelIds: [accountLevel.id],
    );
    // Account-scoped name is removed; guest identity remains untouched.
    final localDb = LocalGameKeyValueStore.instance;
    expect(await localDb.getString('alabqari.display_name.v1.account-player'), isNull);
    expect(await localDb.getString('alabqari.display_name.v1.guest'), 'لاعب الضيف');

    // Re-activating the same player follows the guest-linking policy and
    // carries the guest name into the now-empty account profile.
    await store.setActivePlayerId('account-player');
    expect(await store.progressFor(accountLevel.id), isNull);
    expect(await store.displayName(), 'لاعب الضيف');
    expect(await store.gameSessionFor(levelId: accountLevel.id), isNull);
    expect(await store.pendingOfflineAttempts(userId: 'user-a'), isEmpty);
    expect(await localDb.getBool('alabqari.local_task_claim.v1.account-player.daily_3_levels.2026-12-30'), isNull);
    expect(await localDb.getString('alabqari.hints.v1.account-player.wallet'), isNull);
    expect(await localDb.getString('alabqari.attempt_guard.v1.account-player.account-level'), isNull);
    expect(await localDb.getString('alabqari.active_mascot.v1.account-player'), isNull);
    expect(await localDb.getString('alabqari.attempt_guard_outbox.v1'),
        '[{"request_id":"guest-failure","player_id":"guest"}]');

    await store.setActivePlayerId(null);
    expect((await store.progressFor(guestLevel.id))?.completed, isTrue);
    expect(await store.displayName(), 'لاعب الضيف');
  });
}
