import { useId } from 'react';
import { CheckIcon } from '../icons/CheckIcon';
import './Checkbox.css';

interface CheckboxProps {
  label: string;
  checked: boolean;
  onChange: (checked: boolean) => void;
  /** 라벨을 화면에서 감추되 보조기기에는 남긴다 (설명 문구를 바깥에서 그릴 때) */
  hideLabel?: boolean;
}

export function Checkbox({ label, checked, onChange, hideLabel = false }: CheckboxProps) {
  const id = useId();

  return (
    <label className="checkbox" htmlFor={id}>
      <input
        id={id}
        type="checkbox"
        className="checkbox__input"
        checked={checked}
        onChange={(e) => onChange(e.target.checked)}
      />
      <span className={`checkbox__box ${checked ? 'checkbox__box--checked' : ''}`}>
        {checked && <CheckIcon size={12} />}
      </span>
      <span className={`checkbox__label ${hideLabel ? 'checkbox__label--sr' : ''}`}>{label}</span>
    </label>
  );
}
