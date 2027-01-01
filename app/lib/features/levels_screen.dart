import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/api_client.dart';
import '../core/app_settings.dart';
import '../core/app_config.dart';
import '../core/attempt_cooldown_service.dart';
import '../core/local_progress_store.dart';
import '../core/local_game_database.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../game_engine/abqari_ambient_game.dart';
import 'hint_assistant.dart';
import 'replacement_puzzle_panels.dart';
import 'uqi_game_screen.dart';
import '../widgets/game_mode_tutorial.dart';

Set<String> _hintEliminatedKeys(
  Iterable<String> optionKeys,
  String correctKey,
  int hintStage,
) {
  if (hintStage <= 0) return <String>{};
  final wrong = optionKeys.where((key) => key != correctKey).toList();
  final count = min(hintStage, wrong.length);
  return wrong.take(count).toSet();
}

class WorldLevelsScreen extends StatefulWidget {
  const WorldLevelsScreen({super.key, required this.world, this.friendChallengeId});
  final GameWorld world;
  final String? friendChallengeId;

  @override
  State<WorldLevelsScreen> createState() => _WorldLevelsScreenState();
}

class _WorldLevelsScreenState extends State<WorldLevelsScreen> with RouteAware {
  final _store = LocalProgressStore();
  Future<Map<String, LevelProgress>>? _progressFuture;

  PageRoute<dynamic>? _subscribedRoute;

