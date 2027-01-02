import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

/// Engagement API backed by authenticated PostgreSQL RPCs.
/// Rewarded-ad verification remains disabled until a trusted AdMob SSV
/// verifier is approved and deployed; it must never trust a client callback.
class EngagementApi {
  SupabaseClient get _client => Supabase.instance.client;

  void _requireSession(String accessToken) {
    if (!AppConfig.supabaseConfigured) {
      throw StateError('خدمة الحساب غير متاحة حالياً. حاول مرة أخرى بعد التحقق من اتصال الإنترنت.');
    }
    final session = _client.auth.currentSession;
    if (session == null || session.accessToken.isEmpty || accessToken.isEmpty) {
      throw StateError('authentication_required');
    }
  }

  Future<dynamic> _rpc(
    String function,
    Map<String, dynamic> params,
    String accessToken,
  ) async {
    _requireSession(accessToken);
    try {
      return await _client.rpc(function, params: params).timeout(
        const Duration(seconds: 15),
      );
    } on PostgrestException catch (error) {
      final raw = error.message.toLowerCase();
      final message = raw.contains('insufficient_coins')
          ? 'رصيد العملات غير كافٍ.'
          : raw.contains('invalid_invite_code') || raw.contains('challenge_not_available')
              ? 'رمز التحدي غير صالح أو انتهت صلاحيته.'
              : raw.contains('select_one_challenge_target')
                  ? 'اختر مرحلة واحدة أو عالماً واحداً فقط.'
                  : raw.contains('friend_not_found')
                      ? 'الصديق غير موجود أو لم يقبل طلب الصداقة بعد.'
                      : raw.contains('friend_challenge_not_available')
                          ? 'التحدي غير متاح أو انتهت صلاحيته.'
                          : switch (error.code) {
                  '28000' => 'انتهت جلسة الدخول. سجّل الدخول مرة أخرى.',
                  '42501' => 'لا تملك صلاحية تنفيذ هذه العملية حالياً.',
                  'P0002' => 'المحتوى المطلوب غير متاح حالياً.',
                  'P0001' => 'طلبات كثيرة خلال وقت قصير. حاول بعد قليل.',
                  _ => 'تعذر تنفيذ العملية حالياً. تحقق من الاتصال وحاول مجدداً.',
                };
      throw StateError(message);
    }
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('تعذر قراءة البيانات. حاول مرة أخرى.');
  }

