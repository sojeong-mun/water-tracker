import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/features/my/my_screen.dart';

import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openMy(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.text('내 정보'));
    await tester.pumpAndSettle();
  }

  // 알림·계정 섹션은 테스트 화면(800×600) 밖이라 ListView가 아직 만들지 않았을 수 있다.
  // 다이얼로그 안 항목은 내 정보 목록에 없으므로 바로 누른다.
  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(Key(key));
    final inList = find.descendant(of: find.byType(MyScreen), matching: find.byType(Scrollable));
    if (target.evaluate().isEmpty && inList.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(target, 200, scrollable: inList);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('로그인 후 프로필 알림 설정으로 예약을 맞춘다', (tester) async {
    await pumpTestApp(tester, backend);

    expect(backend.reminders.applied.single, (enabled: false, start: '08:00', end: '22:00', intervalMin: 60));
  });

  testWidgets('알림을 켜면 권한을 받고 저장·예약한다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'noti-toggle');

    expect(backend.profile.updates.single.notiEnabled, isTrue);
    expect(backend.reminders.applied.last.enabled, isTrue);
  });

  testWidgets('권한을 거부하면 켜지 않고 안내한다', (tester) async {
    backend.reminders.granted = false;
    await openMy(tester);

    await tapKey(tester, 'noti-toggle');

    expect(backend.profile.updates, isEmpty);
    expect(find.text('알림 권한이 꺼져 있어요. 휴대폰 설정에서 알림을 허용해 주세요.'), findsOneWidget);
  });

  testWidgets('알림을 켠 뒤 휴대폰 설정에서 권한을 끄면 설정은 두고 안내한다', (tester) async {
    backend.profile.profile = backend.profile.profile.copyWith(notiEnabled: true);
    backend.reminders.enabledInSettings = false;
    await openMy(tester);

    final warning = find.byKey(const Key('noti-permission-warning'));
    await tester.scrollUntilVisible(warning, 200,
        scrollable: find.descendant(of: find.byType(MyScreen), matching: find.byType(Scrollable)));
    expect(warning, findsOneWidget);
    expect(backend.profile.updates, isEmpty);
  });

  testWidgets('알림이 꺼져 있으면 권한 안내를 보이지 않는다', (tester) async {
    backend.reminders.enabledInSettings = false;
    await openMy(tester);

    expect(find.byKey(const Key('noti-permission-warning')), findsNothing);
  });

  testWidgets('간격을 바꾸면 저장한다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'noti-interval-90');

    expect(backend.profile.updates.single.notiIntervalMin, 90);
    expect(backend.reminders.applied.last.intervalMin, 90);
  });

  testWidgets('로그아웃하면 예약을 모두 취소한다', (tester) async {
    await openMy(tester);

    await tapKey(tester, 'logout');
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();

    expect(backend.reminders.cancelCalls, 1);
  });
}
