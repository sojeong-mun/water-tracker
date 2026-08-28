import { useState, useEffect, useRef, createElement } from 'react';
import { CATEGORIES } from '../../../constants/categories';
import {
  getSubTypes,
  SIZE_PRESETS,
  calcCaffeineMg,
  calcExtraWaterMl,
  type SubTypeItem,
} from '../../../constants/subtypes';
import { MinusIcon } from '../../../components/icons/MinusIcon';
import { PlusIcon } from '../../../components/icons/PlusIcon';
import { XIcon } from '../../../components/icons/XIcon';
import { InfoCircleIcon } from '../../../components/icons/InfoCircleIcon';
import { SubTypeEditModal } from '../SubTypeEditModal/SubTypeEditModal';
import { calcEffectiveMl } from '../../../utils/calcEffectiveMl';
import './DrinkDetailSheet.css';

interface DrinkDetailSheetProps {
  open: boolean;
  onClose: () => void;
  categoryId: string;
  onSubmit: (categoryId: string, amount: number, time: string) => void;
}

const CATEGORY_LABELS: Record<string, string> = {
  coffee: '커피',
  tea: '차',
  drink: '음료',
};

const INFO_LABELS: Record<string, string> = {
  coffee: '카페인 음료는',
  tea: '차 음료는',
  drink: '음료는',
};

function currentTimeStr(): string {
  const now = new Date();
  return `${String(now.getHours()).padStart(2, '0')}:${String(now.getMinutes()).padStart(2, '0')}`;
}