  @override
  void initState() {
    super.initState();
    _progressFuture = _store.allProgress();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        appRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    unawaited(_refresh());
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _progressFuture = _store.allProgress());
    await _progressFuture;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () { Navigator.of(context).pop(); }), title: Text(widget.world.title)),
        body: FutureBuilder<Map<String, LevelProgress>>(
          future: _progressFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final progress = snapshot.data!;
            final completed = widget.world.levels.where((level) => progress[level.id]?.completed == true && progress[level.id]?.contentVersion == level.contentVersion).length;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (widget.friendChallengeId != null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                      sliver: SliverToBoxAdapter(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: const Color(0xFFE6F7F4), borderRadius: BorderRadius.circular(16), border: Border.all(color: AbqariColors.turquoise)),
                          child: const Row(children: [
                            Icon(Icons.groups_rounded, color: AbqariColors.turquoise),
                            SizedBox(width: 10),
                            Expanded(child: Text('تحدي صديق: يمكنك اختيار أي مرحلة في هذا العالم. أكمل جميع المراحل لاحتساب النتيجة.', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w700, height: 1.4))),
                          ]),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: AbqariColors.navy, borderRadius: BorderRadius.circular(22)),
                        child: Row(children: [
                          const Icon(Icons.flag_circle_rounded, color: AbqariColors.gold, size: 38),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${widget.world.title} • ${widget.world.levels.length} مرحلة', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                            const SizedBox(height: 5),
                            Text('أنجزت $completed من ${widget.world.levels.length}', style: const TextStyle(color: Colors.white70)),
                          ])),
                          Text('${(completed / widget.world.levels.length * 100).round()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                        ]),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 30),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final level = widget.world.levels[index];
                        final previous = index == 0 ? null : progress[widget.world.levels[index - 1].id];
                        final result = progress[level.id];
                        final currentVersionResult = result?.contentVersion == level.contentVersion;
                        final isCompleted = currentVersionResult && result?.completed == true;
                        // After a catalog reorder, completed stages remain
                        // replayable by their stable UUID even if their new
                        // preceding stage has not yet been completed.
                        final unlocked = widget.friendChallengeId != null ||
                            index == 0 || previous?.completed == true || isCompleted;
                        return _LevelTile(
                          number: level.number,
                          unlocked: unlocked,
                          completed: isCompleted,
                          stars: currentVersionResult ? (result?.bestStars ?? 0) : 0,
                          onTap: unlocked
                              ? () async {
                                  await Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => level.content['kind'] == 'uqi'
                                        ? UqiGameScreen(level: level)
                                        : GameScreen(
                                            level: level,
                                            worldLevels: widget.world.levels,
                                            friendChallengeId: widget.friendChallengeId,
                                          ),
                                  ));
                                  await _refresh();
                                }
                              : null,
                        );
                      }, childCount: widget.world.levels.length),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 88,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.82,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.number, required this.unlocked, required this.completed, required this.stars, required this.onTap});
  final int number;
  final bool unlocked;
  final bool completed;
  final int stars;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              color: !unlocked ? const Color(0xFFE9ECF3) : (completed ? const Color(0xFFE7F5EE) : Colors.white),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: completed ? const Color(0xFFB9E5CD) : AbqariColors.border),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(!unlocked ? Icons.lock_rounded : (completed ? Icons.check_circle_rounded : Icons.play_circle_fill_rounded), color: !unlocked ? AbqariColors.muted : (completed ? AbqariColors.green : AbqariColors.purple), size: 21),
              const SizedBox(height: 5),
              Text(number.toString(), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: unlocked ? AbqariColors.navy : AbqariColors.muted)),
              const SizedBox(height: 2),
              Text(completed ? (List<String>.filled(stars, '★').join() + List<String>.filled(3 - stars, '☆').join()) : ' ', style: const TextStyle(color: Color(0xFFE3A52D), fontSize: 10, height: 1.1)),
            ]),
          ),
        ),
      );
}

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.level,
    this.worldLevels = const <GameLevel>[],
    this.friendChallengeId,
    this.dailyChallengeId,
    this.tournamentRoundId,
    this.onSessionReady,
  });

  final GameLevel level;
  final List<GameLevel> worldLevels;
  final String? friendChallengeId;
  final String? dailyChallengeId;
  final String? tournamentRoundId;

  /// Optional lifecycle signal for deterministic widget tests.
  final VoidCallback? onSessionReady;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  final _store = LocalProgressStore();
  final _api = ApiClient();
  DateTime _startedAt = DateTime.now();
  bool _finished = false;
  bool _backgroundSubmissionStarted = false;
  bool _apiClosed = false;
  int _hintStage = 0;
  int _cooldownRemaining = 0;
  Timer? _cooldownTicker;
  Timer? _failureSyncTimer;
  late Future<void> _activeLevelSave;
  Map<String, dynamic> _sessionEngineState = <String, dynamic>{};
  Timer? _sessionSaveTimer;
  bool _sessionReady = false;
  bool _tutorialOpening = false;

  void _applyHintStage(int stage) {
    if (!mounted || stage <= _hintStage) return;
    setState(() => _hintStage = stage.clamp(0, 1).toInt());
    unawaited(_persistGameSession());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activeLevelSave = _restoreGameSession();
    unawaited(_loadLocalCooldown());
    _failureSyncTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      unawaited(_retryQueuedFailureEvents());
    });
    _sessionSaveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      unawaited(_persistGameSession());
    });
  }

  Future<void> _restoreGameSession() async {
    debugPrint('[cold-resume] GameScreen restore: started for ${widget.level.id}');
    try {
      final saved = await _store.gameSessionFor(levelId: widget.level.id);
      debugPrint('[cold-resume] GameScreen restore: session read (${saved == null ? 'none' : 'found'})');
      if (saved != null &&
          (saved['content_version'] as num?)?.toInt() == widget.level.contentVersion) {
        final started = DateTime.tryParse(saved['started_at']?.toString() ?? '');
        if (started != null && !started.isAfter(DateTime.now())) {
          _startedAt = started;
        }
        _hintStage = ((saved['hint_stage'] as num?)?.toInt() ?? 0).clamp(0, 1);
        if (saved['engine_state'] is Map) {
          _sessionEngineState = Map<String, dynamic>.from(saved['engine_state'] as Map);
        }
      } else {
        await _store.clearGameSession(levelId: widget.level.id);
      }
      debugPrint('[cold-resume] GameScreen restore: saving initial session');
      await _store.saveGameSession(
        levelId: widget.level.id,
        contentVersion: widget.level.contentVersion,
        startedAt: _startedAt,
        hintStage: _hintStage,
        engineState: _sessionEngineState,
        friendChallengeId: widget.friendChallengeId,
        dailyChallengeId: widget.dailyChallengeId,
        tournamentRoundId: widget.tournamentRoundId,
      );
      debugPrint('[cold-resume] GameScreen restore: initial session saved');
    } catch (error) {
      debugPrint('[cold-resume] GameScreen restore: failed: $error');
      // A damaged/unavailable local draft must not trap the player on a spinner.
      // The puzzle remains playable, and future checkpoints keep retrying storage.
      debugPrint('Could not restore local game session: $error');
    } finally {
      if (mounted) {
        debugPrint('[cold-resume] GameScreen restore: marking session ready');
        setState(() => _sessionReady = true);
        widget.onSessionReady?.call();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_showModeTutorial());
        });
      }
    }
  }

  Future<void> _showModeTutorial({bool force = false}) async {
    if (!mounted || _tutorialOpening) return;
    _tutorialOpening = true;
    try {
      final kind = widget.level.content['kind'] as String? ?? 'choice';
      final playerScope = await _store.activePlayerId() ?? 'guest';
      final storageKey = GameModeTutorial.storageKey(
        playerScope: playerScope,
        kind: kind,
      );
      final database = LocalGameKeyValueStore.instance;
      if (!force && await database.getBool(storageKey) == true) return;
      if (!mounted) return;
      await GameModeTutorial.show(context, kind: kind);
      if (!force) await database.setBool(storageKey, true);
    } catch (error) {
      debugPrint('Game mode tutorial could not be displayed: $error');
    } finally {
      _tutorialOpening = false;
    }
  }

  Future<void> _persistGameSession() async {
    if (!mounted || _finished || !_sessionReady) return;
    try {
      await _store.saveGameSession(
        levelId: widget.level.id,
        contentVersion: widget.level.contentVersion,
        startedAt: _startedAt,
        hintStage: _hintStage,
        engineState: _sessionEngineState,
        friendChallengeId: widget.friendChallengeId,
        dailyChallengeId: widget.dailyChallengeId,
        tournamentRoundId: widget.tournamentRoundId,
      );
    } catch (_) {
      // Local game input remains playable if storage temporarily fails.
    }
  }

  void _saveJigsawBoard(Map<String, dynamic> state) {
    _sessionEngineState = Map<String, dynamic>.from(state);
    unawaited(_persistGameSession());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_persistGameSession());
    }
  }

  Future<void> _loadLocalCooldown() async {
    if (widget.level.content['kind'] == 'code_breaker') return;
    final playerId = await _store.activePlayerId() ?? 'guest';
    final remaining = await AttemptCooldownService.instance.remainingSeconds(
      playerId: playerId,
      levelId: widget.level.id,
    );
    if (mounted && remaining > 0) _showCooldown(remaining);
  }

  void _showCooldown(int seconds) {
    if (!mounted) return;
    _cooldownTicker?.cancel();
    setState(() => _cooldownRemaining = seconds.clamp(0, 30).toInt());
    if (_cooldownRemaining <= 0) return;
    _cooldownTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = _cooldownRemaining - 1;
      setState(() => _cooldownRemaining = next < 0 ? 0 : next);
      if (next <= 0) timer.cancel();
    });
  }

  Future<void> _registerWrongAnswer() async {
    if (_finished || _cooldownRemaining > 0) return;
    try {
      final playerId = await _store.activePlayerId() ?? 'guest';
      final receipt = await AttemptCooldownService.instance.registerMistakeWithReceipt(
        playerId: playerId,
        levelId: widget.level.id,
      );
      if (receipt.remainingSeconds > 0) _showCooldown(receipt.remainingSeconds);
      final requestId = receipt.requestId;
      if (requestId == null || playerId == 'guest' || !AppConfig.apiConfigured || !AppConfig.supabaseConfigured) {
        return;
      }
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      if (token == null) return;
      // Local lock is immediate. Server reconciliation is deliberately
      // background work so an answer never waits on network latency.
      unawaited(_sendFailedAttempt(
        accessToken: token,
        requestId: requestId,
        playerId: playerId,
        occurredAt: receipt.occurredAt ?? DateTime.now().toUtc().toIso8601String(),
      ));
    } catch (_) {
      // The puzzle remains playable; any durable event already written stays queued.
    }
  }

  Future<void> _sendFailedAttempt({
    required String accessToken,
    required String requestId,
    required String playerId,
    required String occurredAt,
  }) async {
    try {
      final response = await _api.registerFailedAttempt(
        accessToken: accessToken,
        requestId: requestId,
        playerId: playerId,
        levelId: widget.level.id,
        occurredAt: occurredAt,
      );
      await AttemptCooldownService.instance.markEventSynced(requestId);
      final seconds = (response['cooldown_seconds'] as num?)?.toInt() ?? 0;
      if (seconds > _cooldownRemaining && mounted) _showCooldown(seconds);
    } catch (_) {
      await AttemptCooldownService.instance.markEventRetry(requestId);
    }
  }


  Future<void> _retryQueuedFailureEvents() async {
    if (!mounted || _finished || !AppConfig.apiConfigured || !AppConfig.supabaseConfigured) return;
    try {
      final playerId = await _store.activePlayerId();
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      if (playerId == null || token == null) return;
      final guard = AttemptCooldownService.instance;
      final pending = await guard.pendingEventsFor(playerId);
      for (final event in pending) {
        final requestId = event['request_id']?.toString();
        final levelId = event['level_id']?.toString();
        final occurredAt = event['created_at']?.toString();
        if (requestId == null || levelId == null || occurredAt == null) continue;
        try {
          final response = await _api.registerFailedAttempt(
            accessToken: token,
            requestId: requestId,
            playerId: playerId,
            levelId: levelId,
            occurredAt: occurredAt,
          );
          await guard.markEventSynced(requestId);
          if (levelId == widget.level.id) {
            final seconds = (response['cooldown_seconds'] as num?)?.toInt() ?? 0;
            if (seconds > _cooldownRemaining) _showCooldown(seconds);
          }
        } catch (_) {
          await guard.markEventRetry(requestId);
          break;
        }
      }
    } catch (_) {
      // Pending records are retried on the next foreground tick or HomeScreen sync.
    }
  }

  Future<void> _finish({required int score, required int stars, required Map<String, dynamic> answers}) async {
    if (_finished) return;
    _finished = true;
    _failureSyncTimer?.cancel();
    String? activePlayerId;
    var isCloudPlayer = false;
    try {
      activePlayerId = await _store.activePlayerId();
      if (AppConfig.supabaseConfigured && activePlayerId != null) {
        final auth = Supabase.instance.client.auth;
        isCloudPlayer = AppConfig.apiConfigured &&
            auth.currentUser != null &&
            auth.currentSession != null;
      }
    } catch (_) {
      // Cloud initialization or auth may be unavailable in guest/offline play.
      // Local completion must not depend on the Supabase client being ready.
      isCloudPlayer = false;
    }
    final displayedScore = score;
    final displayedStars = stars;
    final currentLevelIndex = widget.worldLevels.indexWhere((item) => item.id == widget.level.id);
    final GameLevel? nextLevel = currentLevelIndex >= 0 && currentLevelIndex + 1 < widget.worldLevels.length
        ? widget.worldLevels[currentLevelIndex + 1]
        : null;
    final requestId = _store.createOperationId();
    final elapsedSeconds = DateTime.now().difference(_startedAt).inSeconds.clamp(30, 7200).toInt();
    String? ownerUserId;
    try {
      if (AppConfig.supabaseConfigured) {
        ownerUserId = Supabase.instance.client.auth.currentUser?.id;
      }
    } catch (_) {}
    try {
      await _store.enqueueOfflineAttempt({
        'request_id': requestId,
        'owner_user_id': ownerUserId,
        'level_id': widget.level.id,
        'content_version': widget.level.contentVersion,
        'elapsed_seconds': elapsedSeconds,
        'answers': answers,
        'friend_challenge_id': widget.friendChallengeId,
        'daily_challenge_id': widget.dailyChallengeId,
        'tournament_round_id': widget.tournamentRoundId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'status': 'pending',
      });
    } catch (_) {
      // Progress and rewards must still be stored locally even if the sync queue
      // cannot be written; the local database remains the immediate source of truth.
    }
    final localReward = await _store.recordResult(
      level: widget.level,
      score: score,
      stars: stars,
      // The device wallet is the immediate playable balance. The idempotent
      // offline-attempt RPC replaces it with the authoritative cloud wallet.
      awardLocalCurrency: true,
    );
    try {
      await AttemptCooldownService.instance.reset(
        playerId: activePlayerId ?? 'guest',
        levelId: widget.level.id,
      );
    } catch (_) {
      // Cooldown cleanup must not prevent a locally saved result from advancing.
    }
    try {
      await _activeLevelSave;
      await _store.clearGameSession(levelId: widget.level.id);
      await _store.clearActiveLevel(expectedLevelId: widget.level.id);
    } catch (_) {
      // Result was already committed locally; cleanup can be retried next launch.
    }
    final displayedXpEarned = (localReward['xp_earned'] as num?)?.toInt() ?? 0;
    final displayedCoinsEarned = (localReward['coins_earned'] as num?)?.toInt() ?? 0;

    // The local result is durable before completion feedback appears. Cloud
    // verification and authoritative wallet refresh continue independently.
    if (isCloudPlayer) {
      _backgroundSubmissionStarted = true;
      unawaited(_submitRemoteResultWhenReady(
        score: score,
        stars: stars,
        answers: answers,
        requestId: requestId,
      ));
    }
    if (!mounted) return;
    // Haptic/audio feedback must never hold up the guest's local progression.
    unawaited(AppFeedback.success());
    if (!mounted) return;

    final starsText = List<String>.filled(displayedStars, '⭐').join() +
        List<String>.filled(3 - displayedStars, '☆').join();
    final destinationText = nextLevel != null
        ? 'جارٍ الانتقال إلى المرحلة ${nextLevel.number}...'
        : 'تم حفظ النتيجة. العودة إلى الصفحة السابقة...';
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 1200),
        behavior: SnackBarBehavior.floating,
        content: Text(
          'أحسنت! $starsText  ·  $displayedScore نقطة  ·  +$displayedXpEarned XP  ·  +$displayedCoinsEarned عملة\n$destinationText',
          textAlign: TextAlign.center,
        ),
      ),
    );

    // Results and rewards have already been saved locally. A guest never needs
    // an email or a cloud response to continue to the next stage.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    messenger?.hideCurrentSnackBar();
    if (nextLevel != null) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => nextLevel.content['kind'] == 'uqi'
            ? UqiGameScreen(level: nextLevel)
            : GameScreen(
                level: nextLevel,
                worldLevels: widget.worldLevels,
                friendChallengeId: widget.friendChallengeId,
                dailyChallengeId: widget.dailyChallengeId,
                tournamentRoundId: widget.tournamentRoundId,
              ),
      ));
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _submitRemoteResultWhenReady({
    required int score,
    required int stars,
    required Map<String, dynamic> answers,
    required String requestId,
  }) async {
    try {
      if (!AppConfig.supabaseConfigured || !AppConfig.apiConfigured) return;
      final client = Supabase.instance.client;
      final token = client.auth.currentSession?.accessToken;
      final playerId = await _store.activePlayerId();
      if (token == null || playerId == null) return;
      // Submit through the same idempotent RPC used by the offline outbox.
      // A background sync tick may race this request; both carry requestId,
      // so the database advisory lock and receipt ensure only one reward.
      final elapsedSeconds = DateTime.now()
          .difference(_startedAt)
          .inSeconds
          .clamp(30, 7200)
          .toInt();
      final response = await _api.submitOfflineAttempt(
        accessToken: token,
        requestId: requestId,
        playerId: playerId,
        levelId: widget.level.id,
        contentVersion: widget.level.contentVersion,
        elapsedSeconds: elapsedSeconds,
        answers: answers,
        friendChallengeId: widget.friendChallengeId,
        dailyChallengeId: widget.dailyChallengeId,
        tournamentRoundId: widget.tournamentRoundId,
      );
      final evaluation = response['evaluation'];
      if (evaluation is! Map || evaluation['accepted'] != true) {
        throw StateError('لم يقبل الخادم نتيجة المرحلة؛ بقي التقدم محلياً.');
      }
      await _store.markOfflineAttemptSynced(requestId);
      await _store.markLevelServerVerified(
        level: widget.level,
        score: (evaluation['score'] as num?)?.toInt() ?? score,
        stars: (evaluation['stars'] as num?)?.toInt() ?? stars,
      );
      final result = response['result'];
      if (result is Map) {
        await _store.setCloudWallet(
          coins: (result['coins_balance'] as num?)?.toInt() ?? 0,
          xp: (result['xp_balance'] as num?)?.toInt() ?? 0,
        );
      }
    } catch (_) {
      // Local completion remains available. The same idempotent request stays
      // in the outbox and is retried from HomeScreen when connectivity returns.
    } finally {
      _api.close();
      _apiClosed = true;
    }
  }

  int _starsByDuration(int seconds) => seconds <= 20 ? 3 : (seconds <= 45 ? 2 : 1);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionSaveTimer?.cancel();
    if (!_finished) unawaited(_persistGameSession());
    _cooldownTicker?.cancel();
    _failureSyncTimer?.cancel();
    if (!_backgroundSubmissionStarted && !_apiClosed) {
      _api.close();
      _apiClosed = true;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_sessionReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final content = widget.level.content;
    final kind = content['kind'] as String? ?? 'choice';
    final instruction = kind == 'code_breaker'
        ? 'رتّب قطع الصورة الأربع في أماكنها الصحيحة لتكتمل الصورة، ثم اضغط «تأكيد الصورة والمتابعة».'
        : content['instruction_ar'] as String? ?? 'أكمل التحدي.';
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(widget.level.title),
        actions: [
          IconButton(
            tooltip: 'شرح طريقة اللعب',
            onPressed: () => unawaited(_showModeTutorial(force: true)),
            icon: const Icon(Icons.help_outline_rounded),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Text(
                'مرحلة ${widget.level.number}',
                style: const TextStyle(
                  color: AbqariColors.muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
          children: [
            if (kind != 'code_breaker' && !AppSettingsController.instance.reduceMotion)
              SizedBox(
                height: 94,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: GameWidget(game: AbqariAmbientGame(seed: widget.level.number)),
                ),
              ),
            const SizedBox(height: 16),
            Text(instruction, textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            HintAssistant(
              levelId: widget.level.id,
              content: content,
              onHintApplied: _applyHintStage,
            ),
            const SizedBox(height: 14),
            const SizedBox(height: 20),
            if (kind == 'memory')
              MemoryGamePanel(
                key: ValueKey(widget.level.id),
                pairs: List<String>.from(content['pairs'] as List),
                hintStage: _hintStage,
                initialState: _sessionEngineState,
                onStateChanged: (state) { _sessionEngineState = state; unawaited(_persistGameSession()); },
                onMistake: _registerWrongAnswer,
                onComplete: (pairs, mistakes) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  final stars = mistakes == 0 && seconds <= 60 ? 3 : (mistakes <= 2 ? 2 : 1);
                  return _finish(score: max(100, pairs * 100 - mistakes * 25), stars: stars, answers: {'matchedPairs': pairs, 'mistakes': mistakes});
                },
              )
            else if (kind == 'word')
              WordGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                initialSelection: (_sessionEngineState['selected'] as List? ?? const []).whereType<num>().map((v) => v.toInt()).toList(),
                onDraftChanged: (selected) { _sessionEngineState = {'selected': selected}; unawaited(_persistGameSession()); },
                onMistake: _registerWrongAnswer,
                onComplete: (answer) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(score: 1000 - min(700, seconds * 5), stars: _starsByDuration(seconds), answers: {'answer': answer});
                },
              )
            else if (kind == 'sequence')
              SequenceGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                onMistake: _registerWrongAnswer,
                onComplete: (answer) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(score: 1000 - min(700, seconds * 5), stars: _starsByDuration(seconds), answers: {'answer': answer});
                },
              )
            else if (kind == 'ordering')
              OrderingGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                initialOrder: List<String>.from(_sessionEngineState['order'] as List? ?? const []),
                onDraftChanged: (order) { _sessionEngineState = {'order': order}; unawaited(_persistGameSession()); },
                onMistake: _registerWrongAnswer,
                onComplete: (order) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(score: 1000 - min(700, seconds * 5), stars: _starsByDuration(seconds), answers: {'order': order});
                },
              )
            else if (kind == 'arithmetic')
              ArithmeticGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                initialAnswer: _sessionEngineState['answer']?.toString() ?? '',
                onDraftChanged: (answer) { _sessionEngineState = {'answer': answer}; unawaited(_persistGameSession()); },
                onMistake: _registerWrongAnswer,
                onComplete: (answer) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(
                    score: 1000 - min(700, seconds * 5),
                    stars: _starsByDuration(seconds),
                    answers: {'answer': answer},
                  );
                },
              )
            else if (kind == 'matching')
              MatchingGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                initialMatches: Map<String, String>.from(_sessionEngineState['matches'] as Map? ?? const {}),
                initialSelectedLeft: _sessionEngineState['selected_left']?.toString(),
                initialMistakes: (_sessionEngineState['mistakes'] as num?)?.toInt() ?? 0,
                onDraftChanged: (state) { _sessionEngineState = state; unawaited(_persistGameSession()); },
                onMistake: _registerWrongAnswer,
                onComplete: (matches, mistakes) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  final pairs = matches.length;
                  final stars = mistakes == 0 && seconds <= 75 ? 3 : (mistakes <= 2 ? 2 : 1);
                  return _finish(
                    score: max(100, pairs * 200 - mistakes * 30),
                    stars: stars,
                    answers: {'matches': matches, 'mistakes': mistakes},
                  );
                },
              )
            else if (kind == 'deduction')
              DeductionGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                onMistake: _registerWrongAnswer,
                onComplete: (answer) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(
                    score: 1000 - min(700, seconds * 5),
                    stars: _starsByDuration(seconds),
                    answers: {'answer': answer},
                  );
                },
              )
            else if (kind == 'pattern')
              PatternGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                onMistake: _registerWrongAnswer,
                onComplete: (answer) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(
                    score: 1000 - min(700, seconds * 5),
                    stars: _starsByDuration(seconds),
                    answers: {'answer': answer},
                  );
                },
              )
            else if (kind == 'spot_difference')
              SpotDifferenceGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                initialSelected: List<int>.from((_sessionEngineState['selected'] as List? ?? const []).whereType<num>().map((v) => v.toInt())),
                initialMistakes: (_sessionEngineState['mistakes'] as num?)?.toInt() ?? 0,
                onDraftChanged: (state) { _sessionEngineState = state; unawaited(_persistGameSession()); },
                onMistake: _registerWrongAnswer,
                onComplete: (selected, mistakes) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  final stars = mistakes == 0 && seconds <= 45 ? 3 : (mistakes <= 2 ? 2 : 1);
                  return _finish(
                    score: max(100, 1100 - seconds * 5 - mistakes * 35),
                    stars: stars,
                    answers: {'differences': selected, 'mistakes': mistakes},
                  );
                },
              )
            else if (kind == 'code_breaker')
              JigsawGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                initialHintApplied: _sessionEngineState['hint_applied'] == true,
                initialTiles: (_sessionEngineState['tiles'] as List? ?? const [])
                    .whereType<num>().map((value) => value.toInt()).toList(),
                initialMoves: (_sessionEngineState['moves'] as num?)?.toInt() ?? 0,
                onBoardChanged: _saveJigsawBoard,
                onComplete: (code, moves) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(
                    score: max(100, 1200 - seconds * 5),
                    stars: _starsByDuration(seconds),
                    answers: {'code': code, 'mistakes': 0, 'moves': moves},
                  );
                },
              )
            else if (kind == 'maze')
              MazeGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                initialPath: List<int>.from((_sessionEngineState['path'] as List? ?? const []).whereType<num>().map((v) => v.toInt())),
                onDraftChanged: (path) { _sessionEngineState = {'path': path}; unawaited(_persistGameSession()); },
                onComplete: (path) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(
                    score: 1000 - min(700, seconds * 5),
                    stars: _starsByDuration(seconds),
                    answers: {'path': path},
                  );
                },
              )
            else if (kind == 'spatial')
              SpatialGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                onMistake: _registerWrongAnswer,
                onComplete: (answer) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(
                    score: 1000 - min(700, seconds * 5),
                    stars: _starsByDuration(seconds),
                    answers: {'answer': answer},
                  );
                },
              )
            else
              ChoiceGamePanel(
                key: ValueKey(widget.level.id),
                content: content,
                hintStage: _hintStage,
                onMistake: _registerWrongAnswer,
                onComplete: (answer) {
                  final seconds = DateTime.now().difference(_startedAt).inSeconds;
                  return _finish(score: 1000 - min(700, seconds * 5), stars: _starsByDuration(seconds), answers: {'answer': answer});
                },
              ),
          ],
            ),
            if (_cooldownRemaining > 0)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.58),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.hourglass_top_rounded, size: 44, color: AbqariColors.coral),
                              const SizedBox(height: 12),
                              const Text('استراحة قصيرة', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),
                              const Text('سجّلت محاولتين غير صحيحتين. يمكنك مواصلة اللعب بعد انتهاء المؤقت.' , textAlign: TextAlign.center),
                              const SizedBox(height: 14),
                              Text('$_cooldownRemaining ثانية', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AbqariColors.turquoise)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}



