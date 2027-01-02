import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/mascot_catalog.dart';
import '../widgets/mascot_3d_preview.dart';
import '../core/local_game_database.dart';

import '../core/app_config.dart';
import '../core/app_bootstrap.dart';
import '../core/app_settings.dart';
import '../core/engagement_api.dart';
import '../core/local_progress_store.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'levels_screen.dart';
import 'account_screen.dart';

class EngagementHubScreen extends StatefulWidget {
  const EngagementHubScreen({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  State<EngagementHubScreen> createState() => _EngagementHubScreenState();
}

class _EngagementHubScreenState extends State<EngagementHubScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver, RouteAware {
  final _store = LocalProgressStore();
  final _api = EngagementApi();
  final _preferences = LocalGameKeyValueStore.instance;
  static const _snapshotPrefix = 'alabqari.engagement.snapshot.v1';
  late final TabController _tabs = TabController(
    length: 8,
    initialIndex: widget.initialTabIndex.clamp(0, 7).toInt(),
    vsync: this,
  );
  Map<String, dynamic>? _snapshot;
  String? _error;
  bool _loading = true;
  String? _playerId;
  String? _token;
  List<GameLevel> _catalogLevels = [];
  List<GameWorld> _catalogWorlds = [];
  RealtimeChannel? _realtimeChannel;
  Timer? _realtimeReloadTimer;
  Timer? _offlineRetryTimer;
  Timer? _socialRefreshTimer;
  bool _socialRefreshInFlight = false;
  StreamSubscription<AuthState>? _authSubscription;
  String? _realtimePlayerId;
  bool _offlineSnapshot = false;
  bool _partialSnapshot = false;

  String get _cacheKey => '$_snapshotPrefix.${_playerId ?? 'guest'}';
  bool get _onlineActionsAvailable => !_offlineSnapshot && _playerId != null && _token != null;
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
    if (mounted) unawaited(_load(silent: true));
  }

  void _attachAuthListener() {
    if (_authSubscription != null || !AppConfig.supabaseConfigured) return;
    try {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
          if (!mounted) return;
          if (state.event == AuthChangeEvent.signedIn || state.event == AuthChangeEvent.tokenRefreshed) { unawaited(_load(silent:true)); }
          else if (state.event == AuthChangeEvent.signedOut) { _token=null; _playerId=null; unawaited(_load(silent:true)); }
      });
    } catch (_) {
      // Supabase bootstrap is delayed until after the local first frame.
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppBootstrap.revision.addListener(_onBootstrapChanged);
    LocalProgressStore.activePlayerRevision.addListener(_onActivePlayerChanged);
    _attachAuthListener();
    _load();
    _offlineRetryTimer=Timer.periodic(const Duration(seconds:30),(_){ if(mounted&&(_offlineSnapshot||_partialSnapshot)) unawaited(_load(silent:true)); });
    // Friend requests and direct challenges are refreshed even while the main
    // snapshot is otherwise healthy; Realtime remains the low-latency path.
    _socialRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_refreshSocialSnapshot());
    });
  }
  void _onBootstrapChanged() {
    if (!mounted || !AppBootstrap.supabaseReady) return;
    _attachAuthListener();
    unawaited(_load(silent: true));
  }

  void _onActivePlayerChanged(){ if(mounted) unawaited(_load(silent:true)); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){ if(state==AppLifecycleState.resumed&&mounted) unawaited(_load(silent:true)); }

  Future<Map<String, dynamic>?> _readCachedSnapshot() async {
    try {
      final raw = await _preferences.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCachedSnapshot(Map<String, dynamic> snapshot) async {
    try {
      await _preferences.setString(_cacheKey, jsonEncode(snapshot));
    } catch (_) {
      // The in-memory screen remains usable when local cache storage is full.
    }
  }

  Future<void> _refreshSocialSnapshot() async {
    if (_socialRefreshInFlight || !mounted || !_onlineActionsAvailable ||
        _loading || _playerId == null || _token == null) return;
    _socialRefreshInFlight = true;
    try {
      final results = await Future.wait<Map<String, dynamic>>([
        _api.friendChallenges(playerId: _playerId!, accessToken: _token!),
        _api.friendList(playerId: _playerId!, accessToken: _token!),
      ]);
      final next = Map<String, dynamic>.from(_snapshot ?? const {});
      next['friendChallenges'] = results[0]['challenges'] ?? const [];
      next['friends'] = await _attachFriendCompanions(results[1]['friends']);
      next['incomingFriendRequests'] = await _attachFriendCompanions(results[1]['incoming']);
      next['outgoingFriendRequests'] = await _attachFriendCompanions(results[1]['outgoing']);
      next['friendCode'] = results[1]['friendCode'];
      if (next['friendCode'] == null) {
        final code = await _api.myFriendCode(
          playerId: _playerId!, accessToken: _token!,
        );
        next['friendCode'] = code['friendCode'];
      }
      await _writeCachedSnapshot(next);
      if (mounted) setState(() => _snapshot = next);
    } catch (_) {
      // Keep the last friend/challenge snapshot visible during outages.
    } finally {
      _socialRefreshInFlight = false;
    }
  }

  Future<List<Map<String, dynamic>>> _attachFriendCompanions(dynamic rawRows) async {
    if (rawRows is! List) {
      return <Map<String, dynamic>>[];
    }
    return rawRows.whereType<Map>().map((raw) {
      final row = Map<String, dynamic>.from(raw);
      // The authenticated friend-list RPC resolves the selected public avatar.
      // Do not query another player's private RLS-protected settings here.
      row['avatarKey'] ??= row['avatar_key'] ?? row['activeCosmeticKey'];
      return row;
    }).toList(growable: false);
  }

  Widget _friendMascotAvatar(
    Map<String, dynamic> player, {
    double size = 48,
  }) {
    final key = (player['avatarKey'] ??
            player['avatar_key'] ??
            player['activeCosmeticKey'] ??
            player['active_cosmetic_key'])
        ?.toString();
    final asset = AbqariMascotCatalog.assetForAvatar(key);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AbqariColors.sky,
        shape: BoxShape.circle,
        border: Border.all(color: AbqariColors.turquoise.withValues(alpha: 0.35)),
      ),
      child: asset == null
          ? const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person_rounded, color: AbqariColors.turquoise),
            )
          : ClipOval(
              child: Image.asset(
                asset,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.person_rounded,
                  color: AbqariColors.turquoise,
                ),
              ),
            ),
    );
  }

  Future<Map<String, dynamic>> _buildOfflineSnapshot(GameCatalog catalog) async {
    final localTasks = await _store.localTaskSnapshot();
    final allLevels = catalog.worlds
        .expand((world) => world.levels)
        .toList(growable: false);
    if (allLevels.isEmpty) {
      return {
      'challenge': null,
      'tasks': localTasks,
      'leaderboard': <dynamic>[],
      'products': <dynamic>[],
      'friendChallenges': <dynamic>[],
      'friends': <dynamic>[],
      'incomingFriendRequests': <dynamic>[],
      'outgoingFriendRequests': <dynamic>[],
      'friendCode': null,
      'tournaments': <dynamic>[],
      'seasonLeague': null,
      'ownedProductIds': <String>[],
      'publishedLevels': <dynamic>[],
      'worldPairRewards': <dynamic>[],
      'notifications': <dynamic>[],
      'activeCosmetics': <String, dynamic>{},
      };
    }
    return {
      // A local practice puzzle is not a server-issued daily challenge.
      // Never fabricate a challenge ID, reward, or competition result offline.
      'challenge': null,
      'tasks': localTasks,
      'leaderboard': <dynamic>[],
      'season': null,
      'playerRank': null,
      'products': <dynamic>[],
      'activeCosmeticKey': null,
      'activeCosmetics': <String, dynamic>{},
      'worldPairRewards': <dynamic>[],
      'notifications': <dynamic>[],
      'friendChallenges': <dynamic>[],
      'tournaments': <dynamic>[],
      'seasonLeague': null,
      'ownedProductIds': <String>[],
      'publishedLevels': allLevels.map((item) => {
        'id': item.id,
        'number': item.number,
        'title': item.title,
        'difficulty': item.difficulty,
        'contentVersion': item.contentVersion,
        'content': item.content,
      }).toList(growable: false),
    };
  }

  Future<void> _load({bool silent = false}) async {
    if (mounted) setState(() { if (!silent) _loading = true; _error = null; });
    try {
      final rawCatalog = await rootBundle.loadString('assets/content/levels.json');
      var catalog = GameCatalog.fromJson(Map<String, dynamic>.from(jsonDecode(rawCatalog) as Map));
      try {
        final cachedCatalog=await _preferences.getString('alabqari.published_catalog.v1');
        if(cachedCatalog!=null&&cachedCatalog.isNotEmpty){final decoded=jsonDecode(cachedCatalog);if(decoded is Map){final candidate=GameCatalog.fromJson(Map<String,dynamic>.from(decoded));if(candidate.worlds.isNotEmpty&&candidate.worlds.every((world)=>world.levels.isNotEmpty))catalog=candidate;}}
      } catch (_) { /* Keep bundled catalog if cached JSON is invalid. */ }
      _catalogWorlds = catalog.worlds;
      _catalogLevels = catalog.worlds
          .expand((world) => world.levels)
          .toList(growable: false);
      _playerId = await _store.activePlayerId();
      _token = AppConfig.supabaseConfigured
          ? Supabase.instance.client.auth.currentSession?.accessToken
          : null;
      _ensureRealtimeSubscription();
      final cached = await _readCachedSnapshot();

      if (!AppConfig.supabaseConfigured || !AppConfig.apiConfigured ||
          _token == null || _playerId == null) {
        final localSnapshot = await _buildOfflineSnapshot(catalog);
        if (cached != null) {
          for (final key in const [
            'leaderboard', 'season', 'playerRank', 'products',
            'activeCosmeticKey', 'activeCosmetics', 'worldPairRewards', 'notifications',
            'friendChallenges', 'friends', 'incomingFriendRequests',
            'outgoingFriendRequests', 'friendCode', 'tournaments', 'ownedProductIds', 'seasonLeague',
          ]) {
            if (cached[key] != null) localSnapshot[key] = cached[key];
          }
        } else {
          await _writeCachedSnapshot(localSnapshot);
        }
        if (!mounted) return;
        setState(() {
          _snapshot = localSnapshot;
          _offlineSnapshot = true;
          _partialSnapshot = false;
          _loading = false;
        });
        return;
      }

      // Paint the last local snapshot immediately; the network refresh below
      // updates it without bringing back a blocking full-screen spinner.
      if (cached != null) {
        if (mounted) {
          setState(() {
            _snapshot = cached;
            _offlineSnapshot = false;
            _partialSnapshot = true;
            _loading = false;
          });
        }
      } else {
        final localSnapshot = await _buildOfflineSnapshot(catalog);
        if (mounted) {
          setState(() {
            _snapshot = localSnapshot;
            _offlineSnapshot = true;
            _partialSnapshot = false;
            _loading = false;
          });
        }
      }

      final data = await _api.snapshot(
        playerId: _playerId!,
        accessToken: _token!,
      );
      final remoteLevels = data['publishedLevels'];
      if (remoteLevels is List && remoteLevels.isNotEmpty) {
        _catalogLevels = remoteLevels.map((raw) {
          final row = Map<String, dynamic>.from(raw as Map);
          return GameLevel(
            id: row['id'] as String,
            number: (row['number'] as num).toInt(),
            title: row['title']?.toString() ?? 'مرحلة',
            difficulty: row['difficulty']?.toString() ?? 'medium',
            content: Map<String, dynamic>.from(row['content'] as Map? ?? {}),
            contentVersion: (row['contentVersion'] as num?)?.toInt() ?? 1,
          );
        }).toList(growable: false)
          ..sort((a, b) {
            final number = a.number.compareTo(b.number);
            return number != 0 ? number : a.id.compareTo(b.id);
          });
      }

      var partial = false;
      await Future.wait<void>([
        () async {
          try {
            final friends = await _api.friendChallenges(
              playerId: _playerId!, accessToken: _token!,
            );
            data['friendChallenges'] = friends['challenges'] ?? [];
          } catch (_) {
            partial = true;
            data['friendChallenges'] = cached?['friendChallenges'] ?? [];
          }
        }(),
        () async {
          try {
            final friends = await _api.friendList(
              playerId: _playerId!, accessToken: _token!,
            );
            data['friends'] = await _attachFriendCompanions(friends['friends']);
            data['incomingFriendRequests'] = await _attachFriendCompanions(friends['incoming']);
            data['outgoingFriendRequests'] = await _attachFriendCompanions(friends['outgoing']);
            data['friendCode'] = friends['friendCode'];
            if (data['friendCode'] == null) {
              final ownCode = await _api.myFriendCode(
                playerId: _playerId!, accessToken: _token!,
              );
              data['friendCode'] = ownCode['friendCode'];
            }
          } catch (_) {
            partial = true;
            data['friends'] = cached?['friends'] ?? [];
            data['incomingFriendRequests'] = cached?['incomingFriendRequests'] ?? [];
            data['outgoingFriendRequests'] = cached?['outgoingFriendRequests'] ?? [];
            data['friendCode'] = cached?['friendCode'];
          }
        }(),
        () async {
          try {
            final inbox = await _api.notifications(
              playerId: _playerId!, accessToken: _token!,
            );
            data['notifications'] = inbox['notifications'] ?? [];
          } catch (_) {
            partial = true;
            data['notifications'] = cached?['notifications'] ?? [];
          }
        }(),
        () async {
          try {
            final tournaments = await _api.tournaments(
              playerId: _playerId!, accessToken: _token!,
            );
            data['tournaments'] = tournaments['tournaments'] ?? [];
          } catch (_) {
            partial = true;
            data['tournaments'] = cached?['tournaments'] ?? [];
          }
        }(),
        () async {
          try {
            data['seasonLeague'] = await _api.seasonLeagueSnapshot(
              playerId: _playerId!, accessToken: _token!,
            );
          } catch (_) {
            partial = true;
            data['seasonLeague'] = cached?['seasonLeague'] ?? {};
          }
        }(),
      ]);

      await _writeCachedSnapshot(data);
      if (!mounted) return;
      setState(() {
        _snapshot = data;
        _offlineSnapshot = false;
        _partialSnapshot = partial;
        _loading = false;
      });
    } catch (error) {
      final cached = await _readCachedSnapshot();
      final rawCatalog = await rootBundle.loadString('assets/content/levels.json');
      final catalog = GameCatalog.fromJson(
        Map<String, dynamic>.from(jsonDecode(rawCatalog) as Map),
      );
      final fallback = cached ?? await _buildOfflineSnapshot(catalog);
      fallback['tasks'] = await _store.localTaskSnapshot();
      if (!mounted) return;
      setState(() {
        _snapshot = fallback;
        _offlineSnapshot = true;
        _partialSnapshot = false;
        _loading = false;
        _error = fallback['challenge'] == null
            ? 'تعذر تحميل بيانات مركز التحديات، ولا توجد بيانات محلية لعرضها.'
            : null;
      });
      debugPrint('Engagement hub is using its offline snapshot: $error');
    }
  }

  void _ensureRealtimeSubscription() {
    if (!AppConfig.supabaseConfigured || _playerId == null || _token == null) {
      if (_realtimeChannel != null) {
        final old = _realtimeChannel!;
        _realtimeChannel = null;
        _realtimePlayerId = null;
        unawaited(Supabase.instance.client.removeChannel(old));
      }
      return;
    }
    if (_realtimePlayerId == _playerId && _realtimeChannel != null) return;
    final old = _realtimeChannel;
    _realtimeChannel = null;
    if (old != null) unawaited(Supabase.instance.client.removeChannel(old));
    _realtimePlayerId = _playerId;
    final client = Supabase.instance.client;
    final playerFilter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'player_id',
      value: _playerId!,
    );
    var channel = client.channel('alabqari-engagement-$_playerId');
    for (final table in const [
      'player_wallets',
      'player_progress',
      'player_task_progress',
      'player_achievements',
      'player_notifications',
      'season_player_scores',
      'challenge_results',
      'friend_challenge_entries',
      'tournament_participants',
      'tournament_round_entries',
    ]) {
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        filter: playerFilter,
        callback: (_) => _scheduleRealtimeReload(),
      );
    }
    for (final table in const ['tournaments', 'tournament_rounds']) {
      channel = channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => _scheduleRealtimeReload(),
      );
    }
    channel = channel
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'friend_challenges',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'creator_player_id',
          value: _playerId!,
        ),
        callback: (_) => _scheduleRealtimeReload(),
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'friend_challenges',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'opponent_player_id',
          value: _playerId!,
        ),
        callback: (_) => _scheduleRealtimeReload(),
      );
    _realtimeChannel = channel;
    channel.subscribe();
  }

  void _scheduleRealtimeReload() {
    _realtimeReloadTimer?.cancel();
    _realtimeReloadTimer = Timer(const Duration(milliseconds: 450), () {
      if (mounted && !_loading) unawaited(_load(silent: true));
    });
  }

  String _newRequestId() {
    final random = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _claimDailyChallenge(Map<String, dynamic> challenge) async {
    if (!_onlineActionsAvailable || _playerId == null || _token == null) return;
    final challengeId = challenge['id']?.toString();
    if (challengeId == null || challengeId.isEmpty) return;
    unawaited(AppFeedback.tap());
    try {
      final result = await _api.claimDailyChallenge(
        playerId: _playerId!,
        challengeId: challengeId,
        accessToken: _token!,
      );
      final wallet = await _store.wallet();
      await _store.setCloudWallet(
        coins: (result['coins_balance'] as num?)?.toInt() ?? wallet['coins'] ?? 0,
        xp: wallet['xp'] ?? 0,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['already_claimed'] == true
                ? 'سبق استلام مكافأة تحدي اليوم.'
                : 'تم استلام مكافأة التحدي: ${result['coins_awarded'] ?? 0} عملة.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('StateError: ', '')),
          ),
        );
      }
    }
  }

  Future<void> _claimWorldPairReward(Map<String, dynamic> reward) async {
    if (!_onlineActionsAvailable || _playerId == null || _token == null) return;
    final pair = (reward['pairNumber'] as num?)?.toInt();
    if (pair == null) return;
    try {
      final result = await _api.claimWorldPairReward(
        playerId: _playerId!, pairNumber: pair,
        requestId: _newRequestId(), accessToken: _token!,
      );
      final wallet = await _store.wallet();
      await _store.setCloudWallet(
        coins: (result['coins_balance'] as num?)?.toInt() ?? wallet['coins'] ?? 0,
        xp: (result['xp_balance'] as num?)?.toInt() ?? wallet['xp'] ?? 0,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['already_claimed'] == true
            ? 'سبق استلام مكافأة هذين العالمين.'
            : 'تم استلام المكافأة المضمونة: ${result['coins_awarded'] ?? 0} عملة و${result['xp_awarded'] ?? 0} XP.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('StateError: ', ''))),
        );
      }
    }
  }

  Future<void> _markNotificationRead(Map<String, dynamic> notification) async {
    if (!_onlineActionsAvailable || _playerId == null || _token == null) return;
    final id = notification['id']?.toString();
    if (id == null || notification['read_at'] != null) return;
    try {
      await _api.markNotificationRead(
        playerId: _playerId!, notificationId: id, accessToken: _token!,
      );
      await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحديث حالة الإشعار.')),
        );
      }
    }
  }

  Future<void> _claimTask(Map<String, dynamic> task) async {
    unawaited(AppFeedback.tap());
    if (task['local'] == true) {
      final claimed = await _store.claimLocalTask(task);
      if (!mounted) return;
      if (claimed) {
        await _load(silent: true);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم استلام المكافأة وحفظها على الجهاز.')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم تكتمل المهمة أو سبق استلام مكافأتها.')));
      }
      return;
    }
    final progressId = task['progressId']?.toString();
    if (progressId == null || _playerId == null || _token == null) return;
    try {
      final response = await _api.claimTask(playerId: _playerId!, progressId: progressId, accessToken: _token!);
      final wallet = await _store.wallet();
      await _store.setCloudWallet(
        coins: (response['coins_balance'] as num?)?.toInt() ?? wallet['coins'] ?? 0,
        xp: (response['xp_balance'] as num?)?.toInt() ?? wallet['xp'] ?? 0,
      );
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم استلام مكافأة المهمة.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر استلام المكافأة. حاول مجدداً.')));
    }
  }

  Future<void> _buy(Map<String, dynamic> product) async {
    unawaited(AppFeedback.tap());
    final id = product['id']?.toString();
    if (id == null || _playerId == null || _token == null) return;
    final grants = Map<String, dynamic>.from(product['grants'] as Map? ?? {});
    final cost = (grants['coins_cost'] as num?)?.toInt() ?? 0;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(product['title_ar']?.toString() ?? 'شراء عنصر'),
        content: Text('سيتم خصم $cost عملة من رصيدك. هل تريد المتابعة؟'),
        actions: [
          TextButton(onPressed: () { Navigator.pop(context, false); }, child: const Text('إلغاء')),
          FilledButton(onPressed: () { unawaited(AppFeedback.tap()); Navigator.pop(context, true); }, child: const Text('شراء')),
        ],
      ),
    );
    if (accepted != true) return;
    try {
      final response = await _api.purchaseCosmetic(playerId: _playerId!, productId: id, accessToken: _token!);
      final wallet = await _store.wallet();
      await _store.setCloudWallet(
        coins: (response['coins_balance'] as num?)?.toInt() ?? wallet['coins'] ?? 0,
        xp: wallet['xp'] ?? 0,
      );
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم شراء العنصر بنجاح.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().contains('insufficient_coins') ? 'رصيد العملات غير كافٍ.' : 'تعذر إتمام الشراء.')));
    }
  }

  Future<void> _equip(Map<String, dynamic> product) async {
    unawaited(AppFeedback.tap());
    final id = product['id']?.toString();
    if (id == null || _playerId == null || _token == null) return;
    try {
      await _api.equipCosmetic(
        playerId: _playerId!,
        productId: id,
        accessToken: _token!,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تفعيل المظهر على ملف اللاعب.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تفعيل المظهر. تأكد أنك تملكه.')),
        );
      }
    }
  }

  GameLevel? _dailyLevel() {
    final raw = _snapshot?['challenge'];
    if (raw is Map && raw['level'] is Map) {
      final level = Map<String, dynamic>.from(raw['level'] as Map);
      return GameLevel(
        id: level['id'] as String,
        number: (level['number'] as num).toInt(),
        title: level['title'] as String? ?? 'تحدي اليوم',
        difficulty: level['difficulty'] as String? ?? 'medium',
        content: Map<String, dynamic>.from(level['content'] as Map? ?? const {}),
        contentVersion: (level['contentVersion'] as num?)?.toInt() ?? 1,
      );
    }

    // A local daily practice is always available from the bundled/cached catalog.
    // It is deliberately not represented as an official server challenge and
    // carries no fabricated reward, ranking result, or challenge identifier.
    if (_catalogLevels.isEmpty) return null;
    final day = DateTime.now().toUtc()
        .difference(DateTime.utc(2020, 1, 1)).inDays;
    final index = ((day % _catalogLevels.length) + _catalogLevels.length) %
        _catalogLevels.length;
    return _catalogLevels[index];
  }

  List<GameLevel> _worldLevelsFor(GameLevel level) {
    for (final world in _catalogWorlds) {
      if (world.levels.any((item) => item.id == level.id)) {
        return world.levels;
      }
    }
    return <GameLevel>[level];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    appRouteObserver.unsubscribe(this);
    AppBootstrap.revision.removeListener(_onBootstrapChanged);
    LocalProgressStore.activePlayerRevision.removeListener(_onActivePlayerChanged);
    _offlineRetryTimer?.cancel();
    _socialRefreshTimer?.cancel();
    unawaited(_authSubscription?.cancel());
    _realtimeReloadTimer?.cancel();
    final channel = _realtimeChannel;
    if (channel != null) unawaited(Supabase.instance.client.removeChannel(channel));
    _tabs.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('مركز التحديات'),
      bottom: TabBar(
        controller: _tabs,
        isScrollable: true,
        tabs: const [
          Tab(text: 'اليومي'),
          Tab(text: 'المهام'),
          Tab(text: 'المتصدرون'),
          Tab(text: 'المتجر'),
          Tab(text: 'الأصدقاء'),
          Tab(text: 'البطولات'),
          Tab(text: 'مكافآت العوالم'),
          Tab(text: 'الإشعارات'),
        ],
      ),
      actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : _error != null
        ? Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_rounded, size: 42, color: AbqariColors.muted),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.muted)),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('إعادة المحاولة')),
            ]),
          ))
        : Column(
            children: [
              if (_offlineSnapshot || _partialSnapshot)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4D8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE8C979)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.cloud_off_rounded, color: Color(0xFF805A12), size: 19),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                      _offlineSnapshot
                          ? 'تعرض بيانات محفوظة. اللعب متاح، أما المطالبات والمنافسة فتحتاج اتصالاً.'
                          : 'تعذر تحديث بعض أقسام المنافسة. نعرض آخر بيانات محفوظة لها.',
                      style: const TextStyle(color: Color(0xFF684A12), fontSize: 12, fontWeight: FontWeight.w700, height: 1.4),
                    )),
                  ]),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    _dailyTab(),
                    _tasksTab(),
                    _leaderboardTab(),
                    _storeTab(),
                    _friendsTab(),
                    _tournamentsTab(),
                    _worldRewardsTab(),
                    _notificationsTab(),
                  ],
                ),
              ),
            ],
          ),
  );

  Widget _dailyTab() {
    final rawChallenge = _snapshot?['challenge'];
    final officialChallenge = rawChallenge is Map && rawChallenge['level'] is Map;
    final challenge = officialChallenge
        ? Map<String, dynamic>.from(rawChallenge)
        : const <String, dynamic>{};
    final level = _dailyLevel();
    if (level == null) {
      return const Center(child: Text('لا توجد مراحل محفوظة على هذا الجهاز.'));
    }
    final completed = officialChallenge && challenge['completed'] == true;
    final claimed = officialChallenge && challenge['claimed'] == true;
    final reward = officialChallenge
        ? (challenge['reward_coins'] as num?)?.toInt() ?? 0
        : 0;
    final worldLevels = _worldLevelsFor(level);
    return ListView(padding: const EdgeInsets.all(18), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AbqariColors.navy, AbqariColors.purple]),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            officialChallenge ? 'تحدي العبقري اليومي' : 'تدريب العبقري اليومي',
            style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            officialChallenge && !_offlineSnapshot
                ? 'هذا تحدٍ موحد للاعبين. أكمله لتسجيل نتيجتك والمطالبة بالمكافأة.'
                : 'هذا تدريب محلي من المراحل المحفوظة على جهازك. العب في أي وقت دون إنترنت؛ ستبقى النتيجة ضمن تقدمك المحلي.',
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Card(child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(level.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AbqariColors.navy)),
          const SizedBox(height: 6),
          Text(
            officialChallenge && !_offlineSnapshot
                ? 'مكافأة الإكمال: $reward عملة'
                : 'تدريب دون مكافأة منافسة أو حاجة للاتصال.',
            style: const TextStyle(color: AbqariColors.muted),
          ),
          const SizedBox(height: 14),
          if (completed) ...[
            Row(children: [
              Icon(Icons.check_circle_rounded, color: claimed ? AbqariColors.green : AbqariColors.turquoise),
              const SizedBox(width: 8),
              Expanded(child: Text(
                claimed ? 'استلمت مكافأة تحدي اليوم.' : 'أكملت تحدي اليوم. مكافأتك جاهزة للاستلام.',
                style: const TextStyle(color: AbqariColors.green, fontWeight: FontWeight.w800),
              )),
            ]),
            if (challenge['score'] != null)
              Text('نتيجتك: ${challenge['score']} نقطة', style: const TextStyle(color: AbqariColors.muted)),
            if (!claimed && !_offlineSnapshot) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _onlineActionsAvailable
                    ? () => _claimDailyChallenge(challenge)
                    : null,
                icon: const Icon(Icons.redeem_rounded),
                label: Text('استلام مكافأة $reward عملة'),
              ),
            ],
          ] else
            FilledButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => GameScreen(
                    level: level,
                    worldLevels: worldLevels,
                    dailyChallengeId: officialChallenge && !_offlineSnapshot
                        ? challenge['id']?.toString()
                        : null,
                  ),
                ));
                await _load(silent: true);
              },
              icon: const Icon(Icons.bolt_rounded),
              label: Text(officialChallenge && !_offlineSnapshot
                  ? 'ابدأ تحدي اليوم'
                  : 'ابدأ التدريب المحلي'),
            ),
        ]),
      )),
    ]);
  }

  Widget _tasksTab() {
    final tasks = List<Map<String, dynamic>>.from(
      (_snapshot?['tasks'] as List? ?? []).map((row) => Map<String, dynamic>.from(row as Map)),
    );
    if (tasks.isEmpty) {
      return Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(_offlineSnapshot
          ? 'ستظهر مهامك ومكافآتها عند الاتصال بالخادم. يمكنك متابعة اللعب دون اتصال.'
          : 'لا توجد مهام منشورة حالياً.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AbqariColors.muted, height: 1.5, fontWeight: FontWeight.w700)),
      ));
    }
    return ListView(padding: const EdgeInsets.all(16), children: tasks.map((task) {
      final progress = (task['progressCount'] as num?)?.toInt() ?? 0;
      final target = (task['target_count'] as num?)?.toInt() ?? 1;
      final completed = task['completed'] == true;
      final claimed = task['claimed'] == true;
      final ratio = (progress / target).clamp(0.0, 1.0);
      final now = DateTime.now();
      final resetAt = task['period'] == 'daily'
          ? DateTime(now.year, now.month, now.day).add(const Duration(days: 1))
          : DateTime(now.year, now.month, now.day).add(Duration(days: 8 - now.weekday));
      final remaining = resetAt.difference(now);
      final remainingLabel = remaining.isNegative ? 'قريباً' : '${remaining.inDays > 0 ? '${remaining.inDays} يوم و' : ''}${remaining.inHours.remainder(24)} ساعة و${remaining.inMinutes.remainder(60)} دقيقة';
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(task['title_ar']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy))),
              Text(task['period'] == 'daily' ? 'يومية' : 'أسبوعية', style: const TextStyle(color: AbqariColors.purple, fontSize: 12, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 5),
            Text(task['description_ar']?.toString() ?? '', style: const TextStyle(color: AbqariColors.muted)),
            const SizedBox(height: 3),
            Text('يتجدد بعد $remainingLabel', style: const TextStyle(fontSize: 11, color: AbqariColors.muted)),
            const SizedBox(height: 10),
            LinearProgressIndicator(value: ratio, minHeight: 8, borderRadius: BorderRadius.circular(8)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: Text('$progress / $target  ·  +${task['reward_coins']} عملة  ·  +${task['reward_xp']} XP', style: const TextStyle(fontSize: 11, color: AbqariColors.muted))),
              if (completed && !claimed)
                FilledButton.tonal(onPressed: task['localClaimAllowed'] == true ? () => _claimTask(task) : (task['local'] == true ? null : (_onlineActionsAvailable ? () => _claimTask(task) : null)), child: const Text('استلام')),
              if (claimed) const Icon(Icons.check_circle, color: AbqariColors.green),
            ]),
          ]),
        ),
      );
    }).toList());
  }

  String _seasonLeagueName(int points) => points >= 3000
      ? 'الماسي'
      : points >= 1500
          ? 'البلاتيني'
          : points >= 750
              ? 'الذهبي'
              : points >= 250
                  ? 'الفضي'
                  : 'البرونزي';

  int _nextSeasonLeaguePoints(int points) =>
      points < 250 ? 250 : points < 750 ? 750 : points < 1500 ? 1500 : points < 3000 ? 3000 : points;

  Future<void> _shareSeasonStanding({
    required String title,
    required String rank,
    int? points,
    String? leagueLabel,
    int? completedLevels,
  }) async {
    final details = [
      'ترتيبي: $rank',
      if (points != null) '$points نقطة',
      if (leagueLabel != null) 'الدوري: $leagueLabel',
      if (completedLevels != null) '$completedLevels مرحلة مكتملة',
      if (points == null && leagueLabel == null && completedLevels == null)
        'لم تدخل القائمة بعد',
    ].join(' · ');
    final message = 'أنا أشارك في $title داخل عالم العبقري! 🏆\n'
        '$details\n'
        'اربط حسابك، ونافسني في مركز التحديات ثم افتح تبويب المتصدرين.';
    await Clipboard.setData(ClipboardData(text: message));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ بطاقة الموسم لتشاركها مع أصحابك.')),
    );
  }

  Future<void> _copyFriendChallengeInvite(String code, String label) async {
    final message = 'تحدّاني في عالم العبقري! 🧩\n'
        'نوع التحدي: $label\n'
        'رمز الدعوة: $code\n'
        'افتح مركز التحديات > الأصدقاء > الانضمام برمز دعوة.';
    await Clipboard.setData(ClipboardData(text: message));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ دعوة التحدي كاملة؛ أرسلها لصديقك.')),
    );
  }

  Widget _leaderboardTab() {
    final rows = List<Map<String, dynamic>>.from(
      (_snapshot?['leaderboard'] as List? ?? []).map((row) => Map<String, dynamic>.from(row as Map)),
    );
    final season = _snapshot?['season'];
    final rawSeasonLeague = _snapshot?['seasonLeague'];
    final seasonLeague = rawSeasonLeague is Map
        ? Map<String, dynamic>.from(rawSeasonLeague)
        : <String, dynamic>{};
    final seasonPlayer = seasonLeague['player'] is Map
        ? Map<String, dynamic>.from(seasonLeague['player'] as Map)
        : <String, dynamic>{};
    final seasonMeta = seasonLeague['season'] is Map
        ? Map<String, dynamic>.from(seasonLeague['season'] as Map)
        : <String, dynamic>{};
    final seasonRows = (seasonLeague['leaderboard'] as List? ?? [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
    final hasSeasonLeague = seasonPlayer.isNotEmpty;
    final leagueKey = seasonPlayer['league']?.toString() ?? '';
    final serverLeagueTitle = switch (leagueKey) {
      'silver' => 'الفضي',
      'gold' => 'الذهبي',
      'platinum' => 'البلاتيني',
      'diamond' => 'الماسي',
      _ => 'البرونزي',
    };
    Map<String, dynamic>? myRow;
    for (final row in rows) {
      if (row['isCurrentPlayer'] == true) {
        myRow = row;
        break;
      }
    }
    final seasonTitle = seasonMeta['title_ar']?.toString() ??
        (season is Map ? season['title_ar']?.toString() ?? 'الموسم الحالي' : 'الموسم الحالي');
    final rank = hasSeasonLeague && seasonPlayer['rank_position'] != null
        ? '#${seasonPlayer['rank_position']}'
        : _snapshot?['playerRank']?.toString() ?? 'لم تدخل القائمة بعد';
    final points = hasSeasonLeague
        ? (seasonPlayer['score_points'] as num?)?.toInt()
        : (myRow?['score'] as num?)?.toInt();
    final completedLevels = (seasonPlayer['completed_levels'] as num?)?.toInt() ?? 0;
    final nextLevelTarget = hasSeasonLeague
        ? (seasonPlayer['next_league_levels'] as num?)?.toInt() ?? 0
        : 0;
    final levelsToNext = hasSeasonLeague
        ? (seasonPlayer['levels_to_next'] as num?)?.toInt() ?? 0
        : 0;
    final leagueLabel = hasSeasonLeague
        ? serverLeagueTitle
        : points == null ? null : _seasonLeagueName(points);
    final next = hasSeasonLeague
        ? nextLevelTarget
        : points == null ? 0 : _nextSeasonLeaguePoints(points);
    final currentFloor = hasSeasonLeague
        ? completedLevels >= 50 ? 50
            : completedLevels >= 20 ? 20
            : completedLevels >= 5 ? 5 : 0
        : points == null || points < 250 ? 0
            : points < 750 ? 250
            : points < 1500 ? 750
            : points < 3000 ? 1500 : 3000;
    final progress = hasSeasonLeague
        ? next == 0 ? 1.0
            : ((completedLevels - currentFloor) / (next - currentFloor))
                .clamp(0.0, 1.0).toDouble()
        : points == null || next == currentFloor ? 1.0
            : ((points - currentFloor) / (next - currentFloor))
                .clamp(0.0, 1.0).toDouble();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        color: const Color(0xFF171F3D),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(seasonTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 6),
            Text('ترتيبك: $rank', style: const TextStyle(color: Colors.white70)),
            if (points != null) ...[
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: Text('الدوري $leagueLabel', style: const TextStyle(color: AbqariColors.gold, fontWeight: FontWeight.w900))),
                Text(hasSeasonLeague
                    ? '$points نقطة · $completedLevels مرحلة'
                    : '$points نقطة',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ]),
              if (hasSeasonLeague && next > 0) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: Colors.white24, color: AbqariColors.turquoise),
                const SizedBox(height: 5),
                Text('باقي $levelsToNext مراحل للدوري التالي', style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ] else if (!hasSeasonLeague && next > (points ?? 0)) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: Colors.white24, color: AbqariColors.turquoise),
                const SizedBox(height: 5),
                Text('باقي ${next - (points ?? 0)} نقطة للدوري التالي', style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ] else
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('وصلت إلى أعلى دوري في الموسم الحالي.', style: TextStyle(color: AbqariColors.gold, fontWeight: FontWeight.w800)),
                ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: Text('أكمل تحديًا معتمدًا لتظهر نقاطك ودرجتك في الدوري.', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _shareSeasonStanding(
                title: seasonTitle,
                rank: rank,
                points: points,
                leagueLabel: leagueLabel,
                completedLevels: hasSeasonLeague ? completedLevels : null,
              ),
              icon: const Icon(Icons.share_rounded),
              label: const Text('مشاركة بطاقة الموسم'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white38)),
            ),
          ]),
        ),
      ),
      if (seasonRows.isNotEmpty) ...[
        const SizedBox(height: 10),
        const Padding(
          padding: EdgeInsetsDirectional.only(start: 4, bottom: 6),
          child: Text('أفضل المتنافسين في الموسم', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
        ),
        ...seasonRows.take(3).map((row) => Card(
          child: ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 14,
              child: Text('${row['rank_position'] ?? '—'}'),
            ),
            title: Text(row['display_name']?.toString() ?? 'لاعب'),
            subtitle: Text('الدوري ${switch (row['league']) {
              'silver' => 'الفضي',
              'gold' => 'الذهبي',
              'platinum' => 'البلاتيني',
              'diamond' => 'الماسي',
              _ => 'البرونزي',
            }}'),
            trailing: Text('${row['score_points'] ?? 0} نقطة'),
          ),
        )),
      ],
      const SizedBox(height: 10),
      if (rows.isEmpty) Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_offlineSnapshot ? 'لوحة المتصدرين تحتاج اتصالاً بالإنترنت.' : 'ابدأ اللعب لتدخل لوحة المتصدرين.', textAlign: TextAlign.center, style: const TextStyle(color: AbqariColors.muted)))),
      ...rows.map((row) => Card(
        color: row['isCurrentPlayer'] == true ? const Color(0xFFECE6FF) : Colors.white,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: row['rank'] == 1 ? AbqariColors.gold : const Color(0xFFE9ECF3),
            child: Text('${row['rank']}', style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
          ),
          title: Text(row['displayName']?.toString() ?? 'لاعب', style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('${row['completedLevels']} مرحلة مكتملة'),
          trailing: Text('${row['score']} نقطة', style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.purple)),
        ),
      )),
    ]);
  }

  Future<void> _createFriendChallenge({Map<String, dynamic>? friend}) async {
    unawaited(AppFeedback.tap());
    if (!_onlineActionsAvailable) {
      _showFriendAccessInfo();
      return;
    }
    if (_catalogLevels.isEmpty || _catalogWorlds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تحميل المراحل. حدّث الصفحة ثم حاول مجدداً.')),
      );
      return;
    }
    var scope = 'level';
    var selectedLevel = _catalogLevels.first.id;
    var selectedWorld = _catalogWorlds.first.id;
    final selection = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('إنشاء تحدي لصديق'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('حدد نوع التحدي الذي ستلعبانه:'),
                RadioGroup<String>(
                  groupValue: scope,
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => scope = value);
                    }
                  },
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        value: 'level',
                        title: const Text('مرحلة واحدة'),
                        subtitle: const Text('يقارن أفضل نتيجة في لغز واحد.'),
                      ),
                      RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        value: 'world',
                        title: const Text('عالم كامل'),
                        subtitle: const Text('أكملوا مراحل العالم واجمعوا النقاط.'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (scope == 'level')
                  DropdownButtonFormField<String>(
                    initialValue: selectedLevel,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'اختر المرحلة'),
                    items: _catalogWorlds.expand((world) => world.levels.map((level) => DropdownMenuItem(
                      value: level.id,
                      child: Text('${world.title} · ${level.number} · ${level.title}', overflow: TextOverflow.ellipsis),
                    ))).toList(),
                    onChanged: (value) { if (value != null) setDialogState(() => selectedLevel = value); },
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: selectedWorld,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'اختر العالم'),
                    items: _catalogWorlds.map((world) => DropdownMenuItem(
                      value: world.id,
                      child: Text('${world.title} · ${world.levels.length} مرحلة', overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: (value) { if (value != null) setDialogState(() => selectedWorld = value); },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                unawaited(AppFeedback.tap());
                Navigator.pop(context, scope == 'level'
                    ? {'scope': 'level', 'levelId': selectedLevel}
                    : {'scope': 'world', 'worldId': selectedWorld});
              },
              child: const Text('إنشاء رمز'),
            ),
          ],
        ),
      ),
    );
    if (selection == null) return;
    try {
      final response = friend == null
          ? await _api.createFriendChallenge(
              playerId: _playerId!,
              levelId: selection['levelId'],
              worldId: selection['worldId'],
              accessToken: _token!,
            )
          : await _api.createFriendChallengeForFriend(
              playerId: _playerId!,
              friendPlayerId: friend['playerId'].toString(),
              levelId: selection['levelId'],
              worldId: selection['worldId'],
              accessToken: _token!,
            );
      final challenge = Map<String, dynamic>.from(response['challenge'] as Map);
      final code = challenge['invite_code']?.toString() ?? '';
      if (code.isNotEmpty) await Clipboard.setData(ClipboardData(text: code));
      if (!mounted) return;
      final targetLabel = selection['scope'] == 'world'
          ? _catalogWorlds.firstWhere((world) => world.id == selection['worldId']).title
          : _catalogLevels.firstWhere((level) => level.id == selection['levelId']).title;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(friend == null ? 'تم إنشاء التحدي' : 'تم إرسال التحدي إلى ${friend['displayName'] ?? 'صديقك'}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(friend != null
                ? (selection['scope'] == 'world' ? 'بدأ تحدي العالم $targetLabel مع صديقك.' : 'بدأ تحدي المرحلة $targetLabel مع صديقك.')
                : (selection['scope'] == 'world'
                    ? 'تحدي العالم: $targetLabel. أرسل الرمز لصديقك لإكمال جميع المراحل.'
                    : 'تحدي المرحلة: $targetLabel. أرسل الرمز لصديقك لمقارنة النتيجة.')), 
            const SizedBox(height: 14),
            SelectableText(code, style: const TextStyle(fontSize: 26, letterSpacing: 3, fontWeight: FontWeight.w900, color: AbqariColors.purple)),
            const SizedBox(height: 6),
            Text(
              selection['scope'] == 'world'
                  ? 'تم نسخ الرمز إلى الحافظة. صلاحية تحدي العالم 7 أيام.'
                  : 'تم نسخ الرمز إلى الحافظة. صلاحية تحدي المرحلة 48 ساعة.',
              style: const TextStyle(color: AbqariColors.muted, fontSize: 12),
            ),
          ]),
          actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
        ),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyActionError(error, fallback: 'تعذر إنشاء التحدي. تحقق من الاتصال وتطبيق تحديثات قاعدة البيانات.'))));
    }
  }

  Future<void> _joinFriendChallenge() async {
    unawaited(AppFeedback.tap());
    if (!_onlineActionsAvailable) {
      _showFriendAccessInfo();
      return;
    }
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الانضمام إلى تحدي'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          maxLength: 12,
          decoration: const InputDecoration(labelText: 'رمز التحدي', hintText: 'مثال: 9F21A7BC'),
        ),
        actions: [
          TextButton(onPressed: () { Navigator.pop(context); }, child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim().toUpperCase()), child: const Text('انضمام')),
        ],
      ),
    );
    controller.dispose();
    if (code == null || code.isEmpty) return;
    try {
      await _api.joinFriendChallenge(
        playerId: _playerId!, inviteCode: code, accessToken: _token!,
      );
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انضممت إلى التحدي. يمكنك اللعب الآن.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyActionError(error, fallback: 'الرمز غير صالح أو انتهت صلاحيته أو انضم إليه لاعب آخر.'))));
    }
  }

  Future<void> _copyFriendCodeInvite() async {
    final code = _snapshot?['friendCode']?.toString().trim();
    if (code == null || code.isEmpty) return;
    final message = 'أضفني صديقاً في عالم العبقري! 🌟\n'
        'رمز الصديق: $code\n'
        'افتح مركز التحديات > الأصدقاء > إضافة صديق، ثم أدخل الرمز.\n'
        'بعد قبول الطلب نستطيع إنشاء تحديات المراحل والعوالم معاً.';
    await Clipboard.setData(ClipboardData(text: message));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ دعوة الصداقة كاملة؛ أرسلها لصديقك.')),
    );
  }

  Future<void> _addFriendByCode() async {
    if (!_onlineActionsAvailable) {
      _showFriendAccessInfo();
      return;
    }
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إضافة صديق'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          maxLength: 10,
          decoration: const InputDecoration(labelText: 'رمز الصديق'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim().toUpperCase()), child: const Text('إرسال الطلب')),
        ],
      ),
    );
    controller.dispose();
    if (code == null || code.isEmpty) return;
    try {
      final result = await _api.sendFriendRequest(
        playerId: _playerId!, friendCode: code, accessToken: _token!,
      );
      await _load();
      if (!mounted) return;
      final status = result['status']?.toString();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(status == 'accepted'
            ? 'أصبحتما صديقين! يمكنكما بدء التحدي الآن.'
            : 'تم إرسال طلب الصداقة.'),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyActionError(error, fallback: 'تعذر إرسال طلب الصداقة. تحقق من الرمز والاتصال.'))));
    }
  }

  Future<void> _respondToFriendRequest(String friendshipId, bool accept) async {
    if (!_onlineActionsAvailable) {
      _showFriendAccessInfo();
      return;
    }
    try {
      await _api.respondFriendRequest(
        playerId: _playerId!, friendshipId: friendshipId,
        accept: accept, accessToken: _token!,
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_friendlyActionError(error, fallback: 'تعذر تحديث طلب الصداقة. حاول مرة أخرى.'))));
    }
  }

  String _friendlyActionError(Object error, {String fallback = 'تعذر تنفيذ العملية. تحقق من الاتصال وحاول مجدداً.'}) {
    final raw = error.toString().replaceFirst('Bad state: ', '').trim();
    if (raw.contains('authentication_required')) return 'اربط بريدك من صفحة حسابي أولاً.';
    if (raw.contains('select_one_challenge_target')) return 'اختر مرحلة واحدة أو عالماً واحداً فقط.';
    if (raw.contains('friend_challenge_not_available')) return 'التحدي غير متاح أو انتهت صلاحيته.';
    if (raw.isEmpty || raw.length > 180) return fallback;
    return raw;
  }

  void _showFriendAccessInfo() {
    final messenger = ScaffoldMessenger.of(context);
    if (_playerId == null) {
      final navigator = Navigator.of(context);
      messenger.showSnackBar(SnackBar(
        content: const Text(
          'لإنشاء تحدٍ مع صديق، اربط بريدك من صفحة حسابي أولاً. تقدم الضيف يبقى محفوظاً على هذا الجهاز.',
        ),
        action: SnackBarAction(
          label: 'حسابي',
          onPressed: () {
            unawaited(navigator.push<void>(
              MaterialPageRoute<void>(builder: (_) => const AccountScreen()),
            ).then((_) async {
              if (mounted) await _load(silent: true);
            }));
          },
        ),
      ));
      return;
    }
    messenger.showSnackBar(const SnackBar(
      content: Text('تحديات الأصدقاء تحتاج اتصالاً بالإنترنت. أعد الاتصال ثم حدّث مركز التحديات.'),
    ));
  }

  Widget _friendsTab() {
    final rows = List<Map<String, dynamic>>.from(
      (_snapshot?['friendChallenges'] as List? ?? [])
        .map((row) => Map<String, dynamic>.from(row as Map)),
    );
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'اربط بريدك من صفحة حسابي لتفعيل الأصدقاء والتحديات. بعد ذلك يمكنك إضافة صديق برمزه أو إنشاء تحدٍ في مرحلة أو عالم. اللعب الفردي متاح دون حساب، أما التحديات بين اللاعبين فتحتاج حساباً واتصالاً بالإنترنت.',
              style: TextStyle(color: AbqariColors.muted, height: 1.6),
            ),
          )),
          Card(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Icon(Icons.qr_code_2_rounded, color: AbqariColors.purple, size: 28),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('رمزك لإضافة الأصدقاء', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
                SelectableText((_snapshot?['friendCode'] ?? 'يتوفر عند الاتصال').toString(), style: const TextStyle(letterSpacing: 2, color: AbqariColors.purple, fontWeight: FontWeight.w900)),
              ])),
              IconButton(
                tooltip: 'نسخ الرمز',
                onPressed: (_snapshot?['friendCode']?.toString().isNotEmpty ?? false)
                    ? _copyFriendCodeInvite
                    : null,
                icon: const Icon(Icons.copy_rounded),
              ),
            ]),
          )),
          Row(children: [
            Expanded(child: FilledButton.icon(
              onPressed: _addFriendByCode,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('إضافة صديق'),
            )),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
              onPressed: _createFriendChallenge,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('تحدٍ برمز'),
            )),
          ]),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _joinFriendChallenge,
            icon: const Icon(Icons.vpn_key_outlined),
            label: const Text('الانضمام برمز دعوة'),
          ),
          const SizedBox(height: 14),
          if ((_snapshot?['incomingFriendRequests'] as List? ?? []).isNotEmpty) ...[
            const Text('طلبات صداقة واردة', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
            ...List<Map<String, dynamic>>.from((_snapshot?['incomingFriendRequests'] as List).map((e) => Map<String, dynamic>.from(e as Map))).map((request) => Card(
              child: ListTile(
                leading: _friendMascotAvatar(request),
                title: Text(request['displayName']?.toString() ?? 'لاعب'),
                trailing: Wrap(spacing: 4, children: [
                  IconButton(onPressed: () => _respondToFriendRequest(request['friendshipId'].toString(), true), icon: const Icon(Icons.check_circle, color: AbqariColors.success)),
                  IconButton(onPressed: () => _respondToFriendRequest(request['friendshipId'].toString(), false), icon: const Icon(Icons.close_rounded, color: AbqariColors.danger)),
                ]),
              ),
            )),
            const SizedBox(height: 10),
          ],
          if ((_snapshot?['outgoingFriendRequests'] as List? ?? []).isNotEmpty) ...[
            const Text('طلبات أرسلتها وتنتظر الموافقة', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
            ...List<Map<String,dynamic>>.from((_snapshot?['outgoingFriendRequests'] as List).map((e)=>Map<String,dynamic>.from(e as Map))).map((request)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.hourglass_top_rounded)),title:Text(request['displayName']?.toString()??'لاعب'),subtitle:const Text('بانتظار قبول طلب الصداقة')))),
            const SizedBox(height:10),
          ],
          const Text('أصدقائي', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
          if ((_snapshot?['friends'] as List? ?? []).isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('لا يوجد أصدقاء بعد. شارك رمزك أو أضف صديقاً برمزه.', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.muted))),
          ...List<Map<String, dynamic>>.from((_snapshot?['friends'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map))).map((friend) => Card(
            child: ListTile(
              leading: _friendMascotAvatar(friend),
              title: Text(friend['displayName']?.toString() ?? 'صديق'),
              subtitle: Text(friend['friendCode']?.toString() ?? 'صديقك'),
              trailing: FilledButton.tonalIcon(
                onPressed: () => _createFriendChallenge(friend: friend),
                icon: const Icon(Icons.sports_esports_rounded),
                label: const Text('تحديه'),
              ),
            ),
          )),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('لا توجد تحديات بعد. أنشئ تحدياً وأرسل رمزه لصديقك.', textAlign: TextAlign.center, style: TextStyle(color: AbqariColors.muted)),
            ),
          ...rows.map((challenge) {
            final status = challenge['status']?.toString() ?? '';
            final levelId = challenge['levelId']?.toString();
            final scope = challenge['scope']?.toString() ?? 'level';
            GameLevel? level;
            for (final candidate in _catalogLevels) {
              if (candidate.id == levelId) { level = candidate; break; }
            }
            final challengeLevel = level;
            final worldId = challenge['worldId']?.toString();
            GameWorld? challengeWorld;
            for (final candidate in _catalogWorlds) {
              if (candidate.id == worldId) { challengeWorld = candidate; break; }
            }
            final creatorScore = challenge['creatorScore'] as num?;
            final opponentScore = challenge['opponentScore'] as num?;
            final isCreator = challenge['isCreator'] == true;
            final invite = challenge['inviteCode']?.toString();
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    scope == 'world'
                        ? 'تحدي العالم: ${challenge['worldTitle'] ?? 'عالم العبقري'}'
                        : challenge['levelTitle']?.toString() ?? 'تحدي صديق',
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy),
                  ),
                  if (scope == 'world') ...[
                    const SizedBox(height: 5),
                    Text(
                      'إنجازك: ${(isCreator ? challenge['creatorCompletedLevels'] : challenge['opponentCompletedLevels']) ?? 0}/${challenge['targetLevelCount'] ?? 0} · الصديق: ${(isCreator ? challenge['opponentCompletedLevels'] : challenge['creatorCompletedLevels']) ?? 0}/${challenge['targetLevelCount'] ?? 0}',
                      style: const TextStyle(color: AbqariColors.purple, fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 5),
                  Text(
                    status == 'completed'
                      ? 'انتهى التحدي · نتيجتك ${isCreator ? creatorScore ?? 0 : opponentScore ?? 0} · نتيجة الصديق ${isCreator ? opponentScore ?? 0 : creatorScore ?? 0}'
                      : status == 'waiting' ? 'بانتظار انضمام صديقك' : status == 'active' ? (scope == 'world' ? 'التحدي نشط · أكمل جميع مراحل العالم' : 'التحدي نشط · أكمل اللغز لاحتساب نتيجتك') : 'حالة التحدي: $status',
                    style: const TextStyle(color: AbqariColors.muted, fontSize: 12),
                  ),
                  if (invite != null && status == 'waiting')
                    Row(children: [
                      SelectableText('الرمز: $invite', style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.purple)),
                      IconButton(
                        onPressed: () => _copyFriendChallengeInvite(
                          invite,
                          scope == 'world' ? (challenge['worldTitle']?.toString() ?? 'عالم كامل') : (challenge['levelTitle']?.toString() ?? 'مرحلة واحدة'),
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        tooltip: 'نسخ الرمز',
                      ),
                    ]),
                  if (status == 'active' && ((scope == 'world' && challengeWorld != null) || (scope == 'level' && challengeLevel != null)))
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.tonalIcon(
                        onPressed: () async {
                          if (scope == 'world' && challengeWorld != null) {
                            await Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => WorldLevelsScreen(
                                world: challengeWorld!,
                                friendChallengeId: challenge['id']?.toString(),
                              ),
                            ));
                          } else if (challengeLevel != null) {
                            await Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => GameScreen(level: challengeLevel, friendChallengeId: challenge['id']?.toString()),
                            ));
                          }
                          await _load();
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(scope == 'world' ? 'ابدأ تحدي العالم' : 'العب التحدي'),
                      ),
                    ),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _shareTournament(Map<String, dynamic> tournament) async {
    final title = tournament['title']?.toString() ?? 'بطولة العبقري';
    final startsAt = tournament['startsAt']?.toString() ?? 'يُعلن داخل التطبيق';
    final endsAt = tournament['endsAt']?.toString() ?? 'يُعلن داخل التطبيق';
    final message = 'انضم إليّ في بطولة $title داخل عالم العبقري! 🏆\n'
        'البداية: $startsAt\n'
        'النهاية: $endsAt\n'
        'افتح مركز التحديات > البطولات، واختر البطولة ثم سجّل للمشاركة.';
    await Clipboard.setData(ClipboardData(text: message));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ دعوة البطولة لمشاركتها مع أصحابك.')),
    );
  }

  Future<void> _shareTournamentInvite(Map<String, dynamic> tournament) async {
    if (!_onlineActionsAvailable || _playerId == null || _token == null) {
      _showFriendAccessInfo();
      return;
    }
    final tournamentId = tournament['id']?.toString() ?? '';
    if (tournamentId.isEmpty) return;
    try {
      final code = await _api.tournamentInviteCode(
        playerId: _playerId!,
        tournamentId: tournamentId,
        accessToken: _token!,
      );
      final title = tournament['title']?.toString() ?? 'بطولة عالم العبقري';
      final invite = 'دعوة للمشاركة في $title على عالم العبقري 🏆\n'
          'رمز الانضمام: $code\n'
          'افتح مركز التحديات ثم البطولات واختر الانضمام برمز الدعوة.';
      await Clipboard.setData(ClipboardData(text: invite));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم نسخ رمز دعوة البطولة لمشاركته مع أصدقائك.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رمز الدعوة متاح للمشاركين المسجلين فقط، أو أن التسجيل انتهى.')),
      );
    }
  }

  Future<void> _joinTournamentByCode() async {
    if (!_onlineActionsAvailable || _playerId == null || _token == null) {
      _showFriendAccessInfo();
      return;
    }
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('الانضمام إلى بطولة برمز دعوة'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          maxLength: 10,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Fa-f0-9]'))],
          decoration: const InputDecoration(labelText: 'رمز الدعوة'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim().toUpperCase()),
            child: const Text('انضمام'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || code == null || code.isEmpty) return;
    if (!RegExp(r'^[A-F0-9]{10}$').hasMatch(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل رمزاً صحيحاً مكوّناً من 10 أحرف وأرقام.')),
      );
      return;
    }
    try {
      await _api.joinTournamentByCode(
        playerId: _playerId!,
        inviteCode: code,
        accessToken: _token!,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم الانضمام إلى البطولة بنجاح.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رمز البطولة غير صالح أو انتهت فترة التسجيل.')),
      );
    }
  }

  Future<void> _joinTournament(String tournamentId) async {
    unawaited(AppFeedback.tap());
    if (_playerId == null || _token == null) return;
    try {
      await _api.joinTournament(
        playerId: _playerId!,
        tournamentId: tournamentId,
        accessToken: _token!,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تسجيلك في البطولة. تابع مواعيد الجولات.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      final message = error.toString();
      final text = message.contains('tournament_full')
          ? 'اكتمل عدد المشاركين في هذه البطولة.'
          : 'تعذر الانضمام. قد يكون التسجيل مغلقاً أو انتهى موعده.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Widget _tournamentsTab() {
    final tournaments = List<Map<String, dynamic>>.from(
      (_snapshot?['tournaments'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map)),
    );
    if (tournaments.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _onlineActionsAvailable ? _joinTournamentByCode : null,
              icon: const Icon(Icons.vpn_key_rounded),
              label: const Text('الانضمام إلى بطولة برمز دعوة'),
            ),
          ),
          const Card(child: Padding(
            padding: EdgeInsets.all(18),
            child: Text(
              'لا توجد بطولة منشورة حالياً. ستظهر هنا البطولات ومواعيد جولاتها عند نشرها من لوحة الإدارة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AbqariColors.muted, height: 1.6),
            ),
          )),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _onlineActionsAvailable ? _joinTournamentByCode : null,
              icon: const Icon(Icons.vpn_key_rounded),
              label: const Text('الانضمام إلى بطولة برمز دعوة'),
            ),
          ),
          const Card(child: Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'بطولات متعددة الجولات. ينضم اللاعب أولاً، ثم يلعب كل جولة خلال نافذتها الزمنية. النتيجة والترتيب يحتسبهما الخادم.',
              style: TextStyle(color: AbqariColors.muted, height: 1.55),
            ),
          )),
          ...tournaments.map((tournament) {
            final id = tournament['id']?.toString() ?? '';
            final joined = tournament['joined'] == true;
            final registrationOpen = tournament['registrationOpen'] == true;
            final currentRound = tournament['currentRound'] is Map
                ? Map<String, dynamic>.from(tournament['currentRound'] as Map)
                : null;
            final rounds = List<Map<String, dynamic>>.from(
              (tournament['rounds'] as List? ?? [])
                  .map((row) => Map<String, dynamic>.from(row as Map)),
            );
            final leaderboard = List<Map<String, dynamic>>.from(
              (tournament['leaderboard'] as List? ?? [])
                  .map((row) => Map<String, dynamic>.from(row as Map)),
            );
            GameLevel? playableLevel;
            if (currentRound != null) {
              final wantedId = currentRound['levelId']?.toString();
              for (final level in _catalogLevels) {
                if (level.id == wantedId) { playableLevel = level; break; }
              }
            }
            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.emoji_events_rounded, color: AbqariColors.gold, size: 26),
                      const SizedBox(width: 9),
                      Expanded(child: Text(
                        tournament['title']?.toString() ?? 'بطولة العبقري',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AbqariColors.navy),
                      )),
                      if (joined) const Chip(label: Text('مسجل')),
                    ]),
                    if ((tournament['description']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(tournament['description'].toString(), style: const TextStyle(color: AbqariColors.muted, height: 1.4)),
                    ],
                    const SizedBox(height: 9),
                    Text('تبدأ: ${tournament['startsAt'] ?? 'لم تحدد'}', style: const TextStyle(fontSize: 11, color: AbqariColors.muted)),
                    Text('تنتهي: ${tournament['endsAt'] ?? 'لم تحدد'}', style: const TextStyle(fontSize: 11, color: AbqariColors.muted)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => _shareTournament(tournament),
                        icon: const Icon(Icons.share_rounded, size: 17),
                        label: const Text('مشاركة دعوة البطولة'),
                      ),
                    ),
                    const SizedBox(height: 5),
                    if (!joined && registrationOpen)
                      SizedBox(width: double.infinity, child: FilledButton.icon(
                        onPressed: id.isEmpty || !_onlineActionsAvailable ? null : () => _joinTournament(id),
                        icon: const Icon(Icons.how_to_reg_rounded),
                        label: const Text('انضم إلى البطولة'),
                      ))
                    else if (!joined)
                      const Text('التسجيل غير مفتوح حالياً.', style: TextStyle(color: AbqariColors.muted)),
                    if (joined) ...[
                      Text('نقاطك: ${tournament['totalScore'] ?? 0}  ·  النجوم: ${tournament['totalStars'] ?? 0}  ·  الجولات: ${tournament['roundsCompleted'] ?? 0}',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AbqariColors.purple)),
                      const SizedBox(height: 5),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _onlineActionsAvailable
                              ? () => _shareTournamentInvite(tournament)
                              : null,
                          icon: const Icon(Icons.key_rounded),
                          label: const Text('مشاركة رمز دعوة خاص بالبطولة'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (currentRound != null && playableLevel != null)
                        SizedBox(width: double.infinity, child: FilledButton.icon(
                          onPressed: !_onlineActionsAvailable ? null : () async {
                            await Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => GameScreen(
                                level: playableLevel!,
                                tournamentRoundId: currentRound['id']?.toString(),
                              ),
                            ));
                            await _load();
                          },
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text('ابدأ الجولة ${currentRound['number'] ?? ''}'),
                        ))
                      else
                        const Text('لا توجد جولة مفتوحة الآن. ستظهر الجولة هنا عند بدء موعدها.',
                          style: TextStyle(color: AbqariColors.muted)),
                    ],
                    if (rounds.isNotEmpty) ...[
                      const Divider(height: 22),
                      const Text('جولات البطولة', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
                      ...rounds.map((round) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(radius: 14, child: Text('${round['number']}')),
                        title: Text(round['levelTitle']?.toString() ?? 'جولة', style: const TextStyle(fontSize: 12)),
                        subtitle: Text('الحالة: ${round['status'] ?? 'scheduled'}', style: const TextStyle(fontSize: 10)),
                        trailing: Text('${round['opensAt'] ?? ''}', style: const TextStyle(fontSize: 9, color: AbqariColors.muted)),
                      )),
                    ],
                    if (leaderboard.isNotEmpty) ...[
                      const Divider(height: 22),
                      const Text('أفضل النتائج', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
                      ...leaderboard.take(5).map((row) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(radius: 13, child: Text('${row['rank']}')),
                        title: Text(row['isCurrentPlayer'] == true ? 'نتيجتك' : 'لاعب ${row['rank']}', style: const TextStyle(fontSize: 12)),
                        trailing: Text('${row['score']} نقطة', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      )),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _worldRewardsTab() {
    final rewards = List<Map<String, dynamic>>.from(
      (_snapshot?['worldPairRewards'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map)),
    );
    if (rewards.isEmpty) {
      return const Center(child: Text('ستظهر مكافآت العالمين هنا بعد تحديث بيانات الحساب.'));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text(
        'أكمل جميع مراحل كل عالمين لتحصل على مكافأة مجانية مضمونة. لا تعتمد المكافآت على الشراء أو الحظ.',
        style: TextStyle(color: AbqariColors.muted, height: 1.5),
      ),
      const SizedBox(height: 10),
      ...rewards.map((reward) {
        final pair = (reward['pairNumber'] as num?)?.toInt() ?? 0;
        final total = (reward['totalLevels'] as num?)?.toInt() ?? 0;
        final completed = (reward['completedLevels'] as num?)?.toInt() ?? 0;
        final claimed = reward['claimed'] == true;
        final unlocked = reward['unlocked'] == true;
        final ratio = total <= 0 ? 0.0 : (completed / total).clamp(0.0, 1.0).toDouble();
        return Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.card_giftcard_rounded, color: AbqariColors.gold),
              const SizedBox(width: 8),
              Expanded(child: Text(
                reward['title']?.toString() ?? 'العالمان ${pair * 2 - 1} و${pair * 2}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              )),
              Text(claimed ? 'تم الاستلام' : unlocked ? 'جاهزة' : 'قيد التقدم',
                style: TextStyle(color: claimed || unlocked ? AbqariColors.green : AbqariColors.muted,
                  fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: ratio, minHeight: 7),
            const SizedBox(height: 7),
            Text('$completed من $total مرحلة مكتملة', style: const TextStyle(color: AbqariColors.muted)),
            Text('المكافأة: ${reward['rewardCoins'] ?? 0} عملة + ${reward['rewardXp'] ?? 0} XP'),
            const SizedBox(height: 8),
            if (claimed)
              const Text('استلمت هذه المكافأة من قبل.', style: TextStyle(color: AbqariColors.green))
            else if (unlocked)
              FilledButton.icon(
                onPressed: _onlineActionsAvailable ? () => _claimWorldPairReward(reward) : null,
                icon: const Icon(Icons.redeem_rounded), label: const Text('استلام المكافأة'),
              )
            else
              Text('أكمل جميع مراحل العالمين ${pair * 2 - 1} و${pair * 2} لفتح المكافأة.',
                style: const TextStyle(color: AbqariColors.muted)),
          ]),
        ));
      }),
    ]);
  }

  Widget _notificationsTab() {
    final items = List<Map<String, dynamic>>.from(
      (_snapshot?['notifications'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map)),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Card(
          child: ListTile(
            leading: Icon(Icons.sync_rounded, color: AbqariColors.turquoise),
            title: Text('إشعارات داخل اللعبة'),
            subtitle: Text('تظهر الرسائل الجديدة هنا مباشرة عند اتصال اللعبة بالإنترنت.'),
          ),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: Text('لا توجد إشعارات حالياً.')),
          )
        else
          ...items.map((item) {
        final unread = item['read_at'] == null;
        final date = DateTime.tryParse(item['created_at']?.toString() ?? '');
        return Card(child: ListTile(
          leading: Icon(unread ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
            color: unread ? AbqariColors.turquoise : AbqariColors.muted),
          title: Text(item['title_ar']?.toString() ?? 'إشعار',
            style: TextStyle(fontWeight: unread ? FontWeight.w900 : FontWeight.w600)),
          subtitle: Text('${item['body_ar'] ?? ''}\n${date == null ? '' : date.toLocal().toString().substring(0, 16)}'),
          isThreeLine: true,
          onTap: unread ? () => _markNotificationRead(item) : null,
          trailing: unread ? const Icon(Icons.circle, size: 9, color: AbqariColors.turquoise) : null,
        ));
      }),
      ],
    );
  }

  String? _mascotAssetForCosmetic(String? key) => AbqariMascotCatalog.assetForCosmetic(key);

  Future<void> _previewStoreProduct(
    Map<String, dynamic> product,
    Map<String, dynamic> grants,
  ) async {
    final cosmeticKey = grants['cosmetic_key']?.toString();
    final asset = _mascotAssetForCosmetic(cosmeticKey);
    final model = AbqariMascotCatalog.modelForCosmetic(cosmeticKey);
    final emoji = grants['emoji']?.toString() ?? '✨';
    final cost = (grants['coins_cost'] as num?)?.toInt() ?? 0;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(product['title_ar']?.toString() ?? 'معاينة العنصر'),
        content: SizedBox(
          width: 250,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 190,
                height: 190,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AbqariColors.sky,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: model != null
                    ? Mascot3DPreview(
                        modelAsset: model,
                        alt: product['title_ar']?.toString() ?? 'شخصية من مغامرة المحيط',
                        posterAsset: asset,
                        backgroundColor: AbqariColors.sky,
                      )
                    : asset == null
                        ? Center(child: Text(emoji, style: const TextStyle(fontSize: 76)))
                        : Image.asset(
                            asset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Center(
                              child: Text(emoji, style: const TextStyle(fontSize: 76)),
                            ),
                          ),
              ),
              const SizedBox(height: 10),
              Text(product['description_ar']?.toString() ?? '', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('$cost عملة', style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.turquoise)),
              const SizedBox(height: 4),
              Text('معاينة للصورة المعروضة', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  Widget _storeTab() {
    final products = List<Map<String, dynamic>>.from(
      (_snapshot?['products'] as List? ?? []).map((row) => Map<String, dynamic>.from(row as Map)),
    );
    final owned = Set<String>.from(_snapshot?['ownedProductIds'] as List? ?? []);
    final activeCosmetic = _snapshot?['activeCosmeticKey']?.toString();
    final activeCosmetics = Map<String, dynamic>.from(_snapshot?['activeCosmetics'] as Map? ?? {});
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('عناصر تجميلية تُشترى بالعملات المكتسبة من اللعب. لا توجد مدفوعات حقيقية في هذا المتجر.', style: TextStyle(color: AbqariColors.muted)),
      const SizedBox(height: 10),
      ...products.map((product) {
        final id = product['id']?.toString() ?? '';
        final grants = Map<String, dynamic>.from(product['grants'] as Map? ?? {});
        final cost = (grants['coins_cost'] as num?)?.toInt() ?? 0;
        final isOwned = owned.contains(id);
        final cosmeticKey = grants['cosmetic_key']?.toString();
        final slotKey = grants['slot_key']?.toString() ?? 'avatar';
        final isEquipped = isOwned && cosmeticKey != null &&
            (activeCosmetics[slotKey]?.toString() == cosmeticKey ||
             (slotKey == 'avatar' && activeCosmetics.isEmpty && cosmeticKey == activeCosmetic));
        return Card(
          child: ListTile(
            onTap: () => _previewStoreProduct(product, grants),
            leading: CircleAvatar(
              backgroundColor: isEquipped ? const Color(0xFFFFF1CC) : null,
              child: _mascotAssetForCosmetic(cosmeticKey) == null
                  ? Text(grants['emoji']?.toString() ?? (isEquipped ? '✅' : '✨'),
                      style: const TextStyle(fontSize: 25))
                  : Padding(
                      padding: const EdgeInsets.all(3),
                      child: Image.asset(
                        _mascotAssetForCosmetic(cosmeticKey)!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(Icons.auto_awesome_rounded),
                      ),
                    ),
            ),
            title: Text(product['title_ar']?.toString() ?? 'عنصر'),
            subtitle: Text('${product['description_ar'] ?? ''}  ·  $cost عملة'),
            trailing: isEquipped
              ? const Text('مفعّل', style: TextStyle(color: AbqariColors.green, fontWeight: FontWeight.w900))
              : isOwned
                  ? FilledButton.tonal(onPressed: _onlineActionsAvailable ? () => _equip(product) : null, child: const Text('تفعيل'))
                  : FilledButton.tonal(onPressed: _onlineActionsAvailable ? () => _buy(product) : null, child: const Text('شراء')),
          ),
        );
      }),
    ]);
  }
}
).hasMatch(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل رمزاً صحيحاً مكوّناً من 10 أحرف وأرقام.')),
      );
      return;
    }
    try {
      await _api.joinTournamentByCode(
        playerId: _playerId!,
        inviteCode: code,
        accessToken: _token!,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم الانضمام إلى البطولة بنجاح.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رمز البطولة غير صالح أو انتهت فترة التسجيل.')),
      );
    }
  }

  Future<void> _joinTournament(String tournamentId) async {
    unawaited(AppFeedback.tap());
    if (_playerId == null || _token == null) return;
    try {
      await _api.joinTournament(
        playerId: _playerId!,
        tournamentId: tournamentId,
        accessToken: _token!,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تسجيلك في البطولة. تابع مواعيد الجولات.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      final message = error.toString();
      final text = message.contains('tournament_full')
          ? 'اكتمل عدد المشاركين في هذه البطولة.'
          : 'تعذر الانضمام. قد يكون التسجيل مغلقاً أو انتهى موعده.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Widget _tournamentsTab() {
    final tournaments = List<Map<String, dynamic>>.from(
      (_snapshot?['tournaments'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map)),
    );
    if (tournaments.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _onlineActionsAvailable ? _joinTournamentByCode : null,
              icon: const Icon(Icons.vpn_key_rounded),
              label: const Text('الانضمام إلى بطولة برمز دعوة'),
            ),
          ),
          const Card(child: Padding(
            padding: EdgeInsets.all(18),
            child: Text(
              'لا توجد بطولة منشورة حالياً. ستظهر هنا البطولات ومواعيد جولاتها عند نشرها من لوحة الإدارة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AbqariColors.muted, height: 1.6),
            ),
          )),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _onlineActionsAvailable ? _joinTournamentByCode : null,
              icon: const Icon(Icons.vpn_key_rounded),
              label: const Text('الانضمام إلى بطولة برمز دعوة'),
            ),
          ),
          const Card(child: Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'بطولات متعددة الجولات. ينضم اللاعب أولاً، ثم يلعب كل جولة خلال نافذتها الزمنية. النتيجة والترتيب يحتسبهما الخادم.',
              style: TextStyle(color: AbqariColors.muted, height: 1.55),
            ),
          )),
          ...tournaments.map((tournament) {
            final id = tournament['id']?.toString() ?? '';
            final joined = tournament['joined'] == true;
            final registrationOpen = tournament['registrationOpen'] == true;
            final currentRound = tournament['currentRound'] is Map
                ? Map<String, dynamic>.from(tournament['currentRound'] as Map)
                : null;
            final rounds = List<Map<String, dynamic>>.from(
              (tournament['rounds'] as List? ?? [])
                  .map((row) => Map<String, dynamic>.from(row as Map)),
            );
            final leaderboard = List<Map<String, dynamic>>.from(
              (tournament['leaderboard'] as List? ?? [])
                  .map((row) => Map<String, dynamic>.from(row as Map)),
            );
            GameLevel? playableLevel;
            if (currentRound != null) {
              final wantedId = currentRound['levelId']?.toString();
              for (final level in _catalogLevels) {
                if (level.id == wantedId) { playableLevel = level; break; }
              }
            }
            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.emoji_events_rounded, color: AbqariColors.gold, size: 26),
                      const SizedBox(width: 9),
                      Expanded(child: Text(
                        tournament['title']?.toString() ?? 'بطولة العبقري',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AbqariColors.navy),
                      )),
                      if (joined) const Chip(label: Text('مسجل')),
                    ]),
                    if ((tournament['description']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(tournament['description'].toString(), style: const TextStyle(color: AbqariColors.muted, height: 1.4)),
                    ],
                    const SizedBox(height: 9),
                    Text('تبدأ: ${tournament['startsAt'] ?? 'لم تحدد'}', style: const TextStyle(fontSize: 11, color: AbqariColors.muted)),
                    Text('تنتهي: ${tournament['endsAt'] ?? 'لم تحدد'}', style: const TextStyle(fontSize: 11, color: AbqariColors.muted)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => _shareTournament(tournament),
                        icon: const Icon(Icons.share_rounded, size: 17),
                        label: const Text('مشاركة دعوة البطولة'),
                      ),
                    ),
                    const SizedBox(height: 5),
                    if (!joined && registrationOpen)
                      SizedBox(width: double.infinity, child: FilledButton.icon(
                        onPressed: id.isEmpty || !_onlineActionsAvailable ? null : () => _joinTournament(id),
                        icon: const Icon(Icons.how_to_reg_rounded),
                        label: const Text('انضم إلى البطولة'),
                      ))
                    else if (!joined)
                      const Text('التسجيل غير مفتوح حالياً.', style: TextStyle(color: AbqariColors.muted)),
                    if (joined) ...[
                      Text('نقاطك: ${tournament['totalScore'] ?? 0}  ·  النجوم: ${tournament['totalStars'] ?? 0}  ·  الجولات: ${tournament['roundsCompleted'] ?? 0}',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AbqariColors.purple)),
                      const SizedBox(height: 5),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _onlineActionsAvailable
                              ? () => _shareTournamentInvite(tournament)
                              : null,
                          icon: const Icon(Icons.key_rounded),
                          label: const Text('مشاركة رمز دعوة خاص بالبطولة'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (currentRound != null && playableLevel != null)
                        SizedBox(width: double.infinity, child: FilledButton.icon(
                          onPressed: !_onlineActionsAvailable ? null : () async {
                            await Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => GameScreen(
                                level: playableLevel!,
                                tournamentRoundId: currentRound['id']?.toString(),
                              ),
                            ));
                            await _load();
                          },
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text('ابدأ الجولة ${currentRound['number'] ?? ''}'),
                        ))
                      else
                        const Text('لا توجد جولة مفتوحة الآن. ستظهر الجولة هنا عند بدء موعدها.',
                          style: TextStyle(color: AbqariColors.muted)),
                    ],
                    if (rounds.isNotEmpty) ...[
                      const Divider(height: 22),
                      const Text('جولات البطولة', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
                      ...rounds.map((round) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(radius: 14, child: Text('${round['number']}')),
                        title: Text(round['levelTitle']?.toString() ?? 'جولة', style: const TextStyle(fontSize: 12)),
                        subtitle: Text('الحالة: ${round['status'] ?? 'scheduled'}', style: const TextStyle(fontSize: 10)),
                        trailing: Text('${round['opensAt'] ?? ''}', style: const TextStyle(fontSize: 9, color: AbqariColors.muted)),
                      )),
                    ],
                    if (leaderboard.isNotEmpty) ...[
                      const Divider(height: 22),
                      const Text('أفضل النتائج', style: TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.navy)),
                      ...leaderboard.take(5).map((row) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(radius: 13, child: Text('${row['rank']}')),
                        title: Text(row['isCurrentPlayer'] == true ? 'نتيجتك' : 'لاعب ${row['rank']}', style: const TextStyle(fontSize: 12)),
                        trailing: Text('${row['score']} نقطة', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      )),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _worldRewardsTab() {
    final rewards = List<Map<String, dynamic>>.from(
      (_snapshot?['worldPairRewards'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map)),
    );
    if (rewards.isEmpty) {
      return const Center(child: Text('ستظهر مكافآت العالمين هنا بعد تحديث بيانات الحساب.'));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text(
        'أكمل جميع مراحل كل عالمين لتحصل على مكافأة مجانية مضمونة. لا تعتمد المكافآت على الشراء أو الحظ.',
        style: TextStyle(color: AbqariColors.muted, height: 1.5),
      ),
      const SizedBox(height: 10),
      ...rewards.map((reward) {
        final pair = (reward['pairNumber'] as num?)?.toInt() ?? 0;
        final total = (reward['totalLevels'] as num?)?.toInt() ?? 0;
        final completed = (reward['completedLevels'] as num?)?.toInt() ?? 0;
        final claimed = reward['claimed'] == true;
        final unlocked = reward['unlocked'] == true;
        final ratio = total <= 0 ? 0.0 : (completed / total).clamp(0.0, 1.0).toDouble();
        return Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.card_giftcard_rounded, color: AbqariColors.gold),
              const SizedBox(width: 8),
              Expanded(child: Text(
                reward['title']?.toString() ?? 'العالمان ${pair * 2 - 1} و${pair * 2}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              )),
              Text(claimed ? 'تم الاستلام' : unlocked ? 'جاهزة' : 'قيد التقدم',
                style: TextStyle(color: claimed || unlocked ? AbqariColors.green : AbqariColors.muted,
                  fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: ratio, minHeight: 7),
            const SizedBox(height: 7),
            Text('$completed من $total مرحلة مكتملة', style: const TextStyle(color: AbqariColors.muted)),
            Text('المكافأة: ${reward['rewardCoins'] ?? 0} عملة + ${reward['rewardXp'] ?? 0} XP'),
            const SizedBox(height: 8),
            if (claimed)
              const Text('استلمت هذه المكافأة من قبل.', style: TextStyle(color: AbqariColors.green))
            else if (unlocked)
              FilledButton.icon(
                onPressed: _onlineActionsAvailable ? () => _claimWorldPairReward(reward) : null,
                icon: const Icon(Icons.redeem_rounded), label: const Text('استلام المكافأة'),
              )
            else
              Text('أكمل جميع مراحل العالمين ${pair * 2 - 1} و${pair * 2} لفتح المكافأة.',
                style: const TextStyle(color: AbqariColors.muted)),
          ]),
        ));
      }),
    ]);
  }

  Widget _notificationsTab() {
    final items = List<Map<String, dynamic>>.from(
      (_snapshot?['notifications'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map)),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Card(
          child: ListTile(
            leading: Icon(Icons.sync_rounded, color: AbqariColors.turquoise),
            title: Text('إشعارات داخل اللعبة'),
            subtitle: Text('تظهر الرسائل الجديدة هنا مباشرة عند اتصال اللعبة بالإنترنت.'),
          ),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: Text('لا توجد إشعارات حالياً.')),
          )
        else
          ...items.map((item) {
        final unread = item['read_at'] == null;
        final date = DateTime.tryParse(item['created_at']?.toString() ?? '');
        return Card(child: ListTile(
          leading: Icon(unread ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
            color: unread ? AbqariColors.turquoise : AbqariColors.muted),
          title: Text(item['title_ar']?.toString() ?? 'إشعار',
            style: TextStyle(fontWeight: unread ? FontWeight.w900 : FontWeight.w600)),
          subtitle: Text('${item['body_ar'] ?? ''}\n${date == null ? '' : date.toLocal().toString().substring(0, 16)}'),
          isThreeLine: true,
          onTap: unread ? () => _markNotificationRead(item) : null,
          trailing: unread ? const Icon(Icons.circle, size: 9, color: AbqariColors.turquoise) : null,
        ));
      }),
      ],
    );
  }

  String? _mascotAssetForCosmetic(String? key) => AbqariMascotCatalog.assetForCosmetic(key);

  Future<void> _previewStoreProduct(
    Map<String, dynamic> product,
    Map<String, dynamic> grants,
  ) async {
    final cosmeticKey = grants['cosmetic_key']?.toString();
    final asset = _mascotAssetForCosmetic(cosmeticKey);
    final model = AbqariMascotCatalog.modelForCosmetic(cosmeticKey);
    final emoji = grants['emoji']?.toString() ?? '✨';
    final cost = (grants['coins_cost'] as num?)?.toInt() ?? 0;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(product['title_ar']?.toString() ?? 'معاينة العنصر'),
        content: SizedBox(
          width: 250,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 190,
                height: 190,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AbqariColors.sky,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: model != null
                    ? Mascot3DPreview(
                        modelAsset: model,
                        alt: product['title_ar']?.toString() ?? 'شخصية من مغامرة المحيط',
                        posterAsset: asset,
                        backgroundColor: AbqariColors.sky,
                      )
                    : asset == null
                        ? Center(child: Text(emoji, style: const TextStyle(fontSize: 76)))
                        : Image.asset(
                            asset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Center(
                              child: Text(emoji, style: const TextStyle(fontSize: 76)),
                            ),
                          ),
              ),
              const SizedBox(height: 10),
              Text(product['description_ar']?.toString() ?? '', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('$cost عملة', style: const TextStyle(fontWeight: FontWeight.w900, color: AbqariColors.turquoise)),
              const SizedBox(height: 4),
              Text('معاينة للصورة المعروضة', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  Widget _storeTab() {
    final products = List<Map<String, dynamic>>.from(
      (_snapshot?['products'] as List? ?? []).map((row) => Map<String, dynamic>.from(row as Map)),
    );
    final owned = Set<String>.from(_snapshot?['ownedProductIds'] as List? ?? []);
    final activeCosmetic = _snapshot?['activeCosmeticKey']?.toString();
    final activeCosmetics = Map<String, dynamic>.from(_snapshot?['activeCosmetics'] as Map? ?? {});
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('عناصر تجميلية تُشترى بالعملات المكتسبة من اللعب. لا توجد مدفوعات حقيقية في هذا المتجر.', style: TextStyle(color: AbqariColors.muted)),
      const SizedBox(height: 10),
      ...products.map((product) {
        final id = product['id']?.toString() ?? '';
        final grants = Map<String, dynamic>.from(product['grants'] as Map? ?? {});
        final cost = (grants['coins_cost'] as num?)?.toInt() ?? 0;
        final isOwned = owned.contains(id);
        final cosmeticKey = grants['cosmetic_key']?.toString();
        final slotKey = grants['slot_key']?.toString() ?? 'avatar';
        final isEquipped = isOwned && cosmeticKey != null &&
            (activeCosmetics[slotKey]?.toString() == cosmeticKey ||
             (slotKey == 'avatar' && activeCosmetics.isEmpty && cosmeticKey == activeCosmetic));
        return Card(
          child: ListTile(
            onTap: () => _previewStoreProduct(product, grants),
            leading: CircleAvatar(
              backgroundColor: isEquipped ? const Color(0xFFFFF1CC) : null,
              child: _mascotAssetForCosmetic(cosmeticKey) == null
                  ? Text(grants['emoji']?.toString() ?? (isEquipped ? '✅' : '✨'),
                      style: const TextStyle(fontSize: 25))
                  : Padding(
                      padding: const EdgeInsets.all(3),
                      child: Image.asset(
                        _mascotAssetForCosmetic(cosmeticKey)!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(Icons.auto_awesome_rounded),
                      ),
                    ),
            ),
            title: Text(product['title_ar']?.toString() ?? 'عنصر'),
            subtitle: Text('${product['description_ar'] ?? ''}  ·  $cost عملة'),
            trailing: isEquipped
              ? const Text('مفعّل', style: TextStyle(color: AbqariColors.green, fontWeight: FontWeight.w900))
              : isOwned
                  ? FilledButton.tonal(onPressed: _onlineActionsAvailable ? () => _equip(product) : null, child: const Text('تفعيل'))
                  : FilledButton.tonal(onPressed: _onlineActionsAvailable ? () => _buy(product) : null, child: const Text('شراء')),
          ),
        );
      }),
    ]);
  }
}
