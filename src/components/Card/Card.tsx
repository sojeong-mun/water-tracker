import { type ReactNode } from 'react';
import './Card.css';

interface CardProps {
  children: ReactNode;
  padding?: string;
  radius?: string;
  className?: string;
}

export function Card({ children, padding, radius, className = '' }: CardProps) {
  return (
    <div
      className={`card ${className}`}
      style={{ '--card-padding': padding, '--card-radius': radius } as React.CSSProperties}
    >
      {children}
    </div>
  );
}
