import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Configuration for the API network client.
class ApiConfig {
  const ApiConfig({
    this.baseUrl = defaultBaseUrl,
    this.connectTimeout = defaultConnectTimeout,
    this.receiveTimeout = defaultReceiveTimeout,
    this.sendTimeout = defaultSendTimeout,
  });

  /// Base URL configured via `--dart-define=API_BASE_URL=...`.
  /// Defaults to backend standard port if not specified.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/api/v1',
  );

  static const Duration defaultConnectTimeout = Duration(seconds: 15);
  static const Duration defaultReceiveTimeout = Duration(seconds: 15);
  static const Duration defaultSendTimeout = Duration(seconds: 15);

  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;

  /// Ensures trailing slash so relative paths like 'auth/login' resolve cleanly.
  String get normalizedBaseUrl => baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
}

/// Provider for [ApiConfig].
final apiConfigProvider = Provider<ApiConfig>((ref) {
  return const ApiConfig();
});
