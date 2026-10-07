import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../report_aggregate.dart';

class WeeklyChart extends StatelessWidget {
  const WeeklyChart({super.key, required this.bars, required this.goalMl});

  final List<WeekdayBar> bars;
  final int goalMl;

  @override
  Widget build(BuildContext context) {
    final maxAmount = bars.fold(goalMl, (m, b) => b.amountMl > m ? b.amountMl : m);
    return SizedBox(
      height: 180,
      child: BarChart(BarChartData(
        maxY: maxAmount * 1.15,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(y: goalMl.toDouble(), color: AppColors.danger, strokeWidth: 1.5, dashArray: const [4, 4]),
        ]),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) => Text(bars[value.toInt()].label, style: const TextStyle(fontSize: 11)),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < bars.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: bars[i].amountMl.toDouble(),
                width: 18,
                color: bars[i].isToday ? AppColors.accent : AppColors.accent.withValues(alpha: 0.55),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ]),
        ],
      )),
    );
  }
}
