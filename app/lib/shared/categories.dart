import 'package:flutter/material.dart';

/// 웹 src/constants/categories.ts + tokens.css 카테고리 색.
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
    color: Color(0xFF334EAC), barColor: Color(0xFF334EAC), tint: Color(0xFFE9F1FF),
    icon: Icons.water_drop,
  );
  static const coffee = DrinkCategory(
    id: 'coffee', label: '커피', factor: 0.8,
    color: Color(0xFF8A6F4E), barColor: Color(0xFFC4A484), tint: Color(0xFFFAF3EA),
    icon: Icons.coffee,
  );
  static const tea = DrinkCategory(
    id: 'tea', label: '차', factor: 0.9,
    color: Color(0xFF3F7A63), barColor: Color(0xFF7FBFA3), tint: Color(0xFFEDF7F1),
    icon: Icons.emoji_food_beverage,
  );
  static const drink = DrinkCategory(
    id: 'drink', label: '음료', factor: 0.9,
    color: Color(0xFFC99A10), barColor: Color(0xFFDFAD14), tint: Color(0xFFFFFAE5),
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

class QuickAdd {
  const QuickAdd(this.categoryId, this.label, this.amountMl);
  final String categoryId;
  final String label;
  final int amountMl;
}

/// 웹 QuickAddGrid와 같은 구성.
const quickAdds = [
  QuickAdd('water', '물 200', 200),
  QuickAdd('water', '물 500', 500),
  QuickAdd('coffee', '커피', 200),
  QuickAdd('tea', '차', 200),
  QuickAdd('drink', '음료', 200),
];
