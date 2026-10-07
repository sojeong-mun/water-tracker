import 'package:flutter/material.dart';

import '../../../shared/categories.dart';

class QuickAddChips extends StatelessWidget {
  const QuickAddChips({super.key, required this.enabled, required this.onTap});

  final bool enabled;
  final ValueChanged<QuickAdd> onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < quickAdds.length; i++)
          Builder(builder: (context) {
            final quick = quickAdds[i];
            final category = DrinkCategory.byId(quick.categoryId);
            return ActionChip(
              key: Key('quick-$i'),
              avatar: Icon(category.icon, size: 18, color: category.color),
              label: Text(quick.label),
              backgroundColor: category.tint,
              onPressed: enabled ? () => onTap(quick) : null,
            );
          }),
      ],
    );
  }
}
