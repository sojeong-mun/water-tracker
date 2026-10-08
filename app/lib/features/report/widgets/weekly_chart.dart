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
      height: 200,
      child: BarChart(BarChartData(
        maxY: maxAmount * 1.15,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(y: goalMl.toDouble(), color: AppColors.secondary, strokeWidth: 1.5, dashArray: const [5, 4]),
        ]),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final bar = bars[value.toInt()];
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    bar.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: bar.isToday ? AppColors.primaryDeep : AppColors.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < bars.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: bars[i].amountMl.toDouble(),
                width: 22,
                color: bars[i].isToday ? AppColors.primaryDeep : AppColors.primary,
                borderRadius: BorderRadius.circular(11),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: maxAmount * 1.15,
                  color: AppColors.surfaceLow,
                ),
              ),
            ]),
        ],
      )),
    );
  }
}
