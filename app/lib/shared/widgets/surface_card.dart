import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// 시안의 흰색 둥근 카드(28px, 물빛 그림자).
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = AppColors.surface,
    this.gradient,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Gradient? gradient;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          gradient: gradient,
          border: border,
          borderRadius: BorderRadius.circular(AppRadius.card),
          boxShadow: AppShadows.card,
        ),
        // 카드 배경 위에서 ListTile·InkWell 물결 효과가 보이도록 투명 Material을 둔다.
        child: Material(type: MaterialType.transparency, child: child),
      );
}

/// 카드 안 섹션 제목. 선택적으로 오른쪽 보조 텍스트.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.icon, this.trailing});

  final String title;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(children: [
        if (icon != null) ...[Icon(icon, size: 20, color: AppColors.primaryDeep), const SizedBox(width: 8)],
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        ),
        ?trailing,
      ]);
}

/// 작은 알약형 라벨(배지·태그).
class PillLabel extends StatelessWidget {
  const PillLabel(this.text, {super.key, this.color = AppColors.primaryDeep, this.background = AppColors.primaryTint, this.icon});

  final String text;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.2)),
        ]),
      );
}
