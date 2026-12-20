import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/product_api_model.dart';

class ProductApiService {
  ProductApiService({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? defaultBaseUrl;

  /// Web/Desktop pakai localhost; Android Emulator pakai 10.0.2.2.
  static String get defaultBaseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/rupa_rempah/api/products.php';
    }
    return 'http://localhost/rupa_rempah/api/products.php';
  }

  final http.Client _client;
  final String baseUrl;

  Uri get _uri => Uri.parse(baseUrl);

  Future<List<ProductApiModel>> fetchProducts() async {
    final response = await _client.get(_uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}: gagal memuat produk');
    }

    final decoded = jsonDecode(response.body);
    final List<dynamic> list = decoded is List
        ? decoded
        : (decoded is Map<String, dynamic> && decoded['data'] is List
            ? decoded['data'] as List<dynamic>
            : throw Exception('Format respons API tidak valid'));

    return list
        .map((item) => ProductApiModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<int> createProduct(ProductApiModel product) async {
    final response = await _client
        .post(
          _uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(product.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('HTTP ${response.statusCode}: gagal menambah produk');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawId = decoded['id'];
    return rawId is int ? rawId : int.tryParse('$rawId') ?? 0;
  }

  Future<void> updateProduct(ProductApiModel product) async {
    final response = await _client
        .put(
          _uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(product.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}: gagal memperbarui produk');
    }
  }

  Future<void> deleteProduct(int id) async {
    final uriWithId = _uri.replace(
      queryParameters: {..._uri.queryParameters, 'id': '$id'},
    );
    final response = await _client.delete(uriWithId).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}: gagal menghapus produk');
    }
  }
}
