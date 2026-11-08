import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/errors/app_exception.dart';
import 'package:stockcheck_mobile/core/state/load_state.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/user_model.dart';
import 'package:stockcheck_mobile/features/sellers/data/sellers_repository_impl.dart';
import 'package:stockcheck_mobile/features/sellers/domain/models/seller_model.dart';
import 'package:stockcheck_mobile/features/sellers/domain/repositories/sellers_repository.dart';

/// Seller list plus mutations. Only loaded for ADMINISTRATOR users.
///
/// Mutations return `null` on success or a user-facing error message, and
/// merge the server's response into the list (no blind optimistic updates).
class SellersController extends LoadNotifier<List<SellerModel>> {
  SellersRepository get _repo => ref.read(sellersRepositoryProvider);

  @override
  bool isEnabledFor(UserModel user) => user.isAdministrator;

  @override
  Future<List<SellerModel>> fetch() => _repo.getSellers();

  Future<String?> create({
    required String username,
    required String password,
    String? firstName,
    String? lastName,
  }) => _mutate(() async {
    final seller = await _repo.createSeller(
      username: username,
      password: password,
      firstName: firstName,
      lastName: lastName,
    );
    _upsert(seller, prepend: true);
  });

  Future<String?> update(
    String id, {
    String? firstName,
    String? lastName,
    String? newPassword,
  }) => _mutate(() async {
    final seller = await _repo.updateSeller(
      id,
      firstName: firstName,
      lastName: lastName,
      newPassword: newPassword,
    );
    _upsert(seller);
  });

  Future<String?> setActive(String id, {required bool active}) => _mutate(() async {
    final seller = await _repo.setSellerActive(id, active: active);
    _upsert(seller);
  });

  Future<String?> _mutate(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Не удалось выполнить операцию';
    }
  }

  void _upsert(SellerModel seller, {bool prepend = false}) {
    if (!ref.mounted) return;
    final next = [if (state.hasData) ...state.data];
    final index = next.indexWhere((s) => s.id == seller.id);
    if (index >= 0) {
      next[index] = seller;
    } else if (prepend) {
      next.insert(0, seller);
    } else {
      next.add(seller);
    }
    state = LoadState<List<SellerModel>>.success(next);
  }
}

final sellersControllerProvider =
    NotifierProvider<SellersController, LoadState<List<SellerModel>>>(
      SellersController.new,
    );
