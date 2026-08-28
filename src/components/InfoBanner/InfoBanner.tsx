import { type ReactNode } from 'react';
import './InfoBanner.css';

interface InfoBannerProps {
  icon?: ReactNode;
  children: ReactNode;
  /** 조건부로 나타나는 안내를 보조기기에 알릴 때 'status'를 넘긴다 */
  role?: 'status' | 'alert';
}

export function InfoBanner({ icon, children, role }: InfoBannerProps) {
  return (
    <div className="info-banner" role={role} aria-live={role === 'status' ? 'polite' : undefined}>
      {icon && <span className="info-banner__icon">{icon}</span>}
      <span className="info-banner__text">{children}</span>
    </div>
  );
}
