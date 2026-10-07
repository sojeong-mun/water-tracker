import 'package:dio/dio.dart';

import '../auth/token_storage.dart';

/// QueuedInterceptor라 onError가 하나씩 처리된다. 동시에 만료된 요청들이 refresh를 한 번만 보내게 하는 근거다.
/// 서버는 이미 폐기된 refresh가 다시 오면 사용자의 모든 세션을 폐기하므로 중복 refresh는 곧 강제 로그아웃이다.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({required this.storage, required this.plainDio, required this.onSessionExpired});

  final TokenStorage storage;

  /// 인터셉터가 없는 dio. refresh 호출과 원래 요청 재전송에 쓴다.
  final Dio plainDio;
  final void Function() onSessionExpired;

  static const _authPathPrefix = '/api/v1/auth/';
  static const _retriedKey = 'authRetried';

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!options.path.startsWith(_authPathPrefix)) {
      final tokens = await storage.read();
      if (tokens != null) options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (!_isTokenExpired(err) || options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    final current = await storage.read();
    if (current == null) {
      handler.next(err);
      return;
    }

    var fresh = current;
    // 앞선 요청이 이미 갱신했다면 저장된 토큰이 보낸 토큰과 다르다. 그 토큰으로 바로 재시도한다.
    if (options.headers['Authorization'] == 'Bearer ${current.accessToken}') {
      try {
        final response = await plainDio.post<dynamic>(
          '/api/v1/auth/refresh',
          data: {'refreshToken': current.refreshToken},
        );
        fresh = TokenPair.fromJson(response.data as Map<String, dynamic>);
        await storage.save(fresh);
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) {
          // 네트워크 오류·5xx·429 같은 일시 오류는 세션을 끊을 이유가 아니다
          handler.next(e);
          return;
        }
        await storage.clear();
        onSessionExpired();
        handler.next(err);
        return;
      } on TypeError {
        handler.next(err);
        return;
      }
    }

    options.headers['Authorization'] = 'Bearer ${fresh.accessToken}';
    options.extra[_retriedKey] = true;
    try {
      handler.resolve(await plainDio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  bool _isTokenExpired(DioException err) {
    final data = err.response?.data;
    return err.response?.statusCode == 401 && data is Map && data['code'] == 'TOKEN_EXPIRED';
  }
}
