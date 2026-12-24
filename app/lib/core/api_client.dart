import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_config.dart';

class ApiClient {
  ApiClient({http.Client? client}) : _client = _keepClient(client);

  // Keep the public named argument `client` stable for dependency injection.
  // The helper avoids conflicting initializing-formal / null-operator lints.
  static http.Client? _keepClient(http.Client? client) => client;

  http.Client? _client;

  // Create the underlying HttpClient only when a request is actually sent.
  // This keeps offline startup and widget tests free of unused network clients.
  http.Client get _httpClient => _client ??= http.Client();

  Uri _uri(String path) {
    if (!AppConfig.apiConfigured) {
      throw StateError('API_BASE_URL is not configured.');
    }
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
    // Resolve configuration before creating the network client.
    final uri = _uri(path);
    final response = await _httpClient
        .post(
          uri,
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
      throw Exception(
        payload['error'] ?? 'API request failed (${response.statusCode}).',
      );
    }
    return payload;
  }

  Future<String?> startAttempt({
    required String accessToken,
    required String playerId,
    required String levelId,
  }) async {
    if (!AppConfig.apiConfigured) return null;
    final result = await _post('/api/v1/attempts/start', {
      'playerId': playerId,
      'levelId': levelId,
    }, accessToken);
    return result['attemptId'] as String?;
  }

  Future<Map<String, dynamic>> submitAttempt({
    required String accessToken,
    required String attemptId,
    required Map<String, dynamic> answers,
  }) =>
      _post('/api/v1/attempts/submit', {
        'attemptId': attemptId,
        ...answers,
      }, accessToken);

  Future<Map<String, dynamic>> getProgress({
    required String accessToken,
    required String playerId,
  }) async {
    // Resolve configuration before creating the network client.
    final uri = _uri('/api/v1/progress/$playerId');
    final response = await _httpClient.get(
      uri,
      headers: {'Authorization': 'Bearer $accessToken'},
    ).timeout(const Duration(seconds: 12));
    final payload = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        payload['error'] ?? 'API request failed (${response.statusCode}).',
      );
    }
    return payload;
  }

  Future<Map<String, dynamic>> claimGuestProgress({
    required String accessToken,
    required String playerId,
    required String claimId,
    required List<Map<String, dynamic>> progress,
  }) =>
      _post('/api/v1/sync/claim-guest', {
        'playerId': playerId,
        'claimId': claimId,
        'progress': progress,
      }, accessToken);

  void close() {
    _client?.close();
    _client = null;
  }
}
