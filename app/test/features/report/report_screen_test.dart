import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openReport(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.text('리포트'));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('기록이 없으면 빈 상태', (tester) async {
    await openReport(tester);

    expect(find.text('10월 6일 (화)'), findsOneWidget);
    expect(find.text('이 기간에는 기록이 없어요.'), findsOneWidget);
  });

  testWidgets('일간: 총량·어제 대비·카페인·물 비율', (tester) async {
    backend.drinks
      ..addLog(categoryId: 'water', amountMl: 1000, loggedAt: DateTime(2026, 10, 6, 9))
      ..addLog(categoryId: 'coffee', amountMl: 300, loggedAt: DateTime(2026, 10, 6, 13), subTypeId: 'americano')
      ..addLog(categoryId: 'water', amountMl: 1000, logDate: '2026-10-05', loggedAt: DateTime(2026, 10, 5, 9));
    await openReport(tester);

    expect(find.text('1,240ml'), findsOneWidget);
    expect(find.text('+240ml'), findsOneWidget);
    expect(find.text('126mg'), findsOneWidget);
    expect(find.text('물 81%'), findsOneWidget);
    expect(find.text('2회'), findsOneWidget);
  });

  testWidgets('주간: 하루 평균·목표 달성일·전주 대비', (tester) async {
    backend.drinks
      ..addLog(categoryId: 'water', amountMl: 2100, logDate: '2026-10-05', loggedAt: DateTime(2026, 10, 5, 9))
      ..addLog(categoryId: 'water', amountMl: 700, logDate: '2026-10-06', loggedAt: DateTime(2026, 10, 6, 9))
      ..addLog(categoryId: 'water', amountMl: 2500, logDate: '2026-09-30', loggedAt: DateTime(2026, 9, 30, 9));
    await openReport(tester);

    await tapKey(tester, 'report-week');

    expect(find.text('10월 5일 – 10월 11일'), findsOneWidget);
    expect(find.text('400ml'), findsOneWidget);
    expect(find.text('1/7일'), findsOneWidget);
    expect(find.text('+300ml (12%)'), findsOneWidget);
  });

  testWidgets('날짜 이동: 오늘은 다음으로 못 가고 이전으로 간다', (tester) async {
    await openReport(tester);

    final next = tester.widget<IconButton>(find.byKey(const Key('report-next')));
    expect(next.onPressed, isNull);

    await tapKey(tester, 'report-prev');
    expect(find.text('10월 5일 (월)'), findsOneWidget);
  });
}
