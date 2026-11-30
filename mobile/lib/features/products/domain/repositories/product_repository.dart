import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';

/// Abstract contract for the products repository.
abstract class ProductRepository {
  /// Fetches the list of active products visible to the authenticated user.
  ///
  /// The backend returns only active products for the tenant associated with
  /// the JWT. No query parameters are required for standard mobile use.
  Future<List<ProductModel>> getProducts();
}
