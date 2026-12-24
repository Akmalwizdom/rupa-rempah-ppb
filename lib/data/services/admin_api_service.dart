import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_token_store.dart';

class AdminApiService {
  AdminApiService({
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

  Future<List<Map<String, dynamic>>> customers() async {
    final response = await _client
        .get(Uri.parse('$_baseUrl/customers.php'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final body = _decode(response);
    _ensureSuccess(response, body);
    return _records(body);
  }

  Future<void> createCustomer({
    required String fullName,
    required String username,
    required String password,
  }) async {
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/customers.php'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'full_name': fullName.trim(),
            'username': username.trim(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _ensureSuccess(response, _decode(response));
  }

  Future<void> updateCustomer({
    required int id,
    required String fullName,
    required bool isActive,
  }) async {
    final response = await _client
        .put(
          Uri.parse('$_baseUrl/customers.php'),
          headers: await _headers(json: true),
          body: jsonEncode({
            'id': id,
            'full_name': fullName.trim(),
            'is_active': isActive,
          }),
        )
        .timeout(const Duration(seconds: 15));
    _ensureSuccess(response, _decode(response));
  }

  Future<void> deactivateCustomer(int id) async {
    final response = await _client
        .delete(
          Uri.parse(
            '$_baseUrl/customers.php',
          ).replace(queryParameters: {'id': '$id'}),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 15));
    _ensureSuccess(response, _decode(response));
  }

  Future<List<Map<String, dynamic>>> sales() async {
    final response = await _client
        .get(Uri.parse('$_baseUrl/sales.php'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    final body = _decode(response);
    _ensureSuccess(response, body);
    return _records(body);
  }

  Future<Uint8List> paymentProof(int saleId) async {
    final response = await _client
        .get(
          Uri.parse(
            '$_baseUrl/sales.php',
          ).replace(queryParameters: {'action': 'proof', 'id': '$saleId'}),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = _decode(response);
      _ensureSuccess(response, body);
    }
    return response.bodyBytes;
  }

  Future<void> reviewPayment({
    required int saleId,
    required bool approve,
  }) async {
    final response = await _client
        .post(
          Uri.parse(
            '$_baseUrl/sales.php',
          ).replace(queryParameters: {'action': 'review'}),
          headers: await _headers(json: true),
          body: jsonEncode({
            'sale_id': saleId,
            'status': approve ? 'manual_paid' : 'proof_rejected',
          }),
        )
        .timeout(const Duration(seconds: 15));
    _ensureSuccess(response, _decode(response));
  }

  Future<Map<String, dynamic>> report({
    required String from,
    required String to,
  }) async {
    final response = await _client
        .get(
          Uri.parse(
            '$_baseUrl/reports.php',
          ).replace(queryParameters: {'from': from, 'to': to}),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    final body = _decode(response);
    _ensureSuccess(response, body);
    return body;
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await _tokenStore.read();
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan masuk kembali.');
    }
    return {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
      if (json) 'Content-Type': 'application/json',
    };
  }

  List<Map<String, dynamic>> _records(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is! List) {
      throw const FormatException('Data yang diterima server tidak valid.');
    }
    return data.whereType<Map<String, dynamic>>().toList();
  }

  Map<String, dynamic> _decode(http.Response response) {
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw FormatException(
        'Respons server tidak valid (${response.statusCode}).',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(
        'Respons server tidak valid (${response.statusCode}).',
      );
    }
    return decoded;
  }

  void _ensureSuccess(http.Response response, Map<String, dynamic> body) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Permintaan admin gagal (${response.statusCode}).',
      );
    }
  }
}
