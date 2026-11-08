import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:stockcheck_mobile/app.dart';
import 'package:stockcheck_mobile/features/auth/data/auth_repository_impl.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('Unauthenticated user is redirected to LoginScreen', (
    WidgetTester tester,
  ) async {
    final mockRepo = MockAuthRepository(hasExistingToken: false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(mockRepo)],
        child: const StockCheckApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify LoginScreen is shown
    expect(find.text('StockCheck'), findsOneWidget);
    expect(find.text('Система учёта товаров и продаж'), findsOneWidget);
    expect(find.text('Логин'), findsOneWidget);
    expect(find.text('Пароль'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
  });

  testWidgets('Validation triggers on empty fields', (
    WidgetTester tester,
  ) async {
    final mockRepo = MockAuthRepository(hasExistingToken: false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(mockRepo)],
        child: const StockCheckApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Tap submit button without input
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(find.text('Введите логин'), findsOneWidget);
    expect(find.text('Введите пароль'), findsOneWidget);
  });

  testWidgets('Seller dashboard shows stock info but never profit or purchase prices', (
    WidgetTester tester,
  ) async {
    usePhoneSurface(tester);
    final mockRepo = MockAuthRepository(hasExistingToken: true, currentUser: testSeller);

    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(mockRepo, owner: false),
        child: const StockCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Алексей'), findsOneWidget);
    expect(find.text('Моя лавка'), findsOneWidget);
    expect(find.text('Товаров на складе'), findsOneWidget);
    expect(find.text('Требует внимания'), findsOneWidget);
    expect(find.text('Чай'), findsWidgets);

    // Owner-only information must be absent.
    expect(find.text('Итоги'), findsNothing);
    expect(find.text('Прибыль за сегодня'), findsNothing);
    expect(find.text('Динамика по дням'), findsNothing);
    expect(find.textContaining('Стоимость склада'), findsNothing);
    expect(find.textContaining('Закупка'), findsNothing);
  });

  testWidgets('Owner dashboard shows profit, totals and warehouse value', (
    WidgetTester tester,
  ) async {
    usePhoneSurface(tester);
    final mockRepo = MockAuthRepository(hasExistingToken: true, currentUser: testOwner);

    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(mockRepo, owner: true),
        child: const StockCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Прибыль за сегодня'), findsOneWidget);
    expect(find.text('Итоги'), findsOneWidget);
    expect(find.text('Динамика по дням'), findsOneWidget);
    expect(find.text('Стоимость склада по закупке'), findsOneWidget);
  });

  testWidgets('Logout from the profile tab returns to LoginScreen', (
    WidgetTester tester,
  ) async {
    usePhoneSurface(tester);
    final mockRepo = MockAuthRepository(hasExistingToken: true, currentUser: testOwner);

    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(mockRepo, owner: true),
        child: const StockCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open the profile tab via the floating navigation.
    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();

    expect(find.text('@admin_user'), findsOneWidget);
    expect(find.text('Владелец'), findsOneWidget);

    await tester.tap(find.text('Выйти из системы'));
    await tester.pumpAndSettle();

    // Confirm in the dialog.
    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();

    expect(find.text('Войти'), findsOneWidget);
    expect(find.text('Система учёта товаров и продаж'), findsOneWidget);
  });
}
