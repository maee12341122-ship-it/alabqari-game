import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

/// Compatibility exception retained for screens that display HTTP-era errors.
/// Postgres SQLSTATE codes are translated to the equivalent application status.
class ApiException implements Exception {
  const ApiException({required this.statusCode, required this.payload});
  final int statusCode;
  final Map<String, dynamic> payload;

  @override
  String toString() => payload['error']?.toString() ?? 'تعذر تنفيذ الطلب.';
}

/// Authenticated game API backed directly by Supabase RPCs.
/// No API_BASE_URL, custom Node server, or service_role key is used here.
class ApiClient {
  SupabaseClient get _client => Supabase.instance.client;

  void _requireSession(String accessToken) {
    if (!AppConfig.supabaseConfigured) {
      throw StateError('إعدادات Supabase غير مكتملة.');
    }
    final session = _client.auth.currentSession;
    if (session == null || session.accessToken.isEmpty || accessToken.isEmpty) {
      throw StateError('authentication_required');
    }
  }

  ApiException _translate(PostgrestException error) {
    final code = error.code ?? '';
    final statusCode = switch (code) {
      '28000' => 401,
      '42501' => 403,
      'P0002' => 404,
      'P0001' => 429,
      _ => 400,
    };
    final cooldownMatch = RegExp(r'level_cooldown_active:(\d+)')
        .firstMatch(error.message);
    return ApiException(
      statusCode: statusCode,
      payload: {
        'error': error.message,
        if (code.isNotEmpty) 'code': code,
        if (cooldownMatch != null)
          'cooldown_seconds': int.tryParse(cooldownMatch.group(1)!) ?? 0,
        if (error.details != null) 'details': error.details,
        if (error.hint != null) 'hint': error.hint,
      },
    );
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
      throw _translate(error);
    }
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('استجابة Supabase غير متوقعة.');
  }

  Future<String?> startAttempt({
    required String accessToken,
    required String playerId,
    required String levelId,
    String? friendChallengeId,
    String? dailyChallengeId,
    String? tournamentRoundId,
  }) async {
    if (!AppConfig.supabaseConfigured || _client.auth.currentSession == null) {
      return null;
    }
    final result = _map(await _rpc('alabqari_start_attempt', {
      'p_player_id': playerId,
      'p_level_id': levelId,
      'p_friend_challenge_id': friendChallengeId,
      'p_daily_challenge_id': dailyChallengeId,
      'p_tournament_round_id': tournamentRoundId,
    }, accessToken));
    return result['attemptId']?.toString();
  }

  Future<Map<String, dynamic>> registerFailedAttempt({
    required String accessToken,
    required String requestId,
    required String playerId,
    required String levelId,
    required String occurredAt,
  }) async => _map(await _rpc('alabqari_record_failed_attempt', {
        'p_request_id': requestId,
        'p_player_id': playerId,
        'p_level_id': levelId,
        'p_occurred_at': occurredAt,
      }, accessToken));

  Future<Map<String, dynamic>> submitAttempt({
    required String accessToken,
    required String attemptId,
    required Map<String, dynamic> answers,
  }) async => _map(await _rpc('alabqari_submit_attempt', {
        'p_attempt_id': attemptId,
        'p_answers': answers,
      }, accessToken));


  Future<Map<String, dynamic>> submitOfflineAttempt({
    required String accessToken,
    required String requestId,
    required String playerId,
    required String levelId,
    required int contentVersion,
    required int elapsedSeconds,
    required Map<String, dynamic> answers,
    String? friendChallengeId,
    String? dailyChallengeId,
    String? tournamentRoundId,
  }) async => _map(await _rpc('alabqari_submit_offline_attempt', {
        'p_request_id': requestId,
        'p_player_id': playerId,
        'p_level_id': levelId,
        'p_content_version': contentVersion,
        'p_elapsed_seconds': elapsedSeconds,
        'p_answers': answers,
        'p_friend_challenge_id': friendChallengeId,
        'p_daily_challenge_id': dailyChallengeId,
        'p_tournament_round_id': tournamentRoundId,
      }, accessToken));

  Future<Map<String, dynamic>> getProgress({
    required String accessToken,
    required String playerId,
  }) async => _map(await _rpc('alabqari_get_progress', {
        'p_player_id': playerId,
      }, accessToken));

  Future<Map<String, dynamic>> claimGuestProgress({
    required String accessToken,
    required String playerId,
    required String claimId,
    required List<Map<String, dynamic>> progress,
  }) async => _map(await _rpc('alabqari_claim_guest_progress', {
        'p_player_id': playerId,
        'p_claim_id': claimId,
        'p_progress': progress,
      }, accessToken));

  Future<void> registerDeviceFid({
    required String accessToken,
    required String playerId,
    required String deviceId,
    required String fid,
    required String platform,
  }) async {
    await _rpc('alabqari_register_push_fid', {
      'p_player_id': playerId,
      'p_device_id': deviceId,
      'p_platform': platform,
      'p_fcm_fid': fid,
    }, accessToken);
  }

  Future<void> unregisterDeviceFid({
    required String accessToken,
    required String playerId,
    required String deviceId,
    required String fid,
  }) async {
    await _rpc('alabqari_unregister_push_fid', {
      'p_player_id': playerId,
      'p_device_id': deviceId,
      'p_fcm_fid': fid,
    }, accessToken);
  }

  Future<List<Map<String, dynamic>>> getWorldPairRewards({
    required String accessToken,
    required String playerId,
  }) async {
    final result = _map(await _rpc('alabqari_world_pair_rewards', {
      'p_player_id': playerId,
    }, accessToken));
    return (result['pairs'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> claimWorldPairReward({
    required String accessToken,
    required String playerId,
    required int pairNumber,
    required String requestId,
  }) async => _map(await _rpc('alabqari_claim_world_pair_reward', {
        'p_player_id': playerId,
        'p_pair_number': pairNumber,
        'p_request_id': requestId,
      }, accessToken));

  Future<List<Map<String, dynamic>>> getNotifications({
    required String accessToken,
    required String playerId,
  }) async {
    final result = _map(await _rpc('alabqari_notifications', {
      'p_player_id': playerId,
    }, accessToken));
    return (result['notifications'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
  }

  Future<void> markNotificationRead({
    required String accessToken,
    required String playerId,
    required String notificationId,
  }) async {
    await _rpc('alabqari_mark_notification_read', {
      'p_player_id': playerId,
      'p_notification_id': notificationId,
    }, accessToken);
  }

  Future<Map<String, dynamic>> getCosmeticStore({
    required String accessToken,
    required String playerId,
  }) async => _map(await _rpc('alabqari_store_snapshot', {
        'p_player_id': playerId,
      }, accessToken));

  Future<Map<String, dynamic>> purchaseCosmetic({
    required String accessToken,
    required String playerId,
    required String productId,
  }) async => _map(await _rpc('alabqari_purchase_cosmetic', {
        'p_player_id': playerId,
        'p_product_id': productId,
      }, accessToken));

  Future<Map<String, dynamic>> equipCosmetic({
    required String accessToken,
    required String playerId,
    required String productId,
  }) async => _map(await _rpc('alabqari_equip_cosmetic', {
        'p_player_id': playerId,
        'p_product_id': productId,
      }, accessToken));

  void close() {
    // Supabase.instance.client is shared app state and must not be closed by a
    // page-owned API wrapper.
  }
}
