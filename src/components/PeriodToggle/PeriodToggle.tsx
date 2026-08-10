import { type ReactNode } from 'react';
import './PeriodToggle.css';

export interface PeriodOption<T extends string = string> {
  value: T;
  label: ReactNode;
}

interface PeriodToggleProps<T extends string = string> {
  options: PeriodOption<T>[];
  value: T;
  onChange: (value: T) => void;
}

export function PeriodToggle<T extends string>({ options, value, onChange }: PeriodToggleProps<T>) {
  return (
    <div className="period-toggle">
      {options.map((opt) => (
        <button
          key={opt.value}
          type="button"
          className={`period-toggle__btn ${opt.value === value ? 'period-toggle__btn--active' : ''}`}
          onClick={() => onChange(opt.value)}
        >
          {opt.label}
        </button>
      ))}
    </div>
  );
}
