import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

Object? unwrapApiResponseData(Object? value) {
  if (value is Map && value['data'] != null) return value['data'];
  return value;
}

class AuthException implements Exception {
  const AuthException(this.message, {this.details});

  final String message;
  final Object? details;

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();

  static final instance = AuthService._();
  static const _configuredApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get _apiBaseUrl => _configuredApiBaseUrl.isNotEmpty
      ? _configuredApiBaseUrl
      : kIsWeb
      ? 'http://localhost:5000/api'
      : 'http://10.0.2.2:5000/api';
  static const _accessTokenKey = 'expense_access_token';
  static const _refreshTokenKey = 'expense_refresh_token';
  static const _userKey = 'expense_user';

  final _storage = const FlutterSecureStorage();
  final _client = http.Client();

  Future<Map<String, dynamic>> login(String email, String password) {
    return _authenticate('/auth/login', {
      'email': email.trim(),
      'password': password,
    });
  }

  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) {
    return _authenticate('/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    });
  }

  Future<Object?> getData(
    String path, {
    Map<String, String> queryParameters = const {},
  }) async {
    final uri = Uri.parse('$_apiBaseUrl$path');
    final requestUri = queryParameters.isEmpty
        ? uri
        : uri.replace(queryParameters: queryParameters);
    return _authenticatedRequest(
      path,
      (accessToken) => _client.get(
        requestUri,
        headers: {'Authorization': 'Bearer $accessToken'},
      ),
    );
  }

  Future<Object?> putData(String path, Map<String, dynamic> requestBody) {
    final uri = Uri.parse('$_apiBaseUrl$path');
    return _authenticatedRequest(
      path,
      (accessToken) => _client.put(
        uri,
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ),
    );
  }

  Future<Object?> postData(String path, Map<String, dynamic> requestBody) {
    final uri = Uri.parse('$_apiBaseUrl$path');
    return _authenticatedRequest(
      path,
      (accessToken) => _client.post(
        uri,
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ),
    );
  }

  Future<Object?> patchData(String path, Map<String, dynamic> requestBody) {
    final uri = Uri.parse('$_apiBaseUrl$path');
    return _authenticatedRequest(
      path,
      (accessToken) => _client.patch(
        uri,
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ),
    );
  }

  Future<Object?> deleteData(String path) {
    final uri = Uri.parse('$_apiBaseUrl$path');
    return _authenticatedRequest(
      path,
      (accessToken) => _client.delete(
        uri,
        headers: {'Authorization': 'Bearer $accessToken'},
      ),
    );
  }

  Future<Object?> _authenticatedRequest(
    String path,
    Future<http.Response> Function(String accessToken) send,
  ) async {
    final accessToken = await _storage.read(key: _accessTokenKey);
    if (accessToken == null || accessToken.isEmpty) {
      throw const AuthException(
        'Your session has expired. Please sign in again.',
      );
    }

    try {
      return await _sendRequest(path, () => send(accessToken));
    } on AuthException catch (error) {
      // An expired access token should not end the session while the refresh
      // token is still valid. Refresh once, then retry the original request.
      if (error.message != 'Your session has expired. Please sign in again.') {
        rethrow;
      }

      try {
        final refreshedAccessToken = await _refreshAccessToken();
        return await _sendRequest(path, () => send(refreshedAccessToken));
      } on AuthException {
        await _clearStoredSession();
        rethrow;
      }
    }
  }

  Future<String> _refreshAccessToken() async {
    final refreshToken = await _storage.read(key: _refreshTokenKey);
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const AuthException(
        'Your session has expired. Please sign in again.',
      );
    }

    final data = await _request('/auth/refresh-token', {
      'refreshToken': refreshToken,
    });
    final accessToken = data['accessToken'];
    if (accessToken is! String || accessToken.isEmpty) {
      throw const AuthException(
        'Your session has expired. Please sign in again.',
      );
    }

    await _storage.write(key: _accessTokenKey, value: accessToken);
    return accessToken;
  }

  Future<Map<String, dynamic>> _authenticate(
    String path,
    Map<String, String> requestBody,
  ) async {
    final data = await _request(path, requestBody);
    final accessToken = data['accessToken'];
    final refreshToken = data['refreshToken'];
    final user = data['user'];
    if (accessToken is! String || refreshToken is! String || user is! Map) {
      throw const AuthException(
        'The server returned an incomplete sign-in response.',
      );
    }

    final normalizedUser = Map<String, dynamic>.from(user);
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
    await _storage.write(key: _userKey, value: jsonEncode(normalizedUser));
    return normalizedUser;
  }

  Future<Map<String, dynamic>?> restoreSession() async {
    final accessToken = await _storage.read(key: _accessTokenKey);
    final storedUser = await _storage.read(key: _userKey);
    if (accessToken == null || storedUser == null) return null;

    try {
      final user = jsonDecode(storedUser);
      if (user is Map<String, dynamic>) return user;
    } on FormatException {
      await _clearStoredSession();
      return null;
    }

    await _clearStoredSession();
    return null;
  }

  Future<void> logout() async {
    final accessToken = await _storage.read(key: _accessTokenKey);
    final refreshToken = await _storage.read(key: _refreshTokenKey);
    try {
      if (accessToken != null) {
        await _request('/auth/logout', {
          'refreshToken': refreshToken ?? '',
        }, accessToken: accessToken);
      }
    } finally {
      await _clearStoredSession();
    }
  }

  Future<Map<String, dynamic>> _request(
    String path,
    Map<String, String> requestBody, {
    String? accessToken,
  }) async {
    final data = await _sendRequest(
      path,
      () => _client.post(
        Uri.parse('$_apiBaseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          if (accessToken != null) 'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(requestBody),
      ),
    );
    if (data is Map<String, dynamic>) return data;
    return <String, dynamic>{};
  }

  Future<Object?> _sendRequest(
    String path,
    Future<http.Response> Function() send,
  ) async {
    late final http.Response response;
    try {
      response = await send().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('The request timed out. Please try again.');
    } on http.ClientException {
      throw const AuthException(
        'Could not connect to the server. Check your connection and API URL.',
      );
    }

    if (response.statusCode == 204) return null;

    final Map<String, dynamic> responseBody;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected an object response.');
      }
      responseBody = decoded;
    } on FormatException {
      throw const AuthException('The server returned an unreadable response.');
    }

    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        responseBody['success'] == true) {
      return unwrapApiResponseData(responseBody['data']);
    }

    if (path == '/auth/login' && response.statusCode == 401) {
      throw const AuthException('Invalid email or password. Please try again.');
    }
    if (path == '/auth/register' && response.statusCode == 409) {
      throw const AuthException(
        'This email is already registered. Try logging in instead.',
      );
    }
    if (response.statusCode == 401) {
      throw const AuthException(
        'Your session has expired. Please sign in again.',
      );
    }

    final message = responseBody['message'];
    if (message is String && message.isNotEmpty) {
      throw AuthException(message, details: responseBody['errors']);
    }
    throw AuthException(
      'Request failed (${response.statusCode}). Please try again.',
    );
  }

  Future<void> _clearStoredSession() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _userKey);
  }
}