class PatternGamePanel extends StatefulWidget {
  const PatternGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake});

  final Map<String, dynamic> content;
  final int hintStage;
  final Future<void> Function(String answer) onComplete;

  final Future<void> Function()? onMistake;

  @override
  State<PatternGamePanel> createState() => _PatternGamePanelState();
}

class _PatternGamePanelState extends State<PatternGamePanel> {
  bool _busy = false;
  bool _wrong = false;
  String? _feedback;

  Future<void> _choose(String option) async {
    if (_busy) return;
    unawaited(AppFeedback.tap());
    if (option != widget.content['answer']) {
      unawaited(AppFeedback.error());
      setState(() {
        _wrong = true;
        _feedback = 'هذا الرمز لا يكمل القاعدة. راقب انتقال الرموز أفقياً ورأسياً.';
      });
      await widget.onMistake?.call();
      return;
    }
    setState(() {
      _busy = true;
      _wrong = false;
      _feedback = 'أحسنت! اكتشفت النمط بصورة صحيحة.';
    });
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (mounted) await widget.onComplete(option);
  }

  @override
  Widget build(BuildContext context) {
    final size = (widget.content['grid_size'] as num).toInt();
    final grid = (widget.content['grid'] as List)
        .map((row) => List<dynamic>.from(row as List)).toList();
    final missing = Map<String, dynamic>.from(widget.content['missing'] as Map);
    final missingRow = (missing['row'] as num).toInt();
    final missingColumn = (missing['column'] as num).toInt();
    final options = List<String>.from(widget.content['options'] as List);
    final eliminated = _hintEliminatedKeys(options, widget.content['answer']?.toString() ?? '', widget.hintStage);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AbqariColors.border),
          ),
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.grid_view_rounded, color: AbqariColors.purple, size: 22),
                  SizedBox(width: 8),
                  Text('أكمل النمط', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: size,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: size * size,
                      itemBuilder: (context, index) {
                        final row = index ~/ size;
                        final column = index % size;
                        final isMissing = row == missingRow && column == missingColumn;
                        final symbol = grid[row][column]?.toString() ?? '';
                        return Container(
                          decoration: BoxDecoration(
                            color: isMissing ? const Color(0xFFFFF5DD) : const Color(0xFFF4F1FF),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: isMissing ? AbqariColors.gold : const Color(0xFFE1D9F7),
                              width: isMissing ? 2 : 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              isMissing ? '؟' : symbol,
                              style: TextStyle(
                                color: isMissing ? AbqariColors.gold : AbqariColors.navy,
                                fontSize: size == 4 ? 27 : 34,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('اختر الرمز المناسب للمربع الناقص', textAlign: TextAlign.center,
            style: TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in options)
              SizedBox(
                width: 70,
                height: 70,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  child: InkWell(
                    onTap: _busy || eliminated.contains(option) ? null : () => _choose(option),
                    borderRadius: BorderRadius.circular(17),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(17),
                        color: eliminated.contains(option) ? const Color(0xFFF0F1F4) : Colors.white,
                        border: Border.all(color: eliminated.contains(option) ? const Color(0xFFD9DEE7) : AbqariColors.border, width: 1.2),
                      ),
                      alignment: Alignment.center,
                      child: Text(option, style: TextStyle(fontSize: 30, color: eliminated.contains(option) ? AbqariColors.muted : AbqariColors.navy, decoration: eliminated.contains(option) ? TextDecoration.lineThrough : TextDecoration.none)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (_feedback != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_feedback!, textAlign: TextAlign.center,
                style: TextStyle(color: _wrong ? Colors.red.shade700 : AbqariColors.green,
                    fontWeight: FontWeight.w800, height: 1.5)),
          ),
      ],
    );
  }
}


class DeductionGamePanel extends StatefulWidget {
  const DeductionGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake});

  final Map<String, dynamic> content;
  final int hintStage;
  final Future<void> Function(String answer) onComplete;

  final Future<void> Function()? onMistake;

  @override
  State<DeductionGamePanel> createState() => _DeductionGamePanelState();
}

