import { useState, useEffect, useCallback } from 'react';
import { useNavigate } from 'react-router-dom';
import { AppShell } from '../components/AppShell/AppShell';
import { Card } from '../components/Card/Card';
import { SectionTitle } from '../components/SectionTitle/SectionTitle';
import { Modal } from '../components/Modal/Modal';
import { BottomSheet } from '../components/BottomSheet/BottomSheet';
import { TextField } from '../components/TextField/TextField';
import { Button } from '../components/Button/Button';
import { ConfirmDialog } from '../components/ConfirmDialog/ConfirmDialog';
import { ProfileHeroCard } from '../features/my/components/ProfileHeroCard/ProfileHeroCard';
import { BadgeGrid } from '../features/my/components/BadgeGrid/BadgeGrid';
import { GoalSettingCard } from '../features/my/components/GoalSettingCard/GoalSettingCard';
import { NotificationSettingsCard } from '../features/my/components/NotificationSettingsCard/NotificationSettingsCard';
import { ProfileEditCard } from '../features/my/components/ProfileEditCard/ProfileEditCard';
import { AccountActions } from '../features/my/components/AccountActions/AccountActions';
import { countBadges } from '../features/my/utils/badges';
import { useAuth } from '../contexts/AuthContext';
import { updateProfile, calcDailyGoal } from '../services/profileService';
import { getBadges } from '../services/badgeService';
import { signOut } from '../services/authService';
import { supabase } from '../services/supabaseClient';
import type { Badge } from '../types';
import './MyPage.css';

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

type EditSheet = null | 'weight' | 'wake' | 'sleep' | 'notiStart' | 'notiEnd' | 'notiInterval' | 'badgeDetail';

const INTERVAL_OPTIONS = [15, 30, 60, 120];

