import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/shared/categories.dart';
import 'package:water_tracker/shared/subtypes.dart';

void main() {
  test('기본 세부 종류는 웹과 같다', () {
    expect(defaultSubTypes['coffee']!.map((s) => s.id), ['americano', 'latte', 'coldbrew']);
    expect(defaultSubTypes['tea']!.map((s) => s.label), ['녹차', '홍차', '콤부차']);
    expect(defaultSubTypes['drink']!.map((s) => s.id), ['juice', 'ade', 'smoothie']);
    expect(defaultSubTypes.values.expand((l) => l).every((s) => s.isDefault), isTrue);
    expect(defaultSubTypes.containsKey('water'), isFalse);
  });

  test('사이즈 프리셋은 웹과 같다', () {
    expect(sizePresets['coffee']!.map((p) => p.ml), [240, 355, 473]);
    expect(sizePresets['tea']!.map((p) => p.ml), [200, 350, 500]);
    expect(sizePresets['drink']!.map((p) => p.ml), [250, 355, 500]);
  });

  test('카페인은 세부 종류 함량으로 계산하고 반올림한다', () {
    expect(calcCaffeineMg('americano', 'coffee', 355), 149);
    expect(calcCaffeineMg('latte', 'coffee', 355), 75);
  });

  test('모르는 세부 종류는 카테고리 기본 함량을 쓴다', () {
    expect(calcCaffeineMg('custom-1', 'coffee', 200), 70);
    expect(calcCaffeineMg(null, 'tea', 300), 30);
  });

  test('물은 카페인이 없다', () {
    expect(calcCaffeineMg(null, 'water', 500), 0);
  });

  test('카페인 1mg당 추가 수분 1.2ml', () {
    expect(calcExtraWaterMl(149), 179);
    expect(calcExtraWaterMl(0), 0);
  });

  test('SubTypeItem JSON 왕복', () {
    final item = SubTypeItem.fromJson({'id': 'decaf', 'label': '디카프', 'isDefault': false});
    expect(item, const SubTypeItem(id: 'decaf', label: '디카프', isDefault: false));
    expect(item.toJson(), {'id': 'decaf', 'label': '디카프'});
  });

  test('카테고리 4종과 계수는 서버 DrinkCategory와 같다', () {
    expect(DrinkCategory.all.map((c) => c.id), ['water', 'coffee', 'tea', 'drink']);
    expect(DrinkCategory.all.map((c) => c.factor), [1.0, 0.8, 0.9, 0.9]);
    expect(DrinkCategory.byId('tea'), DrinkCategory.tea);
    expect(DrinkCategory.byId('unknown'), DrinkCategory.water);
  });

  test('빠른 기록은 웹 QuickAddGrid와 같다', () {
    expect(quickAdds.map((q) => '${q.categoryId}:${q.amountMl}'),
        ['water:200', 'water:500', 'coffee:200', 'tea:200', 'drink:200']);
  });
}
