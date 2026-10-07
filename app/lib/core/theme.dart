import 'package:flutter/material.dart';

/// 웹 src/styles/tokens.css 값.
abstract final class AppColors {
  static const accent = Color(0xFF334EAC);
  static const accentTint = Color(0xFFE9F1FF);
  static const accentPale = Color(0xFFD0E3FF);
  static const text = Color(0xFF222830);
  static const textSecondary = Color(0xFF5A6472);
  static const textMuted = Color(0xFF6B7583);
  static const success = Color(0xFF3F7A63);
  static const successTint = Color(0xFFEDF7F1);
  static const danger = Color(0xFF9E5347);
  static const dangerTint = Color(0xFFFBF0EC);
  static const neutralTint = Color(0xFFF0F0EF);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    primary: AppColors.accent,
    error: AppColors.danger,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
  );
}
