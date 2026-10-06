class Profile {
  const Profile({
    required this.nickname,
    required this.weightKg,
    required this.gender,
    required this.wakeTime,
    required this.sleepTime,
    required this.dailyGoalMl,
    required this.goalIsManual,
    required this.notiEnabled,
    required this.notiStart,
    required this.notiEnd,
    required this.notiIntervalMin,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        nickname: json['nickname'] as String,
        weightKg: (json['weightKg'] as num).toDouble(),
        gender: json['gender'] as String,
        wakeTime: json['wakeTime'] as String,
        sleepTime: json['sleepTime'] as String,
        dailyGoalMl: json['dailyGoalMl'] as int,
        goalIsManual: json['goalIsManual'] as bool,
        notiEnabled: json['notiEnabled'] as bool,
        notiStart: json['notiStart'] as String,
        notiEnd: json['notiEnd'] as String,
        notiIntervalMin: json['notiIntervalMin'] as int,
      );

  final String nickname;
  final double weightKg;
  final String gender;
  final String wakeTime;
  final String sleepTime;
  final int dailyGoalMl;
  final bool goalIsManual;
  final bool notiEnabled;
  final String notiStart;
  final String notiEnd;
  final int notiIntervalMin;

  Profile copyWith({
    String? nickname,
    double? weightKg,
    String? wakeTime,
    String? sleepTime,
    int? dailyGoalMl,
    bool? goalIsManual,
    bool? notiEnabled,
    String? notiStart,
    String? notiEnd,
    int? notiIntervalMin,
  }) =>
      Profile(
        nickname: nickname ?? this.nickname,
        weightKg: weightKg ?? this.weightKg,
        gender: gender,
        wakeTime: wakeTime ?? this.wakeTime,
        sleepTime: sleepTime ?? this.sleepTime,
        dailyGoalMl: dailyGoalMl ?? this.dailyGoalMl,
        goalIsManual: goalIsManual ?? this.goalIsManual,
        notiEnabled: notiEnabled ?? this.notiEnabled,
        notiStart: notiStart ?? this.notiStart,
        notiEnd: notiEnd ?? this.notiEnd,
        notiIntervalMin: notiIntervalMin ?? this.notiIntervalMin,
      );
}

class ProfileUpdate {
  const ProfileUpdate({
    this.nickname,
    this.weightKg,
    this.wakeTime,
    this.sleepTime,
    this.dailyGoalMl,
    this.goalIsManual,
    this.notiEnabled,
    this.notiStart,
    this.notiEnd,
    this.notiIntervalMin,
  });

  final String? nickname;
  final double? weightKg;
  final String? wakeTime;
  final String? sleepTime;
  final int? dailyGoalMl;
  final bool? goalIsManual;
  final bool? notiEnabled;
  final String? notiStart;
  final String? notiEnd;
  final int? notiIntervalMin;

  Map<String, dynamic> toJson() => {
        if (nickname != null) 'nickname': nickname,
        if (weightKg != null) 'weightKg': weightKg,
        if (wakeTime != null) 'wakeTime': wakeTime,
        if (sleepTime != null) 'sleepTime': sleepTime,
        if (dailyGoalMl != null) 'dailyGoalMl': dailyGoalMl,
        if (goalIsManual != null) 'goalIsManual': goalIsManual,
        if (notiEnabled != null) 'notiEnabled': notiEnabled,
        if (notiStart != null) 'notiStart': notiStart,
        if (notiEnd != null) 'notiEnd': notiEnd,
        if (notiIntervalMin != null) 'notiIntervalMin': notiIntervalMin,
      };
}
