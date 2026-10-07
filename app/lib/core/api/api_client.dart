import 'package:dio/dio.dart';

import 'app_exception.dart';

class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<dynamic>(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? body}) => _send(() => _dio.post<dynamic>(path, data: body));

  Future<dynamic> patch(String path, {Object? body}) => _send(() => _dio.patch<dynamic>(path, data: body));

  Future<dynamic> put(String path, {Object? body}) => _send(() => _dio.put<dynamic>(path, data: body));

  Future<dynamic> delete(String path) => _send(() => _dio.delete<dynamic>(path));

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      final data = response.data;
      return data is String && data.isEmpty ? null : data;
    } on DioException catch (e) {
      throw _toAppException(e);
    }
  }

  AppException _toAppException(DioException e) {
    final response = e.response;
    if (response == null) return const NetworkException();
    final data = response.data;
    final status = response.statusCode ?? 0;
    if (data is Map) {
      final fieldErrors = data['fieldErrors'];
      return ApiException(
        statusCode: status,
        code: data['code'] as String? ?? 'UNKNOWN',
        message: data['message'] as String? ?? '',
        fieldErrors: fieldErrors is Map
            ? fieldErrors.map((key, value) => MapEntry('$key', '$value'))
            : const {},
      );
    }
    return ApiException(statusCode: status, code: 'UNKNOWN', message: '');
  }
}
