import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/models/badge.dart';
import '../../../shared/widgets/surface_card.dart';

class BadgeGrid extends StatelessWidget {
  const BadgeGrid({super.key, required this.badges});

  final List<UserBadge> badges;

  @override
  Widget build(BuildContext context) {
    final sorted = [...badges]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final badge in sorted)
              Tooltip(
                message: badge.description,
                child: SizedBox(
                  width: 88,
                  child: Opacity(
                    opacity: badge.achieved ? 1 : 0.45,
                    child: Column(children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: badge.achieved ? AppColors.accentPale : AppColors.neutralTint,
                        child: Icon(
                          Icons.military_tech,
                          color: badge.achieved ? AppColors.primaryDeep : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(badge.label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
