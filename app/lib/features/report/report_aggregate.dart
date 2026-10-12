import '../../data/models/drink_log.dart';
import '../../shared/categories.dart';
import '../../shared/dates.dart';
import '../../shared/subtypes.dart';

class HourBar {
  const HourBar(this.hour, this.amountMl, this.categoryId);

  final int hour;
  final int amountMl;

  /// 그 시간대에 가장 많이 마신 카테고리. 막대 색에 쓴다.
  final String categoryId;
}

class WeekdayBar {
  const WeekdayBar(this.label, this.date, this.amountMl, this.isToday);

  final String label;
  final String date;
  final int amountMl;
  final bool isToday;
}

class CategorySlice {
  const CategorySlice(this.categoryId, this.amountMl);

  final String categoryId;
  final int amountMl;
}

class WeeklyStats {
  const WeeklyStats({required this.dailyAverage, required this.goalDays, required this.maxAmount});

  final int dailyAverage;
  final int goalDays;
  final int maxAmount;
}

const _weekdayLabels = ['월', '화', '수', '목', '금', '토', '일'];

List<DrinkLog> logsOn(List<DrinkLog> logs, String date) => logs.where((l) => l.logDate == date).toList();

List<DrinkLog> logsBetween(List<DrinkLog> logs, String from, String to) =>
    logs.where((l) => l.logDate.compareTo(from) >= 0 && l.logDate.compareTo(to) <= 0).toList();

int totalMl(List<DrinkLog> logs) => logs.fold(0, (sum, l) => sum + l.effectiveMl);

List<HourBar> aggregateByHour(List<DrinkLog> logs) {
  final byHour = <int, Map<String, int>>{};
  for (final log in logs) {
    final categories = byHour.putIfAbsent(log.loggedAt.toLocal().hour, () => {});
    categories[log.categoryId] = (categories[log.categoryId] ?? 0) + log.effectiveMl;
  }
  final hours = byHour.keys.toList()..sort();
  return [
    for (final hour in hours)
      () {
        final categories = byHour[hour]!;
        final top = categories.entries.reduce((a, b) => b.value > a.value ? b : a);
        return HourBar(hour, categories.values.fold(0, (s, v) => s + v), top.key);
      }(),
  ];
}

List<WeekdayBar> aggregateByWeekday(List<DrinkLog> logs, DateTime monday, DateTime today) {
  final todayStr = ymd(today);
  return [
    for (var i = 0; i < 7; i++)
      () {
        final date = ymd(addDays(monday, i));
        return WeekdayBar(_weekdayLabels[i], date, totalMl(logsOn(logs, date)), date == todayStr);
      }(),
  ];
}

List<CategorySlice> aggregateByCategory(List<DrinkLog> logs) => [
      for (final category in DrinkCategory.all)
        CategorySlice(category.id, totalMl(logs.where((l) => l.categoryId == category.id).toList())),
    ].where((s) => s.amountMl > 0).toList();

int waterPercent(List<CategorySlice> slices) {
  final total = slices.fold(0, (sum, s) => sum + s.amountMl);
  if (total == 0) return 0;
  final water = slices.where((s) => s.categoryId == DrinkCategory.water.id).fold(0, (sum, s) => sum + s.amountMl);
  return (water / total * 100).round();
}

int caffeineMg(List<DrinkLog> logs) =>
    logs.fold(0, (sum, l) => sum + calcCaffeineMg(l.subTypeId, l.categoryId, l.amountMl));

/// 웹 Report.tsx calcAvgInterval: 기록 사이 평균 간격. 2건 미만이면 '-'.
String averageInterval(List<DrinkLog> logs) {
  if (logs.length < 2) return '-';
  final times = logs.map((l) => l.loggedAt.millisecondsSinceEpoch).toList()..sort();
  var gap = 0;
  for (var i = 1; i < times.length; i++) {
    gap += times[i] - times[i - 1];
  }
  return formatAverageInterval(gap / (times.length - 1));
}

/// 분 단위로 먼저 반올림해야 59분 30초 이상이 '60분'이 되지 않는다. 웹 formatAvgInterval과 같은 규칙.
String formatAverageInterval(double averageMs) {
  final totalMinutes = (averageMs / 60000).round();
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '$minutes분';
  if (minutes == 0) return '$hours시간';
  return '$hours시간 $minutes분';
}

int? peakHour(List<DrinkLog> logs) {
  final bars = aggregateByHour(logs);
  if (bars.isEmpty) return null;
  return bars.reduce((a, b) => b.amountMl > a.amountMl ? b : a).hour;
}

WeeklyStats weeklyStats(List<WeekdayBar> bars, int goalMl) {
  final amounts = bars.map((b) => b.amountMl).toList();
  return WeeklyStats(
    dailyAverage: (amounts.fold(0, (s, v) => s + v) / 7).round(),
    goalDays: amounts.where((a) => a >= goalMl).length,
    maxAmount: amounts.fold(0, (m, v) => v > m ? v : m),
  );
}

int? deltaPercent(int current, int previous) =>
    previous > 0 ? ((current - previous).abs() / previous * 100).round() : null;
