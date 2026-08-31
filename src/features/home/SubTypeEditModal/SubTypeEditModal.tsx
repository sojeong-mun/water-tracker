import { useState, useEffect, useRef, createElement } from 'react';
import { CATEGORIES } from '../../../constants/categories';
import {
  DEFAULT_SUBTYPES,
  MAX_SUBTYPE_LABEL,
  getSubTypes,
  saveSubTypes,
  type SubTypeItem,
} from '../../../constants/subtypes';
import { XIcon } from '../../../components/icons/XIcon';
import { EditIcon } from '../../../components/icons/EditIcon';
import { TrashIcon } from '../../../components/icons/TrashIcon';
import { PlusIcon } from '../../../components/icons/PlusIcon';
import './SubTypeEditModal.css';

interface EditableItem extends SubTypeItem {
  deleted: boolean;
}

interface SubTypeEditModalProps {
  open: boolean;
  onClose: () => void;
  categoryId: string;
  onSave: () => void;
}

const CATEGORY_LABELS: Record<string, string> = {
  coffee: '커피',
  tea: '차',
  drink: '음료',
};

let nextId = Date.now();
function genId() {
  return `custom-${nextId++}`;
}

export function SubTypeEditModal({
  open,
  onClose,
  categoryId,
  onSave,
}: SubTypeEditModalProps) {
  const dialogRef = useRef<HTMLDialogElement>(null);
  const cat = CATEGORIES.find((c) => c.id === categoryId);

  const [items, setItems] = useState<EditableItem[]>([]);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [editingLabel, setEditingLabel] = useState('');
  const [newLabel, setNewLabel] = useState('');

  useEffect(() => {
    if (open) {
      const loaded = getSubTypes(categoryId).map((item) => ({
        ...item,
        deleted: false,
      }));
      setItems(loaded);
      setEditingId(null);
      setEditingLabel('');
      setNewLabel('');
    }
  }, [open, categoryId]);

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

  const startEdit = (item: EditableItem) => {
    setEditingId(item.id);
    setEditingLabel(item.label);
  };

  const commitEdit = () => {
    if (!editingId || !editingLabel.trim()) return;
    setItems((prev) =>
      prev.map((it) =>
        it.id === editingId ? { ...it, label: editingLabel.trim() } : it,
      ),
    );
    setEditingId(null);
    setEditingLabel('');
  };

  const toggleDelete = (id: string) => {
    setItems((prev) =>
      prev.map((it) => (it.id === id ? { ...it, deleted: !it.deleted } : it)),
    );
  };

  const addItem = () => {
    const label = newLabel.trim();
    if (!label) return;
    setItems((prev) => [
      ...prev,
      { id: genId(), label, isDefault: false, deleted: false },
    ]);
    setNewLabel('');
  };

  const resetToDefaults = () => {
    const defaults = (DEFAULT_SUBTYPES[categoryId] ?? []).map((item) => ({
      ...item,
      deleted: false,
    }));
    setItems(defaults);
    setEditingId(null);
  };

  const handleSave = () => {
    commitEdit();
    const result: SubTypeItem[] = items
      .filter((it) => !it.deleted)
      .map(({ deleted: _, ...rest }) => rest);
    saveSubTypes(categoryId, result);
    onSave();
    onClose();
  };

  const categoryLabel = CATEGORY_LABELS[categoryId] ?? cat?.label ?? '';
  const placeholder =
    categoryId === 'coffee'
      ? '디카프'
      : categoryId === 'tea'
        ? '루이보스'
        : '스무디';

  return (
    <dialog
      ref={dialogRef}
      className="subtype-edit"
      onClick={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div className="subtype-edit__inner">
        {/* Header */}
        <div className="subtype-edit__header">
          {cat && (
            <span
              className="subtype-edit__header-icon"
              style={{ color: `var(${cat.iconVar})` }}
            >
              {createElement(cat.Icon, { size: 20 })}
            </span>
          )}
          <div className="subtype-edit__header-text">
            <h3 className="subtype-edit__title">
              {categoryLabel} 종류 편집
            </h3>
            <p className="subtype-edit__subtitle">
              이름 변경 · 순서 이동 · 삭제 · 추가
            </p>
          </div>
          <button
            type="button"
            className="subtype-edit__close"
            onClick={onClose}
            aria-label="닫기"
          >
            <XIcon />
          </button>
        </div>

        {/* Item list */}
        <div className="subtype-edit__list">
          {items.map((item) => {
            const isEditing = editingId === item.id;
            return (
              <div
                key={item.id}
                className={`subtype-edit__item ${isEditing ? 'subtype-edit__item--editing' : ''} ${item.deleted ? 'subtype-edit__item--deleted' : ''}`}
              >
                <span className="subtype-edit__grip">≡</span>

                {isEditing ? (
                  <>
                    <input
                      className="subtype-edit__input"
                      maxLength={MAX_SUBTYPE_LABEL}
                      value={editingLabel}
                      onChange={(e) => setEditingLabel(e.target.value)}
                      onKeyDown={(e) => {
                        if (e.key === 'Enter') commitEdit();
                      }}
                      onBlur={commitEdit}
                      autoFocus
                    />
                    <span className="subtype-edit__badge subtype-edit__badge--editing">
                      이름 수정 중
                    </span>
                  </>
                ) : item.deleted ? (
                  <>
                    <span className="subtype-edit__label subtype-edit__label--struck">
                      {item.label}
                    </span>
                    <button
                      type="button"
                      className="subtype-edit__undo"
                      onClick={() => toggleDelete(item.id)}
                    >
                      되돌리기
                    </button>
                  </>
                ) : (
                  <>
                    <span className="subtype-edit__label">{item.label}</span>
                    {item.isDefault && (
                      <span className="subtype-edit__badge">기본</span>
                    )}
                    <button
                      type="button"
                      className="subtype-edit__icon-btn"
                      onClick={() => startEdit(item)}
                      aria-label="수정"
                    >
                      <EditIcon size={14} />
                    </button>
                    <button
                      type="button"
                      className="subtype-edit__icon-btn subtype-edit__icon-btn--danger"
                      onClick={() => toggleDelete(item.id)}
                      aria-label="삭제"
                    >
                      <TrashIcon size={14} />
                    </button>
                  </>
                )}
              </div>
            );
          })}
        </div>

        {/* Add new */}
        <div className="subtype-edit__add-row">
          <span className="subtype-edit__add-icon">
            <PlusIcon size={16} />
          </span>
          <input
            className="subtype-edit__add-input"
            maxLength={MAX_SUBTYPE_LABEL}
            placeholder={`새 종류 이름 입력 (예: ${placeholder})`}
            value={newLabel}
            onChange={(e) => setNewLabel(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter') addItem();
            }}
          />
          <button
            type="button"
            className="subtype-edit__add-btn"
            onClick={addItem}
            disabled={!newLabel.trim()}
          >
            추가
          </button>
        </div>

        {/* Reset */}
        <div className="subtype-edit__reset-row">
          <span className="subtype-edit__reset-label">
            기본 목록으로 되돌리기
          </span>
          <button
            type="button"
            className="subtype-edit__reset-btn"
            onClick={resetToDefaults}
          >
            초기화
          </button>
        </div>

        {/* Actions */}
        <div className="subtype-edit__actions">
          <button
            type="button"
            className="subtype-edit__btn subtype-edit__btn--cancel"
            onClick={onClose}
          >
            취소
          </button>
          <button
            type="button"
            className="subtype-edit__btn subtype-edit__btn--save"
            onClick={handleSave}
          >
            저장
          </button>
        </div>
      </div>
    </dialog>
  );
}
