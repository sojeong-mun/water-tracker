class Summary {
  const Summary({
    required this.date,
    required this.totalEffectiveMl,
    required this.dailyGoalMl,
    required this.streak,
  });

  factory Summary.fromJson(Map<String, dynamic> json) => Summary(
        date: json['date'] as String,
        totalEffectiveMl: (json['totalEffectiveMl'] as num).toInt(),
        dailyGoalMl: json['dailyGoalMl'] as int,
        streak: json['streak'] as int,
      );

  /// 서버 기준(KST) 날짜 'yyyy-MM-dd'.
  final String date;
  final int totalEffectiveMl;
  final int dailyGoalMl;
  final int streak;

  double get progress => dailyGoalMl <= 0 ? 0 : totalEffectiveMl / dailyGoalMl;
}
