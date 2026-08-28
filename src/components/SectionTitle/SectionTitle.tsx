import { type ReactNode } from 'react';
import './SectionTitle.css';

interface SectionTitleProps {
  children: ReactNode;
  trailing?: ReactNode;
  /** 화면의 heading 순서에 맞춰 조정한다 (페이지 h1 바로 아래면 h2) */
  as?: 'h2' | 'h3' | 'h4';
}

export function SectionTitle({ children, trailing, as: Tag = 'h2' }: SectionTitleProps) {
  return (
    <div className="section-title">
      <Tag className="section-title__text">{children}</Tag>
      {trailing && <span className="section-title__trailing">{trailing}</span>}
    </div>
  );
}
