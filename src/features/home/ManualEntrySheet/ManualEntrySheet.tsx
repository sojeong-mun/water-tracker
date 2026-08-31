import { useState, createElement } from 'react';
import { CATEGORIES, MAX_AMOUNT_ML } from '../../../constants/categories';
import { MinusIcon } from '../../../components/icons/MinusIcon';
import { PlusIcon } from '../../../components/icons/PlusIcon';
import { Button } from '../../../components/Button/Button';
import './ManualEntrySheet.css';

interface ManualEntrySheetProps {
  onSubmit: (categoryId: string, amount: number) => void;
}

export function ManualEntrySheet({ onSubmit }: ManualEntrySheetProps) {
  const [selectedCat, setSelectedCat] = useState('water');
  const [amount, setAmount] = useState(200);

  return (
    <div className="manual-sheet">
      <div className="manual-sheet__cats">
        {CATEGORIES.map((cat) => (
          <button
            key={cat.id}
            type="button"
            className={`manual-sheet__cat ${selectedCat === cat.id ? 'manual-sheet__cat--active' : ''}`}
            style={
              selectedCat === cat.id
                ? { background: `var(${cat.tintVar})`, color: `var(${cat.colorVar})`, borderColor: `var(${cat.lineVar})` }
                : undefined
            }
            onClick={() => setSelectedCat(cat.id)}
          >
            <span className="manual-sheet__cat-icon" style={selectedCat === cat.id ? { color: `var(${cat.iconVar})` } : undefined}>
              {createElement(cat.Icon, { size: 16 })}
            </span>
            <span>{cat.label}</span>
          </button>
        ))}
      </div>

      <div className="manual-sheet__stepper">
        <button
          type="button"
          className="manual-sheet__step-btn"
          onClick={() => setAmount((a) => Math.max(50, a - 50))}
          aria-label="50ml 줄이기"
        >
          <MinusIcon />
        </button>
        <span className="manual-sheet__amount">{amount} ml</span>
        <button
          type="button"
          className="manual-sheet__step-btn"
          onClick={() => setAmount((a) => Math.min(MAX_AMOUNT_ML, a + 50))}
          aria-label="50ml 늘리기"
        >
          <PlusIcon />
        </button>
      </div>

      <Button
        variant="primary"
        fullWidth
        onClick={() => onSubmit(selectedCat, amount)}
        type="button"
      >
        기록하기
      </Button>
    </div>
  );
}
