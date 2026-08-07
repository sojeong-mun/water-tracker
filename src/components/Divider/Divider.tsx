import './Divider.css';

interface DividerProps {
  label?: string;
}

export function Divider({ label }: DividerProps) {
  return (
    <div className="divider">
      <span className="divider__line" />
      {label && <span className="divider__label">{label}</span>}
      <span className="divider__line" />
    </div>
  );
}
