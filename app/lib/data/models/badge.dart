class UserBadge {
  const UserBadge({
    required this.id,
    required this.label,
    required this.description,
    required this.conditionType,
    required this.conditionValue,
    required this.achieved,
    required this.achievedAt,
    required this.sortOrder,
  });

  factory UserBadge.fromJson(Map<String, dynamic> json) => UserBadge(
        id: json['id'] as String,
        label: json['label'] as String,
        description: json['description'] as String,
        conditionType: json['conditionType'] as String,
        conditionValue: json['conditionValue'] as int,
        achieved: json['achieved'] as bool,
        achievedAt: json['achievedAt'] == null ? null : DateTime.parse(json['achievedAt'] as String),
        sortOrder: json['sortOrder'] as int,
      );

  final String id;
  final String label;
  final String description;
  final String conditionType;
  final int conditionValue;
  final bool achieved;
  final DateTime? achievedAt;
  final int sortOrder;
}
