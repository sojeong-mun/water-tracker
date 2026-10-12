import { createElement } from 'react';
import { getCategoryById } from '../../../constants/categories';
import { EditIcon } from '../../../components/icons/EditIcon';
import { TrashIcon } from '../../../components/icons/TrashIcon';
import './EntryList.css';

export interface EntryData {
  id: string;
  categoryId: string;
  amount: number;
  /** 진행률 기준량. 카테고리 수분 반영 비율을 적용한 값이다 */
  effectiveMl: number;
  /** 화면 표시용 'HH:mm' */
  time: string;
  /** 기록 시점의 종류 이름. 물·수동 입력에는 없다 */
  subTypeLabel?: string;
  /** 정렬 기준. 표시 문자열로 정렬하면 자정 기록의 순서가 뒤집힌다 */
  loggedAt: string;
}

interface EntryListProps {
  entries: EntryData[];
  onEdit?: (id: string) => void;
  onDelete?: (id: string) => void;
}

export function EntryList({ entries, onEdit, onDelete }: EntryListProps) {
  if (entries.length === 0) {
    return <p className="entry-list__empty">아직 기록이 없어요</p>;
  }

  return (
    <ul className="entry-list">
      {entries.map((entry) => {
        const cat = getCategoryById(entry.categoryId);
        return (
          <li key={entry.id} className="entry-item">
            <span
              className="entry-item__chip"
              style={{
                background: `var(${cat?.tintVar ?? '--cat-water-tint'})`,
                color: `var(${cat?.iconVar ?? '--cat-water-ink'})`,
              }}
            >
              {cat ? createElement(cat.Icon, { size: 16 }) : null}
            </span>
            <div className="entry-item__info">
              <span className="entry-item__label">{cat?.label ?? '물'}</span>
              <span className="entry-item__meta">
                {entry.subTypeLabel ? `${entry.subTypeLabel} · ${entry.time}` : entry.time}
              </span>
            </div>
            <div className="entry-item__value">
              <span className="entry-item__amount">{entry.amount}</span>
              <span className="entry-item__unit">ml</span>
            </div>
            <div className="entry-item__actions">
              {onEdit && (
                <button type="button" className="entry-item__action" onClick={() => onEdit(entry.id)} aria-label="수정">
                  <EditIcon size={14} />
                </button>
              )}
              {onDelete && (
                <button type="button" className="entry-item__action" onClick={() => onDelete(entry.id)} aria-label="삭제">
                  <TrashIcon size={14} />
                </button>
              )}
            </div>
          </li>
        );
      })}
    </ul>
  );
}
