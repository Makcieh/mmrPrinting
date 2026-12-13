import 'dart:convert';
import 'package:http/http.dart' as http;

/// HTTP client targeting the Cloudflare Workers backend (`backend/src/index.ts`).
///
/// Configure at build/run time with:
/// `flutter run --dart-define=API_BASE_URL=https://mmr-printing-api.<subdomain>.workers.dev`
/// or for local `wrangler dev`:
/// `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8787`
class CloudflareApiClient {
  CloudflareApiClient({
    http.Client? client,
    this.baseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: '',
    ),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  bool get isConfigured => baseUrl.trim().isNotEmpty;

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$normalizedBase$path').replace(queryParameters: query);
  }

  Future<Map<String, dynamic>?> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    if (!isConfigured) return null;
    final response = await _client
        .get(_uri(path, query), headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 6));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw ApiException(response.statusCode, response.body);
  }

  Future<Map<String, dynamic>?> postJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    if (!isConfigured) return null;
    final response = await _client
        .post(
          _uri(path),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 6));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw ApiException(response.statusCode, response.body);
  }

  Future<Map<String, dynamic>?> patchJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    if (!isConfigured) return null;
    final response = await _client
        .patch(
          _uri(path),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 6));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw ApiException(response.statusCode, response.body);
  }

  void dispose() => _client.close();
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.body);
  final int statusCode;
  final String body;

  @override
  String toString() => 'ApiException($statusCode): $body';
}