export function MyPage() {
  const { user, setUser } = useAuth();
  const navigate = useNavigate();
  const isMobile = useMediaQuery('(max-width: 900px)');

  const [badges, setBadges] = useState<Badge[]>([]);
  const [activeSheet, setActiveSheet] = useState<EditSheet>(null);
  const [editValue, setEditValue] = useState('');
  const [selectedBadge, setSelectedBadge] = useState<Badge | null>(null);
  const [confirmOpen, setConfirmOpen] = useState(false);

  // 배지 로드
  useEffect(() => {
    if (!user) return;
    getBadges(user.userId).then(setBadges).catch(console.error);
  }, [user]);

  const badgeCounts = countBadges(badges);

  // 낙관적 업데이트 헬퍼
  const saveProfile = useCallback(
    async (updates: Parameters<typeof updateProfile>[1]) => {
      if (!user) return;
      const prev = { ...user };
      // 낙관적 업데이트
      setUser({ ...user, ...updates });
      try {
        const updated = await updateProfile(user.userId, updates);
        setUser(updated);
      } catch {
        // 롤백
        setUser(prev);
      }
    },
    [user, setUser],
  );

  // 목표 모드 변경
  const handleGoalModeChange = useCallback(
    (mode: 'auto' | 'manual') => {
      if (!user) return;
      const isManual = mode === 'manual';
      const amountMl = isManual ? user.dailyGoalMl : calcDailyGoal(user.weightKg);
      saveProfile({ goalIsManual: isManual, dailyGoalMl: amountMl });
    },
    [user, saveProfile],
  );

  // 목표량 변경 (수동)
  const handleGoalAmountChange = useCallback(
    (amount: number) => {
      saveProfile({ dailyGoalMl: amount });
    },
    [saveProfile],
  );

  // 알림 토글
  const handleNotiToggle = useCallback(
    (enabled: boolean) => {
      saveProfile({ notiEnabled: enabled });
    },
    [saveProfile],
  );

  // 시트 열기 헬퍼
  const openSheet = (sheet: EditSheet, initialValue: string) => {
    setEditValue(initialValue);
    setActiveSheet(sheet);
  };

  // 시트에서 저장
  const handleSheetSave = useCallback(() => {
    if (!user) return;
    switch (activeSheet) {
      case 'weight': {
        const w = parseFloat(editValue);
        if (isNaN(w) || w <= 0) return;
        const updates: Record<string, unknown> = { weightKg: w };
        if (!user.goalIsManual) {
          (updates as Record<string, unknown>).dailyGoalMl = calcDailyGoal(w);
        }
        saveProfile(updates as Parameters<typeof updateProfile>[1]);
        break;
      }
      case 'wake':
        saveProfile({ wakeTime: editValue });
        break;
      case 'sleep':
        saveProfile({ sleepTime: editValue });
        break;
      case 'notiStart':
        saveProfile({ notiStart: editValue });
        break;
      case 'notiEnd':
        saveProfile({ notiEnd: editValue });
        break;
      case 'notiInterval': {
        const interval = parseInt(editValue, 10);
        if (!isNaN(interval)) saveProfile({ notiIntervalMin: interval });
        break;
      }
    }
    setActiveSheet(null);
  }, [activeSheet, editValue, user, saveProfile]);

  // 배지 클릭
  const handleBadgeClick = (badge: Badge) => {
    setSelectedBadge(badge);
    setActiveSheet('badgeDetail');
  };

  // 로그아웃
  const handleLogout = useCallback(async () => {
    await signOut();
    setUser(null);
    navigate('/login');
  }, [setUser, navigate]);

  // 데이터 초기화
  const handleDataReset = useCallback(async () => {
    if (!user) return;
    try {
      await supabase.from('drink_logs').delete().eq('user_id', user.userId);
      await supabase.from('badges').update({ achieved: false, achieved_at: null }).eq('user_id', user.userId);
      getBadges(user.userId).then(setBadges);
    } catch (err) {
      console.error('데이터 초기화 실패:', err);
    }
  }, [user]);

  if (!user) return null;

  const sheetTitle: Record<string, string> = {
    weight: '몸무게 수정',
    wake: '기상 시간 수정',
    sleep: '취침 시간 수정',
    notiStart: '알림 시작 시간',
    notiEnd: '알림 종료 시간',
    notiInterval: '알림 간격',
  };

  const isTimeSheet = activeSheet === 'wake' || activeSheet === 'sleep' || activeSheet === 'notiStart' || activeSheet === 'notiEnd';
  const isIntervalSheet = activeSheet === 'notiInterval';
  const isBadgeSheet = activeSheet === 'badgeDetail';
  const isEditSheet = activeSheet && !isBadgeSheet;

  const sheetContent = isBadgeSheet ? (
    <div className="mypage-sheet">
      {selectedBadge && (
        <>
          <p className="mypage-sheet__badge-label">
            {selectedBadge.achieved ? '획득 완료' : '미획득'}
          </p>
          <p className="mypage-sheet__text">{selectedBadge.description}</p>
          {selectedBadge.achievedAt && (
            <p className="mypage-sheet__sub">
              획득일: {new Date(selectedBadge.achievedAt).toLocaleDateString('ko-KR')}
            </p>
          )}
        </>
      )}
    </div>
  ) : isIntervalSheet ? (
    <div className="mypage-sheet">
      <div className="mypage-sheet__interval-options">
        {INTERVAL_OPTIONS.map((min) => (
          <button
            key={min}
            type="button"
            className={`mypage-sheet__interval-btn ${String(min) === editValue ? 'mypage-sheet__interval-btn--active' : ''}`}
            onClick={() => setEditValue(String(min))}
          >
            {min}분
          </button>
        ))}
      </div>
      <Button fullWidth onClick={handleSheetSave}>
        저장
      </Button>
    </div>
  ) : isEditSheet ? (
    <div className="mypage-sheet">
      <TextField
        label={sheetTitle[activeSheet] ?? ''}
        type={isTimeSheet ? 'time' : 'number'}
        value={editValue}
        onChange={(e) => setEditValue(e.target.value)}
        suffix={activeSheet === 'weight' ? 'kg' : undefined}
      />
      <Button fullWidth onClick={handleSheetSave}>
        저장
      </Button>
    </div>
  ) : null;

  const SheetWrapper = isMobile ? BottomSheet : Modal;

  return (
    <AppShell active="my">
      <div className="mypage">
        <h1 className="mypage__title">내정보</h1>

        {/* 프로필 요약 */}
        <ProfileHeroCard
          currentTitle={user.currentTitle}
          earnedCount={badgeCounts.earned}
          totalCount={badgeCounts.total}
          isMobile={isMobile}
        />

        {/* 리워드 배지 */}
        <Card>
          <SectionTitle>
            리워드 배지
          </SectionTitle>
          <div className="mypage__badge-grid">
            <BadgeGrid badges={badges} onBadgeClick={handleBadgeClick} />
          </div>
        </Card>

        {/* 목표 설정 */}
        <GoalSettingCard
          mode={user.goalIsManual ? 'manual' : 'auto'}
          amountMl={user.dailyGoalMl}
          weightKg={user.weightKg}
          isMobile={isMobile}
          onModeChange={handleGoalModeChange}
          onAmountChange={handleGoalAmountChange}
        />

        {/* 인앱 알림 */}
        <NotificationSettingsCard
          enabled={user.notiEnabled}
          startAt={user.notiStart}
          endAt={user.notiEnd}
          intervalMin={user.notiIntervalMin}
          onToggle={handleNotiToggle}
          onStartClick={() => openSheet('notiStart', user.notiStart)}
          onEndClick={() => openSheet('notiEnd', user.notiEnd)}
          onIntervalClick={() => openSheet('notiInterval', String(user.notiIntervalMin))}
        />

        {/* 프로필 편집 */}
        <ProfileEditCard
          weightKg={user.weightKg}
          wakeTime={user.wakeTime}
          sleepTime={user.sleepTime}
          onWeightClick={() => openSheet('weight', String(user.weightKg))}
          onWakeClick={() => openSheet('wake', user.wakeTime)}
          onSleepClick={() => openSheet('sleep', user.sleepTime)}
        />

        {/* 계정 액션 */}
        <AccountActions
          onLogout={handleLogout}
          onDataReset={() => setConfirmOpen(true)}
        />

        {/* 편집 시트 */}
        {activeSheet && (
          <SheetWrapper
            open={!!activeSheet}
            onClose={() => setActiveSheet(null)}
            title={isBadgeSheet ? selectedBadge?.label : sheetTitle[activeSheet]}
          >
            {sheetContent}
          </SheetWrapper>
        )}

        {/* 데이터 초기화 확인 */}
        <ConfirmDialog
          open={confirmOpen}
          onClose={() => setConfirmOpen(false)}
          title="데이터 초기화"
          message="모든 기록이 삭제됩니다. 이 작업은 되돌릴 수 없습니다."
          confirmLabel="삭제"
          cancelLabel="취소"
          danger
          onConfirm={handleDataReset}
        />
      </div>
    </AppShell>
  );
}
