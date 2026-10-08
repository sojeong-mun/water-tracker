import '../../data/models/drink_log.dart';
import '../../shared/categories.dart';
import '../../shared/subtypes.dart';

class CaffeineBalance {
  const CaffeineBalance({
    required this.caffeineMg,
    required this.cups,
    required this.recommendedMl,
    required this.replenishedMl,
  });

  static const none = CaffeineBalance(caffeineMg: 0, cups: 0, recommendedMl: 0, replenishedMl: 0);

  final int caffeineMg;
  final int cups;
  final int recommendedMl;
  final int replenishedMl;

  int get remainingMl => recommendedMl > replenishedMl ? recommendedMl - replenishedMl : 0;

  bool get needsRefill => remainingMl > 0;
}

/// 오늘 카페인 총량으로 추가 보충 권장량을 구하고,
/// 첫 카페인 음료 이후에 마신 물을 보충량으로 보고 남은 양을 계산한다.
CaffeineBalance caffeineBalanceOf(List<DrinkLog> logs) {
  final caffeinated = [
    for (final log in logs)
      if (calcCaffeineMg(log.subTypeId, log.categoryId, log.amountMl) > 0) log,
  ];
  if (caffeinated.isEmpty) return CaffeineBalance.none;

  final caffeineMg =
      caffeinated.fold(0, (sum, l) => sum + calcCaffeineMg(l.subTypeId, l.categoryId, l.amountMl));
  final firstAt = caffeinated.map((l) => l.loggedAt).reduce((a, b) => a.isBefore(b) ? a : b);
  final replenished = logs
      .where((l) => l.categoryId == DrinkCategory.water.id && l.loggedAt.isAfter(firstAt))
      .fold(0, (sum, l) => sum + l.amountMl);

  return CaffeineBalance(
    caffeineMg: caffeineMg,
    cups: caffeinated.length,
    recommendedMl: calcExtraWaterMl(caffeineMg),
    replenishedMl: replenished,
  );
}
