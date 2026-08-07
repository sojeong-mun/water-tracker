import { CheckCircleIcon } from '../icons/CheckCircleIcon';
import './FeatureItem.css';

interface FeatureItemProps {
  text: string;
}

export function FeatureItem({ text }: FeatureItemProps) {
  return (
    <div className="feature-item">
      <CheckCircleIcon size={18} />
      <span>{text}</span>
    </div>
  );
}
