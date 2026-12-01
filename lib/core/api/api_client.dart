import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:meet_my_app_buyer/core/api/api_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Error returned by the FastAPI backend (or a network failure reaching it).
/// [message] is safe to show to the user.
class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.message, {this.statusCode});

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  /// A business rule blocked the request (e.g. cancelling an accepted order).
  bool get isConflict => statusCode == 409;

  @override
  String toString() => message;
}

/// Thin HTTP client for the FastAPI backend. Attaches the signed-in user's
/// Supabase access token (when there is one) and normalises errors.
///
/// Buyer app rule: never call /me, /orders (seller side), /products/mine,
/// /checkouts (seller side), /seller/... or POST/PUT/DELETE /posts. Those
/// create a seller account for the caller. (/uploads/chat-image is fine.)
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  // The free Render server sleeps when idle and takes ~50s to wake up, so
  // the first request after a quiet spell needs longer than usual.
  static const Duration _timeout = Duration(seconds: 90);

  final http.Client _http;

  GoTrueClient get _auth => Supabase.instance.client.auth;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: query);

  Future<Map<String, String>> _headers() async {
    var session = _auth.currentSession;
    if (session != null && session.isExpired) {
      try {
        session = (await _auth.refreshSession()).session;
      } catch (_) {
        // Fall through: the backend will answer 401 and we sign out below.
      }
    }
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (session != null) 'Authorization': 'Bearer ${session.accessToken}',
    };
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) {
    return _send(() async => _http.get(_uri(path, query), headers: await _headers()));
  }

  Future<dynamic> post(String path, [Object? body]) {
    return _send(() async => _http.post(
          _uri(path),
          headers: await _headers(),
          body: body == null ? null : jsonEncode(body),
        ));
  }

  Future<dynamic> patch(String path, [Object? body]) {
    return _send(() async => _http.patch(
          _uri(path),
          headers: await _headers(),
          body: body == null ? null : jsonEncode(body),
        ));
  }

  Future<dynamic> put(String path, [Object? body]) {
    return _send(() async => _http.put(
          _uri(path),
          headers: await _headers(),
          body: body == null ? null : jsonEncode(body),
        ));
  }

  /// Uploads one file as multipart/form-data (field "file").
  Future<dynamic> postFile(String path, http.MultipartFile file) {
    return _send(() async {
      final headers = await _headers()..remove('Content-Type');
      final request = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll(headers)
        ..files.add(file);
      return http.Response.fromStream(await _http.send(request));
    });
  }

  Future<dynamic> delete(String path) {
    return _send(() async => _http.delete(_uri(path), headers: await _headers()));
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on http.ClientException {
      throw const ApiException('Could not reach the server. Check your connection.');
    }

    final text = utf8.decode(response.bodyBytes);
    final dynamic body = text.isEmpty ? null : _tryDecode(text);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final message = _errorMessage(body) ?? _fallbackMessage(response.statusCode);
    if (response.statusCode == 401 && _auth.currentSession != null) {
      // Token rejected: drop the local session so the user is asked to log in again.
      unawaited(_auth.signOut().catchError((_) {}));
    }
    throw ApiException(message, statusCode: response.statusCode);
  }

  static dynamic _tryDecode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  static String _fallbackMessage(int status) {
    switch (status) {
      case 401:
        return 'Please log in to continue.';
      case 404:
        return 'Not found.';
      default:
        return 'Request failed ($status).';
    }
  }

  /// FastAPI errors are `{"detail": "..."}` or, for validation errors,
  /// `{"detail": [{"msg": "...", ...}]}`.
  static String? _errorMessage(dynamic body) {
    if (body is! Map) return null;
    final detail = body['detail'];
    if (detail is String) return detail;
    if (detail is List && detail.isNotEmpty && detail.first is Map) {
      final msg = (detail.first as Map)['msg'];
      if (msg is String) return msg.replaceFirst('Value error, ', '');
    }
    return null;
  }
}
