import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:stockcheck_mobile/features/auth/domain/models/auth_response.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/login_request.dart';
import 'package:stockcheck_mobile/features/auth/domain/models/user_model.dart';
import 'package:stockcheck_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:stockcheck_mobile/features/auth/data/auth_repository_impl.dart';
import 'package:stockcheck_mobile/features/dashboard/data/dashboard_repository_impl.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/models/dashboard_models.dart';
import 'package:stockcheck_mobile/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:stockcheck_mobile/features/products/data/product_repository_impl.dart';
import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';
import 'package:stockcheck_mobile/features/products/domain/repositories/product_repository.dart';
import 'package:stockcheck_mobile/features/sales/data/sales_repository_impl.dart';
import 'package:stockcheck_mobile/features/sales/domain/models/sale_model.dart';
import 'package:stockcheck_mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:stockcheck_mobile/core/errors/app_exception.dart';
import 'package:stockcheck_mobile/features/sellers/data/sellers_repository_impl.dart';
import 'package:stockcheck_mobile/features/sellers/domain/models/seller_model.dart';
import 'package:stockcheck_mobile/features/sellers/domain/repositories/sellers_repository.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository({this.currentUser, this.hasExistingToken = false});

  UserModel? currentUser;
  bool hasExistingToken;
  String? savedToken;
  bool loginCalled = false;

  @override
  Future<AuthResponse> login(LoginRequest request) async {
    loginCalled = true;
    final user =
        currentUser ??
        UserModel(
          id: 'test-user-id',
          tenantId: 'test-tenant-id',
          username: request.username,
          firstName: 'Анна',
          lastName: 'Иванова',
          active: true,
          roles: const ['ADMINISTRATOR'],
        );
    savedToken = 'mock-jwt-token';
    return AuthResponse(
      accessToken: 'mock-jwt-token',
      tokenType: 'Bearer',
      expiresIn: 86400000,
      user: user,
    );
  }

  @override
  Future<UserModel> getCurrentUser() async {
    if (currentUser != null) {
      return currentUser!;
    }
    throw Exception('Not authenticated');
  }

  @override
  Future<void> saveToken(String token) async {
    savedToken = token;
  }

  @override
  Future<String?> getToken() async => savedToken;

  @override
  Future<void> clearSession() async {
    savedToken = null;
    currentUser = null;
    hasExistingToken = false;
  }

  @override
  Future<bool> hasToken() async => hasExistingToken;
}


class FakeProductRepository implements ProductRepository {
  FakeProductRepository({required this.withPurchasePrice});

  final bool withPurchasePrice;

  @override
  Future<List<ProductModel>> getProducts() async {
    ProductModel product(String id, String name, int quantity) => ProductModel(
      id: id,
      shopId: 'shop-1',
      shopName: 'Моя лавка',
      name: name,
      purchasePrice: withPurchasePrice ? Decimal.fromInt(60) : null,
      defaultSalePrice: Decimal.fromInt(100),
      quantity: quantity,
      active: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );
    return [
      product('p1', 'Кофе', 20),
      product('p2', 'Чай', 2),
      product('p3', 'Сахар', 0),
    ];
  }
}

class FakeSalesRepository implements SalesRepository {
  FakeSalesRepository({required this.withProfit});

  final bool withProfit;

  @override
  Future<List<SaleModel>> getSales() async => [
    SaleModel(
      id: 's1',
      sellerName: 'Алексей Смирнов',
      totalAmount: Decimal.fromInt(200),
      returned: false,
      createdAt: DateTime.now(),
      items: [
        SaleItemModel(
          id: 'i1',
          productName: 'Кофе',
          quantity: 2,
          salePrice: Decimal.fromInt(100),
          purchasePrice: withProfit ? Decimal.fromInt(60) : null,
          profit: withProfit ? Decimal.fromInt(80) : null,
        ),
      ],
    ),
  ];
}

class FakeDashboardRepository implements DashboardRepository {
  @override
  Future<String?> getShopName() async => 'Моя лавка';

  @override
  Future<ProfitSummary> getProfitSummary() async => ProfitSummary(
    totalRevenue: Decimal.fromInt(5000),
    totalCost: Decimal.fromInt(3000),
    totalProfit: Decimal.fromInt(2000),
    totalSalesCount: 12,
  );

