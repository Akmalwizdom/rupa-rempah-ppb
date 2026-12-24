import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

class MidtransChargeResponse {
  const MidtransChargeResponse({
    required this.orderId,
    required this.transactionStatus,
    required this.paymentType,
    required this.grossAmount,
    required this.shippingCost,
    required this.saleId,
    this.vaNumber,
    this.bank,
    this.billerCode,
    this.billKey,
    this.paymentCode,
    this.store,
    this.qrUrl,
    this.deeplinkUrl,
    this.expiryTime,
  });

  final String orderId;
  final String transactionStatus;
  final String paymentType;
  final int grossAmount;
  final int shippingCost;
  final int saleId;
  final String? vaNumber;
  final String? bank;
  final String? billerCode;
  final String? billKey;
  final String? paymentCode;
  final String? store;
  final String? qrUrl;
  final String? deeplinkUrl;
  final String? expiryTime;

  bool get isPaid =>
      transactionStatus == 'settlement' || transactionStatus == 'capture';
}

class MidtransStatusResponse {
  const MidtransStatusResponse({
    required this.transactionStatus,
    this.paymentType,
    this.statusMessage,
  });

  final String transactionStatus;
  final String? paymentType;
  final String? statusMessage;

  bool get isPaid =>
      transactionStatus == 'settlement' || transactionStatus == 'capture';
}

class MidtransService {
  MidtransService({
    http.Client? client,
    String? baseUrl,
    Future<String?> Function()? tokenProvider,
  }) : _client = client ?? http.Client(),
       baseUrl = baseUrl ?? defaultBaseUrl,
       _tokenProvider = tokenProvider;

  static String get defaultBaseUrl {
    return '${ApiConfig.baseUrl}/midtrans.php';
  }

  final http.Client _client;
  final String baseUrl;
  final Future<String?> Function()? _tokenProvider;

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await _tokenProvider?.call();
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<MidtransChargeResponse> charge({
    required String orderId,
    required String channel,
    required List<Map<String, dynamic>> items,
    required int destinationId,
    required String courier,
    required String shippingService,
    required String destination,
    String customerName = 'Pelanggan Rupa Rempah',
  }) async {
    final uri = Uri.parse(
      baseUrl,
    ).replace(queryParameters: {'action': 'charge'});
    final response = await _client
        .post(
          uri,
          headers: await _headers(json: true),
          body: jsonEncode({
            'order_id': orderId,
            'channel': channel,
            'items': items,
            'shipping': {
              'destination_id': destinationId,
              'courier': courier,
              'service': shippingService,
              'destination': destination,
            },
            'customer_name': customerName,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final decoded = _decodeResponse(response);
    final statusCode = decoded['status_code']?.toString() ?? '';

    if (response.statusCode != 200 && response.statusCode != 201 ||
        (statusCode.isNotEmpty && statusCode != '200' && statusCode != '201')) {
      final msg =
          (decoded['status_message'] ??
                  (decoded['validation_messages'] is List
                      ? (decoded['validation_messages'] as List).join(', ')
                      : null) ??
                  'Gagal membuat pembayaran Midtrans (${response.statusCode})')
              .toString();
      throw Exception(msg);
    }

    String? vaNumber;
    String? bank;
    final vaNumbers = decoded['va_numbers'];
    if (vaNumbers is List && vaNumbers.isNotEmpty) {
      final first = vaNumbers.first as Map<String, dynamic>;
      vaNumber = first['va_number']?.toString();
      bank = first['bank']?.toString().toUpperCase();
    } else if (decoded['permata_va_number'] != null) {
      vaNumber = decoded['permata_va_number'].toString();
      bank = 'PERMATA';
    }

    String? qrUrl;
    String? deeplinkUrl;
    final actions = decoded['actions'];
    if (actions is List) {
      for (final item in actions.whereType<Map<String, dynamic>>()) {
        final name = (item['name'] ?? '').toString();
        final url = (item['url'] ?? '').toString();
        if (name == 'generate-qr-code') {
          qrUrl = url;
        } else if (name == 'generate-qr-code-v2' && qrUrl == null) {
          qrUrl = url;
        } else if (name == 'deeplink-redirect') {
          deeplinkUrl = url;
        }
      }
    }

    return MidtransChargeResponse(
      orderId: (decoded['order_id'] ?? orderId).toString(),
      transactionStatus: (decoded['transaction_status'] ?? 'pending')
          .toString(),
      paymentType: (decoded['payment_type'] ?? channel).toString(),
      grossAmount:
          _parseAmount(decoded['gross_amount']) ??
          (throw const FormatException(
            'Respons Midtrans tidak menyertakan gross_amount.',
          )),
      shippingCost:
          _parseAmount(decoded['shipping_cost']) ??
          (throw const FormatException(
            'Respons server tidak menyertakan shipping_cost.',
          )),
      saleId:
          _parseAmount(decoded['sale_id']) ??
          (throw const FormatException(
            'Respons server tidak menyertakan sale_id.',
          )),
      vaNumber: vaNumber,
      bank: bank,
      billerCode: decoded['biller_code']?.toString(),
      billKey: decoded['bill_key']?.toString(),
      paymentCode: decoded['payment_code']?.toString(),
      store: decoded['store']?.toString(),
      qrUrl: qrUrl,
      deeplinkUrl: deeplinkUrl,
      expiryTime: decoded['expiry_time']?.toString(),
    );
  }

  Future<MidtransStatusResponse> checkStatus(String orderId) async {
    final uri = Uri.parse(
      baseUrl,
    ).replace(queryParameters: {'action': 'status', 'order_id': orderId});

    final response = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 15));

    final decoded = _decodeResponse(response);
    final statusCode = decoded['status_code']?.toString() ?? '';
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        (statusCode.isNotEmpty && statusCode != '200')) {
      throw Exception(
        decoded['status_message']?.toString() ??
            'Gagal memeriksa pembayaran Midtrans (${response.statusCode})',
      );
    }

    final rawStatus = decoded['transaction_status'];
    if (rawStatus is! String || rawStatus.isEmpty) {
      throw const FormatException('Respons status Midtrans tidak valid.');
    }
    return MidtransStatusResponse(
      transactionStatus: rawStatus,
      paymentType: decoded['payment_type']?.toString(),
      statusMessage: decoded['status_message']?.toString(),
    );
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw Exception('Respons Midtrans tidak valid (${response.statusCode}).');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Respons Midtrans tidak valid (${response.statusCode}).');
    }
    return decoded;
  }

  int? _parseAmount(Object? value) {
    if (value is num) return value.toInt();
    return double.tryParse(value?.toString() ?? '')?.toInt();
  }
}
