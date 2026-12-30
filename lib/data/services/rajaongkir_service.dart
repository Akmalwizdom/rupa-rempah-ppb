import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'session_token_store.dart';

class RajaOngkirDestination {
  const RajaOngkirDestination({required this.id, required this.label});

  final int id;
  final String label;

  factory RajaOngkirDestination.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId.toString()) ?? 0;
    final label =
        (json['label'] ??
                [
                  json['subdistrict_name'] ?? json['subdistrict'],
                  json['district_name'] ?? json['district'],
                  json['city_name'] ?? json['city'],
                  json['province_name'] ?? json['province'],
                  json['zip_code'],
                ].where((e) => e != null && e.toString().isNotEmpty).join(', '))
            .toString();
    return RajaOngkirDestination(id: id, label: label);
  }
}

class RajaOngkirCostOption {
  const RajaOngkirCostOption({
    required this.name,
    required this.code,
    required this.service,
    required this.description,
    required this.cost,
    required this.etd,
  });

  final String name;
  final String code;
  final String service;
  final String description;
  final int cost;
  final String etd;

  String get displayLabel => '${code.toUpperCase()} - $cleanServiceName';

  String get cleanServiceName {
    final raw = service.trim();
    if (raw.isEmpty) return name.trim();
    final isAllCaps = raw == raw.toUpperCase() && raw.length > 4;
    if (!isAllCaps) return raw;
    return raw
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  String? get cleanDescription {
    final desc = description.trim();
    if (desc.isEmpty) return null;
    if (RegExp(r'^\d+$').hasMatch(desc)) return null;
    if (desc.length <= 3) return null;
    if (desc.toLowerCase() == service.trim().toLowerCase()) return null;
    return desc;
  }

  String get formattedEtd {
    final raw = etd.trim();
    if (raw.isEmpty || raw == '-') return 'Estimasi menyesuaikan kurir';
    final normalized = raw
        .replaceAll(RegExp(r'\bdays?\b', caseSensitive: false), 'hari')
        .replaceAll(RegExp(r'\bhari\s+hari\b', caseSensitive: false), 'hari')
        .trim();
    if (RegExp(r'^\d+(-\d+)?$').hasMatch(normalized)) {
      return 'Estimasi $normalized hari';
    }
    return 'Estimasi $normalized';
  }

  factory RajaOngkirCostOption.fromJson(Map<String, dynamic> json) {
    final rawCost = json['cost'];
    final cost = rawCost is int
        ? rawCost
        : (rawCost is num
              ? rawCost.round()
              : int.tryParse(rawCost.toString()) ?? 0);
    return RajaOngkirCostOption(
      name: (json['name'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      service: (json['service'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      cost: cost,
      etd: (json['etd'] ?? '-').toString(),
    );
  }
}

class RajaOngkirService {
  RajaOngkirService({
    http.Client? client,
    SessionTokenStore? tokenStore,
    String? proxyUrl,
  }) : _client = client ?? http.Client(),
       _tokenStore = tokenStore ?? const SessionTokenStore(),
       proxyUrl = proxyUrl ?? defaultProxyUrl;

  static const String storeOriginQuery = '57136';

  final http.Client _client;
  final SessionTokenStore _tokenStore;
  final String proxyUrl;

  Future<Map<String, String>> _authHeaders() async {
    final token = await _tokenStore.read();
    return {
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  int? _cachedOriginId;

  static String get defaultProxyUrl => '${ApiConfig.baseUrl}/rajaongkir.php';

  Future<int> resolveStoreOriginId() async {
    if (_cachedOriginId != null) return _cachedOriginId!;
    final results = await searchDestinations(storeOriginQuery);
    if (results.isEmpty) {
      throw Exception('Lokasi asal toko (Surakarta 57136) tidak ditemukan.');
    }
    _cachedOriginId = results.first.id;
    return _cachedOriginId!;
  }

  Future<List<RajaOngkirDestination>> searchDestinations(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final uri = Uri.parse(proxyUrl).replace(
      queryParameters: {
        'action': 'destination',
        'search': trimmed,
        'limit': '10',
      },
    );

    final response = await _client.get(
      uri,
      headers: await _authHeaders(),
    );
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      final meta = decoded['meta'] as Map<String, dynamic>?;
      throw Exception(
        meta?['message']?.toString() ??
            'Gagal mencari tujuan (${response.statusCode})',
      );
    }

    final data = decoded['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(RajaOngkirDestination.fromJson)
        .where((item) => item.id > 0)
        .toList();
  }

  Future<List<RajaOngkirCostOption>> calculateCost({
    required int destinationId,
    required int weightGrams,
    required String courier,
  }) async {
    final originId = await resolveStoreOriginId();
    final uri = Uri.parse(
      proxyUrl,
    ).replace(queryParameters: {'action': 'cost'});

    final response = await _client.post(
      uri,
      headers: {
        ...await _authHeaders(),
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'origin': originId.toString(),
        'destination': destinationId.toString(),
        'weight': weightGrams.toString(),
        'courier': courier.toLowerCase(),
      },
    );

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      final meta = decoded['meta'] as Map<String, dynamic>?;
      final message = meta?['message']?.toString() ?? '';
      if (response.statusCode == 404 ||
          message.toLowerCase().contains('not found')) {
        throw Exception(
          'Layanan kurir ini tidak tersedia untuk tujuan tersebut. Silakan pilih kurir lain.',
        );
      }
      throw Exception(
        message.isNotEmpty
            ? message
            : 'Gagal menghitung ongkir (${response.statusCode})',
      );
    }

    final data = decoded['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(RajaOngkirCostOption.fromJson)
        .toList();
  }
}
