import { useState } from 'react';
import { CATEGORIES } from '../../../constants/categories';
import { QuickAddButton } from '../QuickAddButton/QuickAddButton';
import './QuickAddGrid.css';

interface QuickAddGridProps {
  onAdd: (categoryId: string, amount: number) => void;
  disabled?: boolean;
}

const quickItems = [
  { categoryId: 'water', label: '물 200', amount: 200 },
  { categoryId: 'water', label: '물 500', amount: 500 },
  { categoryId: 'coffee', label: '커피', amount: 200 },
  { categoryId: 'tea', label: '차', amount: 200 },
  { categoryId: 'drink', label: '음료', amount: 200 },
];

export function QuickAddGrid({ onAdd, disabled = false }: QuickAddGridProps) {
  const [activeIndex, setActiveIndex] = useState(0);

  return (
    <div className="quick-add-grid">
      {quickItems.map((item, i) => {
        const cat = CATEGORIES.find((c) => c.id === item.categoryId)!;
        return (
          <QuickAddButton
            key={`${item.categoryId}-${item.amount}-${i}`}
            Icon={cat.Icon}
            label={item.label}
            variant={i === activeIndex ? 'solid' : 'tint'}
            colorVar={cat.colorVar}
            tintVar={cat.tintVar}
            iconVar={cat.iconVar}
            lineVar={cat.lineVar}
            disabled={disabled}
            onClick={() => {
              setActiveIndex(i);
              onAdd(item.categoryId, item.amount);
            }}
            ariaLabel={`${cat.label} ${item.amount}ml 기록`}
          />
        );
      })}
    </div>
  );
}
