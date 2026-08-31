-- profiles.current_title → nickname 리네임
--
-- 왜: 컬럼 이름은 "현재 타이틀"인데 실제로 들어가는 값은 가입 시 입력한 닉네임이었다
-- (authService.ensureProfile). 타이틀 시스템은 구현된 적이 없고, 화면에서는 이 값을
-- "현재 타이틀" 라벨 아래에 배지 획득 조건을 걸어 보여줘서 배지 0개인 사용자는
-- 자기 닉네임 대신 "미획득"을 봤다.
--
-- 타이틀은 이제 획득 배지 수에서 파생 계산한다(constants/titles.ts). DB에 저장하지
-- 않으므로 이 컬럼은 닉네임 전용이 된다.
--
-- 적용 상태: 운영 ✅ 2026-08-31 (적용 후 재배포·재검증 완료) / dev ✅ 2026-08-31
--
-- ⚠️ 배포 순서 주의
-- 배포된 프로덕션 번들은 아직 current_title을 읽는다. 운영 DB를 먼저 리네임하면
-- 재배포 전까지 히어로 영역의 이름이 비어 보이고, 그 사이 신규 가입이 발생하면
-- ensureProfile의 INSERT가 실패한다. 순서는 다음과 같다.
--
--   1) dev DB에 적용 → 로컬에서 확인
--   2) 운영 DB에 적용
--   3) 즉시 npm run build 후 배포
--
-- 2와 3 사이 간격을 짧게 둔다. 코드의 mappers.toProfile은 nickname과 current_title을
-- 모두 읽도록(?? 폴백) 해두었으므로 읽기는 양쪽 스키마에서 동작한다. 쓰기(신규 가입)만
-- 리네임 이후 스키마를 요구한다.

do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'profiles' and column_name = 'current_title'
  ) and not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'profiles' and column_name = 'nickname'
  ) then
    alter table public.profiles rename column current_title to nickname;
  end if;
end $$;
