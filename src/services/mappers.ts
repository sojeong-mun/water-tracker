import type { UserProfile, DrinkLog, Badge, BadgeConditionType } from '../types';

// eslint-disable-next-line @typescript-eslint/no-explicit-any
type Row = Record<string, any>;

/** DB row (snake_case) → UserProfile (camelCase) */
export function toProfile(row: Row): UserProfile {
  return {
    id: row.id,
    userId: row.user_id,
    weightKg: Number(row.weight_kg),
    gender: row.gender,
    wakeTime: row.wake_time,
    sleepTime: row.sleep_time,
    dailyGoalMl: row.daily_goal_ml,
    goalIsManual: row.goal_is_manual,
    nickname: row.nickname ?? row.current_title ?? '',
    notiEnabled: row.noti_enabled,
    notiStart: row.noti_start,
    notiEnd: row.noti_end,
    notiIntervalMin: row.noti_interval_min,
    createdAt: row.created_at,
  };
}

/** Partial<UserProfile> (camelCase) → DB row (snake_case) */
export function profileToRow(profile: Partial<UserProfile>): Row {
  const map: Record<string, string> = {
    weightKg: 'weight_kg',
    gender: 'gender',
    wakeTime: 'wake_time',
    sleepTime: 'sleep_time',
    dailyGoalMl: 'daily_goal_ml',
    goalIsManual: 'goal_is_manual',
    nickname: 'nickname',
    notiEnabled: 'noti_enabled',
    notiStart: 'noti_start',
    notiEnd: 'noti_end',
    notiIntervalMin: 'noti_interval_min',
  };
  const row: Row = {};
  for (const [key, value] of Object.entries(profile)) {
    const col = map[key];
    if (col) row[col] = value;
  }
  return row;
}

/** DB row → DrinkLog */
export function toDrinkLog(row: Row): DrinkLog {
  return {
    id: row.id,
    userId: row.user_id,
    loggedAt: row.logged_at,
    categoryId: row.category_id,
    amountMl: row.amount_ml,
    effectiveMl: row.effective_ml,
    logDate: row.log_date,
    subType: row.sub_type_id
      ? { id: row.sub_type_id, label: row.sub_type_label ?? row.sub_type_id }
      : null,
  };
}

/** DB row → Badge */
export function toBadge(row: Row): Badge {
  return {
    id: row.id,
    userId: row.user_id,
    label: row.label,
    description: row.description,
    conditionType: row.condition_type as BadgeConditionType,
    conditionValue: row.condition_value,
    achieved: row.achieved,
    achievedAt: row.achieved_at ?? null,
  };
}
