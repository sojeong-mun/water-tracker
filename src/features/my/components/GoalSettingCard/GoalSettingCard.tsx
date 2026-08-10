import { useState, useEffect } from 'react';
import { Card } from '../../../../components/Card/Card';
import { SectionTitle } from '../../../../components/SectionTitle/SectionTitle';
import { PeriodToggle } from '../../../../components/PeriodToggle/PeriodToggle';
import { TextField } from '../../../../components/TextField/TextField';
import { calcDailyGoal } from '../../../../services/profileService';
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

  const handleManualChange = (val: string) => {
    setLocalAmount(val);
    const num = parseInt(val, 10);
    if (!isNaN(num) && num > 0) onAmountChange(num);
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
              onChange={(e) => handleManualChange(e.target.value)}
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
