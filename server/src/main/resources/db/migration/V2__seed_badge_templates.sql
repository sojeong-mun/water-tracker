insert into badge_templates (condition_type, condition_value, label, description, sort_order) values
  ('first_log',   1,  '이제 마셔야지',   '처음으로 음료를 기록했을 때 획득',  1),
  ('daily_goal',  1,  '오늘도 마셔야지', '하루 목표량을 처음 달성했을 때 획득', 2),
  ('streak',      5,  '계속 마셔야지',   '연속 5일 이상 목표 달성 시 획득',   3),
  ('total_days',  10, '자주 마셔야지',   '목표 달성일이 10일 쌓였을 때 획득',  4),
  ('streak',      30, '꾸준히 마셔야지', '연속 30일 목표 달성 시 획득',      5),
  ('total_days',  30, '늘 마셔야지',     '목표 달성일이 30일 쌓였을 때 획득',  6)
on conflict (condition_type, condition_value) do nothing;
