import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/api_client.dart';
import 'package:water_tracker/core/api/api_dio.dart';
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/core/auth/token_storage.dart';

import '../support/fake_adapter.dart';
import '../support/memory_token_storage.dart';

const _expired = FakeResponse(401, {'code': 'TOKEN_EXPIRED', 'message': '로그인이 만료되었습니다.'});

void main() {
  late FakeAdapter adapter;
  late MemoryTokenStorage storage;
  late ApiClient client;
  late int sessionExpiredCalls;
  late int refreshCalls;

  setUp(() {
    storage = MemoryTokenStorage(const TokenPair(accessToken: 'old-access', refreshToken: 'old-refresh'));
    sessionExpiredCalls = 0;
    refreshCalls = 0;
    adapter = FakeAdapter((o) {
      if (o.path == '/api/v1/auth/refresh') {
        refreshCalls++;
        return const FakeResponse(200, {'accessToken': 'new-access', 'refreshToken': 'new-refresh'});
      }
      if (o.headers['Authorization'] == 'Bearer new-access') return const FakeResponse(200, {'ok': true});
      return _expired;
    });
    client = ApiClient(createApiDio(
      baseUrl: 'http://test',
      storage: storage,
      onSessionExpired: () => sessionExpiredCalls++,
      adapter: adapter,
    ));
  });

  test('일반 API에는 Bearer를 붙이고 auth API에는 붙이지 않는다', () async {
    adapter.handler = (_) => const FakeResponse(200, {'ok': true});

    await client.get('/api/v1/me/profile');
    await client.post('/api/v1/auth/login', body: {});

    expect(adapter.requests[0].headers['Authorization'], 'Bearer old-access');
    expect(adapter.requests[1].headers.containsKey('Authorization'), isFalse);
  });

  test('access 만료 시 refresh 후 원래 요청을 다시 보낸다', () async {
    expect(await client.get('/api/v1/me/profile'), {'ok': true});

    expect(refreshCalls, 1);
    expect(adapter.requests.firstWhere((o) => o.path == '/api/v1/auth/refresh').data,
        {'refreshToken': 'old-refresh'});
    expect(storage.tokens!.accessToken, 'new-access');
    expect(storage.tokens!.refreshToken, 'new-refresh');
  });

  test('동시에 만료돼도 refresh는 한 번만 보낸다', () async {
    final results = await Future.wait([
      client.get('/api/v1/me/profile'),
      client.get('/api/v1/drink-logs'),
      client.get('/api/v1/me/summary'),
    ]);

    expect(results, everyElement({'ok': true}));
    expect(refreshCalls, 1);
  });

  test('refresh가 거절되면 토큰을 지우고 세션 만료를 알린다', () async {
    adapter.handler = (o) => o.path == '/api/v1/auth/refresh'
        ? const FakeResponse(401, {'code': 'INVALID_REFRESH_TOKEN', 'message': '다시 로그인해 주세요.'})
        : _expired;

    await expectLater(
      client.get('/api/v1/me/profile'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'TOKEN_EXPIRED')),
    );
    expect(storage.tokens, isNull);
    expect(sessionExpiredCalls, 1);
  });

  test('refresh 중 네트워크 오류면 세션을 유지한다', () async {
    adapter.handler = (o) => o.path == '/api/v1/auth/refresh' ? const FakeResponse(0) : _expired;

    await expectLater(client.get('/api/v1/me/profile'), throwsA(isA<NetworkException>()));
    expect(storage.tokens, isNotNull);
    expect(sessionExpiredCalls, 0);
  });

  test('refresh가 5xx면 세션을 유지한다', () async {
    adapter.handler = (o) => o.path == '/api/v1/auth/refresh'
        ? const FakeResponse(503, {'code': 'INTERNAL_ERROR', 'message': ''})
        : _expired;

    await expectLater(
      client.get('/api/v1/me/profile'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 503)),
    );
    expect(storage.tokens, isNotNull);
    expect(sessionExpiredCalls, 0);
  });

  test('refresh 응답 본문이 토큰 쌍이 아니면 세션을 유지한다', () async {
    adapter.handler = (o) =>
        o.path == '/api/v1/auth/refresh' ? const FakeResponse(200, {'unexpected': true}) : _expired;

    await expectLater(client.get('/api/v1/me/profile'), throwsA(isA<ApiException>()));
    expect(storage.tokens, isNotNull);
    expect(sessionExpiredCalls, 0);
  });

  test('TOKEN_EXPIRED가 아닌 401은 refresh하지 않는다', () async {
    adapter.handler = (_) => const FakeResponse(401, {'code': 'UNAUTHORIZED', 'message': '로그인이 필요합니다.'});

    await expectLater(client.get('/api/v1/me/profile'), throwsA(isA<ApiException>()));
    expect(refreshCalls, 0);
  });
}
