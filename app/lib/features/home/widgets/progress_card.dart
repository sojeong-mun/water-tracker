import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/models/summary.dart';
import '../../../shared/format.dart';

class ProgressCard extends StatelessWidget {
  const ProgressCard({super.key, required this.summary});

  final Summary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final percent = (summary.progress * 100).round();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          SizedBox(
            width: 160,
            height: 160,
            child: Stack(fit: StackFit.expand, children: [
              CircularProgressIndicator(
                value: summary.progress.clamp(0.0, 1.0),
                strokeWidth: 14,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.accentPale,
              ),
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$percent%',
                      style: textTheme.headlineMedium?.copyWith(color: AppColors.accent, fontWeight: FontWeight.w700)),
                  Text('${formatMl(summary.totalEffectiveMl)} / ${formatMl(summary.dailyGoalMl)}',
                      style: textTheme.bodySmall),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, children: [
            Chip(
              avatar: const Icon(Icons.local_fire_department, size: 18),
              label: Text('연속 ${summary.streak}일'),
            ),
            Chip(
              avatar: const Icon(Icons.flag_outlined, size: 18),
              label: Text('목표 ${formatMl(summary.dailyGoalMl)}'),
            ),
          ]),
        ]),
      ),
    );
  }
}
