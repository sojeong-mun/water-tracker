String _two(int v) => v.toString().padLeft(2, '0');

String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

DateTime parseYmd(String value) {
  final parts = value.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Duration 대신 일 단위 생성자를 써서 서머타임 지역에서도 날짜가 밀리지 않게 한다.
DateTime addDays(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

DateTime mondayOf(DateTime d) => addDays(dateOnly(d), -(d.weekday - DateTime.monday));
