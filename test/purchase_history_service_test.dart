import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rupa_rempah_app/data/services/purchase_history_service.dart';
import 'package:rupa_rempah_app/data/services/session_token_store.dart';

class _MemoryTokenStore extends SessionTokenStore {
  @override
  Future<String?> read() async => 'session-token';
}

void main() {
  test('loads an authenticated server-side sale with payment state', () async {
    final service = PurchaseHistoryService(
      baseUrl: 'https://api.example.test/api',
      tokenStore: _MemoryTokenStore(),
      client: MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer session-token');
        expect(request.url.path, '/api/sales.php');
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 7,
                'order_id': 'RR-7',
                'user_id': 3,
                'customer_name': 'Customer',
                'subtotal': 20000,
                'shipping_cost': 3000,
                'total': 23000,
                'payment_method': 'qris',
                'payment_status': 'pending',
                'shipping_service': 'jne REG',
                'shipping_destination': 'Surakarta',
                'has_proof': true,
                'created_at': '2026-01-10 09:00:00',
                'items': [
                  {
                    'product_id': 2,
                    'name': 'Sabun herbal',
                    'price': 10000,
                    'quantity': 2,
                  },
                ],
              },
            ],
          }),
          200,
        );
      }),
    );

    final purchases = await service.load();

    expect(purchases, hasLength(1));
    expect(purchases.single.id, 'RR-7');
    expect(purchases.single.saleId, 7);
    expect(purchases.single.total, 23000);
    expect(purchases.single.paymentStatus, 'pending');
    expect(purchases.single.hasProof, isTrue);
    expect(purchases.single.items.values.single, 2);
  });
}
