import 'package:flutter/foundation.dart';

import '../../../../domain/models/product.dart';

class CatalogViewModel extends ChangeNotifier {
  final products = const [
    Product(
      name: 'Sabun Cair Herbal Az-Zahra',
      category: 'Perawatan tubuh',
      description:
          'Sabun cair herbal untuk membersihkan dan menyegarkan kulit dengan lembut setiap hari.',
      price: 20000,
      imagePath: 'assets/products/Sabun-Cair-Herbal-Az-Zahra.png',
      accent: 0xFFE9B949,
    ),
    Product(
      name: 'Lulur Kuning Sekar Sari Original',
      category: 'Perawatan tubuh',
      description:
          'Lulur rempah untuk membantu menghaluskan, membersihkan, dan merawat kulit agar tampak lebih cerah.',
      price: 64999,
      imagePath: 'assets/products/lulur-kuning.png',
      accent: 0xFFD7B58D,
    ),
    Product(
      name: 'Lulur Rempah Hitam',
      category: 'Perawatan tubuh',
      description:
          'Lulur rempah untuk membantu mengangkat sel kulit mati dan membuat kulit terasa lebih bersih serta lembut.',
      price: 14999,
      imagePath: 'assets/products/lulur-rempah-hitam.png',
      accent: 0xFF6D5546,
    ),
    Product(
      name: 'Facial Peeling Scrub Rempah',
      category: 'Perawatan wajah',
      description:
          'Scrub wajah berbahan rempah untuk membantu membersihkan kulit dan mengangkat sel kulit mati dengan lembut.',
      price: 13999,
      imagePath: 'assets/products/facial-peeling-scrub-rempah.png',
      accent: 0xFFB9764A,
    ),
    Product(
      name: 'Deodorant Spray Yasmin Refill',
      category: 'Perawatan tubuh',
      description:
          'Deodoran untuk membantu menjaga kesegaran tubuh dan memberikan rasa percaya diri sepanjang hari.',
      price: 69999,
      imagePath: 'assets/products/deodorant-teen.png',
      accent: 0xFF8DB58A,
    ),
    Product(
      name: 'Herbal Body and Facial Ball Compress Manisha',
      category: 'Perawatan tubuh',
      description:
          'Kompres herbal untuk membantu memberikan sensasi rileks pada perawatan tubuh dan wajah.',
      price: 19999,
      imagePath:
          'assets/products/Herbal-Body-and-Facial-Ball-Compress-Manisha.png',
      accent: 0xFFA3C66C,
    ),
  ];

  final Map<String, int> cart = {};

  int get total => cart.entries.fold(
    0,
    (sum, item) =>
        sum + products.firstWhere((p) => p.name == item.key).price * item.value,
  );

  int get itemCount => cart.values.fold(0, (sum, quantity) => sum + quantity);

  int quantityOf(Product product) => cart[product.name] ?? 0;

  void add(Product product) {
    cart[product.name] = (cart[product.name] ?? 0) + 1;
    notifyListeners();
  }

  void remove(Product product) {
    final quantity = quantityOf(product);
    if (quantity <= 1) {
      cart.remove(product.name);
    } else {
      cart[product.name] = quantity - 1;
    }
    notifyListeners();
  }

  void clear() {
    cart.clear();
    notifyListeners();
  }
}
