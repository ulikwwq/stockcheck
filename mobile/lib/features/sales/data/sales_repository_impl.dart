import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/features/sales/data/sales_remote_data_source.dart';
import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';
import 'package:stockcheck_mobile/features/sales/domain/repositories/sales_repository.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepositoryImpl(ref.watch(salesRemoteDataSourceProvider));
});

class SalesRepositoryImpl implements SalesRepository {
  const SalesRepositoryImpl(this._dataSource);

  final SalesRemoteDataSource _dataSource;

  @override
  Future<List<SaleModel>> getSales() => _dataSource.getSales();
}
