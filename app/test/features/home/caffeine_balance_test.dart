import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/drink_log.dart';
import 'package:water_tracker/features/home/caffeine_balance.dart';

DrinkLog _log(String categoryId, int amountMl, int hour, {String? subTypeId}) => DrinkLog(
      id: '$categoryId-$hour',
      categoryId: categoryId,
      amountMl: amountMl,
      effectiveMl: amountMl,
      loggedAt: DateTime.utc(2026, 10, 6, hour),
      logDate: '2026-10-06',
      subTypeId: subTypeId,
    );

void main() {
  test('카페인 음료가 없으면 보충이 필요 없다', () {
    final balance = caffeineBalanceOf([_log('water', 500, 1), _log('drink', 300, 2, subTypeId: 'juice')]);

    expect(balance.caffeineMg, 0);
    expect(balance.needsRefill, isFalse);
  });

  test('카페인 총량으로 권장량을 구하고 첫 카페인 이후 마신 물만 보충으로 친다', () {
    final balance = caffeineBalanceOf([
      _log('water', 400, 0),
      _log('coffee', 300, 1, subTypeId: 'americano'),
      _log('water', 100, 2),
      _log('tea', 200, 3, subTypeId: 'green'),
    ]);

    expect(balance.caffeineMg, 146);
    expect(balance.cups, 2);
    expect(balance.recommendedMl, 175);
    expect(balance.replenishedMl, 100);
    expect(balance.remainingMl, 75);
    expect(balance.needsRefill, isTrue);
  });

  test('보충량이 권장량을 넘으면 남은 양은 0', () {
    final balance = caffeineBalanceOf([_log('coffee', 200, 1), _log('water', 500, 2)]);

    expect(balance.remainingMl, 0);
    expect(balance.needsRefill, isFalse);
  });
}
