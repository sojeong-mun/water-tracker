import { useState, createElement } from 'react';
import { CATEGORIES, MAX_AMOUNT_ML } from '../../../constants/categories';
import { MinusIcon } from '../../../components/icons/MinusIcon';
import { PlusIcon } from '../../../components/icons/PlusIcon';
import { Button } from '../../../components/Button/Button';
import '../ManualEntrySheet/ManualEntrySheet.css';
import './EditEntrySheet.css';

interface EditEntrySheetProps {
  entryId: string;
  initialCategoryId: string;
  initialAmount: number;
  initialTime: string;
  onSubmit: (entryId: string, categoryId: string, amount: number, time: string) => void;
}

export function EditEntrySheet({
  entryId,
  initialCategoryId,
  initialAmount,
  initialTime,
  onSubmit,
}: EditEntrySheetProps) {
  const [selectedCat, setSelectedCat] = useState(initialCategoryId);
  const [amount, setAmount] = useState(initialAmount);
  const [time, setTime] = useState(initialTime);

  return (
    <div className="manual-sheet">
      {/* 카테고리 선택 */}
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

      {/* 시간 선택 */}
      <div className="edit-sheet__time">
        <label className="edit-sheet__time-label" htmlFor="edit-time">마신 시간</label>
        <input
          id="edit-time"
          type="time"
          className="edit-sheet__time-input"
          value={time}
          onChange={(e) => setTime(e.target.value)}
        />
      </div>

      {/* 음료량 스테퍼 */}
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
        onClick={() => onSubmit(entryId, selectedCat, amount, time)}
        type="button"
      >
        수정 완료
      </Button>
    </div>
  );
}