export function DrinkDetailSheet({
  open,
  onClose,
  categoryId,
  onSubmit,
}: DrinkDetailSheetProps) {
  const dialogRef = useRef<HTMLDialogElement>(null);
  const timeInputRef = useRef<HTMLInputElement>(null);

  const cat = CATEGORIES.find((c) => c.id === categoryId);
  const sizes = SIZE_PRESETS[categoryId] ?? [];
  const factor = cat?.factor ?? 1;

  const [subTypes, setSubTypes] = useState<SubTypeItem[]>([]);
  const [selectedSubType, setSelectedSubType] = useState('');
  const [selectedSizeIdx, setSelectedSizeIdx] = useState(1);
  const [amount, setAmount] = useState(sizes[1]?.ml ?? 355);
  const [time, setTime] = useState(currentTimeStr);
  const [memo, setMemo] = useState('');
  const [editOpen, setEditOpen] = useState(false);
  // showPicker 미지원 브라우저에서는 시간 입력을 그대로 노출한다
  const [timeInputVisible, setTimeInputVisible] = useState(false);

  // Reset state when opened
  useEffect(() => {
    if (open) {
      const items = getSubTypes(categoryId);
      setSubTypes(items);
      setSelectedSubType(items[0]?.id ?? '');
      const defaultIdx = 1;
      setSelectedSizeIdx(defaultIdx);
      setAmount(sizes[defaultIdx]?.ml ?? 355);
      setTime(currentTimeStr());
      setMemo('');
      setTimeInputVisible(false);
    }
  }, [open, categoryId]);

  // Dialog open/close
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

  // 폴백으로 노출된 시간 입력에 포커스를 옮긴다 (렌더 후에야 실제로 보이므로 이펙트에서)
  useEffect(() => {
    if (timeInputVisible) timeInputRef.current?.focus();
  }, [timeInputVisible]);

  const effectiveMl = calcEffectiveMl(amount, factor);
  const factorPct = Math.round(factor * 100);
  const caffeineMg = calcCaffeineMg(selectedSubType, categoryId, amount);
  const extraWaterMl = calcExtraWaterMl(caffeineMg);

  const handleSizeSelect = (idx: number) => {
    setSelectedSizeIdx(idx);
    setAmount(sizes[idx].ml);
  };

  const handleSubmit = () => {
    onSubmit(categoryId, amount, time);
    onClose();
  };

  const openTimePicker = () => {
    const el = timeInputRef.current;
    if (!el) return;
    if (typeof el.showPicker === 'function') {
      el.showPicker();
      return;
    }
    setTimeInputVisible(true);
  };

  const handleSubTypesSaved = () => {
    const items = getSubTypes(categoryId);
    setSubTypes(items);
    if (!items.find((i) => i.id === selectedSubType)) {
      setSelectedSubType(items[0]?.id ?? '');
    }
  };

  if (!cat) return null;

  const categoryLabel = CATEGORY_LABELS[categoryId] ?? cat.label;

  return (
    <>
      <dialog
        ref={dialogRef}
        className="drink-detail"
        onClick={(e) => {
          if (e.target === e.currentTarget) onClose();
        }}
      >
        <div className="drink-detail__inner">
          {/* Header */}
          <div className="drink-detail__header">
            <span
              className="drink-detail__header-icon"
              style={{ color: `var(${cat.iconVar})` }}
            >
              {createElement(cat.Icon, { size: 20 })}
            </span>
            <div className="drink-detail__header-text">
              <h3 className="drink-detail__title">
                {categoryLabel} 기록
              </h3>
              <p className="drink-detail__subtitle">
                종류와 양을 선택해 주세요
              </p>
            </div>
            <button
              type="button"
              className="drink-detail__close"
              onClick={onClose}
              aria-label="닫기"
            >
              <XIcon />
            </button>
          </div>

          {/* Sub-types */}
          <div className="drink-detail__section">
            <div className="drink-detail__section-header">
              <span className="drink-detail__label">종류</span>
              <span className="drink-detail__label-hint">
                기본 제공 · 수정 가능
              </span>
              <button
                type="button"
                className="drink-detail__edit-link"
                onClick={() => setEditOpen(true)}
              >
                <EditPenIcon />
                편집
              </button>
            </div>
            <div className="drink-detail__chips">
              {subTypes.map((st) => (
                <button
                  key={st.id}
                  type="button"
                  className={`drink-detail__chip ${selectedSubType === st.id ? 'drink-detail__chip--active' : ''}`}
                  style={
                    selectedSubType === st.id
                      ? {
                          background: `var(${cat.colorVar})`,
                          color: '#fff',
                          borderColor: `var(${cat.colorVar})`,
                        }
                      : undefined
                  }
                  onClick={() => setSelectedSubType(st.id)}
                >
                  {st.label}
                </button>
              ))}
              <button
                type="button"
                className="drink-detail__chip drink-detail__chip--add"
                onClick={() => setEditOpen(true)}
              >
                + 추가
              </button>
            </div>
          </div>

          {/* Size presets */}
          <div className="drink-detail__section">
            <span className="drink-detail__label">사이즈</span>
            <div className="drink-detail__sizes">
              {sizes.map((size, i) => (
                <button
                  key={size.label}
                  type="button"
                  className={`drink-detail__size ${selectedSizeIdx === i ? 'drink-detail__size--active' : ''}`}
                  onClick={() => handleSizeSelect(i)}
                >
                  <span className="drink-detail__size-name">
                    {size.label}
                  </span>
                  <span className="drink-detail__size-ml">
                    {size.ml} ml
                  </span>
                </button>
              ))}
            </div>
          </div>

          {/* Amount stepper */}
          <div className="drink-detail__section">
            <span className="drink-detail__label">직접 조절</span>
            <div className="drink-detail__stepper">
              <button
                type="button"
                className="drink-detail__step-btn"
                onClick={() => {
                  setAmount((a) => Math.max(10, a - 10));
                  setSelectedSizeIdx(-1);
                }}
                aria-label="10ml 줄이기"
              >
                <MinusIcon />
              </button>
              <span className="drink-detail__amount">
                {amount}
                <span className="drink-detail__amount-unit">ml</span>
              </span>
              <button
                type="button"
                className="drink-detail__step-btn drink-detail__step-btn--plus"
                onClick={() => {
                  setAmount((a) => a + 10);
                  setSelectedSizeIdx(-1);
                }}
                aria-label="10ml 늘리기"
              >
                <PlusIcon />
              </button>
            </div>
          </div>

          {/* Time + Memo row */}
          <div className="drink-detail__row">
            <div className="drink-detail__field">
              <span className="drink-detail__field-label">기록 시간</span>
              <div className="drink-detail__time-wrap">
                {!timeInputVisible && (
                  <>
                    <span className="drink-detail__time-value">{time}</span>
                    <button
                      type="button"
                      className="drink-detail__time-change"
                      onClick={openTimePicker}
                    >
                      변경
                    </button>
                  </>
                )}
                <input
                  ref={timeInputRef}
                  type="time"
                  className={
                    timeInputVisible ? 'drink-detail__time-input' : 'drink-detail__time-hidden'
                  }
                  aria-label="기록 시간"
                  value={time}
                  onChange={(e) => setTime(e.target.value)}
                  tabIndex={timeInputVisible ? 0 : -1}
                />
              </div>
            </div>
            <div className="drink-detail__field drink-detail__field--memo">
              <span className="drink-detail__field-label">
                메모{' '}
                <span className="drink-detail__field-optional">
                  (선택)
                </span>
              </span>
              <input
                type="text"
                className="drink-detail__memo-input"
                placeholder={`사무실 ${categoryLabel}`}
                value={memo}
                onChange={(e) => setMemo(e.target.value)}
              />
            </div>
          </div>

          {/* Caffeine info */}
          {caffeineMg > 0 && (
            <div className="drink-detail__caffeine">
              <div className="drink-detail__caffeine-header">
                <span className="drink-detail__caffeine-icon">☕</span>
                <span className="drink-detail__caffeine-amount">
                  카페인 약 <strong>{caffeineMg} mg</strong>
                </span>
              </div>
              <p className="drink-detail__caffeine-tip">
                카페인의 이뇨 작용으로 수분이 배출돼요.
                추가로 <strong>물 {extraWaterMl} ml</strong>를 더 마시면 좋아요
              </p>
            </div>
          )}

          {/* Info banner */}
          <div className="drink-detail__info">
            <span className="drink-detail__info-icon">
              <InfoCircleIcon size={16} />
            </span>
            <span>
              {INFO_LABELS[categoryId] ?? '이 음료는'} 수분 환산{' '}
              {factorPct}% 적용 · 목표에 {effectiveMl} ml로 반영돼요
            </span>
          </div>

          {/* Actions */}
          <div className="drink-detail__actions">
            <button
              type="button"
              className="drink-detail__btn drink-detail__btn--cancel"
              onClick={onClose}
            >
              취소
            </button>
            <button
              type="button"
              className="drink-detail__btn drink-detail__btn--submit"
              onClick={handleSubmit}
            >
              {amount} ml 기록하기
            </button>
          </div>
        </div>
      </dialog>

      <SubTypeEditModal
        open={editOpen}
        onClose={() => setEditOpen(false)}
        categoryId={categoryId}
        onSave={handleSubTypesSaved}
      />
    </>
  );
}

/** Small inline pen icon for the "편집" link */
function EditPenIcon() {
  return (
    <svg
      width="12"
      height="12"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2.5"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      style={{ marginRight: 3 }}
    >
      <path d="M17 3a2.83 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z" />
    </svg>
  );
}
