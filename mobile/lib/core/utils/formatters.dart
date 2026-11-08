import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

/// All amounts in StockCheck are Kyrgyzstani som (same as the web app).
const String currencySymbol = 'сом';

final NumberFormat _moneyFormat = NumberFormat('#,##0.##', 'ru');
final NumberFormat _countFormat = NumberFormat('#,##0', 'ru');

String formatMoney(num? value) {
  if (value == null) return '—';
  return '${_moneyFormat.format(value)} $currencySymbol';
}

String formatDecimalMoney(Decimal? value) =>
    value == null ? '—' : formatMoney(value.toDouble());

String formatCount(num value) => _countFormat.format(value);

String formatShortDate(DateTime date) => DateFormat('dd.MM').format(date);

String formatDate(DateTime date) => DateFormat('dd.MM.yyyy').format(date);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String formatDateTime(DateTime date, {DateTime? now}) {
  final time = DateFormat('HH:mm').format(date);
  if (isSameDay(date, now ?? DateTime.now())) return 'Сегодня, $time';
  return '${formatDate(date)}, $time';
}

String greetingFor(DateTime now) {
  final hour = now.hour;
  if (hour >= 5 && hour < 12) return 'Доброе утро';
  if (hour >= 12 && hour < 18) return 'Добрый день';
  if (hour >= 18 && hour < 23) return 'Добрый вечер';
  return 'Доброй ночи';
}
