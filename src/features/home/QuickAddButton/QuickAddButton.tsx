import type { ComponentType } from 'react';
import './QuickAddButton.css';

interface QuickAddButtonProps {
  Icon: ComponentType<{ size?: number }>;
  label: string;
  variant: 'solid' | 'tint';
  colorVar: string;
  tintVar: string;
  iconVar: string;
  lineVar: string;
  onClick: () => void;
  ariaLabel: string;
  disabled?: boolean;
}

export function QuickAddButton({
  Icon,
  label,
  variant,
  colorVar,
  tintVar,
  iconVar,
  lineVar,
  onClick,
  ariaLabel,
  disabled = false,
}: QuickAddButtonProps) {
  const isSolid = variant === 'solid';
  const style: React.CSSProperties = isSolid
    ? {
        background: `var(${colorVar})`,
        color: '#fff',
        boxShadow: 'var(--shadow-quickadd)',
      }
    : {
        background: `var(${tintVar})`,
        color: `var(${colorVar})`,
        border: `1.5px solid var(${lineVar})`,
      };

  const iconStyle: React.CSSProperties | undefined = !isSolid
    ? { color: `var(${iconVar})` }
    : undefined;

  return (
    <button
      type="button"
      className="quick-add-btn"
      style={style}
      onClick={onClick}
      disabled={disabled}
      aria-label={ariaLabel}
    >
      <span className="quick-add-btn__icon" style={iconStyle}>
        <Icon size={21} />
      </span>
      <span className="quick-add-btn__label">{label}</span>
    </button>
  );
}
