import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';

import '../../support/group_fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openGroups(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
  }

  Future<void> enterDialog(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('dialog-input')), text);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
  }

  testWidgets('그룹이 없으면 안내와 만들기·참여 버튼', (tester) async {
    await openGroups(tester);

    expect(find.textContaining('아직 참여한 그룹이 없어요'), findsOneWidget);
    expect(find.byKey(const Key('group-create')), findsOneWidget);
    expect(find.byKey(const Key('group-join')), findsOneWidget);
  });

  testWidgets('그룹 카드에 인원과 오늘 달성 인원을 보여 준다', (tester) async {
    backend.groups.put(sampleGroupDetail(members: [
      sampleMember('u-me', '물요정', me: true, owner: true, ratePercent: 100),
      sampleMember('u-2', '친구'),
    ]));
    await openGroups(tester);

    expect(find.text('물친구'), findsOneWidget);
    expect(find.text('2명 · 오늘 달성 1/2'), findsOneWidget);
  });

  testWidgets('만들면 이름을 trim해 보내고 상세로 이동한다', (tester) async {
    await openGroups(tester);

    await tester.tap(find.byKey(const Key('group-create')));
    await tester.pumpAndSettle();
    await enterDialog(tester, '  주말 모임  ');

    expect(backend.groups.calls, ['create:주말 모임']);
    expect(find.text('주말 모임'), findsOneWidget);
    expect(find.byKey(const Key('today-board')), findsOneWidget);
  });

  testWidgets('빈 이름은 막는다', (tester) async {
    await openGroups(tester);

    await tester.tap(find.byKey(const Key('group-create')));
    await tester.pumpAndSettle();
    await enterDialog(tester, '   ');

    expect(find.text('이름은 1~20자로 입력해 주세요.'), findsOneWidget);
    expect(backend.groups.calls, isEmpty);
  });

  testWidgets('코드는 대문자로 바꿔 참여하고 서버 오류는 문구로 보여 준다', (tester) async {
    await openGroups(tester);
    backend.groups.error = const ApiException(statusCode: 409, code: 'GROUP_FULL', message: '');

    await tester.tap(find.byKey(const Key('group-join')));
    await tester.pumpAndSettle();
    await enterDialog(tester, 'abcd2345');

    expect(backend.groups.calls, ['join:ABCD2345']);
    expect(find.text('그룹 인원이 가득 찼어요. (최대 10명)'), findsOneWidget);
  });

  testWidgets('세 그룹이면 만들기·참여를 막는다', (tester) async {
    for (var i = 0; i < 3; i++) {
      backend.groups.put(sampleGroupDetail(id: 'g-$i', name: '그룹$i'));
    }
    await openGroups(tester);

    final create = tester.widget<FilledButton>(find.byKey(const Key('group-create')));
    expect(create.onPressed, isNull);
    expect(find.text('그룹은 최대 3개까지 참여할 수 있어요.'), findsOneWidget);
  });

  testWidgets('현황판은 나를 맨 위에 두고 판정 목표와 연속일을 보여 준다', (tester) async {
    backend.groups.put(sampleGroupDetail(members: [
      sampleMember('u-2', '친구', totalMl: 1500, goalMl: 1000, ratePercent: 100, streak: 3, owner: true),
      sampleMember('u-me', '물요정', totalMl: 500, ratePercent: 25, me: true),
    ]));
    await openGroups(tester);

    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();

    final me = tester.getTopLeft(find.text('물요정 (나)')).dy;
    final friend = tester.getTopLeft(find.text('친구')).dy;
    expect(me, lessThan(friend));
    expect(find.text('1,500ml / 1,000ml · 100%'), findsOneWidget);
    expect(find.text('500ml / 2,000ml · 25%'), findsOneWidget);
    expect(find.text('연속 3일'), findsOneWidget);
  });

  testWidgets('만드는 중에는 만들기·참여 버튼을 막아 한 번만 보낸다', (tester) async {
    backend.groups.createGate = Completer<void>();
    await openGroups(tester);

    await tester.tap(find.byKey(const Key('group-create')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('dialog-input')), '주말 모임');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byKey(const Key('group-create'))).onPressed, isNull);
    expect(tester.widget<OutlinedButton>(find.byKey(const Key('group-join'))).onPressed, isNull);
    await tester.tap(find.byKey(const Key('group-create')), warnIfMissed: false);
    await tester.pumpAndSettle();

    backend.groups.createGate!.complete();
    await tester.pumpAndSettle();
    expect(backend.groups.calls, ['create:주말 모임']);
  });

  testWidgets('내보내졌거나 삭제된 그룹에 들어가면 목록으로 돌아가 안내한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openGroups(tester);
    backend.groups.details.remove('g-1');

    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();

    expect(find.text('그룹에서 내보내졌거나 삭제된 그룹이에요.'), findsOneWidget);
    expect(find.byKey(const Key('group-create')), findsOneWidget);
    expect(find.text('물친구'), findsNothing);
  });

  testWidgets('그룹 화면에 있다가 목표를 바꾸면 그룹 현황을 다시 불러온다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openGroups(tester);
    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();
    final before = backend.groups.detailCalls;

    await tester.tap(find.text('내 정보'));
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.byKey(const Key('edit-weight')), 200, scrollable: list);
    await tester.tap(find.byKey(const Key('edit-weight')));
    await tester.pumpAndSettle();
    await enterDialog(tester, '70');

    expect(backend.groups.detailCalls, greaterThan(before));
  });

  testWidgets('그룹 탭에 다시 들어오면 목록을 재조회한다', (tester) async {
    await openGroups(tester);
    expect(find.text('물친구'), findsNothing);

    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle();
    backend.groups.put(sampleGroupDetail());
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();

    expect(find.text('물친구'), findsOneWidget);
  });
}
