import 'package:flutter/foundation.dart';

import '../../../../data/repositories/product_repository.dart';
import '../../../../domain/models/product.dart';

class CatalogViewModel extends ChangeNotifier {
  CatalogViewModel({ProductRepository? repository, bool autoLoad = true})
      : _repository = repository ?? ProductRepository() {
    if (autoLoad) {
      loadProducts();
    }
  }

  final ProductRepository _repository;

  List<Product> products = [];
  bool isLoading = true;
  String? errorMessage;

  final Map<int, int> _cart = {}; // id produk → jumlah

  int get total => _cart.entries.fold(0, (sum, entry) {
        final product = products.firstWhere(
          (p) => p.id == entry.key,
          orElse: () => Product(
            id: 0,
            name: '',
            category: '',
            description: '',
            price: 0,
            imagePath: '',
            accent: 0,
          ),
        );
        return sum + product.price * entry.value;
      });

  int get itemCount => _cart.values.fold(0, (sum, q) => sum + q);

  int quantityOf(Product product) => product.id != null ? (_cart[product.id] ?? 0) : 0;

  Future<void> loadProducts() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      products = await _repository.getProducts();
    } catch (e, stack) {
      debugPrint('[CatalogViewModel] Gagal memuat produk: $e\n$stack');
      errorMessage = 'Gagal memuat produk.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void add(Product product) {
    if (product.id == null) return;
    _cart[product.id!] = (_cart[product.id!] ?? 0) + 1;
    notifyListeners();
  }

  void remove(Product product) {
    if (product.id == null) return;
    final quantity = _cart[product.id!] ?? 0;
    if (quantity <= 1) {
      _cart.remove(product.id!);
    } else {
      _cart[product.id!] = quantity - 1;
    }
    notifyListeners();
  }

  void clear() {
    _cart.clear();
    notifyListeners();
  }
}
