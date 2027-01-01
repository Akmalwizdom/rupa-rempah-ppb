import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/models/product.dart';
import '../../domain/models/purchase.dart';
import 'api_config.dart';
import 'session_token_store.dart';

class PurchaseHistoryService {
  PurchaseHistoryService({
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

  Uri get _endpoint => Uri.parse('$_baseUrl/sales.php');

  Future<List<Purchase>> load() async {
    final token = await _requireToken();
    final response = await _client
        .get(_endpoint, headers: _headers(token))
        .timeout(const Duration(seconds: 15));
    final body = _decode(response);
    _ensureSuccess(response, body);
    final records = body['data'];
    if (records is! List) {
      throw const FormatException('Daftar transaksi dari server tidak valid.');
    }
    return records
        .whereType<Map<String, dynamic>>()
        .map(_purchaseFromJson)
        .toList();
  }

  Future<Map<String, dynamic>> createManualOrder({
    required String orderId,
    required List<Map<String, dynamic>> items,
    required int shippingCost,
    required int destinationId,
    required String courier,
    required String shippingService,
    required String shippingDestination,
  }) async {
    final token = await _requireToken();
    final response = await _client
        .post(
          _endpoint.replace(queryParameters: {'action': 'manual'}),
          headers: {..._headers(token), 'Content-Type': 'application/json'},
          body: jsonEncode({
            'order_id': orderId,
            'items': items,
            'shipping': {
              'cost': shippingCost,
              'destination_id': destinationId,
              'courier': courier,
              'service': shippingService,
              'destination': shippingDestination,
            },
          }),
        )
        .timeout(const Duration(seconds: 20));
    final body = _decode(response);
    _ensureSuccess(response, body);
    return body;
  }

  Future<void> uploadProof({
    required int saleId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final token = await _requireToken();
    final request =
        http.MultipartRequest(
            'POST',
            _endpoint.replace(queryParameters: {'action': 'proof'}),
          )
          ..headers.addAll(_headers(token))
          ..fields['sale_id'] = '$saleId'
          ..files.add(
            http.MultipartFile.fromBytes('proof', bytes, filename: fileName),
          );
    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);
    final body = _decode(response);
    _ensureSuccess(response, body);
  }

  Future<String> _requireToken() async {
    final token = await _tokenStore.read();
    if (token == null || token.isEmpty) {
      throw Exception('Sesi berakhir. Silakan masuk kembali.');
    }
    return token;
  }

  Map<String, String> _headers(String token) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  Map<String, dynamic> _decode(http.Response response) {
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw FormatException(
        'Respons transaksi tidak valid (${response.statusCode}).',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(
        'Respons transaksi tidak valid (${response.statusCode}).',
      );
    }
    return decoded;
  }

  void _ensureSuccess(http.Response response, Map<String, dynamic> body) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body['message']?.toString() ??
            'Permintaan transaksi gagal (${response.statusCode}).',
      );
    }
  }

  Purchase _purchaseFromJson(Map<String, dynamic> json) {
    final items = <Product, int>{};
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Item transaksi tidak valid.');
    }
    for (final rawItem in rawItems.whereType<Map<String, dynamic>>()) {
      final name = rawItem['name']?.toString() ?? '';
      final quantity = _integer(rawItem['quantity']);
      final price = _integer(rawItem['price']);
      if (name.isEmpty || quantity <= 0 || price < 0) continue;
      items[Product(
            id: _nullableInteger(rawItem['product_id']),
            name: name,
            category: 'Riwayat pembelian',
            description: '',
            price: price,
            imagePath: '',
            accent: 0,
          )] =
          quantity;
    }
    final total = _integer(json['total']);
    final status = json['payment_status']?.toString() ?? 'pending';
    final rawCreatedAt = json['created_at']?.toString().trim() ?? '';
    final normalizedCreatedAt = _normalizeTimestamp(rawCreatedAt);
    final createdAt = DateTime.tryParse(normalizedCreatedAt);
    if (createdAt == null) {
      throw const FormatException('Waktu transaksi dari server tidak valid.');
    }
    return Purchase(
      id: json['order_id']?.toString() ?? '',
      saleId: _nullableInteger(json['id']),
      createdAt: createdAt,
      items: items,
      total: total,
      paid: const {'settlement', 'capture', 'manual_paid'}.contains(status)
          ? total
          : 0,
      change: 0,
      shippingCost: _integer(json['shipping_cost']),
      shippingService: json['shipping_service']?.toString(),
      shippingDestination: json['shipping_destination']?.toString(),
      paymentMethod: json['payment_method']?.toString() ?? '',
      paymentStatus: status,
      hasProof: json['has_proof'] == true || json['has_proof'] == 1,
    );
  }

  String _normalizeTimestamp(String value) {
    if (value.isEmpty) return value;
    final hasZone = RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false)
        .hasMatch(value);
    if (hasZone) return value;
    return '${value.replaceFirst(' ', 'T')}Z';
  }

  int _integer(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;

  int? _nullableInteger(Object? value) =>
      value == null ? null : _integer(value);
}
