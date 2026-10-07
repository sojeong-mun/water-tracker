import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/group.dart';

import '../../support/group_fakes.dart';
import '../../support/test_app.dart';

RankingEntry _entry(String id, String nickname, int rank, int days, int avg, {bool me = false}) =>
    RankingEntry(userId: id, nickname: nickname, rank: rank, achievedDays: days, avgRatePercent: avg, me: me);

void main() {
  late TestBackend backend;

  setUp(() {
    backend = TestBackend(loggedIn: true);
    backend.groups.put(sampleGroupDetail());
    backend.groups.rankings['g-1:this'] = Ranking(weekStart: '2026-10-05', weekEnd: '2026-10-11', entries: [
      _entry('u-1', '가', 1, 2, 100),
      _entry('u-me', '물요정', 1, 2, 100, me: true),
      _entry('u-3', '다', 3, 0, 10),
    ]);
    backend.groups.rankings['g-1:last'] = Ranking(weekStart: '2026-09-28', weekEnd: '2026-10-04', entries: [
      _entry('u-3', '다', 1, 7, 100),
    ]);
  });

  Future<void> openRanking(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('랭킹'));
    await tester.pumpAndSettle();
  }

  testWidgets('동점은 같은 순위로 보여 준다', (tester) async {
    await openRanking(tester);

    expect(find.text('10월 5일 – 10월 11일'), findsOneWidget);
    expect(find.text('1위'), findsNWidgets(2));
    expect(find.text('3위'), findsOneWidget);
    expect(find.text('물요정 (나)'), findsOneWidget);
    expect(find.text('2일 달성 · 평균 100%'), findsNWidgets(2));
  });

  testWidgets('지난 주로 바꾸면 지난 주 랭킹을 부른다', (tester) async {
    await openRanking(tester);

    await tester.tap(find.byKey(const Key('ranking-last')));
    await tester.pumpAndSettle();

    expect(backend.groups.calls, contains('ranking:g-1:last'));
    expect(find.text('9월 28일 – 10월 4일'), findsOneWidget);
    expect(find.text('7일 달성 · 평균 100%'), findsOneWidget);
  });
}
