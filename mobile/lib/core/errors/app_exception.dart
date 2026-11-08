import 'package:dio/dio.dart';

/// Application-level exception encapsulating user-friendly error messages and status codes.
class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;

  /// Creates an [AppException] from a [DioException], extracting backend error details.
  factory AppException.fromDioError(DioException dioError) {
    final response = dioError.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    // Check if backend returned structured error JSON containing "message"
    if (data is Map && data['message'] != null) {
      final msg = data['message'].toString().trim();
      if (msg.isNotEmpty) {
        return AppException(msg, statusCode: statusCode);
      }
    }

    switch (dioError.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return AppException(
          'Превышено время ожидания ответа от сервера',
          statusCode: statusCode,
        );
      case DioExceptionType.connectionError:
        return AppException(
          'Не удалось подключиться к серверу. Проверьте интернет-соединение.',
          statusCode: statusCode,
        );
      case DioExceptionType.badResponse:
        if (statusCode == 400) {
          return AppException('Некорректный запрос', statusCode: statusCode);
        } else if (statusCode == 401) {
          return AppException(
            'Неверный логин или пароль',
            statusCode: statusCode,
          );
        } else if (statusCode == 403) {
          return AppException(
            'Доступ запрещён. Учётная запись или бизнес заблокированы.',
            statusCode: statusCode,
          );
        } else if (statusCode != null && statusCode >= 500) {
          return AppException(
            'Внутренняя ошибка сервера ($statusCode)',
            statusCode: statusCode,
          );
        }
        return AppException(
          'Ошибка сервера ($statusCode)',
          statusCode: statusCode,
        );
      case DioExceptionType.cancel:
        return AppException('Запрос был отменён', statusCode: statusCode);
      default:
        return AppException(
          'Непредвиденная сетевая ошибка',
          statusCode: statusCode,
        );
    }
  }
}
