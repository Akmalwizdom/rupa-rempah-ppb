import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/product_api_model.dart';
import 'api_config.dart';
import 'session_token_store.dart';

class ProductApiService {
  ProductApiService({
    http.Client? client,
    String? baseUrl,
    SessionTokenStore? tokenStore,
  }) : _client = client ?? http.Client(),
       baseUrl = baseUrl ?? defaultBaseUrl,
       _tokenStore = tokenStore ?? const SessionTokenStore();

  static String get defaultBaseUrl => '${ApiConfig.baseUrl}/products.php';

  final http.Client _client;
  final String baseUrl;
  final SessionTokenStore _tokenStore;

  Uri get _uri => Uri.parse(baseUrl);

  Future<Map<String, String>> _authorizedHeaders() async {
    final token = await _tokenStore.read();
    if (token == null || token.isEmpty) {
      throw Exception('Sesi admin berakhir. Silakan masuk kembali.');
    }
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<ProductApiModel>> fetchProducts() async {
    final response = await _client
        .get(_uri)
        .timeout(const Duration(seconds: 10));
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
          headers: await _authorizedHeaders(),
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
          headers: await _authorizedHeaders(),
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
    final response = await _client
        .delete(uriWithId, headers: await _authorizedHeaders())
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}: gagal menghapus produk');
    }
  }
}
