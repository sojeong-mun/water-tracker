import 'badge.dart';

class DrinkLog {
  const DrinkLog({
    required this.id,
    required this.categoryId,
    required this.amountMl,
    required this.effectiveMl,
    required this.loggedAt,
    required this.logDate,
    this.subTypeId,
    this.subTypeLabel,
  });

  factory DrinkLog.fromJson(Map<String, dynamic> json) => DrinkLog(
        id: json['id'] as String,
        categoryId: json['categoryId'] as String,
        amountMl: json['amountMl'] as int,
        effectiveMl: json['effectiveMl'] as int,
        loggedAt: DateTime.parse(json['loggedAt'] as String),
        logDate: json['logDate'] as String,
        subTypeId: json['subTypeId'] as String?,
        subTypeLabel: json['subTypeLabel'] as String?,
      );

  final String id;
  final String categoryId;
  final int amountMl;
  final int effectiveMl;

  /// 서버가 보낸 UTC 시각. 화면에 쓸 때 toLocal()한다.
  final DateTime loggedAt;

  /// 서버가 KST로 계산한 'yyyy-MM-dd'.
  final String logDate;
  final String? subTypeId;
  final String? subTypeLabel;
}

/// 생성·수정 공용. 수정도 전체 필드를 보내며 loggedAt이 null이면 서버가 기존 시각을 유지한다.
class DrinkLogInput {
  const DrinkLogInput({
    required this.categoryId,
    required this.amountMl,
    this.loggedAt,
    this.subTypeId,
    this.subTypeLabel,
  });

  final String categoryId;
  final int amountMl;
  final DateTime? loggedAt;
  final String? subTypeId;
  final String? subTypeLabel;

  Map<String, dynamic> toJson() => {
        'categoryId': categoryId,
        'amountMl': amountMl,
        if (loggedAt != null) 'loggedAt': loggedAt!.toUtc().toIso8601String(),
        'subTypeId': subTypeId,
        'subTypeLabel': subTypeLabel,
      };
}

class DrinkLogChange {
  const DrinkLogChange({required this.log, required this.streak, required this.newBadges});

  factory DrinkLogChange.fromJson(Map<String, dynamic> json) => DrinkLogChange(
        log: DrinkLog.fromJson(json['log'] as Map<String, dynamic>),
        streak: json['streak'] as int,
        newBadges: (json['newBadges'] as List<dynamic>)
            .map((b) => UserBadge.fromJson(b as Map<String, dynamic>))
            .toList(),
      );

  final DrinkLog log;
  final int streak;
  final List<UserBadge> newBadges;
}
