import 'package:flutter/material.dart';

/// 웹 src/constants/categories.ts 구성. 색은 앱 리디자인(Stitch 시안) 팔레트.
class DrinkCategory {
  const DrinkCategory({
    required this.id,
    required this.label,
    required this.factor,
    required this.color,
    required this.barColor,
    required this.tint,
    required this.icon,
  });

  final String id;
  final String label;
  final double factor;
  final Color color;
  final Color barColor;
  final Color tint;
  final IconData icon;

  static const water = DrinkCategory(
    id: 'water', label: '물', factor: 1.0,
    color: Color(0xFF006686), barColor: Color(0xFF17A1CF), tint: Color(0xFFE3F4FA),
    icon: Icons.water_drop,
  );
  static const coffee = DrinkCategory(
    id: 'coffee', label: '커피', factor: 0.8,
    color: Color(0xFF964642), barColor: Color(0xFFE2837D), tint: Color(0xFFFDEDEC),
    icon: Icons.coffee,
  );
  static const tea = DrinkCategory(
    id: 'tea', label: '차', factor: 0.9,
    color: Color(0xFF2C676E), barColor: Color(0xFF81BAC2), tint: Color(0xFFE6F3F5),
    icon: Icons.emoji_food_beverage,
  );
  static const drink = DrinkCategory(
    id: 'drink', label: '음료', factor: 0.9,
    color: Color(0xFF00749A), barColor: Color(0xFF6ED2FF), tint: Color(0xFFE6F7FF),
    icon: Icons.local_drink,
  );

  static const all = [water, coffee, tea, drink];
  static const maxAmountMl = 5000;

  static DrinkCategory byId(String id) => all.firstWhere((c) => c.id == id, orElse: () => water);

  @override
  bool operator ==(Object other) => identical(this, other) || other is DrinkCategory && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
