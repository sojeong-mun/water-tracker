import { ConsentRow } from '../ConsentRow/ConsentRow';
import './ConsentGroup.css';

export interface ConsentItem {
  id: string;
  required: boolean;
  label: string;
  viewUrl?: string;
}

interface ConsentGroupProps {
  items: ConsentItem[];
  values: Record<string, boolean>;
  onChange: (id: string, checked: boolean) => void;
}

export function ConsentGroup({ items, values, onChange }: ConsentGroupProps) {
  return (
    <div className="consent-group">
      {items.map((item) => (
        <ConsentRow
          key={item.id}
          required={item.required}
          label={item.label}
          checked={values[item.id] ?? false}
          onChange={(checked) => onChange(item.id, checked)}
          onView={item.viewUrl ? () => window.open(item.viewUrl, '_blank') : undefined}
        />
      ))}
    </div>
  );
}

export function allRequiredConsented(items: ConsentItem[], values: Record<string, boolean>): boolean {
  return items.filter((i) => i.required).every((i) => values[i.id]);
}
