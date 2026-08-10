import { type ReactNode } from 'react';
import { ChevronRightIcon } from '../icons/ChevronRightIcon';
import './SettingRow.css';

interface SettingRowProps {
  label: string;
  value: ReactNode;
  onClick?: () => void;
  showChevron?: boolean;
  last?: boolean;
}

export function SettingRow({ label, value, onClick, showChevron = true, last = false }: SettingRowProps) {
  return (
    <button
      type="button"
      className={`setting-row ${last ? 'setting-row--last' : ''}`}
      onClick={onClick}
    >
      <span className="setting-row__label">{label}</span>
      <span className="setting-row__right">
        <span className="setting-row__value">{value}</span>
        {showChevron && (
          <span className="setting-row__chevron">
            <ChevronRightIcon size={16} />
          </span>
        )}
      </span>
    </button>
  );
}
