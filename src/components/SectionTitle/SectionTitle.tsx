import { type ReactNode } from 'react';
import './SectionTitle.css';

interface SectionTitleProps {
  children: ReactNode;
  trailing?: ReactNode;
}

export function SectionTitle({ children, trailing }: SectionTitleProps) {
  return (
    <div className="section-title">
      <h3 className="section-title__text">{children}</h3>
      {trailing && <span className="section-title__trailing">{trailing}</span>}
    </div>
  );
}
