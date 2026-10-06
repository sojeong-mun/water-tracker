sealed class AppException implements Exception {
  const AppException();
}

final class ApiException extends AppException {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.fieldErrors = const {},
  });

  final int statusCode;
  final String code;
  final String message;
  final Map<String, String> fieldErrors;

  @override
  String toString() => 'ApiException($statusCode, $code)';
}

final class NetworkException extends AppException {
  const NetworkException();

  @override
  String toString() => 'NetworkException';
}
