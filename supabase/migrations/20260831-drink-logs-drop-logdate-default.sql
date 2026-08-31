-- drink_logs.log_date의 기본값 제거 (선행 TODO P3)
--
-- 왜: default가 CURRENT_DATE인데 이는 서버 TZ(UTC) 기준이다. 앱은 addDrinkLog에서
-- toLocalDateStr(at)으로 KST 날짜를 항상 명시하므로 안전하지만, 대시보드에서 직접
-- INSERT하면 KST 00:00~08:59가 전날로 기록되는 함정이 남는다. 테스트 데이터를
-- 넣을 때 조용히 어긋나므로 기본값 자체를 없앤다.
--
-- 영향: log_date는 not null이므로, 이 이후 log_date를 빠뜨린 INSERT는 실패한다.
-- 이것이 의도다 — 날짜를 명시하도록 강제한다.
--
-- 앱 경로 확인 완료:
--   addDrinkLog    log_date를 명시적으로 넣는다 (drinkService.ts)
--   updateDrinkLog log_date를 건드리지 않는다 (UPDATE라 무관)
--   그 외 drink_logs INSERT 경로 없음
--
-- 적용 상태: 운영 ✅ 2026-08-31 (column_default = null 확인) / dev ✅ 2026-08-31 (schema.sql로 구축 시 포함)
-- drop default는 여러 번 실행해도 안전하다(이미 없으면 아무 일도 일어나지 않는다).

alter table public.drink_logs alter column log_date drop default;
