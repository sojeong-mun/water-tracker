import { useEffect, useRef } from 'react';
import type { Badge } from '../../../types';
import './BadgeAchievedModal.css';

/** 조건 타입에 따른 이모지 */
const BADGE_EMOJI: Record<string, string> = {
  daily_goal: '🎯',
  streak: '🔥',
  total_days: '⭐',
  first_log: '💧',
};

interface BadgeAchievedModalProps {
  open: boolean;
  onClose: () => void;
  badge: Badge | null;
  /** 배지별 동적 설명 메시지 */
  description?: string;
}

export function BadgeAchievedModal({ open, onClose, badge, description }: BadgeAchievedModalProps) {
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

  if (!badge) return null;

  const emoji = BADGE_EMOJI[badge.conditionType] ?? '🏅';

  return (
    <dialog
      ref={dialogRef}
      className="badge-achieved-modal"
      onClick={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div className="badge-achieved-modal__inner">
        <div className="badge-achieved-modal__icon">{emoji}</div>

        <span className="badge-achieved-modal__subtitle">신규 배지 획득!</span>
        <h2 className="badge-achieved-modal__title">{badge.label}</h2>
        <p className="badge-achieved-modal__desc">{description ?? badge.description}</p>

        <button type="button" className="badge-achieved-modal__btn" onClick={onClose}>
          확인
        </button>
      </div>
    </dialog>
  );
}
