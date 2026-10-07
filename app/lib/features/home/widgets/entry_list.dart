import 'package:flutter/material.dart';

import '../../../data/models/drink_log.dart';
import '../../../shared/categories.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/async_states.dart';

class EntryList extends StatelessWidget {
  const EntryList({super.key, required this.logs, required this.onTap});

  final List<DrinkLog> logs;
  final ValueChanged<DrinkLog> onTap;

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const EmptyView(message: '아직 기록이 없어요. 빠른 기록으로 한 잔 남겨 보세요.');
    final sorted = [...logs]..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return Card(
      child: Column(children: [
        for (final log in sorted)
          Builder(builder: (context) {
            final category = DrinkCategory.byId(log.categoryId);
            return ListTile(
              key: Key('entry-${log.id}'),
              leading: CircleAvatar(
                backgroundColor: category.tint,
                child: Icon(category.icon, color: category.color, size: 20),
              ),
              title: Text('${log.subTypeLabel ?? category.label} ${formatMl(log.amountMl)}'),
              subtitle: category == DrinkCategory.water ? null : Text('수분 ${formatMl(log.effectiveMl)}'),
              trailing: Text(formatTime(log.loggedAt.toLocal())),
              onTap: () => onTap(log),
            );
          }),
      ]),
    );
  }
}