  Future<Map<String, dynamic>> snapshot({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_engagement_snapshot', {
        'p_player_id': playerId,
      }, accessToken));

  /// Rewarded ads are intentionally fail-closed. A client cannot mint coins.
  Future<Map<String, dynamic>> createAdRewardSession({
    required String playerId,
    required String levelId,
    required String accessToken,
  }) async {
    _requireSession(accessToken);
    throw StateError(
      'إعلانات المكافآت متوقفة مؤقتاً حتى تفعيل تحقق AdMob الموثوق.',
    );
  }

  Future<bool> isAdRewardConfirmed({
    required String playerId,
    required String sessionId,
    required String accessToken,
  }) async {
    _requireSession(accessToken);
    return false;
  }

  Future<Map<String, dynamic>> hints({
    required String playerId,
    required String levelId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_hints', {
        'p_player_id': playerId,
        'p_level_id': levelId,
      }, accessToken));

  Future<Map<String, dynamic>> createFriendChallenge({
    required String playerId,
    String? levelId,
    String? worldId,
    required String accessToken,
  }) async {
    if ((levelId == null) == (worldId == null)) {
      throw ArgumentError('اختر مرحلة واحدة أو عالماً واحداً فقط.');
    }
    return _map(await _rpc('alabqari_create_friend_challenge_v2', {
      'p_player_id': playerId,
      'p_level_id': levelId,
      'p_world_id': worldId,
    }, accessToken));
  }

  Future<Map<String, dynamic>> joinFriendChallenge({
    required String playerId,
    required String inviteCode,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_join_friend_challenge', {
        'p_player_id': playerId,
        'p_invite_code': inviteCode,
      }, accessToken));

  Future<Map<String, dynamic>> friendChallenges({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_friend_challenges', {
        'p_player_id': playerId,
      }, accessToken));


  Future<Map<String, dynamic>> myFriendCode({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_my_friend_code', {
        'p_player_id': playerId,
      }, accessToken));

  Future<Map<String, dynamic>> friendList({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_friend_list', {
        'p_player_id': playerId,
      }, accessToken));

  Future<Map<String, dynamic>> sendFriendRequest({
    required String playerId,
    required String friendCode,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_send_friend_request', {
        'p_player_id': playerId,
        'p_friend_code': friendCode,
      }, accessToken));

  Future<Map<String, dynamic>> respondFriendRequest({
    required String playerId,
    required String friendshipId,
    required bool accept,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_respond_friend_request', {
        'p_player_id': playerId,
        'p_friendship_id': friendshipId,
        'p_accept': accept,
      }, accessToken));

  Future<Map<String, dynamic>> createFriendChallengeForFriend({
    required String playerId,
    required String friendPlayerId,
    String? levelId,
    String? worldId,
    required String accessToken,
  }) async {
    if ((levelId == null) == (worldId == null)) {
      throw ArgumentError('اختر مرحلة واحدة أو عالماً واحداً فقط.');
    }
    return _map(await _rpc('alabqari_create_friend_challenge_for_friend', {
      'p_player_id': playerId,
      'p_friend_player_id': friendPlayerId,
      'p_level_id': levelId,
      'p_world_id': worldId,
    }, accessToken));
  }

  Future<Map<String, dynamic>> tournaments({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_tournaments', {
        'p_player_id': playerId,
      }, accessToken));

  Future<Map<String, dynamic>> joinTournament({
    required String playerId,
    required String tournamentId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_join_tournament', {
        'p_player_id': playerId,
        'p_tournament_id': tournamentId,
      }, accessToken));

  Future<String> tournamentInviteCode({
    required String playerId,
    required String tournamentId,
    required String accessToken,
  }) async {
    final value = await _rpc('alabqari_get_tournament_invite_code', {
      'p_player_id': playerId,
      'p_tournament_id': tournamentId,
    }, accessToken);
    final code = value?.toString().trim() ?? '';
    const allowed = '0123456789ABCDEF';
    if (code.length != 10 || code.split('').any((char) => !allowed.contains(char))) {
      throw const FormatException('تعذر قراءة رمز دعوة البطولة.');
    }
    return code;
  }

  Future<Map<String, dynamic>> joinTournamentByCode({
    required String playerId,
    required String inviteCode,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_join_tournament_by_code', {
        'p_player_id': playerId,
        'p_invite_code': inviteCode.trim().toUpperCase(),
      }, accessToken));

  Future<Map<String, dynamic>> seasonLeagueSnapshot({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_season_league_snapshot', {
        'p_player_id': playerId,
      }, accessToken));
  Future<Map<String, dynamic>> unlockThirdHint({
    required String playerId,
    required String levelId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_unlock_third_hint', {
        'p_player_id': playerId,
        'p_level_id': levelId,
      }, accessToken));

  Future<Map<String, dynamic>> claimTask({
    required String playerId,
    required String progressId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_claim_task', {
        'p_player_id': playerId,
        'p_progress_id': progressId,
      }, accessToken));

  Future<Map<String, dynamic>> claimDailyChallenge({
    required String playerId,
    required String challengeId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_claim_daily_challenge', {
        'p_player_id': playerId,
        'p_challenge_id': challengeId,
      }, accessToken));

  Future<Map<String, dynamic>> equipCosmetic({
    required String playerId,
    required String productId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_equip_cosmetic', {
        'p_player_id': playerId,
        'p_product_id': productId,
      }, accessToken));

  Future<Map<String, dynamic>> purchaseCosmetic({
    required String playerId,
    required String productId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_purchase_cosmetic', {
        'p_player_id': playerId,
        'p_product_id': productId,
      }, accessToken));

  Future<Map<String, dynamic>> notifications({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_notifications', {
        'p_player_id': playerId,
      }, accessToken));

  Future<Map<String, dynamic>> markNotificationRead({
    required String playerId,
    required String notificationId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_mark_notification_read', {
        'p_player_id': playerId,
        'p_notification_id': notificationId,
      }, accessToken));

  Future<Map<String, dynamic>> claimWorldPairReward({
    required String playerId,
    required int pairNumber,
    required String requestId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_claim_world_pair_reward', {
        'p_player_id': playerId,
        'p_pair_number': pairNumber,
        'p_request_id': requestId,
      }, accessToken));

  void close() {
    // Supabase.instance.client is shared application state; do not close it.
  }
}
).hasMatch(code)) {
      throw const FormatException('تعذر قراءة رمز دعوة البطولة.');
    }
    return code;
  }

  Future<Map<String, dynamic>> joinTournamentByCode({
    required String playerId,
    required String inviteCode,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_join_tournament_by_code', {
        'p_player_id': playerId,
        'p_invite_code': inviteCode.trim().toUpperCase(),
      }, accessToken));

  Future<Map<String, dynamic>> seasonLeagueSnapshot({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_season_league_snapshot', {
        'p_player_id': playerId,
      }, accessToken));

  Future<Map<String, dynamic>> unlockThirdHint({
    required String playerId,
    required String levelId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_unlock_third_hint', {
        'p_player_id': playerId,
        'p_level_id': levelId,
      }, accessToken));

  Future<Map<String, dynamic>> claimTask({
    required String playerId,
    required String progressId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_claim_task', {
        'p_player_id': playerId,
        'p_progress_id': progressId,
      }, accessToken));

  Future<Map<String, dynamic>> claimDailyChallenge({
    required String playerId,
    required String challengeId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_claim_daily_challenge', {
        'p_player_id': playerId,
        'p_challenge_id': challengeId,
      }, accessToken));

  Future<Map<String, dynamic>> equipCosmetic({
    required String playerId,
    required String productId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_equip_cosmetic', {
        'p_player_id': playerId,
        'p_product_id': productId,
      }, accessToken));

  Future<Map<String, dynamic>> purchaseCosmetic({
    required String playerId,
    required String productId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_purchase_cosmetic', {
        'p_player_id': playerId,
        'p_product_id': productId,
      }, accessToken));

  Future<Map<String, dynamic>> notifications({
    required String playerId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_notifications', {
        'p_player_id': playerId,
      }, accessToken));

  Future<Map<String, dynamic>> markNotificationRead({
    required String playerId,
    required String notificationId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_mark_notification_read', {
        'p_player_id': playerId,
        'p_notification_id': notificationId,
      }, accessToken));

  Future<Map<String, dynamic>> claimWorldPairReward({
    required String playerId,
    required int pairNumber,
    required String requestId,
    required String accessToken,
  }) async => _map(await _rpc('alabqari_claim_world_pair_reward', {
        'p_player_id': playerId,
        'p_pair_number': pairNumber,
        'p_request_id': requestId,
      }, accessToken));

  void close() {
    // Supabase.instance.client is shared application state; do not close it.
  }
}
