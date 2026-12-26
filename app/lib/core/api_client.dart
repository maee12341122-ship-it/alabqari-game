import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_config.dart';

class ApiException implements Exception {
  const ApiException({required this.statusCode, required this.payload});
  final int statusCode;
  final Map<String, dynamic> payload;
  @override
  String toString() => payload['error']?.toString() ?? 'API request failed ($statusCode).';
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Uri _uri(String path) {
    if (!AppConfig.apiConfigured) throw StateError('API_BASE_URL is not configured.');
    final base = AppConfig.apiBaseUrl.endsWith('/')
        ? AppConfig.apiBaseUrl.substring(0, AppConfig.apiBaseUrl.length - 1)
        : AppConfig.apiBaseUrl;
    return Uri.parse('$base$path');
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
    String accessToken,
  ) async {
    final response = await _client
        .post(
          _uri(path),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $accessToken',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 12));
    final payload = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(statusCode: response.statusCode, payload: payload);
    }
    return payload;
  }

  Future<String?> startAttempt({
    required String accessToken,
    required String playerId,
    required String levelId,
    String? friendChallengeId,
    String? dailyChallengeId,
    String? tournamentRoundId,
  }) async {
    if (!AppConfig.apiConfigured) return null;
    final result = await _post('/api/v1/attempts/start', {
      'playerId': playerId,
      'levelId': levelId,
      ...?(friendChallengeId == null
          ? null
          : {'friendChallengeId': friendChallengeId}),
      ...?(dailyChallengeId == null
          ? null
          : {'dailyChallengeId': dailyChallengeId}),
      ...?(tournamentRoundId == null
          ? null
          : {'tournamentRoundId': tournamentRoundId}),
    }, accessToken);
    return result['attemptId'] as String?;
  }


  Future<Map<String, dynamic>> registerFailedAttempt({
    required String accessToken,
    required String requestId,
    required String playerId,
    required String levelId,
    required String occurredAt,
  }) => _post('/api/v1/attempts/failure', {
        'requestId': requestId,
        'playerId': playerId,
        'levelId': levelId,
        'occurredAt': occurredAt,
      }, accessToken);

  Future<Map<String, dynamic>> submitAttempt({
    required String accessToken,
    required String attemptId,
    required Map<String, dynamic> answers,
  }) => _post('/api/v1/attempts/submit', {
        'attemptId': attemptId,
        ...answers,
      }, accessToken);

  Future<Map<String, dynamic>> getProgress({
    required String accessToken,
    required String playerId,
  }) async {
    final response = await _client.get(
      _uri('/api/v1/progress/$playerId'),
      headers: {'Authorization': 'Bearer $accessToken'},
    ).timeout(const Duration(seconds: 12));
    final payload = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(statusCode: response.statusCode, payload: payload);
    }
    return payload;
  }

  Future<Map<String, dynamic>> claimGuestProgress({
    required String accessToken,
    required String playerId,
    required String claimId,
    required List<Map<String, dynamic>> progress,
  }) => _post('/api/v1/sync/claim-guest', {
        'playerId': playerId,
        'claimId': claimId,
        'progress': progress,
      }, accessToken);


  Future<void> deleteAccount({required String accessToken}) async {
    final response = await _client.delete(
      _uri('/api/v1/account'),
      headers: {'Authorization': 'Bearer $accessToken'},
    ).timeout(const Duration(seconds: 20));
    final payload = response.body.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(statusCode: response.statusCode, payload: payload);
    }
  }

  void close() => _client.close();
}
