import 'product.dart';

class Purchase {
  const Purchase({
    required this.id,
    required this.createdAt,
    required this.items,
    required this.total,
    required this.paid,
    required this.change,
  });

  final String id;
  final DateTime createdAt;
  final Map<Product, int> items;
  final int total;
  final int paid;
  final int change;

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'items': [
      for (final entry in items.entries)
        {
          'name': entry.key.name,
          'quantity': entry.value,
          'price': entry.key.price,
        },
    ],
    'total': total,
    'paid': paid,
    'change': change,
  };
}
