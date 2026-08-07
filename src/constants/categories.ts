import type { Category } from '../types';

export const DEFAULT_CATEGORIES: Category[] = [
  { id: 'water', label: '물', factor: 1.0, icon: '💧', color: '#4FC3F7', isDefault: true },
  { id: 'coffee', label: '커피', factor: 0.8, icon: '☕', color: '#8D6E63', isDefault: true },
  { id: 'tea', label: '차', factor: 0.9, icon: '🍵', color: '#81C784', isDefault: true },
  { id: 'juice', label: '주스', factor: 0.85, icon: '🧃', color: '#FFB74D', isDefault: true },
  { id: 'soda', label: '탄산', factor: 0.9, icon: '🥤', color: '#E57373', isDefault: true },
  { id: 'alcohol', label: '술', factor: -0.5, icon: '🍺', color: '#FF8A65', isDefault: true },
];
