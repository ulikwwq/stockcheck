import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:stockcheck_mobile/app.dart';
import 'package:stockcheck_mobile/core/navigation/app_shell.dart';
import 'package:stockcheck_mobile/core/widgets/app_bottom_nav.dart';
import 'package:stockcheck_mobile/features/sellers/data/sellers_remote_data_source.dart';

import 'test_helpers.dart';

/// Pumps the app signed in as the owner and opens the "Продавцы" tab.
Future<FakeSellersRepository> _openSellers(WidgetTester tester) async {
  usePhoneSurface(tester);
  final fake = FakeSellersRepository();
  final auth = MockAuthRepository(hasExistingToken: true, currentUser: testOwner);

  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(auth, owner: true, sellers: fake),
      child: const StockCheckApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(_navItem('Продавцы'));
  await tester.pumpAndSettle();
  return fake;
}

Finder _navItem(String label) => find.descendant(
  of: find.byType(AppBottomNav),
  matching: find.text(label),
);

Finder _field(int index) => find.byType(TextFormField).at(index);

void main() {
  group('Seller management (ADMINISTRATOR)', () {
    testWidgets('lists sellers with their status', (tester) async {
      await _openSellers(tester);

      expect(find.text('Аида Сатыбалдиева'), findsOneWidget);
      expect(find.text('@aida_seller'), findsOneWidget);
      expect(find.text('old_seller'), findsOneWidget); // no names -> username
      expect(find.text('Активен'), findsOneWidget);
      expect(find.text('Отключён'), findsOneWidget);
      expect(find.text('Активных: 1 из 2'), findsOneWidget);
    });

    testWidgets('create form validates username and password rules', (tester) async {
      await _openSellers(tester);

      await tester.tap(find.text('Добавить'));
      await tester.pumpAndSettle();
      expect(find.text('Новый продавец'), findsOneWidget);

      await tester.tap(find.text('Создать'));
      await tester.pumpAndSettle();
      expect(find.text('Введите логин'), findsOneWidget);
      expect(find.text('Введите пароль'), findsOneWidget);

      await tester.enterText(_field(0), 'a b');
      await tester.enterText(_field(1), '123');
      await tester.tap(find.text('Создать'));
      await tester.pumpAndSettle();
      expect(
        find.text('От 3 до 50 символов: латиница, цифры, «_» и «.»'),
        findsOneWidget,
      );
      expect(
        find.text('Пароль должен содержать не менее 6 символов'),
        findsOneWidget,
      );
    });

    testWidgets('creates a seller and shows success feedback', (tester) async {
      final fake = await _openSellers(tester);

      await tester.tap(find.text('Добавить'));
      await tester.pumpAndSettle();

      await tester.enterText(_field(0), 'new_seller');
      await tester.enterText(_field(1), 'secret1');
      await tester.enterText(_field(2), 'Мария');
      await tester.tap(find.text('Создать'));
      await tester.pumpAndSettle();

      expect(find.text('Новый продавец'), findsNothing);
      expect(find.text('Продавец добавлен'), findsOneWidget);
      expect(find.text('Мария'), findsOneWidget);
      expect(fake.calls.last['op'], 'create');
      expect(fake.calls.last['username'], 'new_seller');
    });

    testWidgets('shows backend error (duplicate login) inside the form', (tester) async {
      await _openSellers(tester);

      await tester.tap(find.text('Добавить'));
      await tester.pumpAndSettle();
      await tester.enterText(_field(0), 'aida_seller');
      await tester.enterText(_field(1), 'secret1');
      await tester.tap(find.text('Создать'));
      await tester.pumpAndSettle();

      expect(find.text('Такой логин уже существует'), findsOneWidget);
      expect(find.text('Новый продавец'), findsOneWidget); // sheet stays open
    });

    testWidgets('deactivation asks for confirmation and can be cancelled', (tester) async {
      final fake = await _openSellers(tester);

      await tester.tap(find.text('Аида Сатыбалдиева'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Деактивировать'));
      await tester.pumpAndSettle();

      expect(find.text('Деактивировать продавца?'), findsOneWidget);
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      expect(fake.calls.where((c) => c['op'] == 'deactivate'), isEmpty);
      expect(find.text('Активных: 1 из 2'), findsOneWidget);
    });

    testWidgets('confirmed deactivation updates the list', (tester) async {
      final fake = await _openSellers(tester);

      await tester.tap(find.text('Аида Сатыбалдиева'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Деактивировать'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Да, деактивировать'));
      await tester.pumpAndSettle();

      expect(fake.calls.last, {'op': 'deactivate', 'id': 's-1'});
      expect(find.text('Продавец деактивирован'), findsOneWidget);
      expect(find.text('Активных: 0 из 2'), findsOneWidget);
    });

    testWidgets('activates a deactivated seller', (tester) async {
      final fake = await _openSellers(tester);

      await tester.tap(find.text('old_seller'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Активировать'));
      await tester.pumpAndSettle();

      expect(fake.calls.last, {'op': 'activate', 'id': 's-2'});
      expect(find.text('Продавец активирован'), findsOneWidget);
      expect(find.text('Активных: 2 из 2'), findsOneWidget);
    });

    testWidgets('changes the password (confirmation must match)', (tester) async {
      final fake = await _openSellers(tester);

      await tester.tap(find.text('Аида Сатыбалдиева'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сменить пароль'));
      await tester.pumpAndSettle();
      expect(find.text('Новый пароль'), findsWidgets);

      await tester.enterText(_field(0), 'newpass1');
      await tester.enterText(_field(1), 'different');
      await tester.tap(find.text('Сменить пароль'));
      await tester.pumpAndSettle();
      expect(find.text('Пароли не совпадают'), findsOneWidget);
      expect(fake.calls.where((c) => c['op'] == 'update'), isEmpty);

      await tester.enterText(_field(1), 'newpass1');
      await tester.tap(find.text('Сменить пароль'));
      await tester.pumpAndSettle();

      expect(fake.calls.last['op'], 'update');
      expect(fake.calls.last['newPassword'], 'newpass1');
      expect(find.text('Пароль изменён'), findsOneWidget);
    });

    testWidgets('edits seller names', (tester) async {
      await _openSellers(tester);

      await tester.tap(find.text('Аида Сатыбалдиева'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Изменить данные'));
      await tester.pumpAndSettle();

      await tester.enterText(_field(0), 'Айдана');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.text('Данные сохранены'), findsOneWidget);
      expect(find.text('Айдана Сатыбалдиева'), findsOneWidget);
    });
  });

  group('Access control', () {
    testWidgets('SELLER has no seller management tab and cannot open /sellers', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final fake = FakeSellersRepository();
      final auth = MockAuthRepository(hasExistingToken: true, currentUser: testSeller);

      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides(auth, owner: false, sellers: fake),
          child: const StockCheckApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(_navItem('Продавцы'), findsNothing);
      expect(_navItem('Товары'), findsOneWidget);

      // Direct navigation to the administrator-only route is redirected home.
      GoRouter.of(tester.element(find.byType(AppBottomNav))).go('/sellers');
      await tester.pumpAndSettle();

      expect(find.text('Товаров на складе'), findsOneWidget);
      expect(find.text('Добавить'), findsNothing);
      expect(find.text('Новый продавец'), findsNothing);
      expect(fake.listCalls, 0, reason: 'sellers must never be requested');
    });

    testWidgets('SUPER_ADMIN has no seller management', (tester) async {
      usePhoneSurface(tester);
      final fake = FakeSellersRepository();
      final auth = MockAuthRepository(
        hasExistingToken: true,
        currentUser: testSuperAdmin,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides(auth, owner: false, sellers: fake),
          child: const StockCheckApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(_navItem('Продавцы'), findsNothing);
      GoRouter.of(tester.element(find.byType(AppBottomNav))).go('/sellers');
      await tester.pumpAndSettle();

      expect(find.text('Бизнесов на платформе'), findsOneWidget);
      expect(fake.listCalls, 0);
    });

    test('canAccessLocation encodes the role rules', () {
      expect(canAccessLocation(testOwner, '/sellers'), isTrue);
      expect(canAccessLocation(testSeller, '/sellers'), isFalse);
      expect(canAccessLocation(testSuperAdmin, '/sellers'), isFalse);
      expect(canAccessLocation(testSeller, '/products'), isTrue);
      expect(canAccessLocation(testSuperAdmin, '/products'), isFalse);
      expect(canAccessLocation(testSeller, '/profile'), isTrue);
    });
  });

  group('Seller API contract', () {
    late _CapturingAdapter adapter;
    late SellersRemoteDataSource dataSource;

    setUp(() {
      adapter = _CapturingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1/'))
        ..httpClientAdapter = adapter;
      dataSource = SellersRemoteDataSource(dio);
    });

    test('create sends exactly the backend DTO fields and no tenantId', () async {
      final seller = await dataSource.createSeller(
        username: ' new_seller ',
        password: 'secret1',
        firstName: ' Мария ',
        lastName: '  ',
      );

      expect(adapter.last!.method, 'POST');
      expect(adapter.last!.path, 'sellers');
      expect(adapter.last!.data, {
        'username': 'new_seller',
        'password': 'secret1',
        'firstName': 'Мария',
      });
      expect(seller.id, 's-9');
      expect(seller.active, isTrue);
    });

    test('update sends only provided fields', () async {
      await dataSource.updateSeller('s-1', newPassword: 'newpass1');

      expect(adapter.last!.method, 'PUT');
      expect(adapter.last!.path, 'sellers/s-1');
      expect(adapter.last!.data, {'newPassword': 'newpass1'});
    });

    test('activate / deactivate use PATCH endpoints', () async {
      await dataSource.setSellerActive('s-1', active: false);
      expect(adapter.last!.method, 'PATCH');
      expect(adapter.last!.path, 'sellers/s-1/deactivate');

      await dataSource.setSellerActive('s-1', active: true);
      expect(adapter.last!.path, 'sellers/s-1/activate');
    });
  });
}

class _CapturingAdapter implements HttpClientAdapter {
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    return ResponseBody.fromString(
      jsonEncode({
        'id': 's-9',
        'tenantId': 't-1',
        'username': 'new_seller',
        'firstName': 'Мария',
        'lastName': null,
        'active': true,
        'roles': ['SELLER'],
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
