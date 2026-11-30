import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';

abstract class SalesRepository {
  /// Sales of the authenticated tenant, newest first (`GET /sales`).
  Future<List<SaleModel>> getSales();
}
