/// 웹 src/constants/subtypes.ts. 종류 이름 최대 길이는 서버 sub_types.label 제약과 같다.
const maxSubTypeLabel = 12;

class SubTypeItem {
  const SubTypeItem({required this.id, required this.label, required this.isDefault});

  factory SubTypeItem.fromJson(Map<String, dynamic> json) => SubTypeItem(
        id: json['id'] as String,
        label: json['label'] as String,
        isDefault: json['isDefault'] as bool? ?? false,
      );

  final String id;
  final String label;
  final bool isDefault;

  Map<String, dynamic> toJson() => {'id': id, 'label': label};

  @override
  bool operator ==(Object other) =>
      other is SubTypeItem && other.id == id && other.label == label && other.isDefault == isDefault;

  @override
  int get hashCode => Object.hash(id, label, isDefault);
}

class SizePreset {
  const SizePreset(this.label, this.ml);
  final String label;
  final int ml;
}

const defaultSubTypes = <String, List<SubTypeItem>>{
  'coffee': [
    SubTypeItem(id: 'americano', label: '아메리카노', isDefault: true),
    SubTypeItem(id: 'latte', label: '라떼', isDefault: true),
    SubTypeItem(id: 'coldbrew', label: '콜드브루', isDefault: true),
  ],
  'tea': [
    SubTypeItem(id: 'green', label: '녹차', isDefault: true),
    SubTypeItem(id: 'black', label: '홍차', isDefault: true),
    SubTypeItem(id: 'kombucha', label: '콤부차', isDefault: true),
  ],
  'drink': [
    SubTypeItem(id: 'juice', label: '주스', isDefault: true),
    SubTypeItem(id: 'ade', label: '에이드', isDefault: true),
    SubTypeItem(id: 'smoothie', label: '스무디', isDefault: true),
  ],
};

const sizePresets = <String, List<SizePreset>>{
  'coffee': [SizePreset('Small', 240), SizePreset('Medium', 355), SizePreset('Large', 473)],
  'tea': [SizePreset('Small', 200), SizePreset('Medium', 350), SizePreset('Large', 500)],
  'drink': [SizePreset('Small', 250), SizePreset('Medium', 355), SizePreset('Large', 500)],
};

/// 100ml당 카페인(mg). 출처는 웹 subtypes.ts 주석(USDA, 식약처 DB 보편 수치).
const _caffeinePer100ml = <String, int>{
  'americano': 42, 'latte': 21, 'coldbrew': 56,
  'green': 10, 'black': 16, 'kombucha': 4,
  'juice': 0, 'ade': 0, 'smoothie': 0,
};

const _categoryDefaultCaffeine = <String, int>{'coffee': 35, 'tea': 10, 'drink': 0};

int calcCaffeineMg(String? subTypeId, String categoryId, int amountMl) {
  final per100 = _caffeinePer100ml[subTypeId] ?? _categoryDefaultCaffeine[categoryId] ?? 0;
  return (per100 / 100 * amountMl).round();
}

/// 카페인 이뇨 작용 보충 권장량: 1mg당 약 1.2ml (웹 출처: European Journal of Clinical Nutrition, 2003).
int calcExtraWaterMl(int caffeineMg) => (caffeineMg * 1.2).round();
