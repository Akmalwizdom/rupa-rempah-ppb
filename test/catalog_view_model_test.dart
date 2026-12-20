import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rupa_rempah_app/data/repositories/product_repository.dart';
import 'package:rupa_rempah_app/data/services/product_api_service.dart';
import 'package:rupa_rempah_app/ui/features/catalog/view_models/catalog_view_model.dart';

void main() {
  test('CatalogViewModel memuat produk dari ProductRepository', () async {
    final mockClient = MockClient((request) async {
      expect(request.method, 'GET');
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'data': [
            {
              'id': 1,
              'name': 'Wedang Uwuh',
              'category': 'Minuman',
              'description': 'Hangat',
              'price': 28000,
              'image_path': 'assets/products/wedang_uwuh.png',
              'accent': 4286274870,
            },
          ],
        }),
        200,
      );
    });

    final service = ProductApiService(
      client: mockClient,
      baseUrl: 'http://localhost/rupa_rempah/api/products.php',
    );
    final repo = ProductRepository(apiService: service);
    final vm = CatalogViewModel(repository: repo, autoLoad: false);

    await vm.loadProducts();

    expect(vm.isLoading, false);
    expect(vm.errorMessage, isNull);
    expect(vm.products.length, 1);
    expect(vm.products.first.name, 'Wedang Uwuh');
    expect(vm.products.first.price, 28000);
  });
}
