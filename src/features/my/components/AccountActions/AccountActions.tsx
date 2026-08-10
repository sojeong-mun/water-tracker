import { Button } from '../../../../components/Button/Button';
import './AccountActions.css';

interface AccountActionsProps {
  onLogout: () => void;
  onDataReset: () => void;
}

export function AccountActions({ onLogout, onDataReset }: AccountActionsProps) {
  return (
    <div className="account-actions">
      <Button variant="outline" onClick={onLogout} className="account-actions__btn">
        로그아웃
      </Button>
      <button
        type="button"
        className="account-actions__btn account-actions__danger-btn"
        onClick={onDataReset}
      >
        데이터 초기화
      </button>
    </div>
  );
}
