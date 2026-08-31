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
import { InfoBanner } from '../components/InfoBanner/InfoBanner';
import { AlertCircleIcon } from '../components/icons/AlertCircleIcon';
import { ProfileHeroCard } from '../features/my/components/ProfileHeroCard/ProfileHeroCard';
import { BadgeGrid } from '../features/my/components/BadgeGrid/BadgeGrid';
import { GoalSettingCard } from '../features/my/components/GoalSettingCard/GoalSettingCard';
import { NotificationSettingsCard } from '../features/my/components/NotificationSettingsCard/NotificationSettingsCard';
import { ProfileEditCard } from '../features/my/components/ProfileEditCard/ProfileEditCard';
import { AccountActions } from '../features/my/components/AccountActions/AccountActions';
import { countBadges } from '../features/my/utils/badges';
import { useAuth } from '../contexts/AuthContext';
import { updateProfile, calcDailyGoal } from '../services/profileService';
import { MAX_NICKNAME_LENGTH } from '../constants/profile';
import { getBadges } from '../services/badgeService';
import { signOut } from '../services/authService';
import {
  getNotificationBlockReason,
  requestNotificationPermission,
} from '../services/notificationService';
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

type EditSheet =
  | null
  | 'nickname'
  | 'weight'
  | 'wake'
  | 'sleep'
  | 'notiStart'
  | 'notiEnd'
  | 'notiInterval';

const INTERVAL_OPTIONS = [15, 30, 60, 120];

export function MyPage() {
  const { user, setUser, loading } = useAuth();
  const navigate = useNavigate();
  const isMobile = useMediaQuery('(max-width: 900px)');

  const [badges, setBadges] = useState<Badge[]>([]);
  const [statsReady, setStatsReady] = useState(false);
  const [activeSheet, setActiveSheet] = useState<EditSheet>(null);
  const [editValue, setEditValue] = useState('');
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);

  // 배지 로드
  useEffect(() => {
    if (!user) return;
    let cancelled = false;
    getBadges(user.userId)
      .then((list) => {
        if (!cancelled) setBadges(list);
      })
      .catch((err) => console.error('배지 조회 실패:', err))
      // 실패해도 표시는 열어준다. 계속 숨기면 원인 없이 빈 칸만 남는다
      .finally(() => {
        if (!cancelled) setStatsReady(true);
      });
    return () => {
      cancelled = true;
    };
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
        setNotice(null);
      } catch (err) {
        // 롤백. 조용히 되돌리면 저장된 것으로 오해하므로 반드시 알린다
        console.error('프로필 저장 실패:', err);
        setUser(prev);
        setNotice('설정을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.');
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

  // 알림 토글. 권한 요청은 사용자의 클릭 안에서만 가능하므로 여기서 처리한다
  const handleNotiToggle = useCallback(
    async (enabled: boolean) => {
      if (!enabled) {
        saveProfile({ notiEnabled: false });
        return;
      }

      const blockReason = getNotificationBlockReason();
      if (blockReason === 'insecure-context') {
        setNotice('보안 연결(HTTPS)이 아니어서 알림을 사용할 수 없어요.');
        return;
      }
      if (blockReason === 'unsupported') {
        setNotice('이 브라우저는 알림을 지원하지 않아요.');
        return;
      }

      const granted = await requestNotificationPermission();
      saveProfile({ notiEnabled: true });
      setNotice(
        granted ? null : '브라우저에서 알림이 차단돼 있어요. 사이트 권한을 허용해 주세요.',
      );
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
      case 'nickname': {
        const next = editValue.trim();
        if (!next) {
          setNotice('닉네임을 입력해 주세요.');
          return;
        }
        saveProfile({ nickname: next });
        break;
      }
      case 'weight': {
        const w = parseFloat(editValue);
        if (isNaN(w) || w <= 0) {
          setNotice('몸무게는 0보다 큰 숫자로 입력해 주세요.');
          return;
        }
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
      const { error: logsError } = await supabase
        .from('drink_logs')
        .delete()
        .eq('user_id', user.userId);
      if (logsError) throw new Error(logsError.message);

      const { error: badgesError } = await supabase
        .from('badges')
        .update({ achieved: false, achieved_at: null })
        .eq('user_id', user.userId);
      if (badgesError) throw new Error(badgesError.message);

      setBadges(await getBadges(user.userId));
      setNotice(null);
    } catch (err) {
      console.error('데이터 초기화 실패:', err);
      setNotice('데이터를 초기화하지 못했어요. 잠시 후 다시 시도해 주세요.');
    }
  }, [user]);

  if (!user) {
    return (
      <AppShell active="my">
        <div className="mypage">
          <h1 className="mypage__title">내정보</h1>
          <p className="mypage__status">
            {loading ? '불러오는 중…' : '프로필을 불러오지 못했어요.'}
          </p>
        </div>
      </AppShell>
    );
  }

  const sheetTitle: Record<string, string> = {
    nickname: '닉네임 수정',
    weight: '몸무게 수정',
    wake: '기상 시간 수정',
    sleep: '취침 시간 수정',
    notiStart: '알림 시작 시간',
    notiEnd: '알림 종료 시간',
    notiInterval: '알림 간격',
  };

  const isTimeSheet =
    activeSheet === 'wake' ||
    activeSheet === 'sleep' ||
    activeSheet === 'notiStart' ||
    activeSheet === 'notiEnd';
  const isTextSheet = activeSheet === 'nickname';
  const isIntervalSheet = activeSheet === 'notiInterval';
  const isEditSheet = activeSheet && !isIntervalSheet;
  const sheetContent = isIntervalSheet ? (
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
        type={isTimeSheet ? 'time' : isTextSheet ? 'text' : 'number'}
        maxLength={isTextSheet ? MAX_NICKNAME_LENGTH : undefined}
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

        {notice && (
          <InfoBanner icon={<AlertCircleIcon size={16} />} role="status">
            {notice}
          </InfoBanner>
        )}

        {/* 프로필 요약 */}
        <ProfileHeroCard
          nickname={user.nickname}
          earnedCount={badgeCounts.earned}
          totalCount={badgeCounts.total}
          statsReady={statsReady}
          isMobile={isMobile}
        />

        {/* 획득한 배지 */}
        <Card>
          <SectionTitle>획득한 배지</SectionTitle>
          <div className="mypage__badge-grid">
            <BadgeGrid badges={badges} />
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
          nickname={user.nickname}
          onNicknameClick={() => openSheet('nickname', user.nickname)}
          onWeightClick={() => openSheet('weight', String(user.weightKg))}
          onWakeClick={() => openSheet('wake', user.wakeTime)}
          onSleepClick={() => openSheet('sleep', user.sleepTime)}
        />

        {/* 계정 액션 */}
        <AccountActions onLogout={handleLogout} onDataReset={() => setConfirmOpen(true)} />

        {/* 편집 시트 */}
        {activeSheet && (
          <SheetWrapper
            open={!!activeSheet}
            onClose={() => setActiveSheet(null)}
            title={sheetTitle[activeSheet]}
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
