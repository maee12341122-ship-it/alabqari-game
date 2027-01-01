import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/admin_access.dart';
import '../core/app_bootstrap.dart';
import '../core/api_client.dart';
import '../core/app_settings.dart';
import '../core/app_config.dart';
import '../core/attempt_cooldown_service.dart';
import '../core/hint_heart_service.dart';
import '../core/local_progress_store.dart';
import '../core/local_game_database.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import '../core/world_unlock_policy.dart';
import '../core/uqi_game_service.dart';
import 'uqi_game_screen.dart';
import 'account_screen.dart';
import 'admin_dashboard_screen.dart';
import 'achievements_screen.dart';
import 'levels_screen.dart';
import 'engagement_hub_screen.dart';
import 'store_screen.dart';

/// Startup data resolved from the local store and bundled catalog.
/// Production normally loads it inside HomeScreen; tests can inject the same
/// data before the first frame to keep database I/O outside FakeAsync.
class HomeStartupSnapshot {
  const HomeStartupSnapshot({
    required this.catalog,
    required this.wallet,
    required this.progress,
    required this.streakDays,
    required this.displayName,
    required this.activeLevelId,
    required this.gameSession,
    this.isGuestPlayer = true,
    this.onGameSessionReady,
  });

  final GameCatalog catalog;
  final Map<String, int> wallet;
  final Map<String, LevelProgress> progress;
  final int streakDays;
  final String displayName;
  final String? activeLevelId;
  final Map<String, dynamic>? gameSession;
  final bool isGuestPlayer;
  final VoidCallback? onGameSessionReady;
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.startupSnapshot});

  final HomeStartupSnapshot? startupSnapshot;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver, RouteAware {
  late final Future<GameCatalog> _catalogFuture =
      widget.startupSnapshot == null
          ? _loadCatalog()
          : Future<GameCatalog>.value(widget.startupSnapshot!.catalog);
  GameCatalog? _publishedCatalogOverride;
  late final LocalProgressStore _store = ref.read(localProgressProvider);
  HomeStartupSnapshot? _startupSnapshot;
  final ApiClient _api = ApiClient();
  Timer? _syncTimer;
  Timer? _realtimeRefreshTimer;
  Timer? _contentRefreshTimer;
  RealtimeChannel? _realtimeChannel;
  String? _realtimePlayerId;
  StreamSubscription<AuthState>? _authSubscription;
  bool _syncInFlight = false;
  Map<String, int> _wallet = {'xp': 0, 'coins': 0};
  int _completed = 0;
  int _streakDays = 0;
  String _playerDisplayName = 'لاعب العبقري';
  bool _isGuestPlayer = true;
  Map<String, LevelProgress> _progressCache = {};
  GameLevel? _resumeLevel;
  List<GameLevel> _resumeWorldLevels = const <GameLevel>[];
  Map<String, dynamic>? _resumeSession;
  bool _startupResumeDecisionMade = false;
  String? _adminRole;
  int _adminCheckGeneration = 0;
  List<Map<String, dynamic>> _worldPairRewards = [];
  List<Map<String, dynamic>> _notifications = [];
  bool _cloudPanelsLoading = false;
  String? _claimingRewardPair;
  DateTime? _lastCloudPanelRefresh;
  int _cloudPanelGeneration = 0;

  static const String _publishedCatalogCacheKey = 'alabqari.published_catalog.v2';
  PageRoute<dynamic>? _subscribedRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) appRouteObserver.unsubscribe(this);
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    if (!mounted) return;
    unawaited(_refreshStats());
    unawaited(_refreshCloudPanels(force: true));
  }

  Future<GameCatalog> _loadCatalog() async {
    // The bundled catalog guarantees first-run play. A previously downloaded
    // catalog is preferred so recently published content remains playable
    // after an app restart with no connection.
    debugPrint('[cold-resume] HomeScreen catalog: loading bundled asset');
    final raw = await rootBundle.loadString('assets/content/levels.json');
    final bundled = GameCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    debugPrint(
      '[cold-resume] HomeScreen catalog: bundled catalog ready '
      '(${bundled.worlds.length} worlds)',
    );

    // Local published-catalog cache and cloud refresh are optional upgrades.
    // They must never delay the packaged catalog or the first playable frame.
    unawaited(_applyCachedPublishedCatalog());
    if (AppConfig.supabaseConfigured) {
      unawaited(_refreshPublishedCatalog(bundled));
    }
    return bundled;
  }

  Future<void> _applyCachedPublishedCatalog() async {
    try {
      debugPrint('[cold-resume] HomeScreen catalog: reading optional local cache');
      // This cache lookup is background-only and never blocks first-run
      // navigation. Avoid Future.timeout here: its timer can outlive a widget
      // test's HomeScreen and leave a pending FakeAsync timer after disposal.
      final cached = await LocalGameKeyValueStore.instance
          .getString(_publishedCatalogCacheKey);
      if (cached == null || cached.isEmpty) return;

      final decoded = jsonDecode(cached);
      if (decoded is! Map) return;
      final candidate = GameCatalog.fromJson(
        Map<String, dynamic>.from(decoded),
      );
      if (candidate.worlds.isEmpty ||
          candidate.worlds.any((world) => world.levels.isEmpty)) {
        return;
      }
      final combined = await _mergeUqiPublishedStages(candidate);
      if (!mounted || _publishedCatalogOverride != null) return;

      setState(() => _publishedCatalogOverride = combined);
      unawaited(_refreshStats());
    } catch (_) {
      // A corrupt, unavailable, or slow cache never blocks offline play.
    }
  }

  Future<void> _refreshPublishedCatalog(GameCatalog fallback) async {
    try {
      final base = await _loadPublishedCatalog(fallback)
          .timeout(const Duration(seconds: 12));
      final published = await _mergeUqiPublishedStages(base);
      if (published.worlds.isNotEmpty &&
          published.worlds.every((world) => world.levels.isNotEmpty)) {
        await LocalGameKeyValueStore.instance.setString(
          _publishedCatalogCacheKey,
          jsonEncode(published.toJson()),
        );
      }
      if (!mounted) return;
      setState(() => _publishedCatalogOverride = published);
      await _refreshStats();
    } catch (_) {
      // Keep the last downloaded catalog and bundled catalog playable offline.
    }
  }


  /// UQI is an additive source for new stages only. The first ten Little
  /// Genius worlds and their 1,000 existing stages are left untouched.
  /// UQI is an additive source for new stages only. The first ten Little
  /// Genius worlds and their 1,000 existing stages are left untouched.
  Future<GameCatalog> _mergeUqiPublishedStages(GameCatalog base) async {
    try {
      final summaries = await UqiGameService.worlds()
          .timeout(const Duration(seconds: 8));
      final legacyWorlds = base.worlds
          .where((world) => !world.id.startsWith('uqi-world-'))
          .toList();
      final cachedUqiWorlds = <String, GameWorld>{
        for (final world in base.worlds)
          if (world.id.startsWith('uqi-world-')) world.id: world,
      };
      final additionalWorlds = <GameWorld>[];

      for (final summary in summaries) {
        // Stages 1–1,000 are legacy-preservation slots; new Little Genius
        // stages belong to worlds 11–50, without renumbering old content.
        if (summary.worldNumber <= 10 || summary.publishedStages <= 0) continue;
        final rows = await UqiGameService.stages(summary.worldNumber)
            .timeout(const Duration(seconds: 8));
        final incoming = <GameLevel>[];
        for (final stage in rows.where((item) => item.isPlayable)) {
          if (stage.stageNumber <= 1000) continue;
          incoming.add(GameLevel(
            id: 'uqi:little_genius:${stage.stageNumber}',
            number: stage.stageInWorld,
            title: 'مرحلة ${stage.stageInWorld}',
            difficulty: (stage.difficulty ?? stage.difficultyTier) <= 2
                ? 'easy'
                : (stage.difficulty ?? stage.difficultyTier) == 3
                    ? 'medium'
                    : 'hard',
            content: {
              'kind': 'uqi',
              'uqi_game_code': 'little_genius',
              'uqi_stage_number': stage.stageNumber,
              'uqi_engine': stage.engine,
              'uqi_engine_mode': stage.engineMode,
              'uqi_difficulty': stage.difficulty ?? stage.difficultyTier,
            },
          ));
        }
        if (incoming.isEmpty) continue;
        final id = 'uqi-world-${summary.worldNumber}';
        final prior = cachedUqiWorlds[id];
        final byId = <String, GameLevel>{
          for (final level in (prior?.levels ?? const <GameLevel>[]))
            level.id: level,
          for (final level in incoming) level.id: level,
        };
        additionalWorlds.add(GameWorld(
          id: id,
          slug: id,
          title: summary.titleAr,
          description: summary.themeCode,
          modeKey: 'uqi',
          levels: byId.values.toList(growable: false),
        ));
      }
      additionalWorlds.sort((a, b) {
        final aNumber = int.tryParse(a.id.replaceFirst('uqi-world-', '')) ?? 0;
        final bNumber = int.tryParse(b.id.replaceFirst('uqi-world-', '')) ?? 0;
        return aNumber.compareTo(bNumber);
      });
      // Preserve the precise existing display/unlock order for legacy worlds.
      return GameCatalog([...legacyWorlds, ...additionalWorlds]);
    } catch (error) {
      // Auth/network failure never blocks the local/legacy catalog.
      debugPrint('UQI catalog unavailable; keeping game catalog: $error');
      return base;
    }
  }

  Future<GameCatalog> _loadPublishedCatalog(GameCatalog bundled) async {
    final client = Supabase.instance.client;
    final worldRows = await client
        .from('game_worlds')
        .select('id,slug,title_ar,description_ar,sort_order')
        .eq('status', 'published')
        .order('sort_order');
    if (worldRows.isEmpty) return bundled;
    final worlds = worldRows.map((row) => Map<String, dynamic>.from(row)).toList();
    final worldIds = worlds.map((row) => row['id'] as String).toList();

    final modeRows = await client
        .from('game_modes')
        .select('id,world_id,mode_key,title_ar,sort_order')
        .inFilter('world_id', worldIds)
        .eq('status', 'published')
        .order('sort_order');
    if (modeRows.isEmpty) return bundled;
    final modes = modeRows.map((row) => Map<String, dynamic>.from(row)).toList();
    final modeIds = modes.map((row) => row['id'] as String).toList();

    const pageSize = 250;
    final levels = <Map<String, dynamic>>[];
    for (var offset = 0; offset < 10000; offset += pageSize) {
      final page = await client
          .from('game_levels')
          .select('id,mode_id,level_number,title_ar,difficulty,status,content_version')
          .inFilter('mode_id', modeIds)
          .eq('status', 'published')
          .order('level_number')
          .range(offset, offset + pageSize - 1);
      final rows = page.map((row) => Map<String, dynamic>.from(row)).toList();
      levels.addAll(rows);
      if (rows.length < pageSize) break;
    }
    if (levels.isEmpty) return bundled;
    final levelIds = levels.map((row) => row['id'] as String).toList();

    final contentByLevel = <String, Map<String, dynamic>>{};
    for (var offset = 0; offset < levelIds.length; offset += 200) {
      final batchIds = levelIds.skip(offset).take(200).toList();
      final contentRows = await client
          .from('level_content')
          .select('level_id,content')
          .inFilter('level_id', batchIds);
      for (final row in contentRows) {
        contentByLevel[row['level_id'] as String] =
            Map<String, dynamic>.from(row['content'] as Map);
      }
    }
    if (contentByLevel.length != levels.length) return bundled;

    final resultWorlds = <GameWorld>[];
    for (final world in worlds) {
      final worldModes = modes.where((mode) => mode['world_id'] == world['id']).toList();
      final worldModeIds = worldModes.map((mode) => mode['id'] as String).toSet();
      final worldLevels = levels.where((level) => worldModeIds.contains(level['mode_id'])).map((level) {
        final id = level['id'] as String;
        return GameLevel(
          id: id,
          number: (level['level_number'] as num).toInt(),
          title: level['title_ar'] as String? ?? 'مرحلة ${level['level_number']}',
          difficulty: level['difficulty'] as String? ?? 'easy',
          content: contentByLevel[id]!,
          contentVersion: (level['content_version'] as num?)?.toInt() ?? 1,
        );
      }).toList(growable: false);
      if (worldLevels.isEmpty || worldModes.isEmpty) continue;
      resultWorlds.add(GameWorld(
        id: world['id'] as String,
        slug: world['slug'] as String,
        title: world['title_ar'] as String,
        description: world['description_ar'] as String? ?? '',
        modeKey: worldModes.first['mode_key'] as String,
        levels: worldLevels,
      ));
    }
    return resultWorlds.isEmpty ? bundled : GameCatalog(resultWorlds);
  }

  Future<void> _refreshStats() async {
    final startup = _startupSnapshot;
    debugPrint('[cold-resume] HomeScreen refresh: reading wallet');
    final wallet = startup?.wallet ?? await _store.wallet();
    debugPrint('[cold-resume] HomeScreen refresh: reading progress');
    final progress = startup?.progress ?? await _store.allProgress();
    final streak = startup?.streakDays ?? await _store.streakDays();
    var displayName = startup?.displayName ?? await _store.displayName();
    var isGuestPlayer = startup?.isGuestPlayer ?? true;

    // The injected snapshot is already resolved from local storage. Normal
    // production startup keeps the live cloud-profile lookup and offline path.
    if (startup == null) {
      try {
        final user = AppConfig.supabaseConfigured
            ? Supabase.instance.client.auth.currentUser
            : null;
        isGuestPlayer = user == null;
        final playerId = await _store.activePlayerId();
        if (user != null &&
            playerId != null &&
            displayName == 'لاعب العبقري') {
          final profile = await Supabase.instance.client
              .from('player_profiles')
              .select('display_name')
              .eq('id', playerId)
              .maybeSingle()
              .timeout(const Duration(seconds: 5));
          final remoteName = profile?['display_name']?.toString().trim();
          if (remoteName != null && remoteName.isNotEmpty) {
            displayName = remoteName;
            await _store.setDisplayName(remoteName);
          }
        }
      } catch (_) {
        // The last locally cached player name remains visible offline.
      }
    }

    debugPrint('[cold-resume] HomeScreen refresh: waiting for catalog');
    final catalog = _publishedCatalogOverride ??
        (startup == null ? await _catalogFuture : startup.catalog);
    debugPrint(
      '[cold-resume] HomeScreen refresh: catalog ready '
      '(${catalog.worlds.length} worlds)',
    );
    final currentLevels = catalog.worlds.expand((world) => world.levels);
    final completed =
        currentLevels.where((level) => _isCompleted(level, progress)).length;
    debugPrint('[cold-resume] HomeScreen refresh: reading active level');
    final activeLevelId =
        startup == null ? await _store.activeLevelId() : startup.activeLevelId;

    GameLevel? resume;
    if (activeLevelId != null) {
      for (final level in currentLevels) {
        if (level.id == activeLevelId) {
          resume = level;
          break;
        }
      }
    }
    final resumeLevel =
        resume != null && !_isCompleted(resume, progress) ? resume : null;
    List<GameLevel> resumeWorldLevels = const <GameLevel>[];
    Map<String, dynamic>? resumeSession;
    if (resumeLevel != null) {
      debugPrint('[cold-resume] HomeScreen refresh: resolving saved session');
      for (final world in catalog.worlds) {
        if (world.levels.any((item) => item.id == resumeLevel.id)) {
          resumeWorldLevels = world.levels;
          break;
        }
      }
      resumeSession = startup == null
          ? await _store.gameSessionFor(levelId: resumeLevel.id)
          : startup.gameSession;
      debugPrint('[cold-resume] HomeScreen refresh: saved session resolved');
    }
    if (resume != null && resumeLevel == null) {
      await _store.clearActiveLevel(expectedLevelId: resume.id);
      await _store.clearGameSession(levelId: resume.id);
    }
    if (!mounted) return;
    setState(() {
      _wallet = wallet;
      _completed = completed;
      _streakDays = streak;
      _playerDisplayName = displayName;
      _isGuestPlayer = isGuestPlayer;
      _progressCache = progress;
      _resumeLevel = resumeLevel;
      _resumeWorldLevels = resumeWorldLevels;
      _resumeSession = resumeSession;
    });
    // Consume the injected snapshot once; all later refreshes read current
    // local state again instead of retaining a stale test/startup snapshot.
    if (identical(_startupSnapshot, startup)) {
      _startupSnapshot = null;
    }

    // Decide once per HomeScreen lifetime whether this cold launch should
    // reopen an unfinished saved stage. Unknown IDs remain pending for a later
    // published-catalog refresh rather than being discarded.
    if (!_startupResumeDecisionMade &&
        (activeLevelId == null || activeLevelId.isEmpty || resume != null)) {
      _startupResumeDecisionMade = true;
      if (resumeLevel != null) {
        debugPrint('[cold-resume] HomeScreen refresh: scheduling GameScreen route');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          debugPrint('[cold-resume] HomeScreen: pushing GameScreen route');
          Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => resumeLevel.content['kind'] == 'uqi'
                ? UqiGameScreen(level: resumeLevel)
                : GameScreen(
                    level: resumeLevel,
                    worldLevels: resumeWorldLevels,
                    friendChallengeId: resumeSession?['friend_challenge_id']?.toString(),
                    dailyChallengeId: resumeSession?['daily_challenge_id']?.toString(),
                    tournamentRoundId: resumeSession?['tournament_round_id']?.toString(),
                    onSessionReady: startup?.onGameSessionReady,
                  ),
          ));
        });
      }
    }
  }

  bool _isCompleted(GameLevel level, Map<String, LevelProgress> progress) {
    final saved = progress[level.id];
    // Completion is durable player progress. A content revision must not
    // erase the player's completed-stage count or re-lock later stages.
    return saved?.completed == true;
  }

  List<bool> _worldUnlockStates(GameCatalog catalog) {
    final completedIds = _progressCache.entries
        .where((entry) => entry.value.completed)
        .map((entry) => entry.key)
        .toSet();
    final levelIds = catalog.worlds
        .map((world) => world.levels.map((level) => level.id).toList(growable: false))
        .toList(growable: false);
    return calculateWorldUnlockStates(levelIds, completedIds);
  }

  List<GameWorld> _unlockedWorlds(GameCatalog catalog) {
    final states = _worldUnlockStates(catalog);
    return [
      for (var index = 0; index < catalog.worlds.length; index++)
        if (states[index]) catalog.worlds[index],
    ];
  }

  bool _isWorldUnlocked(GameCatalog catalog, int index) {
    final states = _worldUnlockStates(catalog);
    return index >= 0 && index < states.length && states[index];
  }
  List<GameLevel> _playableLevels(GameWorld world) {
    final playable = <GameLevel>[];
    for (var index = 0; index < world.levels.length; index++) {
      final level = world.levels[index];
      final completed = _isCompleted(level, _progressCache);
      final nextInSequence = index == 0 ||
          _isCompleted(world.levels[index - 1], _progressCache);
      if (completed || nextInSequence) {
        playable.add(level);
      } else {
        break;
      }
    }
    return playable;
  }

  Future<void> _refreshCloudPanels({bool force = false}) async {
    if ((_cloudPanelsLoading && !force) || !AppConfig.supabaseConfigured || !AppConfig.apiConfigured) return;
    final generation = ++_cloudPanelGeneration;
    final now = DateTime.now();
    if (!force && _lastCloudPanelRefresh != null &&
        now.difference(_lastCloudPanelRefresh!) < const Duration(minutes: 1)) {
      return;
    }
    _lastCloudPanelRefresh = now;
    _cloudPanelsLoading = true;
    try {
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      final playerId = await _store.activePlayerId();
      if (token == null || playerId == null || playerId.isEmpty) {
        if (mounted && generation == _cloudPanelGeneration) {
          setState(() { _worldPairRewards = []; _notifications = []; });
        }
        return;
      }
      try {
        final pairs = await _api.getWorldPairRewards(accessToken: token, playerId: playerId);
        if (mounted && generation == _cloudPanelGeneration) setState(() => _worldPairRewards = pairs);
      } catch (_) {
        // Keep the last successful reward snapshot available while offline.
      }
      try {
        final notifications = await _api.getNotifications(accessToken: token, playerId: playerId);
        if (mounted && generation == _cloudPanelGeneration) setState(() => _notifications = notifications);
      } catch (_) {
        // Notifications are optional while offline; never block local gameplay.
      }
    } finally {
      if (generation == _cloudPanelGeneration) _cloudPanelsLoading = false;
    }
  }

  Future<void> _claimWorldPairReward(Map<String, dynamic> pair) async {
    final playerId = await _store.activePlayerId();
    if (!mounted) return;
    final token = AppConfig.supabaseConfigured
        ? Supabase.instance.client.auth.currentSession?.accessToken
        : null;
    final pairNumber = (pair['pairNumber'] as num?)?.toInt();
    if (playerId == null || token == null || pairNumber == null) return;
    setState(() => _claimingRewardPair = pairNumber.toString());
    try {
      final result = await _api.claimWorldPairReward(
        accessToken: token,
        playerId: playerId,
        pairNumber: pairNumber,
        requestId: _store.createOperationId(),
      );
      final wallet = await _api.getProgress(accessToken: token, playerId: playerId);
      final cloudWallet = wallet['wallet'];
      if (cloudWallet is Map) {
        await _store.setCloudWallet(
          coins: (cloudWallet['coins_balance'] as num?)?.toInt() ?? 0,
          xp: (cloudWallet['xp_balance'] as num?)?.toInt() ?? 0,
        );
      }
      await _refreshStats();
      await _refreshCloudPanels(force: true);
      if (!mounted) return;
      final coins = (result['coins_awarded'] as num?)?.toInt() ?? 0;
      final xp = (result['xp_awarded'] as num?)?.toInt() ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result['already_claimed'] == true
            ? 'سبق استلام هذه المكافأة.'
            : 'مبروك! حصلت على $coins عملة و$xp XP.'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.toString().contains('world_pair_not_completed')
            ? 'أكمل جميع مراحل العالمين أولاً.'
            : 'تعذر استلام المكافأة. تحقق من الاتصال ثم أعد المحاولة.'),
      ));
    } finally {
      if (mounted) setState(() => _claimingRewardPair = null);
    }
  }

  Future<void> _openNotifications() async {
    await _refreshCloudPanels(force: true);
    if (!mounted) return;
    final playerId = await _store.activePlayerId();
    if (!mounted) return;
    final token = AppConfig.supabaseConfigured
        ? Supabase.instance.client.auth.currentSession?.accessToken
        : null;
    final rows = List<Map<String, dynamic>>.from(_notifications);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogStateContext, updateDialog) => AlertDialog(
          title: const Text('إشعارات اللعبة'),
          content: SizedBox(
            width: 420,
            height: 420,
            child: rows.isEmpty
                ? const Center(child: Text('لا توجد إشعارات حالياً.'))
                : ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const Divider(height: 16),
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      final isRead = row['read_at'] != null;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(isRead ? Icons.drafts_outlined : Icons.mark_email_unread_rounded,
                            color: isRead ? AbqariColors.muted : AbqariColors.turquoise),
                        title: Text(row['title_ar']?.toString() ?? 'إشعار'),
                        subtitle: Text('${row['body_ar'] ?? ''}\n${row['created_at'] ?? ''}'),
                        trailing: isRead ? const Icon(Icons.check, color: AbqariColors.success) : TextButton(
                          onPressed: token == null || playerId == null ? null : () async {
                            try {
                              await _api.markNotificationRead(
                                accessToken: token,
                                playerId: playerId,
                                notificationId: row['id'].toString(),
                              );
                              row['read_at'] = DateTime.now().toIso8601String();
                              updateDialog(() {});
                              if (mounted) {
                                setState(() {
                                  _notifications = rows;
                                });
                              }
                            } catch (_) {
                              if (dialogContext.mounted) {
                                ScaffoldMessenger.of(dialogContext).showSnackBar(
                                  const SnackBar(content: Text('تعذر تحديث حالة الإشعار.')),
                                );
                              }
                            }
                          },
                          child: const Text('تمت القراءة'),
                        ),
                      );
                    },
                  ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق'))],
        ),
      ),
    );
  }

  Future<void> _syncPendingHintUnlocks() async {
    if (!AppConfig.supabaseConfigured) return;
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null) return;
      final playerId = await _store.activePlayerId();
      if (playerId == null) return;
      await HintHeartService.instance.syncPendingHints(playerId: playerId);
    } catch (_) {
      // Pending hint reservations remain local and retry on the next resume.
    }
  }

  Future<void> _syncPendingAttemptFailures({
    required String accessToken,
    required String playerId,
  }) async {
    final guard = AttemptCooldownService.instance;
    final pending = await guard.pendingEventsFor(playerId);
    for (final event in pending) {
      final requestId = event['request_id']?.toString();
      final levelId = event['level_id']?.toString();
      final occurredAt = event['created_at']?.toString();
      if (requestId == null || levelId == null || occurredAt == null) continue;
      try {
        await _api.registerFailedAttempt(
          accessToken: accessToken,
          requestId: requestId,
          playerId: playerId,
          levelId: levelId,
          occurredAt: occurredAt,
        );
        await guard.markEventSynced(requestId);
      } catch (error) {
        if (error is ApiException &&
            const {400, 403, 404, 422}.contains(error.statusCode)) {
          await guard.markEventFailed(
            requestId,
            reason: 'http_${error.statusCode}',
          );
          // A permanently invalid event is terminal; continue with the next
          // chronological event rather than blocking the whole outbox forever.
          continue;
        }
        await guard.markEventRetry(requestId);
        // Preserve chronological order. Replaying later events first could
        // change the two-mistake window after an intermittent network failure.
        break;
      }
    }
  }

  Future<String?> _resolveCloudPlayerId() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    final token = client.auth.currentSession?.accessToken;
    if (user == null || token == null) return null;
    final mapped = await _store.playerForUser(user.id);
    final active = await _store.activePlayerId();
    if (mapped != null && mapped.isNotEmpty) {
      if (active != mapped) await _store.setActivePlayerId(mapped);
      return mapped;
    }
    // A verified email session can exist even when profile bootstrap failed
    // on the first attempt. Retry silently whenever connectivity returns.
    try {
      final raw = await client.rpc(
        'ensure_single_player_profile_secure',
        params: {'p_preferred_player_id': active},
      ).timeout(const Duration(seconds: 8));
      final id = raw?.toString() ?? '';
      if (id.isEmpty || id == 'null') return null;
      await _store.rememberPlayerForUser(userId: user.id, playerId: id);
      if (active != id) await _store.setActivePlayerId(id);
      return id;
    } catch (_) {
      return null;
    }
  }

  Future<void> _syncOfflineAttemptOutbox({
    required String playerId,
    required String accessToken,
    required String userId,
  }) async {
    final pending = await _store.pendingOfflineAttempts(userId: userId);
    var acceptedAny = false;
    for (final item in pending) {
      final requestId = item['request_id']?.toString();
      final levelId = item['level_id']?.toString();
      final answers = item['answers'];
      if (requestId == null || levelId == null || answers is! Map) continue;
      try {
        final response = await _api.submitOfflineAttempt(
          accessToken: accessToken,
          requestId: requestId,
          playerId: playerId,
          levelId: levelId,
          contentVersion: (item['content_version'] as num?)?.toInt() ?? 1,
          elapsedSeconds: (item['elapsed_seconds'] as num?)?.toInt() ?? 30,
          answers: Map<String, dynamic>.from(answers),
          friendChallengeId: item['friend_challenge_id']?.toString(),
          dailyChallengeId: item['daily_challenge_id']?.toString(),
          tournamentRoundId: item['tournament_round_id']?.toString(),
        );
        final evaluation = response['evaluation'];
        if (evaluation is Map && evaluation['accepted'] == true) {
          final catalog = _publishedCatalogOverride ?? await _catalogFuture;
          GameLevel? localLevel;
          for (final world in catalog.worlds) {
            for (final level in world.levels) {
              if (level.id == levelId) {
                localLevel = level;
                break;
              }
            }
            if (localLevel != null) break;
          }
          if (localLevel != null &&
              localLevel.contentVersion == (item['content_version'] as num?)?.toInt()) {
            await _store.markLevelServerVerified(
              level: localLevel,
              score: (evaluation['score'] as num?)?.toInt() ?? 0,
              stars: (evaluation['stars'] as num?)?.toInt() ?? 0,
            );
          }
          await _store.markOfflineAttemptSynced(requestId);
          acceptedAny = true;
        } else {
          await _store.markOfflineAttemptBlocked(requestId, 'server_rejected_result');
        }
      } on ApiException catch (error) {
        if (const {400, 403, 404, 422}.contains(error.statusCode)) {
          await _store.markOfflineAttemptBlocked(
            requestId,
            error.payload['error']?.toString() ?? 'permanent_server_rejection',
          );
          continue;
        }
        // Keep the remaining chronological queue for the next online window.
        break;
      } catch (_) {
        break;
      }
    }
    if (acceptedAny) {
      // Bring the local wallet and verification flags back to the authoritative
      // server snapshot after one or more queued completions were accepted.
      try {
        final cloud = await _api.getProgress(
          accessToken: accessToken,
          playerId: playerId,
        );
        final progress = cloud['progress'];
        if (progress is List) await _store.importCloudProgress(progress);
        final wallet = cloud['wallet'];
        if (wallet is Map) {
          await _store.setCloudWallet(
            coins: (wallet['coins_balance'] as num?)?.toInt() ?? 0,
            xp: (wallet['xp_balance'] as num?)?.toInt() ?? 0,
          );
        }
        if (mounted) await _refreshStats();
      } catch (_) {
        // Accepted results remain synced; the next refresh can update wallet UI.
      }
    }
  }

  Future<void> _trySyncPending() async {
    if (_syncInFlight || !mounted || !AppConfig.supabaseConfigured || !AppConfig.apiConfigured) return;
    _syncInFlight = true;
    try {
      final client = Supabase.instance.client;
      final token = client.auth.currentSession?.accessToken;
      final userId = client.auth.currentUser?.id;
      if (token == null || userId == null) return;
      final playerId = await _resolveCloudPlayerId();
      if (playerId == null) return;
      await _syncOfflineAttemptOutbox(playerId: playerId, accessToken: token, userId: userId);
      await _syncPendingAttemptFailures(accessToken: token, playerId: playerId);
      if (!(await _store.hasPendingSync())) return;
      final syncedRevision = await _store.pendingSyncRevision();
      final rows = await _store.exportSyncProgress();
      if (rows.isEmpty) {
        await _store.markPendingSyncCompleted(syncedRevision: syncedRevision);
        return;
      }
      await _api.claimGuestProgress(
        accessToken: token,
        playerId: playerId,
        claimId: await _store.pendingSyncOperationId(playerId: playerId),
        progress: rows,
      );
      final cloud = await _api.getProgress(accessToken: token, playerId: playerId);
      final progress = cloud['progress'];
      if (progress is List) await _store.importCloudProgress(progress);
      final wallet = cloud['wallet'];
      if (wallet is Map) {
        await _store.setCloudWallet(
          coins: (wallet['coins_balance'] as num?)?.toInt() ?? 0,
          xp: (wallet['xp_balance'] as num?)?.toInt() ?? 0,
        );
      }
      // Only close this outbox batch after both claim and cloud refresh succeeded.
      // If connectivity drops in between, the same claimId is retried idempotently.
      await _store.markPendingSyncCompleted(syncedRevision: syncedRevision);
      if (mounted) await _refreshStats();
    } catch (_) {
      // Retain the local outbox marker; the next foreground tick retries.
    } finally {
      _syncInFlight = false;
    }
  }

  Future<void> _refreshAdminAccess() async {
    if (!mounted) return;
    final generation = ++_adminCheckGeneration;
    String? role;
    try {
      if (AppConfig.supabaseConfigured) {
        final client = Supabase.instance.client;
        final user = client.auth.currentUser;
        if (user != null) {
          final record = await client
              .from('admin_members')
              .select('role,is_active')
              .eq('user_id', user.id)
              .maybeSingle()
              .timeout(const Duration(seconds: 5));
          // Ignore a late response if the active account changed while it loaded.
          if (client.auth.currentUser?.id != user.id) return;
          if (isAuthorizedAdminRecord(record)) {
            role = record?['role']?.toString();
          }
        }
      }
    } catch (_) {
      // A failed role lookup must never grant admin visibility.
      role = null;
    }
    if (mounted && generation == _adminCheckGeneration && _adminRole != role) {
      setState(() => _adminRole = role);
    }
  }

  Future<void> _ensureHomeRealtimeSubscription() async {
    if (!AppConfig.supabaseConfigured) return;
    final playerId = await _store.activePlayerId();
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (playerId == null || token == null) {
      final old = _realtimeChannel;
      _realtimeChannel = null;
      _realtimePlayerId = null;
      if (old != null) unawaited(Supabase.instance.client.removeChannel(old));
      return;
    }
    if (_realtimePlayerId == playerId && _realtimeChannel != null) return;
    final old = _realtimeChannel;
    _realtimeChannel = null;
    if (old != null) unawaited(Supabase.instance.client.removeChannel(old));
    _realtimePlayerId = playerId;
    final filter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'player_id',
      value: playerId,
    );
    var channel = Supabase.instance.client.channel('alabqari-home-$playerId');
    for (final table in const [
      'player_wallets',
      'player_progress',
      'player_task_progress',
      'player_achievements',
      'player_notifications',
      'season_player_scores',
      'challenge_results',
      'friend_challenge_entries',
    ]) {
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        filter: filter,
        callback: (_) => _scheduleHomeRealtimeRefresh(),
      );
    }
    for (final table in const [
      'game_worlds',
      'game_modes',
      'game_levels',
      'level_content',
    ]) {
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => _schedulePublishedContentRefresh(),
      );
    }
    channel = channel
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'friend_challenges',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'creator_player_id', value: playerId),
        callback: (_) => _scheduleHomeRealtimeRefresh(),
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'friend_challenges',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'opponent_player_id', value: playerId),
        callback: (_) => _scheduleHomeRealtimeRefresh(),
      );
    _realtimeChannel = channel;
    channel.subscribe();
  }

  void _schedulePublishedContentRefresh() {
    _contentRefreshTimer?.cancel();
    _contentRefreshTimer = Timer(const Duration(milliseconds: 900), () async {
      if (!mounted) return;
      try {
        final bundled = _publishedCatalogOverride ?? await _catalogFuture;
        await _refreshPublishedCatalog(bundled);
      } catch (_) {
        // Keep the last good catalog if a publication update is temporarily unavailable.
      }
    });
  }

  void _scheduleHomeRealtimeRefresh() {
    _realtimeRefreshTimer?.cancel();
    _realtimeRefreshTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      unawaited(_refreshStats());
      unawaited(_refreshCloudPanels(force: true));
    });
  }

  void _attachAuthListener() {
    if (_authSubscription != null || !AppConfig.supabaseConfigured) return;
    try {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
          if (state.event == AuthChangeEvent.signedIn && mounted) {
            unawaited(_ensureHomeRealtimeSubscription());
            unawaited(_refreshStats());
            unawaited(_refreshAdminAccess());
            unawaited(_trySyncPending());
            unawaited(_syncPendingHintUnlocks());
            unawaited(_refreshCloudPanels(force: true));
          } else if (state.event == AuthChangeEvent.signedOut && mounted) {
            final old = _realtimeChannel;
            _realtimeChannel = null;
            _realtimePlayerId = null;
            if (old != null) unawaited(Supabase.instance.client.removeChannel(old));
            _adminCheckGeneration++;
            _cloudPanelGeneration++;
            setState(() {
              _adminRole = null;
              _worldPairRewards = [];
              _notifications = [];
            });
          }
      });
    } catch (_) {
      // Supabase may not be initialized until the post-frame bootstrap finishes.
    }
  }

  @override
  void initState() {
    super.initState();
    _startupSnapshot = widget.startupSnapshot;
    WidgetsBinding.instance.addObserver(this);
    AppBootstrap.revision.addListener(_onBootstrapChanged);
    LocalProgressStore.activePlayerRevision.addListener(_onActivePlayerChanged);
    _attachAuthListener();
    unawaited(_ensureHomeRealtimeSubscription());
    unawaited(_refreshStats());
    unawaited(_refreshAdminAccess());
    unawaited(_trySyncPending());
    unawaited(_syncPendingHintUnlocks());
    unawaited(_refreshCloudPanels(force: true));
    _syncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      unawaited(_trySyncPending());
      unawaited(_syncPendingHintUnlocks());
      unawaited(_refreshCloudPanels());
    });
  }

  void _onBootstrapChanged() {
    if (!mounted || !AppBootstrap.supabaseReady) return;
    _attachAuthListener();
    unawaited(_ensureHomeRealtimeSubscription());
    unawaited(_refreshStats());
    unawaited(_refreshAdminAccess());
    unawaited(_trySyncPending());
    unawaited(_syncPendingHintUnlocks());
    unawaited(_refreshCloudPanels(force: true));
    unawaited(_refreshRemoteCatalogAfterBootstrap());
  }

  Future<void> _refreshRemoteCatalogAfterBootstrap() async {
    try {
      final current = _publishedCatalogOverride ?? await _catalogFuture;
      await _refreshPublishedCatalog(current);
    } catch (_) {
      // Bundled and previously cached content remain playable offline.
    }
  }

  void _onActivePlayerChanged() {
    if (!mounted) return;
    unawaited(_ensureHomeRealtimeSubscription());
    unawaited(_refreshStats());
    unawaited(_trySyncPending());
    unawaited(_syncPendingHintUnlocks());
    unawaited(_refreshCloudPanels(force: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    unawaited(_trySyncPending());
    unawaited(_syncPendingHintUnlocks());
    unawaited(_refreshStats());
    unawaited(_refreshCloudPanels(force: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    appRouteObserver.unsubscribe(this);
    AppBootstrap.revision.removeListener(_onBootstrapChanged);
    LocalProgressStore.activePlayerRevision.removeListener(_onActivePlayerChanged);
    _syncTimer?.cancel();
    _realtimeRefreshTimer?.cancel();
    _contentRefreshTimer?.cancel();
    final channel = _realtimeChannel;
    _realtimeChannel = null;
    if (channel != null) unawaited(Supabase.instance.client.removeChannel(channel));
    unawaited(_authSubscription?.cancel());
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: FutureBuilder<GameCatalog>(
            future: _catalogFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('تعذر تحميل محتوى اللعبة: ${snapshot.error}'),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final catalog = _publishedCatalogOverride ?? snapshot.data!;
              return RefreshIndicator(
                onRefresh: _refreshStats,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                      sliver: SliverToBoxAdapter(
                        child: _Header(
                          playerName: _playerDisplayName,
                          isGuest: _isGuestPlayer,
                          xp: _wallet['xp'] ?? 0,
                          coins: _wallet['coins'] ?? 0,
                          streak: _streakDays,
                          onAccount: () async {
                            unawaited(AppFeedback.tap());
                            await Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const AccountScreen(),
                            ));
                            await _refreshStats();
                          },
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverToBoxAdapter(
                        child: _HeroPanel(
                          completed: _completed,
                          total: catalog.worlds.fold<int>(
                            0,
                            (sum, world) => sum + world.levels.length,
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: Builder(builder: (context) {
                          final availableWorlds = _unlockedWorlds(catalog);
                          final dailyLevels = availableWorlds.expand(_playableLevels).toList(growable: false);
                          final dayOfYear = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
                          final dailyLevel = dailyLevels[dayOfYear % dailyLevels.length];
                          final dailyWorld = availableWorlds.firstWhere(
                            (world) => world.levels.any((level) => level.id == dailyLevel.id),
                          );
                          return _DailyChallengeCard(
                            level: dailyLevel,
                            onTap: () async {
                              unawaited(AppFeedback.tap());
                              await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => dailyLevel.content['kind'] == 'uqi'
                                    ? UqiGameScreen(level: dailyLevel)
                                    : GameScreen(level: dailyLevel, worldLevels: dailyWorld.levels),
                              ));
                              await _refreshStats();
                            },
                          );
                        }),
                      ),
                    ),
                    if (_resumeLevel != null)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: _ResumeLevelCard(
                            level: _resumeLevel!,
                            onTap: () async {
                              unawaited(AppFeedback.tap());
                              await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => _resumeLevel!.content['kind'] == 'uqi'
                                    ? UqiGameScreen(level: _resumeLevel!)
                                    : GameScreen(
                                        level: _resumeLevel!,
                                        worldLevels: _resumeWorldLevels,
                                        friendChallengeId: _resumeSession?['friend_challenge_id']?.toString(),
                                        dailyChallengeId: _resumeSession?['daily_challenge_id']?.toString(),
                                        tournamentRoundId: _resumeSession?['tournament_round_id']?.toString(),
                                      ),
                              ));
                              await _refreshStats();
                            },
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: FilledButton.icon(
                          onPressed: () async {
                            unawaited(AppFeedback.tap());
                            await Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const EngagementHubScreen()),
                            );
                            await _refreshStats();
                          },
                          icon: const Icon(Icons.emoji_events_rounded),
                          label: const Text('المهام والتحديات'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AbqariColors.navy,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                    ),
                    if (_worldPairRewards.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: _WorldPairRewardsPanel(
                            pairs: _worldPairRewards,
                            claimingPair: _claimingRewardPair,
                            onClaim: _claimWorldPairReward,
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: Row(children: [
                          Expanded(child: OutlinedButton.icon(
                            onPressed: _openNotifications,
                            icon: const Icon(Icons.notifications_active_rounded),
                            label: Text('الإشعارات (${_notifications.where((row) => row['read_at'] == null).length})'),
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                          )),
                          const SizedBox(width: 10),
                          Expanded(child: FilledButton.icon(
                            onPressed: () async {
                              await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => StoreScreen(store: _store),
                              ));
                              await _refreshStats();
                            },
                            icon: const Icon(Icons.storefront_rounded),
                            label: const Text('المتجر والشخصيات'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AbqariColors.turquoise,
                              foregroundColor: AbqariColors.text,
                              minimumSize: const Size.fromHeight(50),
                            ),
                          )),
                        ]),
                      ),
                    ),
                    if (_adminRole != null)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: FilledButton.icon(
                            onPressed: () async {
                              unawaited(AppFeedback.tap());
                              await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => const AdminDashboardScreen(),
                              ));
                              await _refreshAdminAccess();
                            },
                            icon: const Icon(Icons.admin_panel_settings_rounded),
                            label: Text('لوحة المشرف · ${adminRoleLabel(_adminRole!)}'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF6B45B7),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(52),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                      sliver: SliverToBoxAdapter(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            unawaited(AppFeedback.tap());
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const AchievementsScreen()),
                            );
                          },
                          icon: const Icon(Icons.emoji_events_rounded, color: Color(0xFFC58A16)),
                          label: const Text('إنجازاتي وميدالياتي'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            foregroundColor: AbqariColors.navy,
                            side: const BorderSide(color: AbqariColors.border),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                      sliver: SliverToBoxAdapter(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'العوالم',
                                style: TextStyle(
                                  color: Theme.of(context).brightness == Brightness.dark ? Colors.white : AbqariColors.navy,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            Text(
                              '${catalog.worlds.fold<int>(0, (sum, w) => sum + w.levels.length)} مرحلة',
                              style: const TextStyle(
                                color: AbqariColors.muted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final world = catalog.worlds[index];
                            final completedInWorld = world.levels
                                .where((level) => _isCompleted(level, _progressCache))
                                .length;
                            final unlocked = _isWorldUnlocked(catalog, index);
                            final alignRight = index.isEven;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                children: [
                                  if (index > 0)
                                    Align(
                                      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
                                      child: Container(
                                        margin: EdgeInsets.only(
                                          right: alignRight ? 38 : 0,
                                          left: alignRight ? 0 : 38,
                                        ),
                                        width: 4,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: unlocked ? AbqariColors.purple.withValues(alpha: 0.45) : AbqariColors.border,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  Align(
                                    alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
                                    child: SizedBox(
                                      width: MediaQuery.of(context).size.width * 0.82,
                                      height: 190,
                                      child: _WorldCard(
                                        world: world,
                                        index: index,
                                        unlocked: unlocked,
                                        completed: completedInWorld,
                                        total: world.levels.length,
                                        onTap: unlocked
                                            ? () async {
                                                unawaited(AppFeedback.tap());
                                                await Navigator.of(context).push(MaterialPageRoute(
                                                  builder: (_) => WorldLevelsScreen(world: world),
                                                ));
                                                await _refreshStats();
                                              }
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          childCount: catalog.worlds.length,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
}

class _WorldPairRewardsPanel extends StatelessWidget {
  const _WorldPairRewardsPanel({
    required this.pairs,
    required this.claimingPair,
    required this.onClaim,
  });

  final List<Map<String, dynamic>> pairs;
  final String? claimingPair;
  final ValueChanged<Map<String, dynamic>> onClaim;

  @override
  Widget build(BuildContext context) {
    final next = pairs.where((pair) => pair['claimed'] != true).cast<Map<String, dynamic>>().toList();
    if (next.isEmpty) return const SizedBox.shrink();
    final pair = next.first;
    final pairNumber = (pair['pairNumber'] as num?)?.toInt() ?? 1;
    final completed = (pair['completedLevels'] as num?)?.toInt() ?? 0;
    final total = (pair['totalLevels'] as num?)?.toInt() ?? 0;
    final ratio = total <= 0 ? 0.0 : (completed / total).clamp(0.0, 1.0).toDouble();
    final unlocked = pair['unlocked'] == true;
    final coins = (pair['rewardCoins'] as num?)?.toInt() ?? 0;
    final xp = (pair['rewardXp'] as num?)?.toInt() ?? 0;
    final busy = claimingPair == pairNumber.toString();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.card_giftcard_rounded, color: AbqariColors.gold),
            const SizedBox(width: 8),
            Expanded(child: Text('مكافأة العالمين ${pair['firstWorldNumber'] ?? (pairNumber * 2 - 1)} و${pair['secondWorldNumber'] ?? (pairNumber * 2)}',
                style: const TextStyle(fontWeight: FontWeight.w900))),
            Text('🎁', style: Theme.of(context).textTheme.titleLarge),
          ]),
          const SizedBox(height: 8),
          Text('$completed من $total مرحلة مكتملة'),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(value: ratio, minHeight: 8,
              backgroundColor: AbqariColors.border, color: AbqariColors.turquoise),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('الجائزة: $coins عملة · $xp XP',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AbqariColors.muted))),
            if (unlocked)
              FilledButton(
                onPressed: busy ? null : () => onClaim(pair),
                child: busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('استلام مجاناً'),
              )
            else
              const Text('واصل اللعب', style: TextStyle(color: AbqariColors.muted)),
          ]),
          const SizedBox(height: 4),
          const Text('مكافأة مضمونة ومجانية تُمنح مرة واحدة بعد إكمال العالمين بالكامل.',
              style: TextStyle(fontSize: 11, color: AbqariColors.muted)),
        ]),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.playerName, required this.isGuest, required this.xp, required this.coins, required this.streak, required this.onAccount});
  final String playerName;
  final bool isGuest;
  final int xp;
  final int coins;
  final int streak;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    final brandColor = Theme.of(context).brightness == Brightness.dark ? Colors.white : AbqariColors.navy;
    final mutedColor = Theme.of(context).brightness == Brightness.dark ? const Color(0xFFD6DEEF) : AbqariColors.muted;
    return Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AbqariColors.purple,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset('assets/images/brand/app_icon.png', fit: BoxFit.cover)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(playerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: brandColor)),
                Text(isGuest ? 'تلعب الآن كضيف' : 'حساب مرتبط', style: TextStyle(fontSize: 10, color: mutedColor, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          _CurrencyPill(icon: 'XP', value: xp, color: const Color(0xFFEDE4FF)),
          const SizedBox(width: 7),
          _CurrencyPill(icon: '🪙', value: coins, color: const Color(0xFFDDF5F2)),
          const SizedBox(width: 7),
          _StreakPill(days: streak),
          const SizedBox(width: 7),
          IconButton.filledTonal(
            onPressed: onAccount,
            icon: const Icon(Icons.person_rounded),
            tooltip: 'الحساب',
          ),
        ],
      );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.days});
  final int days;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFE9DE),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.local_fire_department_rounded, color: Color(0xFFE16B35), size: 17),
          const SizedBox(width: 3),
          Text('$days', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF9B4827), fontSize: 12)),
        ]),
      );
}

