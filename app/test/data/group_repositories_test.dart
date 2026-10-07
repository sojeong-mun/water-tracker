import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/api_client.dart';
import 'package:water_tracker/core/api/api_dio.dart';
import 'package:water_tracker/data/models/challenge.dart';
import 'package:water_tracker/data/models/group.dart';
import 'package:water_tracker/data/repositories/challenge_repository.dart';
import 'package:water_tracker/data/repositories/group_repository.dart';

import '../support/fake_adapter.dart';
import '../support/memory_token_storage.dart';

const _detailJson = {
  'id': 'g-1',
  'name': '물친구',
  'inviteCode': 'ABCD2345',
  'owner': true,
  'date': '2026-10-06',
  'members': [
    {
      'userId': 'u-1',
      'nickname': '물요정',
      'totalMl': 1500,
      'goalMl': 2000,
      'ratePercent': 75,
      'streak': 3,
      'owner': true,
      'me': true,
    },
  ],
};

const _challengeJson = {
  'id': 'c-1',
  'title': '7일 챌린지',
  'betText': '커피',
  'startDate': '2026-10-07',
  'endDate': '2026-10-13',
  'targetDays': 5,
  'status': 'upcoming',
  'participantCount': 2,
  'joined': true,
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

  test('그룹 목록을 읽는다', () async {
    adapter.handler = (_) => const FakeResponse(200, [
          {'id': 'g-1', 'name': '물친구', 'memberCount': 3, 'achievedTodayCount': 1, 'owner': false},
        ]);

    final groups = await GroupRepository(api).list();

    expect(adapter.requests.single.path, '/api/v1/groups');
    expect(groups.single.name, '물친구');
    expect(groups.single.memberCount, 3);
    expect(groups.single.achievedTodayCount, 1);
    expect(groups.single.owner, isFalse);
  });

  test('그룹을 만들면 상세를 돌려준다', () async {
    adapter.handler = (_) => const FakeResponse(201, _detailJson);

    final detail = await GroupRepository(api).create('물친구');

    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.data, {'name': '물친구'});
    expect(detail.inviteCode, 'ABCD2345');
    expect(detail.members.single.ratePercent, 75);
    expect(detail.members.single.me, isTrue);
  });

  test('코드로 참여한다', () async {
    adapter.handler = (_) => const FakeResponse(200, _detailJson);

    await GroupRepository(api).join('ABCD2345');

    expect(adapter.requests.single.path, '/api/v1/groups/join');
    expect(adapter.requests.single.data, {'inviteCode': 'ABCD2345'});
  });

  test('관리 요청 경로', () async {
    adapter.handler = (req) => req.path.endsWith('/invite-code')
        ? const FakeResponse(200, {'inviteCode': 'NEWC0DE2'})
        : req.method == 'PATCH'
            ? const FakeResponse(200, _detailJson)
            : const FakeResponse(204);
    final repo = GroupRepository(api);

    await repo.rename('g-1', '새이름');
    expect(await repo.regenerateCode('g-1'), 'NEWC0DE2');
    await repo.leave('g-1');
    await repo.kick('g-1', 'u-2');
    await repo.delete('g-1');

    expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
      'PATCH /api/v1/groups/g-1',
      'POST /api/v1/groups/g-1/invite-code',
      'DELETE /api/v1/groups/g-1/members/me',
      'DELETE /api/v1/groups/g-1/members/u-2',
      'DELETE /api/v1/groups/g-1',
    ]);
  });

  test('랭킹은 week 쿼리를 보낸다', () async {
    adapter.handler = (_) => const FakeResponse(200, {
          'weekStart': '2026-09-28',
          'weekEnd': '2026-10-04',
          'entries': [
            {'userId': 'u-1', 'nickname': '물요정', 'rank': 1, 'achievedDays': 5, 'avgRatePercent': 90, 'me': true},
          ],
        });

    final ranking = await GroupRepository(api).ranking('g-1', RankingWeek.lastWeek);

    expect(adapter.requests.single.path, '/api/v1/groups/g-1/ranking');
    expect(adapter.requests.single.queryParameters, {'week': 'last'});
    expect(ranking.entries.single.avgRatePercent, 90);
  });

  test('챌린지 목록·생성·참여', () async {
    adapter.handler = (req) => switch (req.method) {
          'GET' => const FakeResponse(200, [_challengeJson]),
          'POST' when req.path.endsWith('/challenges') => const FakeResponse(201, _challengeJson),
          _ => const FakeResponse(204),
        };
    final repo = ChallengeRepository(api);

    final list = await repo.list('g-1');
    final created = await repo.create(
      'g-1',
      const ChallengeInput(
          title: '7일 챌린지', betText: '커피', startDate: '2026-10-07', endDate: '2026-10-13', targetDays: 5),
    );
    await repo.join('c-1');
    await repo.cancel('c-1');
    await repo.delete('c-1');

    expect(list.single.status, ChallengeStatus.upcoming);
    expect(list.single.joined, isTrue);
    expect(created.targetDays, 5);
    expect(adapter.requests[1].data, {
      'title': '7일 챌린지',
      'betText': '커피',
      'startDate': '2026-10-07',
      'endDate': '2026-10-13',
      'targetDays': 5,
    });
    expect(adapter.requests.skip(2).map((r) => '${r.method} ${r.path}'), [
      'POST /api/v1/challenges/c-1/participants/me',
      'DELETE /api/v1/challenges/c-1/participants/me',
      'DELETE /api/v1/challenges/c-1',
    ]);
  });

  test('챌린지 상세', () async {
    adapter.handler = (_) => FakeResponse(200, {
          ..._challengeJson,
          'groupId': 'g-1',
          'status': 'ended',
          'owner': false,
          'participants': [
            {'userId': 'u-1', 'nickname': '물요정', 'rank': 1, 'achievedDays': 5, 'success': true, 'me': true},
          ],
        });

    final detail = await ChallengeRepository(api).detail('c-1');

    expect(detail.status, ChallengeStatus.ended);
    expect(detail.groupId, 'g-1');
    expect(detail.participants.single.success, isTrue);
  });
}
