import './PasswordStrengthMeter.css';

interface PasswordStrengthMeterProps {
  score: 0 | 1 | 2 | 3;
  hint?: string;
}

export function PasswordStrengthMeter({ score, hint }: PasswordStrengthMeterProps) {
  return (
    <div className="psm">
      <div className="psm__bar">
        {[1, 2, 3].map((i) => (
          <span
            key={i}
            className={`psm__segment ${i <= score ? 'psm__segment--filled' : ''}`}
          />
        ))}
      </div>
      {hint && <span className="psm__hint">{hint}</span>}
    </div>
  );
}