class _DeductionGamePanelState extends State<DeductionGamePanel> {
  bool _busy = false;
  bool _wrong = false;
  String? _feedback;

  Future<void> _choose(String key) async {
    if (_busy) return;
    unawaited(AppFeedback.tap());
    if (key != widget.content['answer']) {
      unawaited(AppFeedback.error());
      setState(() {
        _wrong = true;
        _feedback = 'هذه النتيجة لا تلزم من المعطيات. راجع المقدمات وحاول مجدداً.';
      });
      await widget.onMistake?.call();
      return;
    }
    setState(() {
      _busy = true;
      _wrong = false;
      _feedback = 'استنتاج صحيح! أحسنت التفكير.';
    });
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (mounted) await widget.onComplete(key);
  }

  @override
  Widget build(BuildContext context) {
    final premises = List<String>.from(widget.content['premises'] as List);
    final options = (widget.content['options'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final eliminated = _hintEliminatedKeys(
      options.map((option) => option['key'].toString()),
      widget.content['answer']?.toString() ?? '',
      widget.hintStage,
    );
    final question = widget.content['question_ar']?.toString() ?? 'ما النتيجة الصحيحة؟';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AbqariColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.psychology_alt_rounded, color: AbqariColors.purple, size: 23),
                  SizedBox(width: 7),
                  Text('المعطيات', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 13),
              for (var index = 0; index < premises.length; index++)
                Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F1FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE3DBFF)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: const Color(0xFFDCD1FF),
                        child: Text('${index + 1}', style: const TextStyle(color: AbqariColors.navy, fontSize: 11, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 9),
                      Expanded(child: Text(premises[index], textAlign: TextAlign.start, style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w700, height: 1.55))),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF6E3),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF0D9A6)),
          ),
          child: Text(question, textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.navy, fontSize: 18, fontWeight: FontWeight.w900, height: 1.5)),
        ),
        const SizedBox(height: 14),
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Material(
              color: eliminated.contains(option['key'].toString()) ? const Color(0xFFF0F1F4) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: _busy || eliminated.contains(option['key'].toString()) ? null : () => _choose(option['key'].toString()),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AbqariColors.border, width: 1.2),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: const Color(0xFFECE6FF),
                        child: Text(option['key'].toString(), style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 11),
                      Expanded(child: Text(option['text'].toString(), textAlign: TextAlign.start, style: TextStyle(color: eliminated.contains(option['key'].toString()) ? AbqariColors.muted : AbqariColors.navy, fontWeight: FontWeight.w800, height: 1.45, decoration: eliminated.contains(option['key'].toString()) ? TextDecoration.lineThrough : TextDecoration.none))),
                      Icon(eliminated.contains(option['key'].toString()) ? Icons.block_rounded : Icons.chevron_left_rounded, color: AbqariColors.muted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (_feedback != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_feedback!, textAlign: TextAlign.center, style: TextStyle(color: _wrong ? Colors.red.shade700 : AbqariColors.green, fontWeight: FontWeight.w800, height: 1.5)),
          ),
      ],
    );
  }
}

class SpatialGamePanel extends StatefulWidget {
  const SpatialGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake});

  final Map<String, dynamic> content;
  final int hintStage;
  final Future<void> Function(String answer) onComplete;

  final Future<void> Function()? onMistake;

  @override
  State<SpatialGamePanel> createState() => _SpatialGamePanelState();
}

class _SpatialGamePanelState extends State<SpatialGamePanel> {
  bool _checking = false;
  bool _wrong = false;
  String? _message;

  Future<void> _select(String key) async {
    if (_checking) return;
    unawaited(AppFeedback.tap());
    if (key != widget.content['answer']) {
      setState(() {
        _wrong = true;
        _message = 'هذا الشكل لا يطابق التدوير المطلوب. تتبّع انتقال كل خلية وحاول مرة أخرى.';
      });
      await widget.onMistake?.call();
      return;
    }
    setState(() {
      _checking = true;
      _wrong = false;
      _message = 'اختيار صحيح! لقد تخيلت الدوران بدقة.';
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) await widget.onComplete(key);
  }

  @override
  Widget build(BuildContext context) {
    final gridSize = (widget.content['grid_size'] as num).toInt();
    final sourceCells = List<int>.from(widget.content['source_cells'] as List);
    final steps = (widget.content['rotation_steps'] as num).toInt();
    final degrees = steps * 90;
    final options = (widget.content['options'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final eliminated = _hintEliminatedKeys(
      options.map((option) => option['key'].toString()),
      widget.content['answer']?.toString() ?? '',
      widget.hintStage,
    );
    final optionWidth = (MediaQuery.sizeOf(context).width - 58) / 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AbqariColors.border),
          ),
          child: Column(
            children: [
              const Text('الشكل الأصلي', style: TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              _SpatialCellGrid(gridSize: gridSize, cells: sourceCells, dimension: 172),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.rotate_right_rounded, color: AbqariColors.purple, size: 24),
                  const SizedBox(width: 7),
                  Text('دوّر باتجاه عقارب الساعة $degrees°',
                      style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('اختر الشكل بعد التدوير', textAlign: TextAlign.center,
            style: TextStyle(color: AbqariColors.navy, fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in options)
              SizedBox(
                width: optionWidth,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  child: InkWell(
                    onTap: _checking || eliminated.contains(option['key'].toString()) ? null : () => _select(option['key'].toString()),
                    borderRadius: BorderRadius.circular(17),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(17),
                        color: eliminated.contains(option['key'].toString()) ? const Color(0xFFF0F1F4) : Colors.white,
                      border: Border.all(color: eliminated.contains(option['key'].toString()) ? const Color(0xFFD9DEE7) : AbqariColors.border, width: 1.3),
                      ),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: eliminated.contains(option['key'].toString()) ? const Color(0xFFD9DEE7) : const Color(0xFFECE6FF),
                            child: Text(option['key'].toString(),
                                style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 12)),
                          ),
                          const SizedBox(height: 7),
                          _SpatialCellGrid(
                            gridSize: gridSize,
                            cells: List<int>.from(option['cells'] as List),
                            dimension: optionWidth - 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(_message!, textAlign: TextAlign.center,
                style: TextStyle(color: _wrong ? Colors.red.shade700 : AbqariColors.green, fontWeight: FontWeight.w800, height: 1.5)),
          ),
      ],
    );
  }
}

class _SpatialCellGrid extends StatelessWidget {
  const _SpatialCellGrid({required this.gridSize, required this.cells, required this.dimension});

  final int gridSize;
  final List<int> cells;
  final double dimension;

  @override
  Widget build(BuildContext context) {
    final active = cells.toSet();
    return SizedBox.square(
      dimension: dimension,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(2),
        itemCount: gridSize * gridSize,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: gridSize,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemBuilder: (context, index) => DecoratedBox(
          decoration: BoxDecoration(
            color: active.contains(index) ? const Color(0xFF7655C9) : const Color(0xFFF0F2F7),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: active.contains(index) ? const Color(0xFF7655C9) : const Color(0xFFDDE2EC)),
          ),
        ),
      ),
    );
  }
}

