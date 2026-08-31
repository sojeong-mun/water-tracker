import { useState, useCallback, useEffect, useRef } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../components/AppShell/AppShell';
import { Card } from '../components/Card/Card';
import { SectionTitle } from '../components/SectionTitle/SectionTitle';
import { Modal } from '../components/Modal/Modal';
import { BottomSheet } from '../components/BottomSheet/BottomSheet';
import { InfoBanner } from '../components/InfoBanner/InfoBanner';
import { CupGauge } from '../features/home/CupGauge/CupGauge';
import { QuickAddGrid } from '../features/home/QuickAddGrid/QuickAddGrid';
import { ManualEntryButton } from '../features/home/ManualEntryButton/ManualEntryButton';
import { ManualEntrySheet } from '../features/home/ManualEntrySheet/ManualEntrySheet';
import { EditEntrySheet } from '../features/home/EditEntrySheet/EditEntrySheet';
import { EntryList, type EntryData } from '../features/home/EntryList/EntryList';
import { StatChip } from '../features/home/StatChip/StatChip';
import { GoalCompleteModal } from '../features/home/GoalCompleteModal/GoalCompleteModal';
import { DrinkDetailSheet } from '../features/home/DrinkDetailSheet/DrinkDetailSheet';
import { DropletIcon } from '../components/icons/DropletIcon';
import { AlertCircleIcon } from '../components/icons/AlertCircleIcon';
import { useAuth } from '../contexts/AuthContext';
import { addDrinkLog, getDrinkLogsByDate, deleteDrinkLog, updateDrinkLog } from '../services/drinkService';
import { getStreak, syncBadges, getFirstLogCategory } from '../services/badgeService';
import { getCategoryById } from '../constants/categories';
import { calcEffectiveMl } from '../utils/calcEffectiveMl';
import { CATEGORY_DEFAULT_CAFFEINE, calcExtraWaterMl } from '../constants/subtypes';
import { toLocalDateStr } from '../utils/toLocalDateStr';
import { BadgeAchievedModal } from '../features/home/BadgeAchievedModal/BadgeAchievedModal';
import type { DrinkLog, Badge, SubTypeSnapshot } from '../types';
import './Home.css';


/** 마지막 글자에 받침(종성)이 있는지 판별 */
function hasFinalConsonant(str: string): boolean {
  const last = str.charCodeAt(str.length - 1);
  if (last < 0xAC00 || last > 0xD7A3) return false;
  return (last - 0xAC00) % 28 !== 0;
}

/**
 * 'HH:mm' 24시간 표기.
 * toLocaleTimeString('ko-KR', { hour12: false })은 자정을 "24:05"로 반환해
 * 정렬·time 입력값을 모두 깨뜨리므로 직접 조립한다.
 */
function formatTime(date: Date): string {
  return `${String(date.getHours()).padStart(2, '0')}:${String(date.getMinutes()).padStart(2, '0')}`;
}

/** 'YYYY-MM-DD' + 'HH:mm' → ISO 문자열. 시간이 유효하지 않으면 null */
function toIsoAt(dateStr: string, time: string): string | null {
  const d = new Date(`${dateStr}T${time}:00`);
  return Number.isNaN(d.getTime()) ? null : d.toISOString();
}

function formatDate(date: Date): string {
  const m = date.getMonth() + 1;
  const d = date.getDate();
  const weekday = ['일요일', '월요일', '화요일', '수요일', '목요일', '금요일', '토요일'][date.getDay()];
  return `${m}월 ${d}일 ${weekday}`;
}

function formatDateShort(date: Date): string {
  const m = date.getMonth() + 1;
  const d = date.getDate();
  const weekday = ['일', '월', '화', '수', '목', '금', '토'][date.getDay()];
  return `${m}월 ${d}일 ${weekday}`;
}

function useMediaQuery(query: string): boolean {
  const [matches, setMatches] = useState(() => window.matchMedia(query).matches);

  useEffect(() => {
    const mql = window.matchMedia(query);
    const handler = (e: MediaQueryListEvent) => setMatches(e.matches);
    mql.addEventListener('change', handler);
    return () => mql.removeEventListener('change', handler);
  }, [query]);

  return matches;
}

function logToEntry(log: DrinkLog): EntryData {
  return {
    id: log.id,
    categoryId: log.categoryId,
    amount: log.amountMl,
    time: formatTime(new Date(log.loggedAt)),
    loggedAt: log.loggedAt,
    subTypeLabel: log.subType?.label,
  };
}

const byLoggedAt = (a: EntryData, b: EntryData) => a.loggedAt.localeCompare(b.loggedAt);

