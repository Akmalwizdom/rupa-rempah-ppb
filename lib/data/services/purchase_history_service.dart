import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/product.dart';
import '../../domain/models/purchase.dart';

class PurchaseHistoryService {
  static const _historyKey = 'purchase_history';

  Future<List<Purchase>> load() async {
    final storage = await SharedPreferences.getInstance();
    final records = storage.getStringList(_historyKey) ?? [];
    return records.map(_decode).whereType<Purchase>().toList();
  }

  Future<void> save(Purchase purchase) async {
    final storage = await SharedPreferences.getInstance();
    final records = storage.getStringList(_historyKey) ?? [];
    await storage.setStringList(_historyKey, [
      jsonEncode(purchase.toJson()),
      ...records,
    ]);
  }

  Purchase? _decode(String record) {
    try {
      final json = jsonDecode(record) as Map<String, dynamic>;
      final items = <Product, int>{};
      for (final item in (json['items'] as List<dynamic>)) {
        final itemJson = item as Map<String, dynamic>;
        final product = Product(
          name: itemJson['name'] as String,
          category: 'Riwayat pembelian',
          description: '',
          price: itemJson['price'] as int,
          imagePath: '',
          accent: 0,
        );
        items[product] = itemJson['quantity'] as int;
      }
      return Purchase(
        id: json['id'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        items: items,
        total: json['total'] as int,
        paid: json['paid'] as int,
        change: json['change'] as int,
        shippingCost: (json['shippingCost'] as int?) ?? 0,
        shippingService: json['shippingService'] as String?,
        shippingDestination: json['shippingDestination'] as String?,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
