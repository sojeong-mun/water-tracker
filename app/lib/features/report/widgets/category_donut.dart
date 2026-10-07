import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../shared/categories.dart';
import '../../../shared/format.dart';
import '../report_aggregate.dart';

class CategoryDonut extends StatelessWidget {
  const CategoryDonut({super.key, required this.slices});

  final List<CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold(0, (s, e) => s + e.amountMl);
    return Row(children: [
      SizedBox(
        width: 110,
        height: 110,
        child: PieChart(PieChartData(
          centerSpaceRadius: 32,
          sectionsSpace: 2,
          sections: [
            for (final slice in slices)
              PieChartSectionData(
                value: slice.amountMl.toDouble(),
                color: DrinkCategory.byId(slice.categoryId).barColor,
                radius: 18,
                showTitle: false,
              ),
          ],
        )),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final slice in slices)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: DrinkCategory.byId(slice.categoryId).barColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(DrinkCategory.byId(slice.categoryId).label)),
                Text('${formatMl(slice.amountMl)} · ${(slice.amountMl / total * 100).round()}%'),
              ]),
            ),
        ]),
      ),
    ]);
  }
}
