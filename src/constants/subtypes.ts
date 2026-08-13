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
    { id: 'chamomile', label: '캐모마일', isDefault: true },
  ],
  drink: [
    { id: 'juice', label: '주스', isDefault: true },
    { id: 'ade', label: '에이드', isDefault: true },
    { id: 'soda', label: '탄산음료', isDefault: true },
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

const STORAGE_KEY = 'water-tracker-subtypes';

export function getSubTypes(categoryId: string): SubTypeItem[] {
  try {
    const stored = localStorage.getItem(`${STORAGE_KEY}-${categoryId}`);
    if (stored) return JSON.parse(stored);
  } catch { /* ignore parse errors */ }
  return DEFAULT_SUBTYPES[categoryId]?.map((item) => ({ ...item })) ?? [];
}

export function saveSubTypes(categoryId: string, items: SubTypeItem[]): void {
  localStorage.setItem(`${STORAGE_KEY}-${categoryId}`, JSON.stringify(items));
}
