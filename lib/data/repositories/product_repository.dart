import '../../domain/models/product.dart';
import '../models/product_api_model.dart';
import '../services/product_api_service.dart';

class ProductRepository {
  ProductRepository({ProductApiService? apiService})
      : _apiService = apiService ?? ProductApiService();

  final ProductApiService _apiService;

  Future<List<Product>> getProducts() async {
    final apiModels = await _apiService.fetchProducts();
    return apiModels.map((m) => m.toDomain()).toList();
  }

  Future<int> addProduct(Product product) {
    return _apiService.createProduct(ProductApiModel.fromDomain(product));
  }

  Future<void> updateProduct(Product product) {
    return _apiService.updateProduct(ProductApiModel.fromDomain(product));
  }

  Future<void> deleteProduct(int id) {
    return _apiService.deleteProduct(id);
  }
}
