/** 종류 이름 최대 길이. 홈 목록 한 줄에 시각과 함께 들어가야 한다 */
export const MAX_SUBTYPE_LABEL = 12;

export interface SubTypeItem {
  id: string;
  label: string;
  isDefault: boolean;
}

export interface SizePreset {
  label: string;
  ml: number;
}

export const DEFAULT_SUBTYPES: Record<string, SubTypeItem[]> = {
  coffee: [
    { id: 'americano', label: '아메리카노', isDefault: true },
    { id: 'latte', label: '라떼', isDefault: true },
    { id: 'coldbrew', label: '콜드브루', isDefault: true },
  ],
  tea: [
    { id: 'green', label: '녹차', isDefault: true },
    { id: 'black', label: '홍차', isDefault: true },
    { id: 'kombucha', label: '콤부차', isDefault: true },
  ],
  drink: [
    { id: 'juice', label: '주스', isDefault: true },
    { id: 'ade', label: '에이드', isDefault: true },
    { id: 'smoothie', label: '스무디', isDefault: true },
  ],
};

export const SIZE_PRESETS: Record<string, SizePreset[]> = {
  coffee: [
    { label: 'Small', ml: 240 },
    { label: 'Medium', ml: 355 },
    { label: 'Large', ml: 473 },
  ],
  tea: [
    { label: 'Small', ml: 200 },
    { label: 'Medium', ml: 350 },
    { label: 'Large', ml: 500 },
  ],
  drink: [
    { label: 'Small', ml: 250 },
    { label: 'Medium', ml: 355 },
    { label: 'Large', ml: 500 },
  ],
};

/**
 * 100ml 당 카페인 함유량 (mg).
 * 출처: USDA FoodData Central, 식약처 식품영양성분 DB 기준 보편적 수치.
 *
 * - 아메리카노: 에스프레소 2샷(150mg) / 355ml ≈ 42mg/100ml
 * - 라떼: 에스프레소 1샷(75mg) + 우유 / 355ml ≈ 21mg/100ml
 * - 콜드브루: 장시간 추출로 농축, 200mg / 355ml ≈ 56mg/100ml
 * - 녹차: 35mg / 350ml ≈ 10mg/100ml
 * - 홍차: 55mg / 350ml ≈ 16mg/100ml
 * - 콤부차: 발효차 기반, 15mg / 355ml ≈ 4mg/100ml
 * - 콤부차: 발효차 기반, 15mg / 355ml ≈ 4mg/100ml
 * - 스무디: 과일 기반, 카페인 없음
 */
export const CAFFEINE_PER_100ML: Record<string, number> = {
  americano: 42,
  latte: 21,
  coldbrew: 56,
  green: 10,
  black: 16,
  kombucha: 4,
  juice: 0,
  ade: 0,
  smoothie: 0,
};

/** 카테고리별 기본 카페인 추정치 (mg/100ml) */
export const CATEGORY_DEFAULT_CAFFEINE: Record<string, number> = {
  coffee: 35,
  tea: 10,
  drink: 0,
};

/** 종류 ID와 섭취량으로 카페인(mg)을 계산한다 */
export function calcCaffeineMg(
  subTypeId: string,
  categoryId: string,
  amountMl: number,
): number {
  const per100 =
    CAFFEINE_PER_100ML[subTypeId] ??
    CATEGORY_DEFAULT_CAFFEINE[categoryId] ??
    0;
  return Math.round((per100 / 100) * amountMl);
}

/**
 * 카페인에 의한 추가 수분 보충 권장량(ml)을 계산한다.
 * 카페인은 이뇨 작용으로 체내 수분을 배출시키며,
 * 카페인 1mg 당 약 1.2ml의 추가 수분 섭취가 권장된다.
 * (출처: European Journal of Clinical Nutrition, 2003)
 */
export function calcExtraWaterMl(caffeineMg: number): number {
  return Math.round(caffeineMg * 1.2);
}

const STORAGE_KEY = 'water-tracker-subtypes-v3';

/** 저장된 값이 실제로 SubTypeItem 배열인지 확인한다 (스키마가 바뀐 이전 버전 값 방어) */
function isSubTypeArray(value: unknown): value is SubTypeItem[] {
  return (
    Array.isArray(value) &&
    value.every(
      (item) =>
        !!item &&
        typeof item === 'object' &&
        typeof (item as SubTypeItem).id === 'string' &&
        typeof (item as SubTypeItem).label === 'string',
    )
  );
}

export function getSubTypes(categoryId: string): SubTypeItem[] {
  try {
    const stored = localStorage.getItem(`${STORAGE_KEY}-${categoryId}`);
    if (stored) {
      const parsed: unknown = JSON.parse(stored);
      if (isSubTypeArray(parsed)) return parsed;
    }
  } catch { /* 파싱 실패·스토리지 접근 불가 시 기본값 사용 */ }
  return DEFAULT_SUBTYPES[categoryId]?.map((item) => ({ ...item })) ?? [];
}

/** 저장 성공 여부를 반환한다 (용량 초과·프라이빗 모드에서 실패할 수 있음) */
export function saveSubTypes(categoryId: string, items: SubTypeItem[]): boolean {
  try {
    localStorage.setItem(`${STORAGE_KEY}-${categoryId}`, JSON.stringify(items));
    return true;
  } catch {
    return false;
  }
}
