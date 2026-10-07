import 'package:dio/dio.dart';

import '../auth/token_storage.dart';
import 'auth_interceptor.dart';

Dio createApiDio({
  required String baseUrl,
  required TokenStorage storage,
  required void Function() onSessionExpired,
  HttpClientAdapter? adapter,
}) {
  final options = BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    contentType: Headers.jsonContentType,
  );
  final plain = Dio(options);
  final dio = Dio(options);
  if (adapter != null) {
    plain.httpClientAdapter = adapter;
    dio.httpClientAdapter = adapter;
  }
  dio.interceptors.add(AuthInterceptor(storage: storage, plainDio: plain, onSessionExpired: onSessionExpired));
  return dio;
}