class _CurrencyPill extends StatelessWidget {
  const _CurrencyPill({required this.icon, required this.value, required this.color});
  final String icon;
  final int value;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(value.toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy, fontSize: 12)),
        ]),
      );
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.completed, required this.total});
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [AbqariColors.navy, AbqariColors.purple]),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(children: [
        const Expanded(child: Text('رحلتك تبدأ الآن', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900))),
        const SizedBox(width: 12),
        Column(children: [
          const Text('🏆', style: TextStyle(fontSize: 34)),
          Text('$completed / $total', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
        ]),
      ]),
    );
  }
}

class _WorldCard extends StatelessWidget {
  const _WorldCard({
    required this.world,
    required this.index,
    required this.unlocked,
    required this.completed,
    required this.total,
    required this.onTap,
  });

  final GameWorld world;
  final int index;
  final bool unlocked;
  final int completed;
  final int total;
  final VoidCallback? onTap;

  static const _items = [
    (Color(0xFFECE6FF), AbqariColors.purple, 'assets/images/mascots/octopus.png'),
    (Color(0xFFE0F5F2), AbqariColors.turquoise, 'assets/images/mascots/turtle.png'),
    (Color(0xFFFFF1D4), Color(0xFFC58A16), 'assets/images/mascots/fox_ocean.png'),
    (Color(0xFFE2F5E9), AbqariColors.green, 'assets/images/mascots/owl_ocean.png'),
    (Color(0xFFFFE8EA), Color(0xFFD45B73), 'assets/images/mascots/robot_ocean.png'),
    (Color(0xFFE4F0FF), Color(0xFF2866A6), 'assets/images/mascots/pirate_whale.png'),
    (Color(0xFFFFE6D6), Color(0xFFB85D2A), 'assets/images/mascots/sea_dragon.png'),
    (Color(0xFFE8ECFF), Color(0xFF4B58B8), 'assets/images/mascots/phoenix.png'),
    (Color(0xFFE8F1FF), Color(0xFF2866A6), 'assets/images/mascots/octopus.png'),
    (Color(0xFFE8F4E8), Color(0xFF397D55), 'assets/images/mascots/turtle.png'),
  ];

