import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_config.dart';

class EngagementApi {
  EngagementApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _uri(String path) {
    if (!AppConfig.apiConfigured) {
      throw StateError('API_BASE_URL is not configured.');
    }
    final base = AppConfig.apiBaseUrl.endsWith('/')
        ? AppConfig.apiBaseUrl.substring(0, AppConfig.apiBaseUrl.length - 1)
        : AppConfig.apiBaseUrl;
    return Uri.parse('$base$path');
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path,
    String token, [
    Map<String, dynamic>? body,
  ]) async {
    final uri = _uri(path);
    final headers = <String, String>{
      'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };
    final response = method == 'GET'
        ? await _client.get(uri, headers: headers).timeout(const Duration(seconds: 12))
        : await _client
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 12));

    Map<String, dynamic> payload = <String, dynamic>{};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) payload = Map<String, dynamic>.from(decoded);
      } on FormatException {
        throw const FormatException('استجابة الخادم غير صالحة.');
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final code = payload['error']?.toString();
      switch (response.statusCode) {
        case 401:
          throw StateError('انتهت جلسة الدخول. سجّل الدخول مرة أخرى.');
        case 403:
          throw StateError('الحساب الحالي لا يملك صلاحية تنفيذ هذه العملية.');
        case 404:
          throw StateError('المحتوى المطلوب غير متاح حالياً.');
        case 429:
          throw StateError('طلبات كثيرة خلال وقت قصير. حاول بعد قليل.');
        case >= 500:
          throw StateError('الخادم غير متاح مؤقتاً. حاول مرة أخرى.');
        default:
          throw StateError(code ?? 'تعذر إكمال الطلب.');
      }
    }
    return payload;
  }

  Future<Map<String, dynamic>> snapshot({
    required String playerId,
    required String accessToken,
  }) => _request('GET', '/api/v1/engagement/$playerId', accessToken);

  Future<Map<String, dynamic>> createAdRewardSession({
    required String playerId,
    required String levelId,
    required String accessToken,
  }) => _request('POST', '/api/v1/ads/reward-session', accessToken, {
        'playerId': playerId,
        'levelId': levelId,
      });

  Future<bool> isAdRewardConfirmed({
    required String playerId,
    required String sessionId,
    required String accessToken,
  }) async {
    final result = await _request(
      'GET',
      '/api/v1/ads/reward-session/$playerId/$sessionId',
      accessToken,
    );
    return result['rewarded'] == true;
  }

  Future<Map<String, dynamic>> hints({
    required String playerId,
    required String levelId,
    required String accessToken,
  }) => _request('GET', '/api/v1/hints/$playerId/$levelId', accessToken);

  Future<Map<String, dynamic>> createFriendChallenge({
    required String playerId,
    required String levelId,
    required String accessToken,
  }) => _request('POST', '/api/v1/friend-challenges/create', accessToken, {
        'playerId': playerId,
        'levelId': levelId,
      });

  Future<Map<String, dynamic>> joinFriendChallenge({
    required String playerId,
    required String inviteCode,
    required String accessToken,
  }) => _request('POST', '/api/v1/friend-challenges/join', accessToken, {
        'playerId': playerId,
        'inviteCode': inviteCode,
      });

  Future<Map<String, dynamic>> friendChallenges({
    required String playerId,
    required String accessToken,
  }) => _request('GET', '/api/v1/friend-challenges/$playerId', accessToken);

  Future<Map<String, dynamic>> tournaments({
    required String playerId,
    required String accessToken,
  }) => _request('GET', '/api/v1/tournaments/$playerId', accessToken);

  Future<Map<String, dynamic>> joinTournament({
    required String playerId,
    required String tournamentId,
    required String accessToken,
  }) => _request('POST', '/api/v1/tournaments/join', accessToken, {
        'playerId': playerId,
        'tournamentId': tournamentId,
      });

  Future<Map<String, dynamic>> unlockThirdHint({
    required String playerId,
    required String levelId,
    required String accessToken,
  }) => _request('POST', '/api/v1/hints/unlock', accessToken, {
        'playerId': playerId,
        'levelId': levelId,
        'hintIndex': 3,
      });

  Future<Map<String, dynamic>> claimTask({
    required String playerId,
    required String progressId,
    required String accessToken,
  }) => _request('POST', '/api/v1/tasks/claim', accessToken, {
        'playerId': playerId,
        'progressId': progressId,
      });

  Future<Map<String, dynamic>> equipCosmetic({
    required String playerId,
    required String productId,
    required String accessToken,
  }) => _request('POST', '/api/v1/store/equip-cosmetic', accessToken, {
        'playerId': playerId,
        'productId': productId,
      });

  Future<Map<String, dynamic>> purchaseCosmetic({
    required String playerId,
    required String productId,
    required String accessToken,
  }) => _request('POST', '/api/v1/store/purchase-cosmetic', accessToken, {
        'playerId': playerId,
        'productId': productId,
      });


  Future<Map<String, dynamic>> notifications({
    required String playerId,
    required String accessToken,
  }) => _request('GET', '/api/v1/notifications/$playerId', accessToken);

  Future<Map<String, dynamic>> markNotificationRead({
    required String playerId,
    required String notificationId,
    required String accessToken,
  }) => _request('POST', '/api/v1/notifications/read', accessToken, {
        'playerId': playerId,
        'notificationId': notificationId,
      });

  Future<Map<String, dynamic>> claimWorldPairReward({
    required String playerId,
    required int pairNumber,
    required String requestId,
    required String accessToken,
  }) => _request('POST', '/api/v1/world-rewards/claim', accessToken, {
        'playerId': playerId,
        'pairNumber': pairNumber,
        'requestId': requestId,
      });

  void close() => _client.close();
}