class SequenceGamePanel extends StatefulWidget {
  const SequenceGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake});
  final Map<String, dynamic> content;
  final int hintStage;
  final Future<void> Function(String answer) onComplete;

  final Future<void> Function()? onMistake;

  @override
  State<SequenceGamePanel> createState() => _SequenceGamePanelState();
}

class _SequenceGamePanelState extends State<SequenceGamePanel> {
  bool _checking = false;
  bool _wrong = false;
  String? _message;

  Future<void> _select(String option) async {
    if (_checking) return;
    unawaited(AppFeedback.tap());
    if (option == widget.content['answer']) {
      setState(() {
        _checking = true;
        _wrong = false;
        _message = 'إجابة صحيحة! أحسنت.';
      });
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (mounted) await widget.onComplete(option);
      return;
    }
    setState(() {
      _wrong = true;
      _message = 'هذا الاختيار لا يكمّل النمط. حاول مرة أخرى.';
    });
    await widget.onMistake?.call();
  }

  @override
  Widget build(BuildContext context) {
    final sequence = List<String>.from(widget.content['sequence'] as List);
    final options = List<String>.from(widget.content['options'] as List);
    final eliminated = _hintEliminatedKeys(options, widget.content['answer']?.toString() ?? '', widget.hintStage);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AbqariColors.border),
          ),
          child: Column(
            children: [
              const Text('اكتشف النمط', style: TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 10,
                children: [
                  for (final value in sequence)
                    Container(
                      constraints: const BoxConstraints(minWidth: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECE6FF),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFFD9CCFF)),
                      ),
                      child: Text(value, textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.navy, fontSize: 20, fontWeight: FontWeight.w900)),
                    ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3D8),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AbqariColors.gold, width: 1.5),
                    ),
                    child: const Text('؟', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.navy, fontSize: 22, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('ما العدد الذي يكمل المتتالية؟', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 13),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in options)
              SizedBox(
                width: (MediaQuery.sizeOf(context).width - 56) / 2,
                child: OutlinedButton(
                  onPressed: _checking || eliminated.contains(option) ? null : () => _select(option),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: eliminated.contains(option) ? const Color(0xFFF0F1F4) : Colors.white,
                    foregroundColor: eliminated.contains(option) ? AbqariColors.muted : AbqariColors.navy,
                    side: BorderSide(color: eliminated.contains(option) ? const Color(0xFFD9DEE7) : AbqariColors.border, width: 1.4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
                    padding: const EdgeInsets.symmetric(vertical: 17),
                  ),
                  child: Text(option, style: TextStyle(color: eliminated.contains(option) ? AbqariColors.muted : AbqariColors.navy, fontSize: 21, fontWeight: FontWeight.w900, decoration: eliminated.contains(option) ? TextDecoration.lineThrough : TextDecoration.none)),
                ),
              ),
          ],
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(_message!, textAlign: TextAlign.center, style: TextStyle(color: _wrong ? Colors.red.shade700 : AbqariColors.green, fontWeight: FontWeight.w800)),
          ),
      ],
    );
  }
}

class OrderingGamePanel extends StatefulWidget {
  const OrderingGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake, this.initialOrder = const <String>[], this.onDraftChanged});

  final Map<String, dynamic> content;
  final List<String> initialOrder;
  final ValueChanged<List<String>>? onDraftChanged;
  final int hintStage;
  final Future<void> Function(List<String> order) onComplete;

  final Future<void> Function()? onMistake;

  @override
  State<OrderingGamePanel> createState() => _OrderingGamePanelState();
}

class _OrderingGamePanelState extends State<OrderingGamePanel> {
  final List<String> _selected = [];

  @override
  void initState() {
    super.initState();
    final items = List<String>.from(widget.content['items'] as List);
    _selected.addAll(widget.initialOrder.where(items.contains).toSet());
  }

  void _notifyDraft() => widget.onDraftChanged?.call(List<String>.unmodifiable(_selected));
  bool _checking = false;
  bool _wrong = false;
  String? _message;

  @override
  void didUpdateWidget(covariant OrderingGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintStage <= oldWidget.hintStage) return;
    final answer = List<String>.from(widget.content['answer'] as List);
    final revealCount = min(widget.hintStage, max(0, answer.length - 1));
    final preservedCorrectNextSteps = <String>[];
    for (final selected in _selected) {
      final expectedIndex = revealCount + preservedCorrectNextSteps.length;
      if (expectedIndex < answer.length && selected == answer[expectedIndex]) {
        preservedCorrectNextSteps.add(selected);
      }
    }
    _selected
      ..clear()
      ..addAll(answer.take(revealCount))
      ..addAll(preservedCorrectNextSteps);
    _message = 'ثبّت المساعد أول $revealCount خطوة صحيحة في ترتيبك.';
    _wrong = false;
    _notifyDraft();
  }

  void _add(String item) {
    if (_checking || _selected.contains(item)) return;
    unawaited(AppFeedback.tap());
    setState(() {
      _selected.add(item);
      _message = null;
      _wrong = false;
    });
    _notifyDraft();
  }

  void _remove(String item) {
    if (_checking) return;
    unawaited(AppFeedback.tap());
    setState(() {
      _selected.remove(item);
      _message = null;
      _wrong = false;
    });
    _notifyDraft();
  }

  Future<void> _verify(List<String> correctOrder) async {
    if (_checking || _selected.length != correctOrder.length) return;
    unawaited(AppFeedback.tap());
    final isCorrect = _selected.length == correctOrder.length &&
        List<String>.generate(_selected.length, (index) => _selected[index])
            .join('\u0000') == correctOrder.join('\u0000');
    if (!isCorrect) {
      unawaited(AppFeedback.error());
      setState(() {
        _wrong = true;
        _message = 'الترتيب غير صحيح بعد. اضغط على عنصر من ترتيبك لإزالته ثم حاول مجدداً.';
      });
      await widget.onMistake?.call();
      return;
    }
    setState(() {
      _checking = true;
      _wrong = false;
      _message = 'ترتيب صحيح! أحسنت.';
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) await widget.onComplete(List<String>.unmodifiable(_selected));
  }

  @override
  Widget build(BuildContext context) {
    final items = List<String>.from(widget.content['items'] as List);
    final answer = List<String>.from(widget.content['answer'] as List);
    final remaining = items.where((item) => !_selected.contains(item)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AbqariColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('ترتيبك الحالي', textAlign: TextAlign.center,
                  style: TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (_selected.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('اضغط العناصر بالترتيب الصحيح لتكوين الإجابة.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AbqariColors.muted, height: 1.5)),
                )
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var index = 0; index < _selected.length; index++)
                      ActionChip(
                        avatar: CircleAvatar(
                          backgroundColor: const Color(0xFFECE6FF),
                          child: Text('${index + 1}', style: const TextStyle(
                              color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 12)),
                        ),
                        label: Text(_selected[index], style: const TextStyle(
                            color: AbqariColors.navy, fontWeight: FontWeight.w800)),
                        onPressed: _checking ? null : () => _remove(_selected[index]),
                        backgroundColor: const Color(0xFFF2EEFF),
                        side: const BorderSide(color: Color(0xFFD9CCFF)),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('اختر العناصر بالترتيب', textAlign: TextAlign.center,
            style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final item in remaining)
              OutlinedButton.icon(
                onPressed: _checking ? null : () => _add(item),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(item, style: const TextStyle(fontWeight: FontWeight.w800)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AbqariColors.navy,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AbqariColors.border, width: 1.3),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _checking || _selected.length != items.length
              ? null
              : () => _verify(answer),
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('تحقق من الترتيب'),
        ),
        if (_selected.isNotEmpty)
          TextButton.icon(
            onPressed: _checking ? null : () {
              setState(() {
                _selected.clear();
                _message = null;
                _wrong = false;
              });
              _notifyDraft();
            },
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text('ابدأ الترتيب من جديد'),
          ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_message!, textAlign: TextAlign.center,
                style: TextStyle(color: _wrong ? Colors.red.shade700 : AbqariColors.green,
                    fontWeight: FontWeight.w800, height: 1.5)),
          ),
      ],
    );
  }
}

class MatchingGamePanel extends StatefulWidget {
  const MatchingGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake, this.initialMatches = const <String, String>{}, this.initialSelectedLeft, this.initialMistakes = 0, this.onDraftChanged});

  final Map<String, dynamic> content;
  final Map<String, String> initialMatches;
  final String? initialSelectedLeft;
  final int initialMistakes;
  final ValueChanged<Map<String, dynamic>>? onDraftChanged;
  final int hintStage;
  final Future<void> Function(List<Map<String, String>> matches, int mistakes) onComplete;

  final Future<void> Function()? onMistake;

  @override
  State<MatchingGamePanel> createState() => _MatchingGamePanelState();
}

