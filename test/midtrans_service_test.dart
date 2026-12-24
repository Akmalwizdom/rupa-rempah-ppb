import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rupa_rempah_app/data/services/midtrans_service.dart';

void main() {
  test('charge sends product IDs and uses server-calculated totals', () async {
    late http.Request request;
    final service = MidtransService(
      baseUrl: 'http://localhost/midtrans.php',
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response(
          jsonEncode({
            'order_id': 'RR-1',
            'status_code': '201',
            'transaction_status': 'pending',
            'payment_type': 'qris',
            'gross_amount': '23000.00',
            'shipping_cost': 3000,
            'sale_id': 9,
            'actions': [],
          }),
          201,
        );
      }),
    );

    final charge = await service.charge(
      orderId: 'RR-1',
      channel: 'qris',
      items: [
        {'id': 12, 'quantity': 2},
      ],
      destinationId: 99,
      courier: 'jne',
      shippingService: 'REG',
      destination: 'Surakarta',
    );
    final sent = jsonDecode(request.body) as Map<String, dynamic>;

    expect(charge.grossAmount, 23000);
    expect(charge.shippingCost, 3000);
    expect(charge.saleId, 9);
    expect(sent['shipping']['destination'], 'Surakarta');
    expect(sent.containsKey('gross_amount'), isFalse);
    expect(sent['items'], [
      {'id': 12, 'quantity': 2},
    ]);
  });

  test('checkStatus surfaces Midtrans HTTP errors', () async {
    final service = MidtransService(
      baseUrl: 'http://localhost/midtrans.php',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'status_message': 'Order not found'}),
          404,
        ),
      ),
    );

    await expectLater(
      service.checkStatus('missing-order'),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('Order not found'),
        ),
      ),
    );
  });
}
