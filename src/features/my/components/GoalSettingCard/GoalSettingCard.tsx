import { useState, useEffect } from 'react';
import { Card } from '../../../../components/Card/Card';
import { SectionTitle } from '../../../../components/SectionTitle/SectionTitle';
import { PeriodToggle } from '../../../../components/PeriodToggle/PeriodToggle';
import { TextField } from '../../../../components/TextField/TextField';
import './GoalSettingCard.css';

interface GoalSettingCardProps {
  mode: 'auto' | 'manual';
  amountMl: number;
  weightKg: number;
  isMobile: boolean;
  onModeChange: (mode: 'auto' | 'manual') => void;
  onAmountChange: (amount: number) => void;
}

const GOAL_OPTIONS = [
  { value: 'auto' as const, label: '자동 계산' },
  { value: 'manual' as const, label: '수동 입력' },
];

const STEP = 100;

export function GoalSettingCard({
  mode,
  amountMl,
  weightKg,
  isMobile,
  onModeChange,
  onAmountChange,
}: GoalSettingCardProps) {
  const [localAmount, setLocalAmount] = useState(String(amountMl));

  useEffect(() => {
    setLocalAmount(String(amountMl));
  }, [amountMl]);

  // 입력 중에는 로컬 상태만 바꾸고, 포커스가 빠지거나 Enter를 칠 때 한 번만 저장한다
  // (키 입력마다 저장하면 요청이 겹쳐 엉뚱한 값으로 롤백될 수 있다)
  const commitManualAmount = () => {
    const num = parseInt(localAmount, 10);
    if (!isNaN(num) && num > 0) {
      if (num !== amountMl) onAmountChange(num);
    } else {
      setLocalAmount(String(amountMl));
    }
  };

  const handleStep = (delta: number) => {
    const next = Math.max(STEP, amountMl + delta);
    onAmountChange(next);
  };

  return (
    <Card>
      <SectionTitle
        trailing={
          <PeriodToggle options={GOAL_OPTIONS} value={mode} onChange={onModeChange} />
        }
      >
        목표 설정
      </SectionTitle>

      <div className="goal-card__value-block">
        {mode === 'auto' ? (
          <>
            <div className="goal-card__display">
              <span className="goal-card__amount">{amountMl.toLocaleString()}</span>
              <span className="goal-card__unit">ml / 일</span>
            </div>
            {!isMobile && (
              <span className="goal-card__basis">
                몸무게 {weightKg}kg 기준 자동 산출
              </span>
            )}
          </>
        ) : (
          <div className="goal-card__manual">
            <button
              type="button"
              className="goal-card__stepper"
              onClick={() => handleStep(-STEP)}
              aria-label="목표량 감소"
            >
              −
            </button>
            <TextField
              label=""
              value={localAmount}
              onChange={(e) => setLocalAmount(e.target.value)}
              onBlur={commitManualAmount}
              onKeyDown={(e) => {
                if (e.key === 'Enter') e.currentTarget.blur();
              }}
              suffix="ml"
              type="number"
              aria-label="목표 수분량"
            />
            <button
              type="button"
              className="goal-card__stepper"
              onClick={() => handleStep(STEP)}
              aria-label="목표량 증가"
            >
              +
            </button>
          </div>
        )}
      </div>
    </Card>
  );
}