class _MatchingGamePanelState extends State<MatchingGamePanel> {
  late final List<Map<String, String>> _pairs;
  late final List<String> _leftItems;
  late final List<String> _rightItems;
  final Map<String, String> _matches = {};
  String? _selectedLeft;
  String? _message;
  int _mistakes = 0;
  bool _wrong = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _pairs = (widget.content['pairs'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .map((item) => <String, String>{
              'left': item['left'].toString(),
              'right': item['right'].toString(),
            })
        .toList(growable: false);
    _leftItems = _pairs.map((pair) => pair['left']!).toList(growable: false);
    _rightItems = _pairs.map((pair) => pair['right']!).toList()
      ..shuffle(Random((widget.content['level_number'] as num?)?.toInt() ?? 1));
    for (final pair in _pairs) {
      final right = widget.initialMatches[pair['left']!];
      if (right != null && pair['right'] == right && !_matches.containsValue(right)) {
        _matches[pair['left']!] = right;
      }
    }
    final selected = widget.initialSelectedLeft;
    if (selected != null && _pairs.any((pair) => pair['left'] == selected) && !_matches.containsKey(selected)) {
      _selectedLeft = selected;
    }
    _mistakes = widget.initialMistakes.clamp(0, 500);
  }

  void _notifyDraft() => widget.onDraftChanged?.call({
    'matches': Map<String, String>.from(_matches),
    'selected_left': _selectedLeft,
    'mistakes': _mistakes,
  });

  @override
  void didUpdateWidget(covariant MatchingGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintStage <= oldWidget.hintStage) return;
    final revealCount = min(widget.hintStage, max(0, _pairs.length - 1));
    for (var index = 0; index < revealCount; index++) {
      final pair = _pairs[index];
      _matches.putIfAbsent(pair['left']!, () => pair['right']!);
    }
    _selectedLeft = null;
    _wrong = false;
    _message = 'كشف المساعد $revealCount من المطابقات الصحيحة.';
    _notifyDraft();
  }

  void _selectLeft(String item) {
    if (_checking || _matches.containsKey(item)) return;
    unawaited(AppFeedback.tap());
    setState(() {
      _selectedLeft = item;
      _message = 'اختر العنصر المرتبط به من العمود الآخر.';
      _wrong = false;
    });
    _notifyDraft();
  }

  Future<void> _selectRight(String item) async {
    if (_checking || _matches.containsValue(item)) return;
    unawaited(AppFeedback.tap());
    final left = _selectedLeft;
    if (left == null) {
      setState(() {
        _message = 'اختر عنصراً من العمود الأول أولاً.';
        _wrong = true;
      });
      return;
    }
    final expected = _pairs.firstWhere((pair) => pair['left'] == left)['right'];
    if (item != expected) {
      unawaited(AppFeedback.error());
      setState(() {
        _mistakes++;
        _selectedLeft = null;
        _message = 'هذه ليست المطابقة الصحيحة. حاول مرة أخرى.';
        _wrong = true;
      });
      _notifyDraft();
      await widget.onMistake?.call();
      return;
    }

    var completed = false;
    setState(() {
      _matches[left] = item;
      _selectedLeft = null;
      _message = 'مطابقة صحيحة! أحسنت.';
      _wrong = false;
      completed = _matches.length == _pairs.length;
      _checking = completed;
    });
    _notifyDraft();

    if (completed) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      final result = _pairs
          .map((pair) => <String, String>{
                'left': pair['left']!,
                'right': _matches[pair['left']]!,
              })
          .toList(growable: false);
      await widget.onComplete(result, _mistakes);
    }
  }

  Widget _itemButton({
    required String label,
    required bool selected,
    required bool matched,
    required VoidCallback? onPressed,
  }) => SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: matched ? AbqariColors.green : AbqariColors.navy,
            backgroundColor: matched
                ? const Color(0xFFE7F5EE)
                : selected
                    ? const Color(0xFFECE6FF)
                    : Colors.white,
            side: BorderSide(
              color: matched
                  ? const Color(0xFFB9E5CD)
                  : selected
                      ? AbqariColors.purple
                      : AbqariColors.border,
              width: selected ? 2 : 1.2,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 12),
          ),
          child: Text(label, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AbqariColors.border),
          ),
          child: Column(
            children: [
              const Text('طابق العناصر المرتبطة',
                  style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 17)),
              const SizedBox(height: 7),
              Text('أنجزت ${_matches.length} من ${_pairs.length} مطابقات  •  الأخطاء: $_mistakes',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        const Text('العنصر الأول', style: TextStyle(color: AbqariColors.purple, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        for (final item in _leftItems) ...[
                          _itemButton(
                            label: item,
                            selected: _selectedLeft == item,
                            matched: _matches.containsKey(item),
                            onPressed: _checking || _matches.containsKey(item) ? null : () => _selectLeft(item),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      children: [
                        const Text('العنصر المرتبط', style: TextStyle(color: AbqariColors.purple, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        for (final item in _rightItems) ...[
                          _itemButton(
                            label: item,
                            selected: false,
                            matched: _matches.containsValue(item),
                            onPressed: _checking || _matches.containsValue(item) ? null : () => _selectRight(item),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_message!, textAlign: TextAlign.center,
                style: TextStyle(color: _wrong ? Colors.red.shade700 : AbqariColors.green,
                    fontWeight: FontWeight.w800, height: 1.5)),
          ),
      ],
    );
  }
}

class ArithmeticGamePanel extends StatefulWidget {
  const ArithmeticGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake, this.initialAnswer = '', this.onDraftChanged});

  final Map<String, dynamic> content;
  final String initialAnswer;
  final ValueChanged<String>? onDraftChanged;
  final int hintStage;
  final Future<void> Function(String answer) onComplete;

  final Future<void> Function()? onMistake;

  @override
  State<ArithmeticGamePanel> createState() => _ArithmeticGamePanelState();
}

class _ArithmeticGamePanelState extends State<ArithmeticGamePanel> {
  final TextEditingController _answerController = TextEditingController();
  bool _busy = false;
  bool _wrong = false;
  int _hintedPrefixLength = 0;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _answerController.text = widget.initialAnswer;
  }

  @override
  void didUpdateWidget(covariant ArithmeticGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintStage <= oldWidget.hintStage) return;
    final answer = widget.content['answer']?.toString() ?? '';
    final units = answer.runes.toList();
    final count = min(widget.hintStage, max(0, units.length - 1));
    final oldHintedPrefix = String.fromCharCodes(units.take(_hintedPrefixLength));
    final currentText = _answerController.text;
    final untouchedHint = _hintedPrefixLength > 0 && currentText == oldHintedPrefix;
    if (count > 0 && (currentText.isEmpty || untouchedHint)) {
      _answerController.text = String.fromCharCodes(units.take(count));
      _answerController.selection = TextSelection.collapsed(offset: _answerController.text.length);
      _hintedPrefixLength = count;
      _feedback = 'كشف المساعد بداية الناتج؛ أكمل بقية الأرقام.';
      _wrong = false;
      widget.onDraftChanged?.call(_answerController.text);
    }
  }

  String _normalizeDigits(String value) {
    const digits = <String, String>{
      '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4',
      '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9',
      '۰': '0', '۱': '1', '۲': '2', '۳': '3', '۴': '4',
      '۵': '5', '۶': '6', '۷': '7', '۸': '8', '۹': '9',
    };
    return value
        .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) => digits[match.group(0)] ?? match.group(0)!)
        .replaceAll('٫', '.')
        .replaceAll('٬', '')
        .trim();
  }

  Future<void> _submit() async {
    if (_busy) return;
    unawaited(AppFeedback.tap());
    final submitted = _normalizeDigits(_answerController.text);
    final value = double.tryParse(submitted);
    final expected = double.tryParse(widget.content['answer']?.toString() ?? '');
    if (value == null || expected == null || !value.isFinite) {
      unawaited(AppFeedback.error());
      setState(() {
        _wrong = true;
        _feedback = 'اكتب الناتج بالأرقام ثم تحقق من الإجابة.';
      });
      return;
    }
    if ((value - expected).abs() > 1e-9) {
      unawaited(AppFeedback.error());
      setState(() {
        _wrong = true;
        _feedback = 'الناتج غير صحيح. راجع ترتيب العمليات وحاول مرة أخرى.';
      });
      await widget.onMistake?.call();
      return;
    }
    setState(() {
      _busy = true;
      _wrong = false;
      _feedback = 'إجابة صحيحة! أحسنت.';
    });
    FocusScope.of(context).unfocus();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) await widget.onComplete(_answerController.text.trim());
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AbqariColors.border),
            ),
            child: Column(
              children: [
                const Text('احسب الناتج', style: TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    widget.content['expression']?.toString() ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AbqariColors.navy, fontSize: 30, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _answerController,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            onChanged: (value) => widget.onDraftChanged?.call(value),
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'اكتب الناتج',
              hintText: 'مثال: 24',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: AbqariColors.navy),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _submit,
            icon: const Icon(Icons.calculate_rounded),
            label: const Text('تحقق من الناتج'),
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
          ),
          if (_feedback != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _feedback!,
                textAlign: TextAlign.center,
                style: TextStyle(color: _wrong ? Colors.red.shade700 : AbqariColors.green, fontWeight: FontWeight.w800),
              ),
            ),
        ],
      );
}

class ChoiceGamePanel extends StatefulWidget {
  const ChoiceGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake});
  final Map<String, dynamic> content;
  final int hintStage;
  final Future<void> Function(String answer) onComplete;
  final Future<void> Function()? onMistake;

  @override
  State<ChoiceGamePanel> createState() => _ChoiceGamePanelState();
}

