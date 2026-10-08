import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/surface_card.dart';
import '../caffeine_balance.dart';

class CaffeineAlertCard extends StatelessWidget {
  const CaffeineAlertCard({super.key, required this.balance, required this.enabled, required this.onRefill});

  final CaffeineBalance balance;
  final bool enabled;
  final VoidCallback onRefill;

  @override
  Widget build(BuildContext context) {
    final remaining = formatMl(balance.remainingMl);
    return SurfaceCard(
      key: const Key('caffeine-alert'),
      gradient: const LinearGradient(colors: [Color(0xFFFFE3E1), AppColors.rose]),
      border: Border.all(color: AppColors.peach.withValues(alpha: 0.35)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.peachDeep),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              '카페인 수분 손실 감지',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.peachDeep),
            ),
          ),
          PillLabel(
            '${balance.caffeineMg}mg / ${balance.cups}잔',
            color: AppColors.peachDeep,
            background: Colors.white.withValues(alpha: 0.6),
          ),
        ]),
        const SizedBox(height: 10),
        Text.rich(
          TextSpan(
            style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF5C2A27)),
            children: [
              const TextSpan(text: '카페인의 이뇨 작용으로 수분이 빠르게 배출될 수 있어요. 밸런스 유지를 위해 '),
              TextSpan(text: '물 $remaining', style: const TextStyle(fontWeight: FontWeight.w800)),
              const TextSpan(text: '를 더 마시는 걸 권장해요.'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            key: const Key('caffeine-refill'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.peachDeep, minimumSize: const Size(0, 44)),
            onPressed: enabled ? onRefill : null,
            icon: const Icon(Icons.add_circle_outline, size: 20),
            label: Text('+$remaining 바로 보충하기'),
          ),
        ),
      ]),
    );
  }
}
