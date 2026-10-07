import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/group_fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openGroup(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await openGroup(tester);
    await tester.tap(find.byKey(const Key('group-settings')));
    await tester.pumpAndSettle();
  }

  Future<void> tapAndConfirm(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
  }

  testWidgets('초대 코드를 보여 주고 공유한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openGroup(tester);

    await tester.tap(find.byKey(const Key('group-invite')));
    await tester.pumpAndSettle();
    expect(find.text('ABCD2345'), findsOneWidget);

    await tester.tap(find.byKey(const Key('invite-share')));
    await tester.pumpAndSettle();

    expect(backend.sharer.shared.single, contains('초대코드: ABCD2345'));
    expect(backend.sharer.shared.single, contains('물친구'));
  });

  testWidgets('방장은 멤버를 내보낸다', (tester) async {
    backend.groups.put(sampleGroupDetail(members: [
      sampleMember('u-me', '물요정', owner: true, me: true),
      sampleMember('u-2', '친구'),
    ]));
    await openSettings(tester);

    expect(find.byKey(const Key('kick-u-me')), findsNothing);
    await tapAndConfirm(tester, 'kick-u-2');

    expect(backend.groups.calls, ['kick:g-1:u-2']);
    expect(find.byKey(const Key('kick-u-2')), findsNothing);
  });

  testWidgets('방장은 코드를 재발급한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openSettings(tester);

    await tapAndConfirm(tester, 'settings-regenerate');

    expect(backend.groups.calls, ['regenerate:g-1']);
  });

  testWidgets('방장은 이름을 바꾼다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openSettings(tester);

    await tester.tap(find.byKey(const Key('settings-rename')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('dialog-input')), ' 새이름 ');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();

    expect(backend.groups.calls, ['rename:g-1:새이름']);
  });

  testWidgets('멤버에게는 관리 항목 없이 나가기만 보인다', (tester) async {
    backend.groups.put(sampleGroupDetail(owner: false, members: [
      sampleMember('u-2', '친구', owner: true),
      sampleMember('u-me', '물요정', me: true),
    ]));
    await openSettings(tester);

    expect(find.byKey(const Key('settings-rename')), findsNothing);
    expect(find.byKey(const Key('settings-delete')), findsNothing);
    expect(find.byKey(const Key('kick-u-2')), findsNothing);

    await tapAndConfirm(tester, 'settings-leave');

    expect(backend.groups.calls, ['leave:g-1']);
    expect(find.textContaining('아직 참여한 그룹이 없어요'), findsOneWidget);
  });

  testWidgets('방장은 그룹을 삭제한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openSettings(tester);

    await tapAndConfirm(tester, 'settings-delete');

    expect(backend.groups.calls, ['delete:g-1']);
    expect(find.textContaining('아직 참여한 그룹이 없어요'), findsOneWidget);
  });
}
