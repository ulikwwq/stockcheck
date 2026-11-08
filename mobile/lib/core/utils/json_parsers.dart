import 'package:decimal/decimal.dart';

/// Parses a JSON number/string into a [Decimal], or `null` when absent.
Decimal? parseDecimalOrNull(dynamic value) {
  if (value == null) return null;
  return Decimal.tryParse(value.toString());
}

/// Parses a JSON number/string into a [Decimal], defaulting to zero.
Decimal parseDecimal(dynamic value) =>
    parseDecimalOrNull(value) ?? Decimal.zero;

/// Parses ISO strings (`2026-11-01`, `2026-11-01T10:00:00`) and the
/// `[year, month, day, ...]` array form some serializers emit for java.time.
DateTime parseDateTime(dynamic value) {
  if (value is String) return DateTime.parse(value);
  if (value is List && value.length >= 3) {
    final parts = value.map((e) => (e as num).toInt()).toList();
    return DateTime(
      parts[0],
      parts[1],
      parts[2],
      parts.length > 3 ? parts[3] : 0,
      parts.length > 4 ? parts[4] : 0,
      parts.length > 5 ? parts[5] : 0,
    );
  }
  throw FormatException('Unsupported date value: $value');
}
