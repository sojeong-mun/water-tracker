import 'package:flutter/material.dart';

import '../../../core/theme.dart';

/// value 앞 부호로 색을 정한다. positiveIsGood=false면(예: 카페인) 증가를 빨간색으로 보인다.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.delta, this.positiveIsGood = true});

  final String label;
  final String value;
  final int? delta;
  final bool positiveIsGood;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Color? color;
    if (delta != null && delta != 0) {
      final good = (delta! > 0) == positiveIsGood;
      color = good ? AppColors.success : AppColors.danger;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(value, style: textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

String signedMl(int value, String Function(int) format) => value > 0 ? '+${format(value)}' : format(value);