  @override
  Future<List<DailyProfit>> getDailyProfit() async {
    final now = DateTime.now();
    return [
      DailyProfit(
        date: DateTime(now.year, now.month, now.day),
        revenue: Decimal.fromInt(200),
        cost: Decimal.fromInt(120),
        expenses: Decimal.fromInt(10),
        profit: Decimal.fromInt(70),
        profitPartiallyUnavailable: false,
      ),
    ];
  }

  @override
  Future<List<TenantSummary>> getTenants() async => const [];
}


/// In-memory sellers backend; mirrors the real API rules (unique username).
class FakeSellersRepository implements SellersRepository {
  FakeSellersRepository({List<SellerModel>? initial})
    : sellers = [
        ...(initial ??
            const [
              SellerModel(
                id: 's-1',
                username: 'aida_seller',
                firstName: 'Аида',
                lastName: 'Сатыбалдиева',
                active: true,
              ),
              SellerModel(id: 's-2', username: 'old_seller', active: false),
            ]),
      ];

  final List<SellerModel> sellers;
  final List<Map<String, Object?>> calls = [];
  int listCalls = 0;

  SellerModel _replace(String id, SellerModel Function(SellerModel) change) {
    final index = sellers.indexWhere((s) => s.id == id);
    final updated = change(sellers[index]);
    sellers[index] = updated;
    return updated;
  }

  @override
  Future<List<SellerModel>> getSellers() async {
    listCalls++;
    return List.of(sellers);
  }

  @override
  Future<SellerModel> createSeller({
    required String username,
    required String password,
    String? firstName,
    String? lastName,
  }) async {
    calls.add({'op': 'create', 'username': username, 'password': password});
    if (sellers.any((s) => s.username == username)) {
      throw const AppException('Такой логин уже существует', statusCode: 409);
    }
    final seller = SellerModel(
      id: 's-${sellers.length + 1}',
      username: username,
      firstName: (firstName ?? '').trim().isEmpty ? null : firstName!.trim(),
      lastName: (lastName ?? '').trim().isEmpty ? null : lastName!.trim(),
      active: true,
    );
    sellers.add(seller);
    return seller;
  }

  @override
  Future<SellerModel> updateSeller(
    String id, {
    String? firstName,
    String? lastName,
    String? newPassword,
  }) async {
    calls.add({'op': 'update', 'id': id, 'newPassword': newPassword});
    return _replace(
      id,
      (s) => SellerModel(
        id: s.id,
        username: s.username,
        firstName: firstName ?? s.firstName,
        lastName: lastName ?? s.lastName,
        active: s.active,
      ),
    );
  }

  @override
  Future<SellerModel> setSellerActive(String id, {required bool active}) async {
    calls.add({'op': active ? 'activate' : 'deactivate', 'id': id});
    return _replace(
      id,
      (s) => SellerModel(
        id: s.id,
        username: s.username,
        firstName: s.firstName,
        lastName: s.lastName,
        active: active,
      ),
    );
  }
}

testOverrides(
  MockAuthRepository auth, {
  required bool owner,
  FakeSellersRepository? sellers,
}) => [
  sellersRepositoryProvider.overrideWithValue(sellers ?? FakeSellersRepository()),
  authRepositoryProvider.overrideWithValue(auth),
  productRepositoryProvider.overrideWithValue(
    FakeProductRepository(withPurchasePrice: owner),
  ),
  salesRepositoryProvider.overrideWithValue(FakeSalesRepository(withProfit: owner)),
  dashboardRepositoryProvider.overrideWithValue(FakeDashboardRepository()),
];

/// Tall phone-width surface so the whole (lazily built) dashboard is on screen.
void usePhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 6000);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

const testSeller = UserModel(
  id: 'user-uuid-1',
  tenantId: 'tenant-uuid-1',
  username: 'seller_alex',
  firstName: 'Алексей',
  lastName: 'Смирнов',
  active: true,
  roles: ['SELLER'],
);

const testOwner = UserModel(
  id: 'admin-uuid-1',
  tenantId: 'tenant-uuid-1',
  username: 'admin_user',
  firstName: 'Админ',
  lastName: 'Системы',
  active: true,
  roles: ['ADMINISTRATOR'],
);


const testSuperAdmin = UserModel(
  id: 'super-uuid-1',
  tenantId: 'system-tenant',
  username: 'superadmin',
  firstName: 'Platform',
  lastName: 'Admin',
  active: true,
  roles: ['SUPER_ADMIN'],
);
