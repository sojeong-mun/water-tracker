import { type ReactNode } from 'react';
import './FieldRow.css';

interface FieldRowProps {
  columns?: string[];
  gap?: string;
  children: ReactNode;
}

export function FieldRow({ columns = ['1fr', '1fr'], gap = 'var(--space-4)', children }: FieldRowProps) {
  const safeColumns = columns.map((c) => (c === '1fr' ? 'minmax(0, 1fr)' : c));

  return (
    <div
      className="field-row"
      style={
        {
          '--fr-columns': safeColumns.join(' '),
          '--fr-gap': gap,
        } as React.CSSProperties
      }
    >
      {children}
    </div>
  );
}
