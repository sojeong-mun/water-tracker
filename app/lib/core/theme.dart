import 'package:flutter/material.dart';

/// Stitch 시안 "Hydration & Summer Beverage" 디자인 토큰.
abstract final class AppColors {
  static const primary = Color(0xFF17A1CF);
  static const primaryDeep = Color(0xFF006686);
  static const primaryLight = Color(0xFF6ED2FF);
  static const primaryTint = Color(0xFFE3F4FA);
  static const secondary = Color(0xFF81BAC2);
  static const secondaryDeep = Color(0xFF2C676E);
  static const secondaryTint = Color(0xFFE6F3F5);
  static const peach = Color(0xFFE2837D);
  static const peachDeep = Color(0xFF964642);
  static const rose = Color(0xFFFADADA);
  static const roseTint = Color(0xFFFDEDEC);
  static const grapefruit = Color(0xFFDD4350);
  static const background = Color(0xFFF8F9FA);
  static const surface = Colors.white;
  static const surfaceLow = Color(0xFFF3F4F5);
  static const surfaceContainer = Color(0xFFEDEEEF);
  static const outline = Color(0xFFBDC8CF);
  static const text = Color(0xFF0F2E3D);
  static const textSecondary = Color(0xFF4A6B79);
  static const textMuted = Color(0xFF6E797F);

  static const success = Color(0xFF2C8A6E);
  static const successTint = Color(0xFFE5F4EE);
  static const danger = grapefruit;
  static const dangerTint = roseTint;
  static const neutralTint = surfaceContainer;

  static const accent = primary;
  static const accentTint = primaryTint;
  static const accentPale = Color(0xFFCDEBF6);
}

abstract final class AppShadows {
  static const card = [BoxShadow(color: Color(0x1417A1CF), blurRadius: 24, spreadRadius: -4, offset: Offset(0, 8))];
  static const raised = [
    BoxShadow(color: Color(0x0A0F2E3D), blurRadius: 6, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x2E17A1CF), blurRadius: 32, spreadRadius: -6, offset: Offset(0, 12)),
  ];
}

abstract final class AppRadius {
  static const card = 28.0;
  static const inner = 16.0;
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.secondaryDeep,
    tertiary: AppColors.peachDeep,
    error: AppColors.grapefruit,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.textMuted,
    outlineVariant: AppColors.outline,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final text = base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text);
  const pill = StadiumBorder();

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.6),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      bodySmall: text.bodySmall?.copyWith(color: AppColors.textSecondary),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.text,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text, letterSpacing: -0.3),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: AppColors.primary.withValues(alpha: 0.18),
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primaryTint,
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? AppColors.primaryDeep : AppColors.textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: states.contains(WidgetState.selected) ? AppColors.primaryDeep : AppColors.textMuted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: pill,
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: pill,
        minimumSize: const Size(64, 48),
        side: const BorderSide(color: AppColors.outline),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primaryDeep, shape: pill),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      shape: StadiumBorder(),
    ),
    chipTheme: ChipThemeData(
      shape: pill,
      side: BorderSide(color: AppColors.secondary.withValues(alpha: 0.3)),
      backgroundColor: AppColors.surface,
      labelStyle: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.surfaceLow,
        selectedBackgroundColor: AppColors.primary,
        selectedForegroundColor: Colors.white,
        foregroundColor: AppColors.textSecondary,
        side: BorderSide.none,
        shape: pill,
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.primary : AppColors.surfaceContainer,
      ),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 12,
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: AppColors.secondary.withValues(alpha: 0.2),
      thumbColor: AppColors.primary,
      overlayColor: AppColors.primary.withValues(alpha: 0.12),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.surfaceContainer,
      circularTrackColor: AppColors.surfaceContainer,
    ),
    listTileTheme: const ListTileThemeData(iconColor: AppColors.textSecondary),
    dividerTheme: const DividerThemeData(color: AppColors.surfaceContainer, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.inner)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.inner),
        borderSide: BorderSide(color: AppColors.secondary.withValues(alpha: 0.35)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.inner),
        borderSide: BorderSide(color: AppColors.secondary.withValues(alpha: 0.35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.inner),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
    ),
  );
}
