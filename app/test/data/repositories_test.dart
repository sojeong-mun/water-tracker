import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/api_client.dart';
import 'package:water_tracker/core/api/api_dio.dart';
import 'package:water_tracker/data/models/drink_log.dart';
import 'package:water_tracker/data/models/profile.dart';
import 'package:water_tracker/data/repositories/auth_repository.dart';
import 'package:water_tracker/data/repositories/badge_repository.dart';
import 'package:water_tracker/data/repositories/drink_log_repository.dart';
import 'package:water_tracker/data/repositories/profile_repository.dart';
import 'package:water_tracker/data/repositories/sub_type_repository.dart';
import 'package:water_tracker/data/repositories/summary_repository.dart';
import 'package:water_tracker/shared/subtypes.dart';

import '../support/fake_adapter.dart';
import '../support/memory_token_storage.dart';

const _logJson = {
  'id': 'log-1',
  'categoryId': 'coffee',
  'amountMl': 355,
  'effectiveMl': 284,
  'loggedAt': '2026-10-06T01:05:00Z',
  'logDate': '2026-10-06',
  'subTypeId': 'latte',
  'subTypeLabel': '라떼',
};

const _badgeJson = {
  'id': 'b-1',
  'label': '이제 마셔야지',
  'description': '처음으로 음료를 기록했을 때 획득',
  'conditionType': 'first_log',
  'conditionValue': 1,
  'achieved': true,
  'achievedAt': '2026-10-06T01:05:00Z',
  'sortOrder': 1,
};

void main() {
  late FakeAdapter adapter;
  late ApiClient api;

  setUp(() {
    adapter = FakeAdapter((_) => const FakeResponse(200));
    api = ApiClient(createApiDio(
      baseUrl: 'http://test',
      storage: MemoryTokenStorage(),
      onSessionExpired: () {},
      adapter: adapter,
    ));
  });

  test('로그인은 토큰 쌍을 돌려준다', () async {
    adapter.handler = (_) => const FakeResponse(200, {'accessToken': 'a', 'refreshToken': 'r'});

    final tokens = await AuthRepository(api).login('a@test.com', 'password123');

    expect(tokens.accessToken, 'a');
    expect(adapter.requests.single.path, '/api/v1/auth/login');
    expect(adapter.requests.single.data, {'email': 'a@test.com', 'password': 'password123'});
  });

  test('가입 요청 본문에 체중이 없으면 weightKg를 보내지 않는다', () async {
    adapter.handler = (_) => const FakeResponse(201);

    await AuthRepository(api).signup(const SignupInput(
      email: 'a@test.com',
      password: 'password123',
      nickname: '물요정',
      marketingConsent: false,
    ));

    expect(adapter.requests.single.data, {
      'email': 'a@test.com',
      'password': 'password123',
      'nickname': '물요정',
      'marketingConsent': false,
    });
  });

  test('프로필을 읽고 바뀐 필드만 PATCH한다', () async {
    adapter.handler = (_) => const FakeResponse(200, {
          'nickname': '물요정',
          'weightKg': 60,
          'gender': 'male',
          'wakeTime': '07:00',
          'sleepTime': '23:00',
          'dailyGoalMl': 2000,
          'goalIsManual': false,
          'notiEnabled': false,
          'notiStart': '08:00',
          'notiEnd': '22:00',
          'notiIntervalMin': 60,
        });
    final repo = ProfileRepository(api);

    final profile = await repo.fetch();
    await repo.update(const ProfileUpdate(weightKg: 70.5));

    expect(profile.weightKg, 60.0);
    expect(profile.dailyGoalMl, 2000);
    expect(adapter.requests.last.method, 'PATCH');
    expect(adapter.requests.last.data, {'weightKg': 70.5});
  });

  test('요약은 date 파라미터를 넘긴다', () async {
    adapter.handler = (_) => const FakeResponse(200,
        {'date': '2026-10-05', 'totalEffectiveMl': 1240, 'dailyGoalMl': 2000, 'streak': 3});

    final summary = await SummaryRepository(api).fetch(date: '2026-10-05');

    expect(summary.totalEffectiveMl, 1240);
    expect(summary.progress, closeTo(0.62, 0.0001));
    expect(adapter.requests.single.queryParameters, {'date': '2026-10-05'});
  });

  test('기록 생성 응답을 log·streak·newBadges로 읽는다', () async {
    adapter.handler = (_) => const FakeResponse(201, {
          'log': _logJson,
          'streak': 1,
          'newBadges': [_badgeJson],
        });

    final change = await DrinkLogRepository(api).create(DrinkLogInput(
      categoryId: 'coffee',
      amountMl: 355,
      loggedAt: DateTime.utc(2026, 10, 6, 1, 5),
      subTypeId: 'latte',
      subTypeLabel: '라떼',
    ));

    expect(change.log.effectiveMl, 284);
    expect(change.log.loggedAt, DateTime.utc(2026, 10, 6, 1, 5));
    expect(change.streak, 1);
    expect(change.newBadges.single.conditionType, 'first_log');
    expect(adapter.requests.single.data, {
      'categoryId': 'coffee',
      'amountMl': 355,
      'loggedAt': '2026-10-06T01:05:00.000Z',
      'subTypeId': 'latte',
      'subTypeLabel': '라떼',
    });
  });

  test('기간 조회와 삭제', () async {
    adapter.handler = (o) => o.method == 'DELETE'
        ? const FakeResponse(200, {'streak': 0})
        : const FakeResponse(200, [_logJson]);
    final repo = DrinkLogRepository(api);

    final logs = await repo.byRange('2026-09-28', '2026-10-11');
    final streak = await repo.delete('log-1');

    expect(logs.single.subTypeLabel, '라떼');
    expect(adapter.requests.first.queryParameters, {'from': '2026-09-28', 'to': '2026-10-11'});
    expect(adapter.requests.last.path, '/api/v1/drink-logs/log-1');
    expect(streak, 0);
  });

  test('배지 목록을 읽는다', () async {
    adapter.handler = (_) => const FakeResponse(200, [_badgeJson]);

    final badges = await BadgeRepository(api).fetch();

    expect(badges.single.achieved, isTrue);
    expect(badges.single.achievedAt, DateTime.utc(2026, 10, 6, 1, 5));
  });

  test('세부 종류를 읽고 카테고리 목록을 교체한다', () async {
    adapter.handler = (o) => o.method == 'PUT'
        ? const FakeResponse(200, [
            {'id': 'decaf', 'label': '디카프', 'isDefault': false},
          ])
        : const FakeResponse(200, {
            'coffee': [
              {'id': 'americano', 'label': '아메리카노', 'isDefault': true},
            ],
            'tea': <Object>[],
            'drink': <Object>[],
          });
    final repo = SubTypeRepository(api);

    final all = await repo.fetch();
    final saved = await repo.replace('coffee', const [SubTypeItem(id: 'decaf', label: '디카프', isDefault: false)]);

    expect(all['coffee']!.single.label, '아메리카노');
    expect(all['tea'], isEmpty);
    expect(saved.single.id, 'decaf');
    expect(adapter.requests.last.path, '/api/v1/me/sub-types/coffee');
    expect(adapter.requests.last.data, {
      'items': [
        {'id': 'decaf', 'label': '디카프'},
      ],
    });
  });
}
