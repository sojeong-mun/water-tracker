import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/widgets/surface_card.dart';

/// delta 부호로 값 색을 정한다. positiveIsGood=false면(예: 카페인) 증가를 빨간색으로 보인다.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.delta,
    this.positiveIsGood = true,
    this.caption,
  });

  final String label;
  final String value;
  final IconData icon;
  final int? delta;
  final bool positiveIsGood;
  final Widget? caption;

  @override
  Widget build(BuildContext context) {
    var color = AppColors.text;
    if (delta != null && delta != 0) {
      final good = (delta! > 0) == positiveIsGood;
      color = good ? AppColors.primaryDeep : AppColors.grapefruit;
    }
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 18, color: AppColors.primaryDeep),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.5),
          ),
        ),
        if (caption != null) ...[const SizedBox(height: 6), caption!],
      ]),
    );
  }
}

String signedMl(int value, String Function(int) format) => value > 0 ? '+${format(value)}' : format(value);
