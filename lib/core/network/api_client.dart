import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../errors/app_exception.dart';
import 'token_storage.dart';

/// Klien REST API Stockroom dengan penanganan token JWT dan pemetaan error.
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    http.Client? httpClient,
    String? baseUrl,
    VoidCallback? onUnauthorized,
  })  : _tokenStorage = tokenStorage,
        _httpClient = httpClient ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConstants.defaultBaseUrl,
        _onUnauthorized = onUnauthorized;

  final TokenStorage _tokenStorage;
  final http.Client _httpClient;
  String _baseUrl;
  VoidCallback? _onUnauthorized;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String newBaseUrl) {
    final cleaned = newBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isNotEmpty) {
      _baseUrl = cleaned;
    }
  }

  void setOnUnauthorized(VoidCallback? callback) {
    _onUnauthorized = callback;
  }

  Future<dynamic> get(
    String path, {
    Map<String, String>? queryParams,
    bool authenticated = true,
  }) async {
    return _send(
      'GET',
      path,
      queryParams: queryParams,
      authenticated: authenticated,
    );
  }

  Future<String> getRaw(
    String path, {
    Map<String, String>? queryParams,
    bool authenticated = true,
  }) async {
    final uri = _buildUri(path, queryParams);
    final headers = await _buildHeaders(authenticated: authenticated);
    try {
      final response = await _httpClient
          .get(uri, headers: headers)
          .timeout(ApiConstants.connectTimeout);
      if (response.statusCode == 401) {
        await _tokenStorage.clearToken();
        _onUnauthorized?.call();
        throw const UnauthorizedException();
      }
      if (response.statusCode >= 400) {
        throw _mapHttpError(response);
      }
      return response.body;
    } on SocketException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException('Permintaan ke server melebihi batas waktu.');
    } on http.ClientException {
      throw const NetworkException();
    }
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    return _send(
      'POST',
      path,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> put(
    String path, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    return _send(
      'PUT',
      path,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> delete(
    String path, {
    bool authenticated = true,
  }) async {
    return _send(
      'DELETE',
      path,
      authenticated: authenticated,
    );
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? body,
    required bool authenticated,
  }) async {
    final uri = _buildUri(path, queryParams);
    final headers = await _buildHeaders(authenticated: authenticated);
    final encodedBody = body != null ? jsonEncode(body) : null;

    try {
      final http.Response response;
      switch (method) {
        case 'GET':
          response = await _httpClient
              .get(uri, headers: headers)
              .timeout(ApiConstants.connectTimeout);
        case 'POST':
          response = await _httpClient
              .post(uri, headers: headers, body: encodedBody)
              .timeout(ApiConstants.connectTimeout);
        case 'PUT':
          response = await _httpClient
              .put(uri, headers: headers, body: encodedBody)
              .timeout(ApiConstants.connectTimeout);
        case 'DELETE':
          response = await _httpClient
              .delete(uri, headers: headers)
              .timeout(ApiConstants.connectTimeout);
        default:
          throw AppException('Metode HTTP tidak didukung: $method');
      }

      return _handleResponse(response, authenticated: authenticated);
    } on AppException {
      rethrow;
    } on SocketException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException('Permintaan ke server melebihi batas waktu.');
    } on http.ClientException {
      throw const NetworkException();
    } catch (e) {
      throw AppException('Terjadi kesalahan tak terduga: $e');
    }
  }

  Uri _buildUri(String path, Map<String, String>? queryParams) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');
    if (queryParams == null || queryParams.isEmpty) {
      return uri;
    }
    final filtered = <String, String>{};
    queryParams.forEach((key, value) {
      if (value.trim().isNotEmpty) {
        filtered[key] = value;
      }
    });
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<Map<String, String>> _buildHeaders({required bool authenticated}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authenticated) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  dynamic _handleResponse(http.Response response, {required bool authenticated}) {
    if (response.statusCode == 401) {
      if (authenticated) {
        _tokenStorage.clearToken();
        _onUnauthorized?.call();
      }
      final message = _extractErrorMessage(response.body) ??
          'Sesi berakhir atau kredensial tidak valid.';
      throw UnauthorizedException(message);
    }

    if (response.statusCode >= 400) {
      throw _mapHttpError(response);
    }

    if (response.body.trim().isEmpty) {
      return null;
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> && decoded.containsKey('success')) {
      final success = decoded['success'] == true;
      if (!success) {
        throw AppException(
          decoded['message']?.toString() ?? 'Permintaan gagal diproses.',
          statusCode: response.statusCode,
        );
      }
      return decoded['data'];
    }
    return decoded;
  }

  AppException _mapHttpError(http.Response response) {
    final message = _extractErrorMessage(response.body) ??
        'Terjadi kesalahan server (kode ${response.statusCode}).';
    return switch (response.statusCode) {
      400 => ValidationException(message),
      401 => UnauthorizedException(message),
      404 => NotFoundException(message),
      409 => ConflictException(message),
      _ => AppException(message, statusCode: response.statusCode),
    };
  }

  String? _extractErrorMessage(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        if (decoded['message'] != null &&
            decoded['message'].toString().trim().isNotEmpty) {
          return decoded['message'].toString();
        }
        if (decoded['errors'] is List && (decoded['errors'] as List).isNotEmpty) {
          return (decoded['errors'] as List).join('\n');
        }
        if (decoded['errors'] is Map) {
          final errors = (decoded['errors'] as Map).values.expand((v) {
            if (v is List) return v.map((e) => e.toString());
            return [v.toString()];
          }).toList();
          if (errors.isNotEmpty) return errors.join('\n');
        }
        if (decoded['title'] != null) {
          return decoded['title'].toString();
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
