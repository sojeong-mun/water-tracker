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
        label={`[${required ? '필수' : '선택'}] ${label}`}
        hideLabel
        checked={checked}
        onChange={onChange}
      />
      {/* 같은 문구를 체크박스가 라벨로 갖고 있어, 시각용 사본은 보조기기에서 숨긴다 */}
      <span className="consent-row__label" aria-hidden="true">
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
