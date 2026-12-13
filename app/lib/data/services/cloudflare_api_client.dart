import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// HTTP client targeting the Cloudflare Workers backend (`backend/src/index.ts`).
///
/// Supports compile-time `--dart-define=API_BASE_URL=http://127.0.0.1:8787`
/// as well as runtime URL switching, Bearer token auth, and raw binary R2 uploads.
class CloudflareApiClient {
  CloudflareApiClient({
    http.Client? client,
    String? initialBaseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = _resolveInitialUrl(
          initialBaseUrl ??
              const String.fromEnvironment('API_BASE_URL', defaultValue: ''),
        );

  static String _resolveInitialUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed == 'same-origin') {
      final base = Uri.base;
      if ((base.scheme == 'http' || base.scheme == 'https') &&
          base.host.isNotEmpty) {
        return base.origin;
      }
      return '';
    }
    return trimmed;
  }

  final http.Client _client;
  String _baseUrl;
  String? _authToken;

  String get baseUrl => _baseUrl;
  bool get isConfigured => _baseUrl.trim().isNotEmpty;
  String? get authToken => _authToken;

  void setBaseUrl(String url) {
    _baseUrl = url.trim();
  }

  void setAuthToken(String? token) {
    _authToken = token;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalizedBase = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    return Uri.parse('$normalizedBase$path').replace(queryParameters: query);
  }

  Map<String, String> _headers({
    bool jsonContent = false,
    Map<String, String>? extra,
  }) {
    return {
      'Accept': 'application/json',
      if (jsonContent) 'Content-Type': 'application/json',
      if (_authToken != null && _authToken!.isNotEmpty)
        'Authorization': 'Bearer $_authToken',
      ...?extra,
    };
  }

  Future<bool> checkHealth() async {
    if (!isConfigured) return false;
    try {
      final res = await getJson('/api/health');
      return res?['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    if (!isConfigured) return null;
    final response = await _client
        .get(_uri(path, query), headers: _headers())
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
          headers: _headers(jsonContent: true),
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
          headers: _headers(jsonContent: true),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 6));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw ApiException(response.statusCode, response.body);
  }

  Future<Map<String, dynamic>?> putJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    if (!isConfigured) return null;
    final response = await _client
        .put(
          _uri(path),
          headers: _headers(jsonContent: true),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 6));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw ApiException(response.statusCode, response.body);
  }

  /// Uploads raw file bytes directly into Cloudflare R2 via Worker streaming PUT.
  Future<Map<String, dynamic>?> putBinary(
    String path, {
    required Uint8List bytes,
    required String contentType,
    required String fileName,
  }) async {
    if (!isConfigured) return null;
    final response = await _client
        .put(
          _uri(path),
          headers: _headers(
            extra: {
              'Content-Type': contentType,
              'X-File-Name': fileName,
            },
          ),
          body: bytes,
        )
        .timeout(const Duration(seconds: 25));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw ApiException(response.statusCode, response.body);
  }

  String? resolveFileUrl(String? relativeOrKey) {
    if (relativeOrKey == null || relativeOrKey.isEmpty || !isConfigured) {
      return null;
    }
    if (relativeOrKey.startsWith('http://') ||
        relativeOrKey.startsWith('https://')) {
      return relativeOrKey;
    }
    final normalizedBase = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    final path = relativeOrKey.startsWith('/api/files/')
        ? relativeOrKey
        : '/api/files/$relativeOrKey';
    return '$normalizedBase$path';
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
