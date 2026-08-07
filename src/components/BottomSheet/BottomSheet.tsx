import { useEffect, useRef, type ReactNode } from 'react';
import { XIcon } from '../icons/XIcon';
import './BottomSheet.css';

interface BottomSheetProps {
  open: boolean;
  onClose: () => void;
  title?: string;
  children: ReactNode;
}

export function BottomSheet({ open, onClose, title, children }: BottomSheetProps) {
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
    <dialog ref={dialogRef} className="bottom-sheet" onClick={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <div className="bottom-sheet__inner">
        <div className="bottom-sheet__grabber" />
        <div className="bottom-sheet__header">
          {title && <h3 className="bottom-sheet__title">{title}</h3>}
          <button type="button" className="bottom-sheet__close" onClick={onClose} aria-label="닫기">
            <XIcon />
          </button>
        </div>
        <div className="bottom-sheet__body">{children}</div>
      </div>
    </dialog>
  );
}
