import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/features/sellers/data/sellers_remote_data_source.dart';
import 'package:stockcheck_mobile/features/sellers/domain/models/seller_model.dart';
import 'package:stockcheck_mobile/features/sellers/domain/repositories/sellers_repository.dart';

final sellersRepositoryProvider = Provider<SellersRepository>((ref) {
  return SellersRepositoryImpl(ref.watch(sellersRemoteDataSourceProvider));
});

class SellersRepositoryImpl implements SellersRepository {
  const SellersRepositoryImpl(this._dataSource);

  final SellersRemoteDataSource _dataSource;

  @override
  Future<List<SellerModel>> getSellers() => _dataSource.getSellers();

  @override
  Future<SellerModel> createSeller({
    required String username,
    required String password,
    String? firstName,
    String? lastName,
  }) => _dataSource.createSeller(
    username: username,
    password: password,
    firstName: firstName,
    lastName: lastName,
  );

  @override
  Future<SellerModel> updateSeller(
    String id, {
    String? firstName,
    String? lastName,
    String? newPassword,
  }) => _dataSource.updateSeller(
    id,
    firstName: firstName,
    lastName: lastName,
    newPassword: newPassword,
  );

  @override
  Future<SellerModel> setSellerActive(String id, {required bool active}) =>
      _dataSource.setSellerActive(id, active: active);
}
