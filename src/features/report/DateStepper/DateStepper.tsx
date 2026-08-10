import './DateStepper.css';

interface DateStepperProps {
  label: string;
  onPrev: () => void;
  onNext: () => void;
  disableNext?: boolean;
}

export function DateStepper({ label, onPrev, onNext, disableNext }: DateStepperProps) {
  return (
    <div className="date-stepper">
      <button type="button" className="date-stepper__arrow" onClick={onPrev} aria-label="이전">
        ‹
      </button>
      <span className="date-stepper__label">{label}</span>
      <button
        type="button"
        className="date-stepper__arrow"
        onClick={onNext}
        disabled={disableNext}
        aria-label="다음"
      >
        ›
      </button>
    </div>
  );
}
