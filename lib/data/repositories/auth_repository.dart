import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/app_user.dart';
import '../services/api_config.dart';
import '../services/session_token_store.dart';

class AuthRepository {
  AuthRepository({
    http.Client? client,
    SessionTokenStore? tokenStore,
    String? baseUrl,
  }) : _client = client ?? http.Client(),
       _tokenStore = tokenStore ?? const SessionTokenStore(),
       _baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceFirst(
         RegExp(r'/$'),
         '',
       );

  final http.Client _client;
  final SessionTokenStore _tokenStore;
  final String _baseUrl;

  Uri _endpoint(String action) => Uri.parse(
    '$_baseUrl/auth.php',
  ).replace(queryParameters: {'action': action});

  Future<String?> get token => _tokenStore.read();

  Future<AppUser> register({
    required String fullName,
    required String username,
    required String password,
  }) async {
    final response = await _client
        .post(
          _endpoint('register'),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'full_name': fullName.trim(),
            'username': username.trim(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 15));
    return _requireCustomer(await _acceptSession(response));
  }

  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    final response = await _client
        .post(
          _endpoint('login'),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'username': username.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 15));
    return _requireCustomer(await _acceptSession(response));
  }

  Future<AppUser> socialLogin(String firebaseIdToken) async {
    final response = await _client
        .post(
          _endpoint('social'),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({'id_token': firebaseIdToken}),
        )
        .timeout(const Duration(seconds: 15));
    return _requireCustomer(await _acceptSession(response));
  }

  Future<AppUser?> restoreSession() async {
    final currentToken = await _tokenStore.read();
    if (currentToken == null || currentToken.isEmpty) return null;
    final response = await _client
        .get(_endpoint('me'), headers: _headers(currentToken))
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 401) {
      await _tokenStore.clear();
      return null;
    }
    final body = _decode(response);
    _ensureSuccess(response, body);
    return _requireCustomer(
      AppUser.fromJson(body['user'] as Map<String, dynamic>),
    );
  }

  Future<AppUser> updateAccount({
    required String fullName,
    required String username,
    String currentPassword = '',
    String newPassword = '',
  }) async {
    final currentToken = await _requireToken();
    final response = await _client
        .put(
          _endpoint('account'),
          headers: _headers(currentToken, json: true),
          body: jsonEncode({
            'full_name': fullName.trim(),
            'username': username.trim(),
            'current_password': currentPassword,
            'new_password': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final body = _decode(response);
    _ensureSuccess(response, body);
    return AppUser.fromJson(body['user'] as Map<String, dynamic>);
  }

  Future<void> logout() async {
    final currentToken = await _tokenStore.read();
    if (currentToken == null) return;
    try {
      final response = await _client
          .post(_endpoint('logout'), headers: _headers(currentToken))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AuthException(
          'Sesi server tidak dapat diakhiri (${response.statusCode}).',
        );
      }
    } finally {
      await _tokenStore.clear();
    }
  }

  Future<AppUser> _requireCustomer(AppUser user) async {
    if (!user.isAdmin) return user;
    await logout();
    throw const AuthException('Akun admin tidak dapat masuk ke aplikasi.');
  }

  Future<String> _requireToken() async {
    final value = await _tokenStore.read();
    if (value == null || value.isEmpty) {
      throw const AuthException('Sesi berakhir. Silakan masuk kembali.');
    }
    return value;
  }

  Future<AppUser> _acceptSession(
    http.Response response, {
    bool persist = true,
  }) async {
    final body = _decode(response);
    _ensureSuccess(response, body);
    final session = body['session'] as Map<String, dynamic>;
    final sessionToken = session['token'] as String;
    if (persist) await _tokenStore.save(sessionToken);
    return AppUser.fromJson(body['user'] as Map<String, dynamic>);
  }

  Map<String, String> _headers(String value, {bool json = false}) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $value',
    if (json) 'Content-Type': 'application/json',
  };

  Map<String, dynamic> _decode(http.Response response) {
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw AuthException(
        'Respons server tidak valid (${response.statusCode}).',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw AuthException(
        'Respons server tidak valid (${response.statusCode}).',
      );
    }
    return decoded;
  }

  void _ensureSuccess(http.Response response, Map<String, dynamic> body) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(
        body['message']?.toString() ??
            body['status_message']?.toString() ??
            'Permintaan gagal (${response.statusCode}).',
      );
    }
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
