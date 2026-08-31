export interface UserProfile {
  id: string;
  userId: string;
  weightKg: number;
  gender: 'male' | 'female';
  wakeTime: string;
  sleepTime: string;
  dailyGoalMl: number;
  goalIsManual: boolean;
  currentTitle: string;
  notiEnabled: boolean;
  notiStart: string;
  notiEnd: string;
  notiIntervalMin: number;
  createdAt: string;
}

/**
 * 기록 시점의 종류. 종류 목록은 localStorage에 있어 나중에 편집·삭제되거나
 * 다른 기기에서 기본값으로 돌아갈 수 있어, id와 함께 이름을 스냅샷으로 남긴다.
 */
export interface SubTypeSnapshot {
  id: string;
  label: string;
}

export interface DrinkLog {
  id: string;
  userId: string;
  loggedAt: string;
  categoryId: string;
  amountMl: number;
  effectiveMl: number;
  logDate: string;
  subType: SubTypeSnapshot | null;
}

export interface Category {
  id: string;
  label: string;
  factor: number;
  icon: string;
  color: string;
  isDefault: boolean;
}

export type BadgeConditionType = 'daily_goal' | 'streak' | 'total_days' | 'first_log';

export interface Badge {
  id: string;
  userId: string;
  label: string;
  description: string;
  conditionType: BadgeConditionType;
  conditionValue: number;
  achieved: boolean;
  achievedAt: string | null;
}
