/// iOS는 예약 알림을 64개까지만 유지한다. 여유를 두고 하루 48개로 제한한다.
const maxDailyReminders = 48;

/// 시간대 전체를 예약 알림으로 등록하므로 간격을 선택지로 제한한다 (서버는 1~1440분 허용).
const reminderIntervals = [30, 60, 90, 120, 180];

const _minutesPerDay = 24 * 60;

int? parseHm(String value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value);
  if (match == null) return null;
  return int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
}

int nearestInterval(int minutes) =>
    reminderIntervals.reduce((a, b) => (b - minutes).abs() < (a - minutes).abs() ? b : a);

/// 웹 notificationService 규칙: 시작~종료 안에서만, 종료가 시작보다 이르면 자정을 넘는 구간.
List<int> reminderMinutes({required String start, required String end, required int intervalMin}) {
  final startMinute = parseHm(start);
  final endMinute = parseHm(end);
  if (startMinute == null || endMinute == null) return const [];
  final interval = intervalMin < 1 ? 1 : intervalMin;
  final span = startMinute <= endMinute ? endMinute - startMinute : _minutesPerDay - startMinute + endMinute;
  return [
    for (var offset = 0; offset <= span; offset += interval) (startMinute + offset) % _minutesPerDay,
  ].take(maxDailyReminders).toList();
}
