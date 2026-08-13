import { useEffect, useRef } from 'react';
import { CupGauge } from '../CupGauge/CupGauge';
import { CheckIcon } from '../../../components/icons/CheckIcon';
import './GoalCompleteModal.css';

interface GoalCompleteModalProps {
  open: boolean;
  onClose: () => void;
  goal: number;
  total: number;
  streak: number;
  entryCount: number;
  waterPct: number;
  onViewReport: () => void;
}

export function GoalCompleteModal({
  open,
  onClose,
  goal,
  total,
  streak,
  entryCount,
  waterPct,
  onViewReport,
}: GoalCompleteModalProps) {
  const dialogRef = useRef<HTMLDialogElement>(null);

  useEffect(() => {
    const el = dialogRef.current;
    if (!el) return;
    if (open && !el.open) el.showModal();
    else if (!open && el.open) el.close();
  }, [open]);

  useEffect(() => {
    const el = dialogRef.current;
    if (!el) return;
    const handler = () => onClose();
    el.addEventListener('close', handler);
    return () => el.removeEventListener('close', handler);
  }, [onClose]);

  return (
    <dialog
      ref={dialogRef}
      className="goal-modal"
      onClick={(e) => { if (e.target === e.currentTarget) onClose(); }}
    >
      <div className="goal-modal__inner">
        {/* Gauge with check badge */}
        <div className="goal-modal__gauge-wrap">
          <CupGauge current={total} goal={goal} size="sm" />
          <span className="goal-modal__check-badge">
            <CheckIcon size={16} />
          </span>
        </div>

        {/* Title area */}
        <span className="goal-modal__subtitle">오늘 목표 달성</span>
        <h2 className="goal-modal__title">
          {goal.toLocaleString()} ml 다 채웠어요 🎉
        </h2>

        {/* Streak message */}
        <div className="goal-modal__message">
          {streak > 1 ? (
            <>
              <p>연속 {streak}일 달성이에요.</p>
              <p>내일도 이 페이스를 유지해볼까요?</p>
            </>
          ) : (
            <>
              <p>오늘 목표를 달성했어요!</p>
              <p>내일도 도전해볼까요?</p>
            </>
          )}
        </div>

        {/* Stats row */}
        <div className="goal-modal__stats">
          <div className="goal-modal__stat">
            <span className="goal-modal__stat-label">연속 달성</span>
            <span className="goal-modal__stat-value">{streak}일</span>
          </div>
          <div className="goal-modal__stat">
            <span className="goal-modal__stat-label">오늘 기록</span>
            <span className="goal-modal__stat-value">{entryCount}회</span>
          </div>
          <div className="goal-modal__stat">
            <span className="goal-modal__stat-label">순수 물</span>
            <span className="goal-modal__stat-value">{waterPct}%</span>
          </div>
        </div>

        {/* Buttons */}
        <div className="goal-modal__actions">
          <button
            type="button"
            className="goal-modal__btn goal-modal__btn--outline"
            onClick={onViewReport}
          >
            리포트 보기
          </button>
          <button
            type="button"
            className="goal-modal__btn goal-modal__btn--primary"
            onClick={onClose}
          >
            확인
          </button>
        </div>
      </div>
    </dialog>
  );
}
