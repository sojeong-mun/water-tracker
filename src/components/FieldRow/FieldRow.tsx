import { type ReactNode } from 'react';
import './FieldRow.css';

interface FieldRowProps {
  columns?: string[];
  gap?: string;
  children: ReactNode;
}

export function FieldRow({ columns = ['1fr', '1fr'], gap = 'var(--space-4)', children }: FieldRowProps) {
  return (
    <div
      className="field-row"
      style={
        {
          '--fr-columns': columns.join(' '),
          '--fr-gap': gap,
        } as React.CSSProperties
      }
    >
      {children}
    </div>
  );
}
