import { DropletIcon } from '../../../components/icons/DropletIcon';
import './ChartEmptyState.css';

interface ChartEmptyStateProps {
  message?: string;
}

export function ChartEmptyState({ message = '아직 기록이 없어요' }: ChartEmptyStateProps) {
  return (
    <div className="chart-empty">
      <span className="chart-empty__icon">
        <DropletIcon size={28} />
      </span>
      <p className="chart-empty__text">{message}</p>
    </div>
  );
}
