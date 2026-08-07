import { type ReactNode } from 'react';
import './NavItem.css';

interface NavItemProps {
  icon: ReactNode;
  label: string;
  active?: boolean;
  orientation?: 'row' | 'column';
  onClick?: () => void;
}

export function NavItem({ icon, label, active, orientation = 'row', onClick }: NavItemProps) {
  return (
    <button
      className={`nav-item nav-item--${orientation} ${active ? 'nav-item--active' : ''}`}
      onClick={onClick}
      type="button"
    >
      <span className="nav-item__icon">{icon}</span>
      <span className="nav-item__label">{label}</span>
    </button>
  );
}
