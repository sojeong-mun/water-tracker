-- 배지 기능 제거: 가입 트리거·함수·badges·badge_templates 삭제
--
-- 왜: 배지·칭호 기능을 앱(2026-10-08)과 웹(2026-10-12)에서 제거했다. 남겨두면 가입마다
-- 쓰이지 않는 배지 행이 계속 쌓이고, 템플릿 CHECK 위반 시 가입이 막히는 함정도 그대로 남는다.
--
-- 적용 상태: 운영 ⬜ 미적용 / dev ⬜ 미적용
--
-- ⚠️ 배포 순서 주의
-- 배지 제거 이전 번들은 기록 추가 직후 badges를 조회·갱신하고, 데이터 초기화에서도
-- badges를 UPDATE한다. DB를 먼저 지우면 재배포 전까지 기록 저장 후 오류 문구가 뜨고
-- 데이터 초기화가 실패한다. 순서는 다음과 같다.
--
--   1) 배지 제거 번들을 빌드·배포
--   2) dev DB에 적용 → 로컬에서 확인
--   3) 운영 DB에 적용
--
-- 되돌릴 수 없다. 획득 이력이 필요하면 적용 전에 badges를 백업한다.
--
-- 확인 (실행 후): 모두 0건이어야 한다
-- select tgname from pg_trigger where tgname = 'trg_seed_badges';
-- select proname from pg_proc where proname = 'seed_badges_for_profile';
-- select relname from pg_class where relname in ('badges', 'badge_templates');

drop trigger if exists trg_seed_badges on public.profiles;
drop function if exists public.seed_badges_for_profile();

-- 정책·인덱스·제약은 테이블과 함께 삭제된다
drop table if exists public.badges;
drop table if exists public.badge_templates;
