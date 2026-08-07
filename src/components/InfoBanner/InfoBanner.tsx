import { type ReactNode } from 'react';
import './InfoBanner.css';

interface InfoBannerProps {
  icon?: ReactNode;
  children: ReactNode;
}

export function InfoBanner({ icon, children }: InfoBannerProps) {
  return (
    <div className="info-banner">
      {icon && <span className="info-banner__icon">{icon}</span>}
      <span className="info-banner__text">{children}</span>
    </div>
  );
}
