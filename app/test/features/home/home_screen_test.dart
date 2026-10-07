import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('오늘 달성률·연속일·기록 목록을 보여준다', (tester) async {
    backend.drinks
      ..streak = 3
      ..addLog(categoryId: 'water', amountMl: 1240);
    await pumpTestApp(tester, backend);

    expect(find.text('62%'), findsOneWidget);
    expect(find.text('1,240ml / 2,000ml'), findsOneWidget);
    expect(find.text('연속 3일'), findsOneWidget);
    expect(find.text('물 1,240ml'), findsOneWidget);
  });

  testWidgets('기록이 없으면 빈 상태 안내', (tester) async {
    await pumpTestApp(tester, backend);

    expect(find.text('아직 기록이 없어요. 빠른 기록으로 한 잔 남겨 보세요.'), findsOneWidget);
  });

  testWidgets('물 빠른 기록은 바로 저장한다', (tester) async {
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-0');

    expect(backend.drinkLogs.inputs.single.amountMl, 200);
    expect(backend.drinkLogs.inputs.single.loggedAt, isNull);
    expect(find.text('물 200ml'), findsOneWidget);
  });

  testWidgets('커피 빠른 기록은 세부 선택 시트를 연다', (tester) async {
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-2');
    await tapKey(tester, 'entry-subtype-americano');
    await tapKey(tester, 'entry-save');

    final input = backend.drinkLogs.inputs.single;
    expect(input.categoryId, 'coffee');
    expect(input.amountMl, 200);
    expect(input.subTypeLabel, '아메리카노');
    expect(find.text('아메리카노 200ml'), findsOneWidget);
  });

  testWidgets('목표를 넘기면 축하 다이얼로그', (tester) async {
    backend.drinks.addLog(categoryId: 'water', amountMl: 1900);
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-0');

    expect(find.text('2,000ml 다 채웠어요 🎉'), findsOneWidget);
    await tester.tap(find.text('좋아요'));
    await tester.pumpAndSettle();
    expect(find.text('2,000ml 다 채웠어요 🎉'), findsNothing);
  });

  testWidgets('새 배지를 얻으면 배지 다이얼로그', (tester) async {
    backend.drinks.nextNewBadges = [sampleBadge('first_log', 1, '이제 마셔야지', achieved: true)];
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-0');

    expect(find.text('신규 배지 획득!'), findsOneWidget);
    expect(find.text('처음으로 물을 마셨습니다!'), findsOneWidget);
  });

  testWidgets('기록을 눌러 삭제', (tester) async {
    final log = backend.drinks.addLog(categoryId: 'water', amountMl: 500);
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'entry-${log.id}');
    await tapKey(tester, 'entry-delete');
    await tester.tap(find.byKey(const Key('entry-delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('물 500ml'), findsNothing);
  });

  testWidgets('첫 로딩 실패 시 다시 시도', (tester) async {
    backend.drinks.error = const NetworkException();
    await pumpTestApp(tester, backend);

    expect(find.text('서버에 연결할 수 없어요. 인터넷 연결을 확인하고 다시 시도해 주세요.'), findsOneWidget);
    backend.drinks.error = null;
    await tapKey(tester, 'error-retry');
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('저장 실패는 SnackBar로 알리고 화면을 유지한다', (tester) async {
    await pumpTestApp(tester, backend);
    backend.drinks.error = const ApiException(statusCode: 500, code: 'INTERNAL_ERROR', message: '');

    await tapKey(tester, 'quick-0');

    expect(find.text('일시적인 오류가 발생했어요. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
  });
}
