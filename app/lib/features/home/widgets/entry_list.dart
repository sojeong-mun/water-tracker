import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/models/drink_log.dart';
import '../../../shared/categories.dart';
import '../../../shared/format.dart';
import '../../../shared/subtypes.dart';
import '../../../shared/widgets/async_states.dart';

class EntryList extends StatelessWidget {
  const EntryList({super.key, required this.logs, required this.onTap});

  final List<DrinkLog> logs;
  final ValueChanged<DrinkLog> onTap;

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const EmptyView(message: '아직 기록이 없어요. 빠른 기록으로 한 잔 남겨 보세요.');
    final sorted = [...logs]..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return Column(children: [for (final log in sorted) _EntryTile(log: log, onTap: () => onTap(log))]);
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.log, required this.onTap});

  final DrinkLog log;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = DrinkCategory.byId(log.categoryId);
    final caffeine = calcCaffeineMg(log.subTypeId, log.categoryId, log.amountMl);
    final loss = log.amountMl - log.effectiveMl;
    final (detail, detailColor) = loss <= 0
        ? ('흡수율 100%', AppColors.textSecondary)
        : caffeine > 0
            ? ('이뇨 손실 -${formatMl(loss)}', AppColors.grapefruit)
            : ('유효 수분 ${formatMl(log.effectiveMl)}', AppColors.textSecondary);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('entry-${log.id}'),
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(width: 5, color: category.barColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: category.tint,
                      child: Icon(category.icon, color: category.color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(
                            child: Text(
                              log.subTypeLabel ?? category.label,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (caffeine > 0) ...[
                            const SizedBox(width: 6),
                            _Tag('카페인 ${caffeine}mg'),
                          ],
                        ]),
                        const SizedBox(height: 2),
                        Text(
                          formatTime(log.loggedAt.toLocal()),
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ]),
                    ),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(
                        '+${formatMl(log.amountMl)}',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: category.color),
                      ),
                      const SizedBox(height: 2),
                      Text(detail, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: detailColor)),
                    ]),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: AppColors.rose, borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.peachDeep)),
      );
}
