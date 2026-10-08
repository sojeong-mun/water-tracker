import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/categories.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/surface_card.dart';
import '../report_aggregate.dart';

/// 음료 카테고리 구성: 비율 막대 + 카테고리별 행. caffeineMg가 있으면 커피 행 아래 누적 카페인을 보인다.
class CategoryBreakdown extends StatelessWidget {
  const CategoryBreakdown({super.key, required this.slices, this.caffeineMg});

  final List<CategorySlice> slices;
  final int? caffeineMg;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold(0, (s, e) => s + e.amountMl);
    final sorted = [...slices]..sort((a, b) => b.amountMl.compareTo(a.amountMl));
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionTitle(
          '음료 카테고리 구성',
          icon: Icons.donut_large,
          trailing: Text(
            '물 ${waterPercent(slices)}%',
            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryDeep),
          ),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 12,
            child: Row(children: [
              for (final slice in sorted)
                Expanded(
                  flex: slice.amountMl,
                  child: Container(color: DrinkCategory.byId(slice.categoryId).barColor),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        for (final slice in sorted)
          _CategoryRow(
            slice: slice,
            percent: (slice.amountMl / total * 100).round(),
            caffeineMg: slice.categoryId == DrinkCategory.coffee.id ? caffeineMg : null,
          ),
        if (caffeineMg != null && !sorted.any((s) => s.categoryId == DrinkCategory.coffee.id) && caffeineMg! > 0)
          _CaffeineLine(caffeineMg: caffeineMg!),
      ]),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.slice, required this.percent, this.caffeineMg});

  final CategorySlice slice;
  final int percent;
  final int? caffeineMg;

  @override
  Widget build(BuildContext context) {
    final category = DrinkCategory.byId(slice.categoryId);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: category.tint.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.white,
            child: Icon(category.icon, size: 18, color: category.color),
          ),
          const SizedBox(width: 10),
          Text(category.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(width: 6),
          PillLabel('$percent%', color: Colors.white, background: category.barColor),
          const Spacer(),
          Text(formatMl(slice.amountMl), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: category.color)),
        ]),
        if (caffeineMg != null && caffeineMg! > 0) ...[const SizedBox(height: 8), _CaffeineLine(caffeineMg: caffeineMg!)],
      ]),
    );
  }
}

class _CaffeineLine extends StatelessWidget {
  const _CaffeineLine({required this.caffeineMg});

  final int caffeineMg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
        child: Row(children: [
          const Icon(Icons.bolt, size: 16, color: AppColors.grapefruit),
          const SizedBox(width: 6),
          const Text('누적 카페인', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const Spacer(),
          Text('${caffeineMg}mg',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.grapefruit)),
        ]),
      );
}
