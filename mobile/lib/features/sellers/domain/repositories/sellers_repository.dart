import 'package:stockcheck_mobile/features/sellers/domain/models/seller_model.dart';

/// Seller management; every operation requires the ADMINISTRATOR role.
abstract class SellersRepository {
  /// `GET /sellers`
  Future<List<SellerModel>> getSellers();

  /// `POST /sellers` — body: username, password, firstName?, lastName?.
  Future<SellerModel> createSeller({
    required String username,
    required String password,
    String? firstName,
    String? lastName,
  });

  /// `PUT /sellers/{id}` — body: firstName?, lastName?, newPassword?.
  /// Only the provided fields are sent; the backend ignores omitted ones.
  Future<SellerModel> updateSeller(
    String id, {
    String? firstName,
    String? lastName,
    String? newPassword,
  });

  /// `PATCH /sellers/{id}/activate` or `/deactivate`.
  Future<SellerModel> setSellerActive(String id, {required bool active});
}
