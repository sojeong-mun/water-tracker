import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/features/my/my_screen.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openMy(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.text('내 정보'));
    await tester.pumpAndSettle();
  }

  // 테스트 화면(800×600)에서는 아래쪽 항목이 화면 밖이라 ListView가 아직 만들지 않았을 수 있다
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final list = find.descendant(of: find.byType(MyScreen), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(finder, 200, scrollable: list);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await reveal(tester, find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> inputDialog(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('dialog-input')), text);
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
  }

  testWidgets('닉네임·타이틀·배지 수를 보여준다', (tester) async {
    backend.badges.badges = sampleBadges(achievedCount: 3);
    await openMy(tester);

    expect(find.text('물요정'), findsOneWidget);
    expect(find.text('열심 마심이'), findsOneWidget);
    await reveal(tester, find.text('배지 3/6'));
    expect(find.text('배지 3/6'), findsOneWidget);
  });

  testWidgets('닉네임 수정은 trim해서 저장하고 빈 값은 막는다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'edit-nickname');
    await tester.enterText(find.byKey(const Key('dialog-input')), '   ');
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
    expect(find.text('닉네임을 1~12자로 입력해 주세요.'), findsOneWidget);

    await inputDialog(tester, '  새닉  ');
    expect(backend.profile.updates.single.nickname, '새닉');
    expect(find.text('새닉'), findsOneWidget);
  });

  testWidgets('자동 목표에서 몸무게를 바꾸면 목표가 다시 계산된다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'edit-weight');
    await inputDialog(tester, '70');

    expect(backend.profile.updates.single.weightKg, 70);
    expect(find.text('2,310ml'), findsOneWidget);
  });

  testWidgets('수동 목표로 바꾸고 직접 입력한다', (tester) async {
    await openMy(tester);

    await reveal(tester, find.text('수동'));
    await tester.tap(find.text('수동'));
    await tester.pumpAndSettle();
    expect(backend.profile.updates.last.goalIsManual, isTrue);

    await tapKey(tester, 'edit-goal');
    await inputDialog(tester, '50');
    expect(find.text('100~10000ml 사이로 입력해 주세요.'), findsOneWidget);
    await inputDialog(tester, '2500');

    expect(backend.profile.updates.last.dailyGoalMl, 2500);
    expect(find.text('2,500ml'), findsOneWidget);
  });

  testWidgets('로그아웃하면 로그인 화면', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'logout');
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();

    expect(backend.auth.calls, ['logout:refresh-0']);
    expect(backend.storage.tokens, isNull);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
  });

  testWidgets('데이터 초기화는 확인 후 실행한다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'reset-data');
    expect(find.text('모든 기록을 지우고 배지를 초기화할까요? 되돌릴 수 없어요.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();

    expect(backend.account.resetCalls, 1);
    expect(find.text('기록을 초기화했어요.'), findsOneWidget);
  });
}
