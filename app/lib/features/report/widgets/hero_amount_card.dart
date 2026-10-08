import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/surface_card.dart';

/// 리포트 상단 대표 수치 카드: 큰 섭취량 + 목표 대비 진행 바 + 달성도 링.
class HeroAmountCard extends StatelessWidget {
  const HeroAmountCard({
    super.key,
    required this.label,
    required this.amountMl,
    required this.goalMl,
    this.unitSuffix,
  });

  final String label;
  final int amountMl;
  final int goalMl;
  final String? unitSuffix;

  @override
  Widget build(BuildContext context) {
    final ratio = goalMl <= 0 ? 0.0 : amountMl / goalMl;
    final percent = (ratio * 100).round();
    return SurfaceCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, Color(0xFFEAF7FC)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.water_drop_outlined, size: 18, color: AppColors.primaryDeep),
                const SizedBox(width: 6),
                Text(label,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ]),
              const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Text.rich(TextSpan(children: [
                  TextSpan(
                    text: formatNumber(amountMl),
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDeep,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const TextSpan(
                    text: 'ml',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primaryDeep),
                  ),
                ])),
                if (unitSuffix != null)
                  Text(' $unitSuffix',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('일일 목표 ${formatMl(goalMl)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                PillLabel('목표 $percent% 달성'),
              ]),
            ]),
          ),
          const SizedBox(width: 12),
          _Ring(ratio: ratio, percent: percent),
        ]),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 10,
            backgroundColor: AppColors.primaryTint,
          ),
        ),
      ]),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.ratio, required this.percent});

  final double ratio;
  final int percent;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 84,
        child: Stack(fit: StackFit.expand, children: [
          CircularProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            strokeWidth: 9,
            strokeCap: StrokeCap.round,
            backgroundColor: AppColors.primaryTint,
          ),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$percent%',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primaryDeep)),
              const Text('달성도', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ]),
          ),
        ]),
      );
}
