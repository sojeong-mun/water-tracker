import { DropletIcon } from '../icons/DropletIcon';
import './Logo.css';

interface LogoProps {
  variant?: 'onBrand' | 'onSurface';
  size?: 'sm' | 'md' | 'lg';
}

const sizeMap = { sm: 20, md: 28, lg: 36 };

export function Logo({ variant = 'onSurface', size = 'md' }: LogoProps) {
  return (
    <div className={`logo logo--${variant} logo--${size}`}>
      <DropletIcon size={sizeMap[size]} />
      <span className="logo__text">하루한잔</span>
    </div>
  );
}
