import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/data_providers.dart';
import '../../data/models/drink_log.dart';
import '../../data/repositories/drink_log_repository.dart';
import '../../shared/dates.dart';
import 'report_aggregate.dart';

enum ReportPeriod { day, week }

class ReportQuery {
  ReportQuery(this.period, DateTime anchor) : anchor = dateOnly(anchor);

  final ReportPeriod period;
  final DateTime anchor;

  @override
  bool operator ==(Object other) => other is ReportQuery && other.period == period && other.anchor == anchor;

  @override
  int get hashCode => Object.hash(period, anchor);
}

class ReportData {
  const ReportData({required this.current, required this.previous, required this.goalMl, required this.start});

  final List<DrinkLog> current;
  final List<DrinkLog> previous;
  final int goalMl;

  /// 일간이면 그날, 주간이면 그 주 월요일.
  final DateTime start;
}

/// 비교 기간까지 한 번에 받는다 (일간 2일, 주간 14일 — 서버 범위 제한 62일 이내).
final reportProvider = FutureProvider.autoDispose.family<ReportData, ReportQuery>((ref, query) async {
  final repo = ref.watch(drinkLogRepositoryProvider);
  final goalMl = (await ref.watch(profileProvider.future)).dailyGoalMl;

  if (query.period == ReportPeriod.day) {
    final day = query.anchor;
    final previousDay = addDays(day, -1);
    final logs = await repo.byRange(ymd(previousDay), ymd(day));
    return ReportData(
      current: logsOn(logs, ymd(day)),
      previous: logsOn(logs, ymd(previousDay)),
      goalMl: goalMl,
      start: day,
    );
  }

  final monday = mondayOf(query.anchor);
  final previousMonday = addDays(monday, -7);
  final logs = await repo.byRange(ymd(previousMonday), ymd(addDays(monday, 6)));
  return ReportData(
    current: logsBetween(logs, ymd(monday), ymd(addDays(monday, 6))),
    previous: logsBetween(logs, ymd(previousMonday), ymd(addDays(monday, -1))),
    goalMl: goalMl,
    start: monday,
  );
});
