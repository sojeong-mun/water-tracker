import { Checkbox } from '../Checkbox/Checkbox';
import './ConsentRow.css';

interface ConsentRowProps {
  required?: boolean;
  label: string;
  checked: boolean;
  onChange: (checked: boolean) => void;
  onView?: () => void;
}

export function ConsentRow({ required, label, checked, onChange, onView }: ConsentRowProps) {
  return (
    <div className="consent-row">
      <Checkbox
        label=""
        checked={checked}
        onChange={onChange}
      />
      <span className="consent-row__label">
        {required !== undefined && (
          <span className={`consent-row__tag ${required ? 'consent-row__tag--required' : ''}`}>
            [{required ? '필수' : '선택'}]
          </span>
        )}
        {' '}{label}
      </span>
      {onView && (
        <a
          href="#"
          className="consent-row__view"
          onClick={(e) => {
            e.preventDefault();
            onView();
          }}
        >
          보기
        </a>
      )}
    </div>
  );
}
