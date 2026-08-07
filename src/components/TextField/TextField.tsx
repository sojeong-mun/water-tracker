import { type InputHTMLAttributes, type ReactNode, useId } from 'react';
import './TextField.css';

type FieldState = 'default' | 'focus' | 'valid' | 'error';

interface TextFieldProps extends Omit<InputHTMLAttributes<HTMLInputElement>, 'id'> {
  label: string;
  leadingIcon?: ReactNode;
  trailingSlot?: ReactNode;
  suffix?: string;
  optional?: boolean;
  state?: FieldState;
  error?: string;
}

export function TextField({
  label,
  leadingIcon,
  trailingSlot,
  suffix,
  optional,
  state = 'default',
  error,
  ...inputProps
}: TextFieldProps) {
  const id = useId();
  const errorId = useId();
  const resolvedState = error ? 'error' : state;

  return (
    <div className={`text-field text-field--${resolvedState}`}>
      <label className="text-field__label" htmlFor={id}>
        {label}
        {optional && <span className="text-field__optional">(선택)</span>}
      </label>
      <div className="text-field__wrapper">
        {leadingIcon && <span className="text-field__leading">{leadingIcon}</span>}
        <input
          className="text-field__input"
          id={id}
          aria-invalid={resolvedState === 'error'}
          aria-describedby={error ? errorId : undefined}
          {...inputProps}
        />
        {suffix && <span className="text-field__suffix">{suffix}</span>}
        {trailingSlot && <span className="text-field__trailing">{trailingSlot}</span>}
      </div>
      {error && (
        <p className="text-field__error" id={errorId}>
          {error}
        </p>
      )}
    </div>
  );
}
