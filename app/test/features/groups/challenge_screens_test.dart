import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/challenge.dart';

import '../../support/group_fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openChallenges(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('챌린지'));
    await tester.pumpAndSettle();
  }

  testWidgets('챌린지가 없으면 방장에게 만들기 버튼', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openChallenges(tester);

    expect(find.text('진행 중인 챌린지가 없어요.'), findsOneWidget);
    expect(find.byKey(const Key('challenge-create')), findsOneWidget);
  });

  testWidgets('멤버에게는 만들기 버튼이 없다', (tester) async {
    backend.groups.put(sampleGroupDetail(owner: false));
    await openChallenges(tester);

    expect(find.byKey(const Key('challenge-create')), findsNothing);
  });

  testWidgets('예정 챌린지에 참여한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [sampleChallenge(participantCount: 1)];
    await openChallenges(tester);

    expect(find.text('7일 챌린지'), findsOneWidget);
    expect(find.text('내기: 진 사람 커피'), findsOneWidget);
    expect(find.text('10월 7일 – 10월 13일 · 목표 5일 · 참여 1명'), findsOneWidget);

    await tester.tap(find.byKey(const Key('challenge-join')));
    await tester.pumpAndSettle();

    expect(backend.challenges.calls, ['join:c-1']);
  });

  testWidgets('참여 요청 중에는 버튼이 비활성화돼 한 번만 보낸다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [sampleChallenge(participantCount: 1)];
    backend.challenges.joinGate = Completer<void>();
    await openChallenges(tester);

    await tester.tap(find.byKey(const Key('challenge-join')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('challenge-join')), warnIfMissed: false);
    await tester.pump();
    backend.challenges.joinGate!.complete();
    await tester.pumpAndSettle();

    expect(backend.challenges.calls.where((c) => c == 'join:c-1'), hasLength(1));
  });

  testWidgets('참여 중인 진행 챌린지 카드에 내 진행을 보여 준다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [
      sampleChallenge(status: ChallengeStatus.active, joined: true, participantCount: 2, myAchievedDays: 3),
    ];
    await openChallenges(tester);

    expect(find.byKey(const Key('challenge-my-progress')), findsOneWidget);
    expect(find.text('내 진행 3/5일'), findsOneWidget);
  });

  testWidgets('목표 일수를 채우면 카드에 목표 달성을 함께 보여 준다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [
      sampleChallenge(status: ChallengeStatus.ended, joined: true, myAchievedDays: 5),
    ];
    await openChallenges(tester);

    expect(find.text('내 진행 5/5일 · 목표 달성'), findsOneWidget);
  });

  testWidgets('참여하지 않은 챌린지는 내 진행을 보이지 않는다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [sampleChallenge(status: ChallengeStatus.active)];
    await openChallenges(tester);

    expect(find.byKey(const Key('challenge-my-progress')), findsNothing);
  });

  testWidgets('종료된 챌린지 상세는 성공·실패를 보여 준다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [sampleChallenge(status: ChallengeStatus.ended, joined: true)];
    backend.challenges.details['c-1'] = sampleChallengeDetail(status: ChallengeStatus.ended, participants: const [
      ChallengeParticipant(userId: 'u-2', nickname: '친구', rank: 1, achievedDays: 6, success: true, me: false),
      ChallengeParticipant(userId: 'u-me', nickname: '물요정', rank: 2, achievedDays: 3, success: false, me: true),
    ]);
    await openChallenges(tester);

    await tester.tap(find.text('7일 챌린지'));
    await tester.pumpAndSettle();

    expect(find.text('6/5일 달성'), findsOneWidget);
    expect(find.text('성공'), findsOneWidget);
    expect(find.text('실패'), findsOneWidget);
    expect(find.text('물요정 (나)'), findsOneWidget);
    expect(find.byKey(const Key('challenge-delete')), findsNothing);
    final primary = Theme.of(tester.element(find.text('성공'))).colorScheme.primary;
    expect(tester.widget<Text>(find.text('성공')).style?.color, primary);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
  });

  testWidgets('방장은 예정 챌린지를 삭제한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [sampleChallenge()];
    backend.challenges.details['c-1'] = sampleChallengeDetail();
    await openChallenges(tester);
    await tester.tap(find.text('7일 챌린지'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('challenge-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();

    expect(backend.challenges.calls, ['delete:c-1']);
    expect(find.text('진행 중인 챌린지가 없어요.'), findsOneWidget);
  });
}
