import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Thin authenticated HTTP client used by [HttpPartnerRepository].
///
/// Errors are converted to [PartnerIssue], the only error type the existing
/// [PartnerController] knows how to show in the UI.
class ApiClient {
  ApiClient(this.baseUrl, {http.Client? client, SharedPreferencesAsync? preferences})
      : _client = client ?? http.Client(),
        _preferences = preferences ?? SharedPreferencesAsync();

  static const _tokenKey = 'oxro_partner.api_token.v1';

  final String baseUrl;
  final http.Client _client;
  final SharedPreferencesAsync _preferences;
  String? _token;

  Future<String?> get token async =>
      _token ??= await _preferences.getString(_tokenKey);

  Future<void> setToken(String value) async {
    _token = value;
    await _preferences.setString(_tokenKey, value);
  }

  Future<void> clearToken() async {
    _token = null;
    await _preferences.remove(_tokenKey);
  }

  Uri _uri(String path, Map<String, String>? query) {
    final root = baseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$root$path').replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    final savedToken = await token;
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (savedToken != null && savedToken.isNotEmpty)
          'Authorization': 'Bearer $savedToken',
      });
    if (body != null) request.body = jsonEncode(body);

    late final http.StreamedResponse streamed;
    try {
      streamed = await _client.send(request);
    } on Object {
      throw const PartnerIssue(
        'Cannot reach the OXRO server. Check your connection and try again.',
      );
    }

    final response = await http.Response.fromStream(streamed);
    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } on Object {
      throw PartnerIssue(
        'The server returned an unexpected response (${response.statusCode}).',
      );
    }

    if (response.statusCode >= 400) {
      final message = decoded['error'] as String?;
      throw PartnerIssue(message ?? 'Request failed (${response.statusCode}).');
    }

    final issuedToken = decoded['token'];
    if (issuedToken is String && issuedToken.isNotEmpty) {
      await setToken(issuedToken);
    }
    return decoded;
  }
}
