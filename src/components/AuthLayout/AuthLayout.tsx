import { type ReactNode } from 'react';
import { BrandPanel } from '../BrandPanel/BrandPanel';
import './AuthLayout.css';

interface AuthLayoutProps {
  children: ReactNode;
  size?: 'default' | 'wide';
  headline?: ReactNode;
  sub?: ReactNode;
  features?: string[];
}

export function AuthLayout({
  children,
  size = 'default',
  headline,
  sub,
  features,
}: AuthLayoutProps) {
  return (
    <div className="auth-layout">
      <div className={`auth-layout__card auth-layout__card--${size}`}>
        <div className="auth-layout__brand-desktop">
          <BrandPanel layout="side" headline={headline} sub={sub} features={features} />
        </div>
        <div className="auth-layout__brand-mobile">
          <BrandPanel layout="top" headline={headline} sub={sub} features={features} />
        </div>
        <div className="auth-layout__content">{children}</div>
      </div>
    </div>
  );
}
