import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'app_logo.dart';
import 'surface_card.dart';

/// 탭 화면 상단 공통 헤더: 로고 · 앱 이름 · 화면 태그 · 우측 액션.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, required this.tag, this.subtitle = '스마트 수분 관리', this.trailing});

  final String tag;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Row(children: [
          const AppLogo(size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Text(
                  '마셔야지',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDeep,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(width: 6),
                PillLabel(tag),
              ]),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ]),
          ),
          ?trailing,
        ]),
      );
}

/// 연속 기록 칩(🔥 연속 N일).
class StreakChip extends StatelessWidget {
  const StreakChip({super.key, required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) => PillLabel(
        '연속 $streak일',
        icon: Icons.local_fire_department,
        color: AppColors.grapefruit,
        background: AppColors.rose,
      );
}
