import 'product.dart';

class Purchase {
  const Purchase({
    required this.id,
    required this.createdAt,
    required this.items,
    required this.total,
    required this.paid,
    required this.change,
    this.shippingCost = 0,
    this.shippingService,
    this.shippingDestination,
    this.paymentMethod = '',
    this.paymentStatus = 'settlement',
    this.hasProof = false,
    this.saleId,
  });

  final String id;
  final DateTime createdAt;
  final Map<Product, int> items;
  final int total;
  final int paid;
  final int change;
  final int shippingCost;
  final String? shippingService;
  final String? shippingDestination;
  final String paymentMethod;
  final String paymentStatus;
  final bool hasProof;
  final int? saleId;

  bool get isManualTransfer => paymentMethod == 'manual_transfer';

  int get subtotal => total - shippingCost;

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
    'shippingCost': shippingCost,
    if (shippingService != null) 'shippingService': shippingService,
    if (shippingDestination != null) 'shippingDestination': shippingDestination,
    if (paymentMethod.isNotEmpty) 'paymentMethod': paymentMethod,
    'paymentStatus': paymentStatus,
    'hasProof': hasProof,
    if (saleId != null) 'saleId': saleId,
  };
}
