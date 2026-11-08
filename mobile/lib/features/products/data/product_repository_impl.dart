import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/features/products/data/product_remote_data_source.dart';
import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';
import 'package:stockcheck_mobile/features/products/domain/repositories/product_repository.dart';

/// Concrete implementation of [ProductRepository] backed by [ProductRemoteDataSource].
class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl(this._dataSource);

  final ProductRemoteDataSource _dataSource;

  @override
  Future<List<ProductModel>> getProducts() => _dataSource.getProducts();
}

/// Riverpod provider for [ProductRepository].
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final dataSource = ref.watch(productRemoteDataSourceProvider);
  return ProductRepositoryImpl(dataSource);
});
