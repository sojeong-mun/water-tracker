import { type ReactNode } from 'react';
import { Logo } from '../Logo/Logo';
import { FeatureItem } from '../FeatureItem/FeatureItem';
import './BrandPanel.css';

interface BrandPanelProps {
  layout: 'side' | 'top';
  headline?: ReactNode;
  sub?: ReactNode;
  features?: string[];
}

const defaultFeatures = [
  '한 번의 탭으로 빠른 기록',
  '일간 · 주간 리포트',
  '배지와 타이틀 리워드',
];

export function BrandPanel({
  layout,
  headline,
  sub,
  features = defaultFeatures,
}: BrandPanelProps) {
  return (
    <div className={`brand-panel brand-panel--${layout}`}>
      <Logo variant="onBrand" size={layout === 'side' ? 'lg' : 'md'} />

      <div className="brand-panel__copy">
        <h1 className="brand-panel__headline">
          {headline ?? (
            <>
              오늘 마신 물,
              <br />한 번에 기록해요
            </>
          )}
        </h1>
        {layout === 'side' && (
          <p className="brand-panel__sub">
            {sub ?? (
              <>
                목표 설정부터 리포트, 배지까지
                <br />
                습관이 쌓이는 물 마시기 기록장
              </>
            )}
          </p>
        )}
      </div>

      {layout === 'side' && (
        <div className="brand-panel__features">
          {features.map((f) => (
            <FeatureItem key={f} text={f} />
          ))}
        </div>
      )}
    </div>
  );
}