class _ChoiceGamePanelState extends State<ChoiceGamePanel> {
  bool _checking = false;
  String? _message;
  bool _wrong = false;
  @override
  Widget build(BuildContext context) {
    final options = List<String>.from(widget.content['options'] as List);
    final eliminated = _hintEliminatedKeys(options, widget.content['answer']?.toString() ?? '', widget.hintStage);
    return Column(children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AbqariColors.border)),
        child: Text(widget.content['question'] as String? ?? '', textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.navy, fontSize: 23, fontWeight: FontWeight.w900, height: 1.5)),
      ),
      const SizedBox(height: 16),
      ...options.map((option) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _checking || eliminated.contains(option) ? null : () async {
                  final correct = option == widget.content['answer'];
                  if (correct) {
                    setState(() { _checking = true; _message = 'إجابة صحيحة!'; _wrong = false; });
                    await Future<void>.delayed(const Duration(milliseconds: 350));
                    if (mounted) await widget.onComplete(option);
                  } else {
                    setState(() { _message = 'ليست هذه الإجابة. حاول مرة أخرى.'; _wrong = true; });
                    await widget.onMistake?.call();
                  }
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: eliminated.contains(option) ? const Color(0xFFF0F1F4) : Colors.white,
                  foregroundColor: eliminated.contains(option) ? AbqariColors.muted : AbqariColors.navy,
                  side: BorderSide(color: eliminated.contains(option) ? const Color(0xFFD9DEE7) : AbqariColors.border, width: 1.4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                ),
                child: Text(option, style: TextStyle(color: eliminated.contains(option) ? AbqariColors.muted : AbqariColors.navy, fontSize: 20, fontWeight: FontWeight.w900, decoration: eliminated.contains(option) ? TextDecoration.lineThrough : TextDecoration.none)),
              ),
            ),
          )),
      if (_message != null) Text(_message!, style: TextStyle(color: _wrong ? Colors.red.shade700 : AbqariColors.green, fontWeight: FontWeight.w800)),
      if (widget.content['explanation_ar'] != null && !_wrong && _message != null)
        Padding(padding: const EdgeInsets.only(top: 8), child: Text(widget.content['explanation_ar'] as String, textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.muted))),
    ]);
  }
}

class WordGamePanel extends StatefulWidget {
  const WordGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.onMistake, this.initialSelection = const <int>[], this.onDraftChanged});
  final Map<String, dynamic> content;
  final List<int> initialSelection;
  final ValueChanged<List<int>>? onDraftChanged;
  final int hintStage;
  final Future<void> Function(String answer) onComplete;
  final Future<void> Function()? onMistake;

  @override
  State<WordGamePanel> createState() => _WordGamePanelState();
}

class _WordGamePanelState extends State<WordGamePanel> {
  late final List<String> _letters = List<String>.from(widget.content['letters'] as List);
  final List<int> _selected = [];
  String? _feedback;
  bool _busy = false;
  String get _answer => _selected.map((index) => _letters[index]).join();

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.initialSelection.where((index) => index >= 0 && index < _letters.length).toSet());
  }

  void _notifyDraft() => widget.onDraftChanged?.call(List<int>.unmodifiable(_selected));

  @override
  void didUpdateWidget(covariant WordGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintStage <= oldWidget.hintStage) return;
    final target = (widget.content['answer'] as String).runes.toList();
    final revealCount = min(widget.hintStage, max(0, min(target.length, _letters.length) - 1));
    for (var position = 0; position < revealCount; position++) {
      final letter = String.fromCharCode(target[position]);
      final existingIndex = position < _selected.length ? _selected[position] : null;
      if (existingIndex != null && _letters[existingIndex] == letter) continue;

      final used = _selected.toSet();
      if (existingIndex != null) used.remove(existingIndex);
      var replacementIndex = -1;
      for (var candidateIndex = 0; candidateIndex < _letters.length; candidateIndex++) {
        if (_letters[candidateIndex] == letter && !used.contains(candidateIndex)) {
          replacementIndex = candidateIndex;
          break;
        }
      }
      if (replacementIndex >= 0) {
        if (position < _selected.length) {
          _selected[position] = replacementIndex;
        } else {
          _selected.add(replacementIndex);
        }
        continue;
      }

      // The required letter may already be selected in a later slot. Swap it
      // into the revealed position rather than silently skipping the hint.
      if (position < _selected.length) {
        final laterPosition = _selected.indexWhere(
          (index) => _letters[index] == letter,
          position + 1,
        );
        if (laterPosition >= 0) {
          final displacedIndex = _selected[position];
          _selected[position] = _selected[laterPosition];
          _selected[laterPosition] = displacedIndex;
        }
      }
    }
    _feedback = 'كشف المساعد $revealCount من حروف الكلمة في الخانات.';
    _notifyDraft();
  }

  Future<void> _submitIfReady() async {
    final correctAnswer = widget.content['answer'] as String;
    unawaited(AppFeedback.tap());
    if (_selected.length != correctAnswer.length) return;
    if (_answer == correctAnswer) {
      setState(() { _busy = true; _feedback = 'أحسنت، الكلمة صحيحة!'; });
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (mounted) await widget.onComplete(_answer);
    } else {
      unawaited(AppFeedback.error());
      setState(() => _feedback = 'ترتيب الحروف غير صحيح. جرّب مرة أخرى.');
      await widget.onMistake?.call();
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AbqariColors.border)),
          child: Column(children: [
            Text(widget.content['emoji'] as String? ?? '🧩', style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(widget.content['clue_ar'] as String? ?? '', textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.navy, fontSize: 17, fontWeight: FontWeight.w800, height: 1.5)),
          ]),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFECE6FF), borderRadius: BorderRadius.circular(18)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (_selected.isEmpty) const Text('اضغط الحروف بالترتيب', style: TextStyle(color: AbqariColors.muted)),
            ..._selected.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(onTap: () { setState(() { _selected.removeAt(entry.key); _feedback = null; }); _notifyDraft(); }, child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)), child: Text(_letters[entry.value], style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AbqariColors.navy)))),
                )),
          ]),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 9,
          runSpacing: 9,
          children: List.generate(_letters.length, (index) {
            final used = _selected.contains(index);
            return SizedBox(
              width: 51,
              height: 54,
              child: FilledButton.tonal(
                onPressed: used || _busy ? null : () async {
                  setState(() { _selected.add(index); _feedback = null; });
                  _notifyDraft();
                  await _submitIfReady();
                },
                style: FilledButton.styleFrom(backgroundColor: used ? const Color(0xFFE7EAF2) : Colors.white, foregroundColor: AbqariColors.purple, side: const BorderSide(color: AbqariColors.border)),
                child: Text(_letters[index], style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
              ),
            );
          }),
        ),
        const SizedBox(height: 14),
        TextButton.icon(onPressed: _selected.isEmpty || _busy ? null : () { setState(() { _selected.clear(); _feedback = null; }); _notifyDraft(); }, icon: const Icon(Icons.refresh_rounded), label: const Text('إعادة ترتيب')),
        if (_feedback != null) Text(_feedback!, textAlign: TextAlign.center, style: TextStyle(color: _feedback!.startsWith('أحسنت') ? AbqariColors.green : Colors.red.shade700, fontWeight: FontWeight.w800)),
      ]);
}

class MemoryGamePanel extends StatefulWidget {
  const MemoryGamePanel({super.key, required this.pairs, required this.onComplete, this.hintStage = 0, this.onMistake, this.initialState = const <String, dynamic>{}, this.onStateChanged});
  final List<String> pairs;
  final int hintStage;
  final Map<String, dynamic> initialState;
  final ValueChanged<Map<String, dynamic>>? onStateChanged;
  final Future<void> Function(int pairs, int mistakes) onComplete;
  final Future<void> Function()? onMistake;

  @override
  State<MemoryGamePanel> createState() => _MemoryGamePanelState();
}

class _MemoryCard {
  const _MemoryCard({required this.pair, required this.value});
  final int pair;
  final String value;
}

