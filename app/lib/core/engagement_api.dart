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
        : await _client.post(uri, headers: headers, body: jsonEncode(body),)
            .timeout(const Duration(seconds: 12));
    final payload = response.body.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(payload['error'] ?? 'تعذر الاتصال بالخادم.');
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

  void close() => _client.close();
}
