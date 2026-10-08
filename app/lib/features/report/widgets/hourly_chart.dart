import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/categories.dart';
import '../report_aggregate.dart';

class HourlyChart extends StatelessWidget {
  const HourlyChart({super.key, required this.bars});

  final List<HourBar> bars;

  @override
  Widget build(BuildContext context) {
    final byHour = {for (final bar in bars) bar.hour: bar};
    final maxAmount = bars.fold(0, (m, b) => b.amountMl > m ? b.amountMl : m);
    return SizedBox(
      height: 160,
      child: BarChart(BarChartData(
        maxY: maxAmount == 0 ? 100 : maxAmount * 1.2,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) => value % 6 == 0
                  ? Text('${value.toInt()}시', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        barGroups: [
          for (var hour = 0; hour < 24; hour++)
            BarChartGroupData(x: hour, barRods: [
              BarChartRodData(
                toY: (byHour[hour]?.amountMl ?? 0).toDouble(),
                width: 8,
                color: DrinkCategory.byId(byHour[hour]?.categoryId ?? 'water').barColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ]),
        ],
      )),
    );
  }
}