class _MemoryGamePanelState extends State<MemoryGamePanel> {
  late final List<_MemoryCard> _cards;
  final Set<int> _matched = {};
  final Set<int> _hintRevealed = {};
  final List<int> _open = [];
  int _mistakes = 0;
  int _previewRemaining = 4;
  bool _previewing = true;
  bool _waiting = false;
  bool _completed = false;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();
    final cards = <_MemoryCard>[];
    for (var index = 0; index < widget.pairs.length; index++) {
      cards.add(_MemoryCard(pair: index, value: widget.pairs[index]));
      cards.add(_MemoryCard(pair: index, value: widget.pairs[index]));
    }
    final savedOrder = (widget.initialState['order'] as List? ?? const [])
        .whereType<num>().map((value) => value.toInt()).toList();
    if (savedOrder.length == cards.length && savedOrder.every((pair) => pair >= 0 && pair < widget.pairs.length)) {
      final remaining = List<_MemoryCard>.from(cards);
      final restored = <_MemoryCard>[];
      for (final pair in savedOrder) {
        final index = remaining.indexWhere((card) => card.pair == pair);
        if (index < 0) break;
        restored.add(remaining.removeAt(index));
      }
      if (restored.length == cards.length) {
        _cards = restored;
      } else {
        cards.shuffle(Random(widget.pairs.length * 713));
        _cards = cards;
      }
    } else {
      cards.shuffle(Random(widget.pairs.length * 713 + DateTime.now().microsecond));
      _cards = cards;
    }
    final validIndexes = _cards.isEmpty ? <int>{} : Set<int>.from(List<int>.generate(_cards.length, (i) => i));
    _matched.addAll((widget.initialState['matched'] as List? ?? const [])
        .whereType<num>().map((value) => value.toInt()).where(validIndexes.contains));
    _hintRevealed.addAll((widget.initialState['hint_revealed'] as List? ?? const [])
        .whereType<num>().map((value) => value.toInt()).where(validIndexes.contains));
    final savedOpen = (widget.initialState['open'] as List? ?? const [])
        .whereType<num>().map((value) => value.toInt()).where(validIndexes.contains).toList();
    if (savedOpen.length == 1 && !_matched.contains(savedOpen.first)) _open.add(savedOpen.first);
    _mistakes = ((widget.initialState['mistakes'] as num?)?.toInt() ?? 0).clamp(0, 500);
    _previewRemaining = ((widget.initialState['preview_remaining'] as num?)?.toInt() ??
      (widget.pairs.length <= 3 ? 3 : (widget.pairs.length <= 5 ? 4 : 5))).clamp(0, 5);
    _previewing = widget.initialState['previewing'] == true || widget.initialState.isEmpty;
    _completed = _matched.length == _cards.length;
    if (_completed) _previewing = false;
    _notifyState();
    if (_previewing && _previewRemaining == 0) _previewRemaining = 1;
    _previewTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      if (_previewRemaining <= 1) {
        timer.cancel();
        setState(() { _previewRemaining = 0; _previewing = false; });
        _notifyState();
        unawaited(AppFeedback.tap());
      } else {
        setState(() => _previewRemaining--);
        _notifyState();
      }
    });
    if (_completed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(widget.onComplete(widget.pairs.length, _mistakes));
      });
    }
  }

  void _notifyState() {
    widget.onStateChanged?.call({
      'order': _cards.map((card) => card.pair).toList(growable: false),
      'matched': _matched.toList(growable: false),
      'open': _open.length == 1 ? List<int>.from(_open) : const <int>[],
      'hint_revealed': _hintRevealed.toList(growable: false),
      'mistakes': _mistakes,
      'preview_remaining': _previewRemaining,
      'previewing': _previewing,
    });
  }

  @override
  void didUpdateWidget(covariant MemoryGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintStage <= oldWidget.hintStage) return;
    final pairCount = min(widget.hintStage, widget.pairs.length);
    for (var pair = 0; pair < pairCount; pair++) {
      for (var index = 0; index < _cards.length; index++) {
        if (_cards[index].pair == pair) _hintRevealed.add(index);
      }
    }
    _notifyState();
  }

  Future<void> _tap(int index) async {
    if (_previewing || _waiting || _completed || _matched.contains(index) || _open.contains(index)) return;
    unawaited(AppFeedback.tap());
    setState(() => _open.add(index));
    _notifyState();
    if (_open.length == 2) {
      final first = _cards[_open[0]];
      final second = _cards[_open[1]];
      if (first.pair == second.pair) {
        unawaited(AppFeedback.match());
        setState(() {
          _matched.addAll(_open);
          _open.clear();
          if (_matched.length == _cards.length) _completed = true;
        });
        _notifyState();
        if (_completed) {
          unawaited(AppFeedback.success());
          await widget.onComplete(widget.pairs.length, _mistakes);
        }
      } else {
        _mistakes++;
        _notifyState();
        unawaited(AppFeedback.error());
        await widget.onMistake?.call();
        if (!mounted) return;
        setState(() => _waiting = true);
        await Future<void>.delayed(const Duration(milliseconds: 780));
        if (!mounted) return;
        setState(() { _open.clear(); _waiting = false; });
        _notifyState();
      }
    }
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('الأزواج: ${_matched.length ~/ 2} / ${widget.pairs.length}', style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
          Text('الأخطاء: $_mistakes', style: const TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        if (_previewing)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: const Color(0xFFECE6FF), borderRadius: BorderRadius.circular(14)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.visibility_rounded, color: AbqariColors.purple, size: 18),
              const SizedBox(width: 8),
              Text('احفظ أماكن الأزواج  •  $_previewRemaining', style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
            ]),
          ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _cards.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: 9, mainAxisSpacing: 9, childAspectRatio: 0.86),
          itemBuilder: (context, index) {
            final revealed = _previewing || _open.contains(index) || _matched.contains(index) || _hintRevealed.contains(index);
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                gradient: revealed ? const LinearGradient(colors: [Color(0xFFFFF7E5), Color(0xFFECE6FF)]) : const LinearGradient(colors: [Color(0xFF7250D1), Color(0xFF4C35A8)]),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: revealed ? const Color(0xFFBCA9ED) : const Color(0xFF9E8AE3), width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0x140D1733), blurRadius: 6, offset: Offset(0, 3))],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _previewing ? null : () => _tap(index),
                  borderRadius: BorderRadius.circular(17),
                  child: Center(child: Text(revealed ? _cards[index].value : '؟', style: TextStyle(fontSize: revealed ? 28 : 25, fontWeight: FontWeight.w900, color: revealed ? AbqariColors.navy : Colors.white))),
                ),
              ),
            );
          },
        ),
      ]);
}


class MazeGamePanel extends StatefulWidget {
  const MazeGamePanel({super.key, required this.content, required this.onComplete, this.hintStage = 0, this.initialPath = const <int>[], this.onDraftChanged});

  final Map<String, dynamic> content;
  final List<int> initialPath;
  final ValueChanged<List<int>>? onDraftChanged;
  final int hintStage;
  final Future<void> Function(List<int> path) onComplete;

  @override
  State<MazeGamePanel> createState() => _MazeGamePanelState();
}

class _MazeGamePanelState extends State<MazeGamePanel> {
  late final int _size = (widget.content['grid_size'] as num).toInt();
  late final int _start = (widget.content['start_cell'] as num).toInt();
  late final int _goal = (widget.content['goal_cell'] as num).toInt();
  late final Set<String> _walls = (widget.content['blocked_edges'] as List)
      .map((edge) => _edgeKey((edge as List)[0] as int, edge[1] as int))
      .toSet();
  final List<int> _path = [];
  final Set<int> _hintPathCells = {};
  bool _busy = false;
  String? _message;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _path.add(_start);
    for (final cell in widget.initialPath.skip(1)) {
      if (cell < 0 || cell >= _size * _size || !_adjacent(_path.last, cell) ||
          _hasWall(_path.last, cell) || _path.contains(cell)) {
        break;
      }
      _path.add(cell);
      if (cell == _goal) break;
    }
  }

  void _notifyDraft() => widget.onDraftChanged?.call(List<int>.unmodifiable(_path));

  String _edgeKey(int a, int b) => a < b ? '$a-$b' : '$b-$a';

  bool _hasWall(int a, int b) => _walls.contains(_edgeKey(a, b));

  bool _adjacent(int a, int b) {
    final ar = a ~/ _size, ac = a % _size;
    final br = b ~/ _size, bc = b % _size;
    return (ar - br).abs() + (ac - bc).abs() == 1;
  }

  Future<void> _tapCell(int cell) async {
    if (_busy) return;
    unawaited(AppFeedback.tap());
    if (_path.length > 1 && cell == _path[_path.length - 2]) {
      setState(() {
        _path.removeLast();
        _message = null;
        _error = false;
      });
      _notifyDraft();
      return;
    }
    if (cell == _path.last || _path.contains(cell)) return;
    if (!_adjacent(_path.last, cell) || _hasWall(_path.last, cell)) {
      setState(() {
        _message = 'هذا الممر مغلق';
        _error = true;
      });
      unawaited(AppFeedback.error());
      return;
    }
    final next = [..._path, cell];
    setState(() {
      _path
        ..clear()
        ..addAll(next);
      _message = null;
      _error = false;
    });
    _notifyDraft();
    if (cell == _goal) {
      setState(() => _busy = true);
      unawaited(AppFeedback.success());
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (mounted) await widget.onComplete(List<int>.unmodifiable(next));
    }
  }

  @override
  void didUpdateWidget(covariant MazeGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hintStage <= oldWidget.hintStage) return;
    final solution = List<int>.from(widget.content['solution'] as List? ?? const <int>[]);
    final revealCount = min(solution.length, widget.hintStage + 1);
    _hintPathCells
      ..clear()
      ..addAll(solution.take(revealCount));
    _message = 'أضيء لك جزء من المسار الصحيح. اتبعه بنفسك حتى الكنز.';
    _error = false;
  }

  void _reset() {
    if (_busy) return;
    setState(() {
      _path
        ..clear()
        ..add(_start);
      _message = null;
      _error = false;
    });
    _notifyDraft();
  }

  BorderSide _side(bool wall) => BorderSide(
        color: wall ? const Color(0xFF183B62) : const Color(0xFFB9DCCB),
        width: wall ? 3.0 : 1.0,
      );

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - 64;
    final cellExtent = (width / _size).clamp(25.0, 54.0).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const _MazeLegend(color: Color(0xFF2DAD74), label: 'بداية'),
            const SizedBox(width: 14),
            const _MazeLegend(color: Color(0xFFFFC247), label: 'الكنز'),
            const Spacer(),
            Text('${_path.length - 1} خطوة', style: const TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5EE),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFFB5D8C4), width: 2),
            ),
            child: SizedBox(
              width: cellExtent * _size,
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _size * _size,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _size,
                  mainAxisExtent: cellExtent,
                ),
                itemBuilder: (context, index) {
                  final row = index ~/ _size;
                  final col = index % _size;
                  final pathIndex = _path.indexOf(index);
                  final isStart = index == _start;
                  final isGoal = index == _goal;
                  final inPath = pathIndex >= 0;
                  final hintedPath = _hintPathCells.contains(index) && !inPath;
                  final topWall = row == 0 || _hasWall(index, index - _size);
                  final rightWall = col == _size - 1 || _hasWall(index, index + 1);
                  final bottomWall = row == _size - 1 || _hasWall(index, index + _size);
                  final leftWall = col == 0 || _hasWall(index, index - 1);
                  final background = isStart
                      ? const Color(0xFF2DAD74)
                      : isGoal
                          ? const Color(0xFFFFC247)
                          : inPath
                              ? const Color(0xFFB9EBD0)
                              : hintedPath
                                  ? const Color(0xFFFFE4A8)
                                  : Colors.white;
                  return Material(
                    color: background,
                    child: InkWell(
                      onTap: _busy ? null : () => _tapCell(index),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            top: _side(topWall),
                            right: _side(rightWall),
                            bottom: _side(bottomWall),
                            left: _side(leftWall),
                          ),
                        ),
                        child: isStart
                            ? const Icon(Icons.flag_rounded, color: Colors.white, size: 20)
                            : isGoal
                                ? const Icon(Icons.workspace_premium_rounded, color: Color(0xFF80510B), size: 21)
                                : inPath
                                    ? Icon(Icons.circle, color: const Color(0xFF218A5D), size: cellExtent * .22)
                                    : hintedPath
                                        ? Icon(Icons.arrow_forward_rounded, color: const Color(0xFF8A5B08), size: cellExtent * .30)
                                        : null,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_message != null)
          Text(_message!, textAlign: TextAlign.center,
            style: TextStyle(color: _error ? Colors.red.shade700 : AbqariColors.green, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _busy ? null : _reset,
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('إعادة المحاولة'),
        ),
      ],
    );
  }
}

class _MazeLegend extends StatelessWidget {
  const _MazeLegend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 11, height: 11, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(color: AbqariColors.muted, fontSize: 11, fontWeight: FontWeight.w800)),
  ]);
}

