import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/features/home/home_screen.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  // 테스트 화면(800×600)에서는 아래쪽 항목을 ListView가 아직 만들지 않았을 수 있다
  Future<void> reveal(WidgetTester tester, Finder finder, {bool up = false}) async {
    final list = find.descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(finder, up ? -200 : 200, scrollable: list);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await reveal(tester, find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('오늘 달성률·연속일·기록 목록을 보여준다', (tester) async {
    backend.drinks
      ..streak = 3
      ..addLog(categoryId: 'water', amountMl: 1240);
    await pumpTestApp(tester, backend);

    expect(find.text('62%'), findsOneWidget);
    expect(find.text('1,240'), findsOneWidget);
    expect(find.text('일일 목표 2,000ml'), findsOneWidget);
    expect(find.text('760ml 남음'), findsOneWidget);
    expect(find.text('연속 3일'), findsOneWidget);
    await reveal(tester, find.text('+1,240ml'));
    expect(find.text('+1,240ml'), findsOneWidget);
    expect(find.text('총 1회 기록'), findsOneWidget);
  });

  testWidgets('기록이 없으면 빈 상태 안내', (tester) async {
    await pumpTestApp(tester, backend);
    await reveal(tester, find.text('아직 기록이 없어요. 빠른 기록으로 한 잔 남겨 보세요.'));

    expect(find.text('아직 기록이 없어요. 빠른 기록으로 한 잔 남겨 보세요.'), findsOneWidget);
  });

  testWidgets('물 빠른 기록은 고른 양으로 바로 저장한다', (tester) async {
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-amount-500');
    await tapKey(tester, 'quick-minus');
    await tapKey(tester, 'quick-submit');

    expect(backend.drinkLogs.inputs.single.categoryId, 'water');
    expect(backend.drinkLogs.inputs.single.amountMl, 450);
    expect(backend.drinkLogs.inputs.single.loggedAt, isNull);
    await reveal(tester, find.text('+450ml'));
    expect(find.text('+450ml'), findsOneWidget);
  });

  testWidgets('커피 빠른 기록은 세부 선택 시트를 연다', (tester) async {
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-cat-coffee');
    await tapKey(tester, 'quick-amount-240');
    await tapKey(tester, 'quick-submit');
    await tapKey(tester, 'entry-subtype-americano');
    await tapKey(tester, 'entry-save');

    final input = backend.drinkLogs.inputs.single;
    expect(input.categoryId, 'coffee');
    expect(input.amountMl, 240);
    expect(input.subTypeLabel, '아메리카노');
    await reveal(tester, find.text('+240ml'));
    expect(find.text('아메리카노'), findsOneWidget);
    expect(find.text('+240ml'), findsOneWidget);
  });

  testWidgets('카페인 손실 카드에서 권장량만큼 물을 보충하면 카드가 사라진다', (tester) async {
    backend.drinks.addLog(
      categoryId: 'coffee',
      amountMl: 300,
      subTypeId: 'americano',
      subTypeLabel: '아메리카노',
      loggedAt: DateTime.utc(2026, 10, 6, 1),
    );
    await pumpTestApp(tester, backend);
    await reveal(tester, find.byKey(const Key('caffeine-refill')));

    expect(find.byKey(const Key('caffeine-alert')), findsOneWidget);
    expect(find.text('126mg / 1잔'), findsOneWidget);
    expect(find.text('+151ml 바로 보충하기'), findsOneWidget);

    await tapKey(tester, 'caffeine-refill');

    expect(backend.drinkLogs.inputs.single.categoryId, 'water');
    expect(backend.drinkLogs.inputs.single.amountMl, 151);
    await reveal(tester, find.text('일일 목표 2,000ml'), up: true);
    expect(find.byKey(const Key('caffeine-alert')), findsNothing);
  });

  testWidgets('목표를 넘기면 축하 다이얼로그', (tester) async {
    backend.drinks.addLog(categoryId: 'water', amountMl: 1900);
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-submit');

    expect(find.text('2,000ml 다 채웠어요 🎉'), findsOneWidget);
    await tester.tap(find.text('좋아요'));
    await tester.pumpAndSettle();
    expect(find.text('2,000ml 다 채웠어요 🎉'), findsNothing);
  });

  testWidgets('새 배지를 얻으면 배지 다이얼로그', (tester) async {
    backend.drinks.nextNewBadges = [sampleBadge('first_log', 1, '이제 마셔야지', achieved: true)];
    await pumpTestApp(tester, backend);

    await tapKey(tester, 'quick-submit');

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

    expect(find.text('+500ml'), findsNothing);
  });

  testWidgets('첫 로딩 실패 시 다시 시도', (tester) async {
    backend.drinks.error = const NetworkException();
    await pumpTestApp(tester, backend);

    expect(find.text('서버에 연결할 수 없어요. 인터넷 연결을 확인하고 다시 시도해 주세요.'), findsOneWidget);
    backend.drinks.error = null;
    await tester.tap(find.byKey(const Key('error-retry')));
    await tester.pumpAndSettle();
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('저장 실패는 SnackBar로 알리고 화면을 유지한다', (tester) async {
    await pumpTestApp(tester, backend);
    backend.drinks.error = const ApiException(statusCode: 500, code: 'INTERNAL_ERROR', message: '');

    await tapKey(tester, 'quick-submit');

    expect(find.text('일시적인 오류가 발생했어요. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
    await reveal(tester, find.text('0%'), up: true);
    expect(find.text('0%'), findsOneWidget);
  });
}
