import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config.dart';
import '../../core/exceptions.dart';

/// Thin wrapper around `http` that talks to the ReelCircle REST API.
///
/// * Adds the JSON and X-Device-Id headers to every request.
/// * Applies a timeout.
/// * Turns network failures and error status codes into typed exceptions
///   (see core/exceptions.dart) so the rest of the app never handles raw HTTP.
class ApiClient {
  ApiClient({required this.baseUrl, required this.deviceId, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final String deviceId;
  final http.Client _client;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-Device-Id': deviceId,
      };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl/api$path').replace(queryParameters: query);

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() => _client.get(_uri(path, query), headers: _headers));

  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _send(() => _client.post(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _send(() => _client.put(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<dynamic> delete(String path, {Map<String, dynamic>? body}) => _send(
        () => _client.delete(_uri(path), headers: _headers, body: body == null ? null : jsonEncode(body)),
      );

  /// True when the server answers the health check: used to decide online/offline.
  Future<bool> ping() async {
    try {
      final res = await _client
          .get(_uri('/health'), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 20)); // allows for a free-tier server waking up
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Runs the request and converts connection problems into [NetworkException].
  Future<http.Response> _execute(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(AppConfig.requestTimeout);
    } on SocketException {
      throw NetworkException();
    } on TimeoutException {
      throw NetworkException('The server took too long to respond');
    } on http.ClientException catch (e) {
      throw NetworkException('Connection failed: ${e.message}');
    }
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final res = await _execute(request);
    final body = _decode(res);
    final code = res.statusCode;
    if (code >= 200 && code < 300) return body;

    final message = body is Map && body['error'] is String ? body['error'] as String : 'Request failed';
    switch (code) {
      case 400:
        throw ValidationException(message, body is Map ? (body['details'] as List? ?? []) : []);
      case 404:
        throw NotFoundException(message);
      case 409:
        throw ConflictException(
          message,
          body is Map && body['server'] is Map ? Map<String, dynamic>.from(body['server'] as Map) : null,
        );
      default:
        throw ApiException(message, statusCode: code);
    }
  }

  dynamic _decode(http.Response res) {
    if (res.body.isEmpty) return null; // e.g. 204 No Content
    try {
      return jsonDecode(res.body);
    } on FormatException {
      throw ApiException('The server sent an invalid response', statusCode: res.statusCode);
    }
  }
}
