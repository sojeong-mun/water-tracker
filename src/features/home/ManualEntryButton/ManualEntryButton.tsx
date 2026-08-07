import './ManualEntryButton.css';

interface ManualEntryButtonProps {
  onClick: () => void;
}

export function ManualEntryButton({ onClick }: ManualEntryButtonProps) {
  return (
    <button type="button" className="manual-entry-btn" onClick={onClick}>
      + 직접 입력
    </button>
  );
}
