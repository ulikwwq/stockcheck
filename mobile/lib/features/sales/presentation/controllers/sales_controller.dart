import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/state/load_state.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/user_model.dart';
import 'package:stockcheck_mobile/features/sales/data/sales_repository_impl.dart';
import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';

class SalesController extends LoadNotifier<List<SaleModel>> {
  /// Platform administrators have no shop and therefore no sales.
  @override
  bool isEnabledFor(UserModel user) => !user.isSuperAdmin;

  @override
  Future<List<SaleModel>> fetch() => ref.read(salesRepositoryProvider).getSales();
}

final salesControllerProvider =
    NotifierProvider<SalesController, LoadState<List<SaleModel>>>(
      SalesController.new,
    );
