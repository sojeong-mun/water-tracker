import type { ComponentType } from 'react';
import type { Category } from '../types';
import { DropletIcon } from '../components/icons/DropletIcon';
import { CoffeeIcon } from '../components/icons/CoffeeIcon';
import { TeaIcon } from '../components/icons/TeaIcon';
import { DrinkIcon } from '../components/icons/DrinkIcon';

export interface CategoryTheme {
  id: string;
  label: string;
  shortLabel: string;
  tokenPrefix: string;
  factor: number;
  Icon: ComponentType<{ size?: number }>;
  colorVar: string;
  tintVar: string;
  iconVar: string;
  lineVar: string;
  barVar: string;
}

export const CATEGORIES: CategoryTheme[] = [
  {
    id: 'water', label: '물', shortLabel: '200', tokenPrefix: 'cat-water',
    factor: 1.0, Icon: DropletIcon,
    colorVar: '--cat-water', tintVar: '--cat-water-tint',
    iconVar: '--cat-water-ink', lineVar: '--cat-water-line',
    barVar: '--cat-water',
  },
  {
    id: 'coffee', label: '커피', shortLabel: '커피', tokenPrefix: 'cat-coffee',
    factor: 0.8, Icon: CoffeeIcon,
    colorVar: '--cat-coffee', tintVar: '--cat-coffee-tint',
    iconVar: '--cat-coffee-icon', lineVar: '--cat-coffee-line',
    barVar: '--cat-coffee-bar',
  },
  {
    id: 'tea', label: '차', shortLabel: '차', tokenPrefix: 'cat-tea',
    factor: 0.9, Icon: TeaIcon,
    colorVar: '--cat-tea', tintVar: '--cat-tea-tint',
    iconVar: '--cat-tea-icon', lineVar: '--cat-tea-line',
    barVar: '--cat-tea-bar',
  },
  {
    id: 'drink', label: '음료', shortLabel: '음료', tokenPrefix: 'cat-drink',
    factor: 0.9, Icon: DrinkIcon,
    colorVar: '--cat-drink', tintVar: '--cat-drink-tint',
    iconVar: '--cat-drink-icon', lineVar: '--cat-drink-line',
    barVar: '--cat-drink-bar',
  },
];

/** 기존 Category 타입 호환용 */
export const DEFAULT_CATEGORIES: Category[] = CATEGORIES.map((c) => ({
  id: c.id,
  label: c.label,
  factor: c.factor,
  icon: c.label.charAt(0),
  color: `var(${c.colorVar})`,
  isDefault: true,
}));

/** 1회 기록 상한. drink_logs_amount_check 제약과 같은 값이어야 한다 */
export const MAX_AMOUNT_ML = 5000;

export function getCategoryById(id: string): CategoryTheme | undefined {
  return CATEGORIES.find((c) => c.id === id);
}
