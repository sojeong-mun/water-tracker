import { useId } from 'react';
import { CheckIcon } from '../icons/CheckIcon';
import './Checkbox.css';

interface CheckboxProps {
  label: string;
  checked: boolean;
  onChange: (checked: boolean) => void;
}

export function Checkbox({ label, checked, onChange }: CheckboxProps) {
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
      <span className="checkbox__label">{label}</span>
    </label>
  );
}