export function Home() {
  const { user } = useAuth();
  const navigate = useNavigate();
  const [entries, setEntries] = useState<EntryData[]>([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);
  const [reloadKey, setReloadKey] = useState(0);
  const [saving, setSaving] = useState(false);
  const [showToast, setShowToast] = useState(true);
  const [sheetOpen, setSheetOpen] = useState(false);
  const [editingEntry, setEditingEntry] = useState<EntryData | null>(null);
  const [streak, setStreak] = useState(0);
  const [goalModalOpen, setGoalModalOpen] = useState(false);
  const [detailCategoryId, setDetailCategoryId] = useState<string | null>(null);
  const [badgeQueue, setBadgeQueue] = useState<{ badge: Badge; description: string }[]>([]);
  const [activeBadgePopup, setActiveBadgePopup] = useState<{ badge: Badge; description: string } | null>(null);
  const goalShownRef = useRef(false);
  const prevTotalRef = useRef<number | null>(null);
  const savingRef = useRef(false);
  const isMobile = useMediaQuery('(max-width: 900px)');

  const baseGoal = user?.dailyGoalMl ?? 2000;
  const total = entries.reduce((sum, e) => sum + e.amount, 0);

  // 카페인 보충 물 계산
  const todayCaffeineMg = entries.reduce((sum, e) => {
    const per100 = CATEGORY_DEFAULT_CAFFEINE[e.categoryId] ?? 0;
    return sum + Math.round((per100 / 100) * e.amount);
  }, 0);
  const caffeineExtraWater = calcExtraWaterMl(todayCaffeineMg);
  const goal = baseGoal + caffeineExtraWater;

  const pct = Math.min(100, Math.round((total / goal) * 100));
  const remaining = Math.max(0, goal - total);

  // 순수 물 비율 계산
  const waterAmount = entries
    .filter((e) => e.categoryId === 'water')
    .reduce((sum, e) => sum + e.amount, 0);
  const waterPct = total > 0 ? Math.round((waterAmount / total) * 100) : 0;

  const today = toLocalDateStr();

  // 배지 큐에서 다음 팝업 표시
  useEffect(() => {
    if (!activeBadgePopup && badgeQueue.length > 0) {
      setActiveBadgePopup(badgeQueue[0]);
      setBadgeQueue((q) => q.slice(1));
    }
  }, [activeBadgePopup, badgeQueue]);

  // 날짜가 바뀌면 축하 모달을 다시 띄울 수 있게 초기화
  useEffect(() => {
    goalShownRef.current = false;
    prevTotalRef.current = null;
  }, [today]);

  // 오늘 기록 조회 (서버가 logged_at 오름차순으로 정렬해 내려준다)
  useEffect(() => {
    if (!user) return;
    let cancelled = false;
    setLoading(true);
    getDrinkLogsByDate(user.userId, today)
      .then((logs) => {
        if (cancelled) return;
        setEntries(logs.map(logToEntry));
        setLoadError(false);
      })
      .catch((err) => {
        if (cancelled) return;
        console.error('오늘 기록 조회 실패:', err);
        setLoadError(true);
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [user, today, reloadKey]);

  // 연속 달성일 조회
  useEffect(() => {
    if (!user) return;
    let cancelled = false;
    getStreak(user.userId)
      .then((value) => {
        if (!cancelled) setStreak(value);
      })
      .catch((err) => console.error('연속 달성일 조회 실패:', err));
    return () => {
      cancelled = true;
    };
  }, [user, reloadKey]);

  // 목표 달성 판정. 콜백 안에서 하면 goal이 생성 시점 값으로 고정되므로 이펙트에서 최신 값으로 본다
  useEffect(() => {
    if (loading) return;
    const prev = prevTotalRef.current;
    prevTotalRef.current = total;
    if (prev === null) return; // 첫 로드는 판정하지 않는다
    if (prev < goal && total >= goal && !goalShownRef.current) {
      goalShownRef.current = true;
      setGoalModalOpen(true);
    }
  }, [loading, total, goal]);

  const addEntry = useCallback(
    async (
      categoryId: string,
      amount: number,
      loggedAt?: string,
      subType?: SubTypeSnapshot | null,
    ) => {
      if (!user || savingRef.current) return;
      savingRef.current = true;
      setSaving(true);
      try {
        const cat = getCategoryById(categoryId);
        const factor = cat?.factor ?? 1;
        const effectiveMl = calcEffectiveMl(amount, factor);

        const log = await addDrinkLog(
          user.userId,
          categoryId,
          amount,
          effectiveMl,
          loggedAt,
          subType,
        );
        setEntries((prev) => [...prev, logToEntry(log)].sort(byLoggedAt));
        setActionError(null);

        // 배지 판정과 연속일 계산이 같은 집계를 쓰므로 한 번에 받는다
        const { streak: nextStreak, newBadges } = await syncBadges(user.userId);
        setStreak(nextStreak);

        if (newBadges.length > 0) {
          const popups: { badge: Badge; description: string }[] = [];
          for (const b of newBadges) {
            let desc = b.description;
            if (b.conditionType === 'first_log') {
              const firstCatId = await getFirstLogCategory(user.userId);
              const firstCat = firstCatId ? getCategoryById(firstCatId) : null;
              const catLabel = firstCat?.label ?? '음료';
              const josa = hasFinalConsonant(catLabel) ? '을' : '를';
              desc = `처음으로 ${catLabel}${josa} 마셨습니다!`;
            } else if (b.conditionType === 'streak' && b.conditionValue === 5) {
              desc = `5일 연속 목표 달성에 성공하셨습니다!`;
            }
            popups.push({ badge: b, description: desc });
          }
          setBadgeQueue((prev) => [...prev, ...popups]);
        }
      } catch (err) {
        console.error('기록 추가 실패:', err);
        setActionError('기록을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.');
      } finally {
        savingRef.current = false;
        setSaving(false);
      }
    },
    [user],
  );

  const deleteEntry = useCallback(
    async (id: string) => {
      if (!user) return;
      try {
        await deleteDrinkLog(user.userId, id);
        setEntries((prev) => prev.filter((e) => e.id !== id));
        setActionError(null);
        getStreak(user.userId)
          .then(setStreak)
          .catch((err) => console.error('연속 달성일 조회 실패:', err));
      } catch (err) {
        console.error('기록 삭제 실패:', err);
        setActionError('기록을 삭제하지 못했어요. 잠시 후 다시 시도해 주세요.');
      }
    },
    [user],
  );

  const handleEdit = useCallback(
    (id: string) => {
      const entry = entries.find((e) => e.id === id);
      if (entry) setEditingEntry(entry);
    },
    [entries],
  );

  const handleEditSubmit = useCallback(
    async (entryId: string, categoryId: string, amount: number, time: string) => {
      if (!user) return;

      const loggedAt = toIsoAt(today, time);
      if (!loggedAt) {
        setActionError('시간을 다시 입력해 주세요.');
        return;
      }

      try {
        const cat = getCategoryById(categoryId);
        const factor = cat?.factor ?? 1;
        const effectiveMl = calcEffectiveMl(amount, factor);

        // 카테고리를 바꾸면 기존 종류가 맞지 않게 되므로 비운다. 그대로면 유지한다
        const categoryChanged = categoryId !== editingEntry?.categoryId;

        const updated = await updateDrinkLog(user.userId, entryId, {
          categoryId,
          amountMl: amount,
          effectiveMl,
          loggedAt,
          subType: categoryChanged ? null : undefined,
        });

        const newEntry = logToEntry(updated);
        setEntries((prev) => prev.map((e) => (e.id === entryId ? newEntry : e)).sort(byLoggedAt));
        setEditingEntry(null);
        setActionError(null);

        getStreak(user.userId)
          .then(setStreak)
          .catch((err) => console.error('연속 달성일 조회 실패:', err));
      } catch (err) {
        console.error('기록 수정 실패:', err);
        setActionError('기록을 수정하지 못했어요. 잠시 후 다시 시도해 주세요.');
      }
    },
    [user, today, editingEntry],
  );

  const handleQuickAdd = useCallback(
    (categoryId: string, amount: number) => {
      if (categoryId === 'water') {
        addEntry(categoryId, amount);
      } else {
        setDetailCategoryId(categoryId);
      }
    },
    [addEntry],
  );

  const handleDetailSubmit = useCallback(
    (categoryId: string, amount: number, time: string, subType: SubTypeSnapshot | null) => {
      addEntry(categoryId, amount, toIsoAt(today, time) ?? undefined, subType);
    },
    [addEntry, today],
  );

  const handleManualSubmit = useCallback(
    (categoryId: string, amount: number) => {
      addEntry(categoryId, amount);
      setSheetOpen(false);
    },
    [addEntry],
  );

  const manualSheet = <ManualEntrySheet onSubmit={handleManualSubmit} />;
  const editSheet = editingEntry ? (
    <EditEntrySheet
      entryId={editingEntry.id}
      initialCategoryId={editingEntry.categoryId}
      initialAmount={editingEntry.amount}
      initialTime={editingEntry.time}
      onSubmit={handleEditSubmit}
    />
  ) : null;

  const now = new Date();

  return (
    <AppShell active="home">
      <div className="home">
        {/* Header */}
        <div className="home__header">
          <div className="home__header-left">
            <h1 className="home__title">오늘</h1>
            <span className="home__date">
              {isMobile ? formatDateShort(now) : formatDate(now)}
            </span>
          </div>
          {showToast ? (
            <div className="home__toast">
              <span className="home__toast-icon">
                <DropletIcon size={16} />
              </span>
              <span className="home__toast-text">물 마실 시간이에요!</span>
              <button
                type="button"
                className="home__toast-close"
                onClick={() => setShowToast(false)}
                aria-label="닫기"
              >
                &times;
              </button>
            </div>
          ) : isMobile ? (
            <StatChip label={`연속 ${streak}일 🔥`} />
          ) : null}
        </div>

        {/* 조회 실패 / 저장 실패 안내 */}
        {loadError && (
          <InfoBanner icon={<AlertCircleIcon size={16} />} role="status">
            기록을 불러오지 못했어요.{' '}
            <button
              type="button"
              className="home__retry"
              onClick={() => setReloadKey((k) => k + 1)}
            >
              다시 시도
            </button>
          </InfoBanner>
        )}
        {actionError && (
          <InfoBanner icon={<AlertCircleIcon size={16} />} role="status">
            {actionError}
          </InfoBanner>
        )}

        {/* Gauge Card */}
        <Card>
          <div className={`home__gauge-card ${isMobile ? 'home__gauge-card--mobile' : ''}`}>
            <CupGauge current={total} goal={goal} size={isMobile ? 'lg' : 'sm'} />
            <div className="home__gauge-info">
              {loading ? (
                <p className="home__loading">오늘 기록을 불러오는 중…</p>
              ) : (
                <>
                  <span className="home__pct">{pct}%</span>
                  <p className="home__gauge-desc">
                    목표까지 <b>{remaining.toLocaleString()} ml</b> 남았어요
                  </p>
                  {caffeineExtraWater > 0 && (
                    <div className="home__caffeine-extra">
                      <span className="home__caffeine-extra-icon">☕</span>
                      <span>
                        카페인 {todayCaffeineMg}mg 섭취 · 물 <strong>+{caffeineExtraWater} ml</strong> 목표 추가
                      </span>
                    </div>
                  )}
                  <div className="home__stat-combined">
                    <span className="home__stat-combined-item">
                      <span className="home__stat-combined-label">연속 달성</span>
                      <span className="home__stat-combined-value">{streak}일</span>
                    </span>
                    <span className="home__stat-combined-divider" />
                    <span className="home__stat-combined-item">
                      <span className="home__stat-combined-label">오늘 기록</span>
                      <span className="home__stat-combined-value">{entries.length}회</span>
                    </span>
                  </div>
                </>
              )}
            </div>
          </div>
        </Card>

        {/* Quick Add */}
        <div className="home__quick-section">
          <SectionTitle>빠른 기록</SectionTitle>
          <QuickAddGrid onAdd={handleQuickAdd} disabled={saving} />
          <ManualEntryButton onClick={() => setSheetOpen(true)} />
        </div>

        {/* Entry List */}
        {!loading && entries.length > 0 && (
          <div className="home__entry-section">
            <SectionTitle trailing={<span>{entries.length}건</span>}>오늘 기록</SectionTitle>
            <EntryList entries={entries} onEdit={handleEdit} onDelete={deleteEntry} />
          </div>
        )}

        {/* Manual Entry: Modal (desktop) / BottomSheet (mobile) */}
        {isMobile ? (
          <BottomSheet open={sheetOpen} onClose={() => setSheetOpen(false)} title="직접 입력">
            {manualSheet}
          </BottomSheet>
        ) : (
          <Modal open={sheetOpen} onClose={() => setSheetOpen(false)} title="직접 입력">
            {manualSheet}
          </Modal>
        )}

        {/* Edit Entry: Modal (desktop) / BottomSheet (mobile) */}
        {isMobile ? (
          <BottomSheet open={!!editingEntry} onClose={() => setEditingEntry(null)} title="기록 수정">
            {editSheet}
          </BottomSheet>
        ) : (
          <Modal open={!!editingEntry} onClose={() => setEditingEntry(null)} title="기록 수정">
            {editSheet}
          </Modal>
        )}

        {/* Goal Complete Modal */}
        <GoalCompleteModal
          open={goalModalOpen}
          onClose={() => setGoalModalOpen(false)}
          goal={goal}
          total={total}
          streak={streak}
          entryCount={entries.length}
          waterPct={waterPct}
          onViewReport={() => { setGoalModalOpen(false); navigate('/report'); }}
        />

        {/* Badge Achieved Popup */}
        <BadgeAchievedModal
          open={!!activeBadgePopup}
          onClose={() => setActiveBadgePopup(null)}
          badge={activeBadgePopup?.badge ?? null}
          description={activeBadgePopup?.description}
        />

        {/* Drink Detail Sheet (non-water categories) */}
        {detailCategoryId && (
          <DrinkDetailSheet
            open={!!detailCategoryId}
            onClose={() => setDetailCategoryId(null)}
            categoryId={detailCategoryId}
            onSubmit={handleDetailSubmit}
          />
        )}
      </div>
    </AppShell>
  );
}
