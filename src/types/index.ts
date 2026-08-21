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

export interface DrinkLog {
  id: string;
  userId: string;
  loggedAt: string;
  categoryId: string;
  amountMl: number;
  effectiveMl: number;
  logDate: string;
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