  @override
  Widget build(BuildContext context) {
    final style = _items[index % _items.length];
    final progress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0).toDouble();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: unlocked ? Colors.white : const Color(0xFFF0F1F5),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: completed == total && total > 0
                  ? const Color(0xFFB9E5CD)
                  : AbqariColors.border,
            ),
            boxShadow: unlocked
                ? [BoxShadow(color: style.$2.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 5))]
                : const [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: style.$1, borderRadius: BorderRadius.circular(18)),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Image.asset(style.$3, fit: BoxFit.contain),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: unlocked ? style.$1 : const Color(0xFFE3E5EB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      !unlocked ? Icons.lock_rounded : (completed == total ? Icons.check_circle_rounded : Icons.route_rounded),
                      color: unlocked ? style.$2 : AbqariColors.muted,
                      size: 19,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                world.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: unlocked ? AbqariColors.navy : AbqariColors.muted, fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFE9ECF3),
                  color: style.$2,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text('$completed/$total مرحلة', style: TextStyle(color: style.$2, fontWeight: FontWeight.w900, fontSize: 11)),
                  const Spacer(),
                  Text(
                    unlocked ? 'العالم ${index + 1}' : 'مقفل',
                    style: const TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w800, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumeLevelCard extends StatelessWidget {
  const _ResumeLevelCard({required this.level, required this.onTap});

  final GameLevel level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AbqariColors.navy,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(children: [
              const Icon(Icons.play_circle_fill_rounded, color: AbqariColors.gold, size: 38),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('العودة إلى مرحلتك الأخيرة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(level.title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ])),
              const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 16),
            ]),
          ),
        ),
      );
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({required this.level, required this.onTap});
  final GameLevel level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AbqariColors.gold.withValues(alpha: 0.6)),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFFFFF8E7), Color(0xFFFFFFFF)],
              ),
            ),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: AbqariColors.gold.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.bolt_rounded, color: AbqariColors.navy, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('مرحلة مقترحة', style: TextStyle(color: AbqariColors.navy, fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 4),
                Text(level.title, style: const TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w700)),
              ])),
              const Icon(Icons.arrow_back_ios_new_rounded, color: AbqariColors.purple, size: 18),
            ]),
          ),
        ),
      );
}

