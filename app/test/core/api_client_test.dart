import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/api_client.dart';
import 'package:water_tracker/core/api/api_dio.dart';
import 'package:water_tracker/core/api/app_exception.dart';

import '../support/fake_adapter.dart';
import '../support/memory_token_storage.dart';

void main() {
  late FakeAdapter adapter;
  late ApiClient client;

  setUp(() {
    adapter = FakeAdapter((_) => const FakeResponse(200, {'ok': true}));
    client = ApiClient(createApiDio(
      baseUrl: 'http://test',
      storage: MemoryTokenStorage(),
      onSessionExpired: () {},
      adapter: adapter,
    ));
  });

  test('성공 응답 본문을 그대로 돌려준다', () async {
    expect(await client.get('/api/v1/me/profile'), {'ok': true});
  });

  test('서버 오류 본문을 ApiException으로 바꾼다', () async {
    adapter.handler = (_) => const FakeResponse(400, {
          'code': 'VALIDATION_ERROR',
          'message': '입력값을 확인해 주세요.',
          'fieldErrors': {'password': 'size must be between 8 and 72'},
        });

    await expectLater(
      client.post('/api/v1/auth/signup', body: {}),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'statusCode', 400)
          .having((e) => e.code, 'code', 'VALIDATION_ERROR')
          .having((e) => e.fieldErrors['password'], 'fieldErrors', isNotNull)),
    );
  });

  test('연결 실패는 NetworkException', () async {
    adapter.handler = (_) => const FakeResponse(0);
    await expectLater(client.get('/api/v1/me/profile'), throwsA(isA<NetworkException>()));
  });

  test('본문 없는 성공 응답은 null', () async {
    adapter.handler = (_) => const FakeResponse(204);
    expect(await client.post('/api/v1/me/reset-data'), isNull);
  });
}
