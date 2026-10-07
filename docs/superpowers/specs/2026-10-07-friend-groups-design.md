# 친구 그룹(현황판·주간 랭킹·기간 챌린지) 설계

- 작성일: 2026-10-07
- 상태: 설계 승인 완료, 구현 계획 작성 전
- 대상: `server/` (Spring Boot), `app/` (Flutter)

## 1. 배경과 목표

친구끼리 그룹을 만들어 서로의 수분 섭취 현황을 공유한다. 목적은 경쟁·내기·친목·정보공유·소통이다. 1차는 그룹 현황판, 주간 랭킹, 기간 챌린지(내기 문구 포함)까지 제공하고, 응원 반응·채팅·푸시는 2차 이후로 미룬다.

### 결정 사항

| 항목 | 결정 |
|---|---|
| 1차 범위 | 그룹 현황판 + 주간 랭킹 + 기간 챌린지 |
| 공개 데이터 | 닉네임, 섭취량(`effective_ml`), 판정 목표, 달성률, streak만. 체중·성별·이메일·개별 기록은 비공개 |
| 랭킹 기준 | 주간(월~일, KST) 목표 달성 일수 → 동점 시 평균 달성률 |
| 챌린지 | 기간 + 목표 달성 N일 + 내기 문구(텍스트). 시작 전 개별 참여 |
| 그룹 구조 | 그룹 최대 10명, 1인 최대 3그룹 |
| 관리 권한 | 생성자=방장. 강퇴·코드 재발급·이름 수정·삭제·챌린지 생성/삭제 |
| 달성 판정 | 일별 목표 스냅샷 + 그룹 판정 최소 목표 1000ml |
| 집계 방식 | 조회 시 계산 (캐시·배치 없음) |
| 갱신 방식 | 당겨서 새로고침 + 탭 진입 시 재조회. 폴링·푸시 없음 |

### 공정성 문제와 대응

현재 개인 달성 판정(`DailyStatsService.load`)은 **현재 목표** 하나로 과거 전체를 재계산한다. 수동 목표는 최소 100ml까지 허용된다(`ProfileDtos`의 `@Min(GoalCalculator.MIN_GOAL_ML)`). 개인용으로는 무해하지만 경쟁·내기에서는 다음 문제가 생긴다.

- 목표를 바꾸면 지난 날의 달성 여부가 소급 변경된다
- 목표를 100ml로 낮추면 랭킹·챌린지를 쉽게 이긴다

그래서 그룹 집계는 일별 목표 스냅샷과 최소 목표 하한을 쓴다. 개인 streak·배지·홈 진행률은 기존 로직을 유지해 회귀를 막는다.

## 2. DB 스키마

Flyway `V3__friend_groups.sql`. 모든 FK는 `on delete cascade`. 그룹 테이블명은 SQL 키워드(`GROUPS`)를 피해 `friend_groups`로 한다. 모든 테이블은 기존 관례대로 `id uuid` PK를 두고 자연키는 unique 제약으로 건다(JPA 매핑 단순화, `on conflict` upsert 사용).

| 테이블 | 컬럼 | 제약 |
|---|---|---|
| `friend_groups` | id uuid PK, name text, invite_code text, owner_id → users, created_at | name 1~20자, invite_code unique |
| `group_members` | id uuid PK, group_id → friend_groups, user_id → users, joined_at | unique(group_id, user_id), index(user_id) |
| `daily_goals` | id uuid PK, user_id → users, log_date date, goal_ml int | unique(user_id, log_date), goal_ml 100~10000 |
| `challenges` | id uuid PK, group_id → friend_groups, creator_id → users, title text, bet_text text, start_date, end_date, target_days int, created_at | title 1~20자, bet_text 0~50자, end_date ≥ start_date, 기간(end−start+1) ≤ 31일, 1 ≤ target_days ≤ 기간 |
| `challenge_participants` | id uuid PK, challenge_id → challenges, user_id → users, joined_at | unique(challenge_id, user_id) |

## 3. 비즈니스 규칙

### 3.1 목표 스냅샷

- 음수 기록 생성·수정 시 해당 `log_date`의 `daily_goals` 행이 없으면 현재 목표로 insert
- 목표 변경 시(PATCH profile의 `dailyGoalMl`, 체중 변경에 따른 자동 재계산 포함) **오늘(KST)** 행만 upsert. 지난 날 행은 바꾸지 않는다
- 스냅샷 없는 날(마이그레이션 이전 기록) → 현재 목표로 대체
- **그룹 판정 목표** = `max(스냅샷 또는 대체값, 1000)`. 1000은 상수 `GROUP_MIN_GOAL_ML`
- 개인 streak·배지·홈 진행률은 기존 로직 그대로

### 3.2 그룹

- 인원 최대 10명, 1인 최대 3그룹(생성+참여 합산)
- 초대코드: 8자, 문자 집합은 대문자+숫자에서 `0`·`O`·`1`·`I` 제외. 충돌 시 재생성
- 코드 재발급 시 기존 코드 즉시 무효
- 참여 시도 요청 제한: 사용자당 1분 10회 (기존 `RateLimiter` 재사용, 코드 무차별 대입 방지)
- 방장 탈퇴 → `joined_at`이 가장 이른 멤버에게 방장 위임
- 마지막 1명 탈퇴 → 그룹 삭제
- 방장은 자기 자신을 강퇴할 수 없다(탈퇴 API 사용)

### 3.3 현황판(오늘)

- 멤버별: 닉네임, 오늘 `effective_ml` 합계, 그룹 판정 목표, 달성률 `min(합계/판정 목표, 1)`, streak
- streak은 그룹 판정 목표로 일별 달성 여부를 구한 뒤 기존 `StreakCalculator`로 계산 (그룹 내 수치 일관)

### 3.4 주간 랭킹

- 기간: 이번 주 / 지난 주 (월요일 00:00 ~ 일요일 23:59, KST)
- 일 달성률 = `min(effective_ml 합계 / 그룹 판정 목표, 1)`
- 평균 달성률 분모: 지난 주는 7일, 이번 주는 월요일부터 오늘까지 경과 일수
- 정렬: 달성 일수 desc → 평균 달성률 desc → 닉네임 asc
- 달성 일수·평균 달성률이 같으면 같은 순위
- 주 중간 가입자도 그 주 전체 기록으로 집계한다(기록은 개인 데이터라 가입 전에도 존재)

### 3.5 챌린지

- 그룹당 진행 중+예정 챌린지 최대 1개
- 시작일은 생성일(KST) 다음 날 이후
- 상태는 오늘(KST) 기준 계산: 예정(오늘 < start), 진행 중(start ≤ 오늘 ≤ end), 종료(오늘 > end)
- 참여·참여 취소·삭제는 예정 상태에서만
- 생성자는 자동 참여하지 않는다(다른 멤버와 동일하게 참여 버튼 사용)
- 결과: 기간 내 그룹 판정 목표 달성 일수 ≥ `target_days` → 성공. 참여자는 달성 일수 desc 정렬
- 멤버가 그룹 탈퇴·강퇴되면 해당 그룹 챌린지 참여 기록도 삭제

## 4. API

prefix `/api/v1`, 전부 `Authorization: Bearer <access JWT>` 필수.

| 메서드 | 경로 | 설명 | 권한·제한 |
|---|---|---|---|
| GET | `/groups` | 내 그룹 목록 (id, 이름, 인원, 오늘 달성 인원, 내가 방장인지) | 본인 |
| POST | `/groups` | `name` → 생성, 생성자=방장 | 3그룹 제한 |
| POST | `/groups/join` | `inviteCode` → 참여 | 1분 10회, 10명·3그룹 제한 |
| GET | `/groups/{id}` | 그룹 정보 + 초대코드 + 멤버 오늘 현황 | 멤버 |
| PATCH | `/groups/{id}` | `name` 수정 | 방장 |
| DELETE | `/groups/{id}` | 그룹 삭제 | 방장 |
| POST | `/groups/{id}/invite-code` | 코드 재발급 → 새 코드 | 방장 |
| DELETE | `/groups/{id}/members/me` | 탈퇴 (방장이면 위임, 마지막이면 그룹 삭제) | 멤버 |
| DELETE | `/groups/{id}/members/{userId}` | 강퇴 | 방장 |
| GET | `/groups/{id}/ranking?week=this\|last` | 주간 랭킹 + 주 시작·종료일 | 멤버 |
| GET | `/groups/{id}/challenges` | 챌린지 목록 (상태 포함, 최근 생성순) | 멤버 |
| POST | `/groups/{id}/challenges` | `title`, `betText`, `startDate`, `endDate`, `targetDays` | 방장 |
| GET | `/challenges/{id}` | 챌린지 정보 + 참여자별 달성 일수·성공 여부·순위 + 내 참여 여부 | 해당 그룹 멤버 |
| DELETE | `/challenges/{id}` | 삭제 | 방장, 예정 상태만 |
| POST | `/challenges/{id}/participants/me` | 참여 | 멤버, 예정 상태만 |
| DELETE | `/challenges/{id}/participants/me` | 참여 취소 | 예정 상태만 |

- 비멤버의 그룹·챌린지 접근은 404 (기존 "타인 리소스 404" 규칙 유지, 존재 여부 비노출)
- 응답의 멤버 정보는 `userId`, `nickname`, 섭취·목표·달성 수치만. `userId`는 강퇴 대상 지정용
- 초대코드는 멤버 응답에만 포함

### 신규 ErrorCode

| HTTP | code | 상황 |
|---|---|---|
| 403 | `NOT_GROUP_OWNER` | 방장 전용 작업 |
| 404 | `INVALID_INVITE_CODE` | 코드 없음·재발급으로 무효 |
| 409 | `GROUP_FULL` | 10명 초과 |
| 409 | `GROUP_LIMIT_EXCEEDED` | 1인 3그룹 초과 |
| 409 | `ALREADY_GROUP_MEMBER` | 이미 참여 중 |
| 409 | `ACTIVE_CHALLENGE_EXISTS` | 진행/예정 챌린지 존재 |
| 409 | `CHALLENGE_NOT_JOINABLE` | 시작 후 참여·취소·삭제 시도 |

### 동시성

- 그룹 참여·생성 시 인원/그룹 수 검사 전에 대상 `friend_groups` 행을 `SELECT ... FOR UPDATE`로 잠근다(동시 참여로 11명이 되는 것 방지)
- 1인 3그룹 제한은 사용자 기준 검사이므로, 같은 사용자의 동시 요청은 `users` 행 잠금으로 직렬화한다
- 챌린지 생성 시 그룹 행을 잠가 진행/예정 1개 제한을 보장한다

## 5. 서버 구조

기존 도메인별 패키지 구조를 따른다.

| 패키지 | 구성 |
|---|---|
| `group/` | `FriendGroup`, `GroupMember`, 리포지토리, `GroupService`, `GroupController`, `GroupDtos`, `InviteCodeGenerator` |
| `challenge/` | `Challenge`, `ChallengeParticipant`, 리포지토리, `ChallengeService`, `ChallengeController`, `ChallengeDtos`, `ChallengeStatus` |
| `stats/` | `DailyGoal`(엔티티·리포지토리), `DailyGoalService`(ensure·upsertToday), `GroupStatsService`(판정 목표·현황판·랭킹·챌린지 집계 공용) |

- `DrinkLogService`: 기록 생성·수정 시 `DailyGoalService.ensure(userId, logDate)` 호출
- `ProfileService`: 목표 변경 시 `DailyGoalService.upsertToday(userId, goalMl)` 호출
- 집계 쿼리: 멤버 id 목록 + 기간으로 `(user_id, log_date, sum(effective_ml))`와 `daily_goals`를 한 번씩 조회해 메모리에서 계산

## 6. 앱

### 내비게이션

하단 탭 4개: 홈 / 리포트 / **그룹** / 내 정보. `router.dart`의 `StatefulShellRoute`에 `/groups` 브랜치 추가.

### 화면

| 화면 | 구성 | 상태 처리 |
|---|---|---|
| 그룹 목록 `/groups` | 그룹 카드(이름·인원·오늘 달성 인원 n/m), [만들기]·[코드로 참여] | 빈 상태: 설명 + 두 버튼. 3그룹 도달 시 버튼 비활성 + 안내 |
| 그룹 상세 `/groups/:id` | 상단 탭 [오늘 / 랭킹 / 챌린지], 앱바 메뉴(초대코드·설정) | 로딩·에러는 `shared/widgets/async_states.dart` 재사용 |
| 오늘 탭 | 멤버 리스트: 닉네임·진행 바·섭취량/판정 목표·streak, 나를 상단 고정 | 기록 없는 멤버는 0%. "그룹 판정 목표" 표기 |
| 랭킹 탭 | 이번 주/지난 주 토글, 순위·달성 일수·평균 달성률, 1~3위 강조 | 동점은 같은 순위 |
| 챌린지 탭 | 진행/예정 카드 + 종료 목록, 방장에게 [챌린지 만들기] | 예정: [참여]/[참여 취소], 진행: 내 진행 n/N일 |
| 챌린지 상세 `/groups/:groupId/challenges/:challengeId` | 제목·내기 문구·기간·목표 N일, 참여자별 달성 일수·성공 여부 | 종료 시 성공/실패 강조 |
| 그룹 설정 | 방장: 이름 수정·코드 재발급·강퇴·삭제 / 멤버: 탈퇴 | 파괴적 동작은 확인 다이얼로그 |
| 시트·다이얼로그 | 그룹 만들기, 코드 참여, 챌린지 만들기(제목·내기·시작일·기간 일수·목표 N일), 초대코드(복사·공유) | 서버 ErrorCode → 한국어 메시지 (`core/error_messages.dart` 확장) |

### 데이터 흐름

- `data/models/group.dart`, `challenge.dart`, `data/repositories/group_repository.dart`, `challenge_repository.dart` — 기존 Repository·provider 패턴 그대로
- 기능 코드는 `features/groups/` 하위
- 음수 기록 추가·수정·삭제 후 그룹 관련 provider invalidate
- 초대코드 공유: `share_plus` 패키지 추가 + 클립보드 복사

## 7. 테스트

- 서버 단위 (JUnit 5)
  - 그룹 판정 목표: 스냅샷 사용, 스냅샷 없을 때 현재 목표 대체, 1000ml 하한
  - 일 달성률 상한 1, 랭킹 정렬·동점 순위, 이번 주 경과 일수 분모
  - 주 경계: KST 월요일 00:00
  - 초대코드 형식(길이·제외 문자)
  - 챌린지 상태 계산(고정 `Clock`), 생성 검증(기간 ≤ 31일, target_days 범위, 시작일 ≥ 내일)
- 서버 통합 (Spring Boot Test + Testcontainers PostgreSQL)
  - 권한: 비멤버 404, 비방장 403
  - 인원 10명·1인 3그룹 제한, 동시 참여 시 11명째 거부
  - 방장 탈퇴 위임, 마지막 탈퇴 시 그룹 삭제, 강퇴 시 챌린지 참여 삭제
  - 코드 재발급 후 구 코드 `INVALID_INVITE_CODE`
  - 스냅샷: 기록 생성 시 insert, 목표 변경 후 지난 날 값 불변
  - 챌린지: 진행/예정 1개 제한, 시작 후 참여·취소·삭제 409
- 앱 (`flutter test`)
  - 모델 JSON 직렬화, Repository 호출
  - 그룹 목록 빈 상태, 랭킹 동점 표시 위젯 테스트
- 완료 기준: `./gradlew test`, `flutter test` 전부 통과 + 에뮬레이터 2계정 수동 확인(생성→코드 참여→기록→현황판·랭킹 반영→챌린지 참여)

## 8. 범위 제외 (2차 이후)

- 응원 반응·찌르기, 그룹 채팅
- 서버 푸시(FCM) — 친구 기록·챌린지 시작 알림
- 초대 딥링크 (1차는 코드 입력만)
- 탈퇴자의 챌린지 기록 보존("나감" 표시)
- 개인 streak·배지에 목표 스냅샷 적용
- 팀 누적 목표형 챌린지

## 9. 리스크

| 리스크 | 영향 | 완화 |
|---|---|---|
| 개인·그룹 달성 판정 불일치 (목표 변경, 1000ml 미만 목표) | 홈에서는 달성인데 그룹에서는 미달성 | 그룹 화면에 "그룹 판정 목표" 표기, 2차에 개인 로직 스냅샷 적용 검토 |
| 진행 중 챌린지 탈퇴로 내기 회피 | 내기 결과 소실 | 지인 간 사용이라 1차 허용, 2차 기록 보존 |
| 스냅샷 이전 기록은 현재 목표로 대체 | 마이그레이션 이전 날짜의 그룹 판정이 목표 변경 시 바뀜 | 출시 후 시간이 지나면 스냅샷으로 채워짐. 랭킹은 최근 2주만 사용 |
| 조회 시 집계 | 그룹 규모 확대 시 부하 | 1인 3그룹×10명 규모에선 무시 가능, 규모 확대 시 재검토 |
| 과거 날짜로 기록을 추가·수정하면 종료된 챌린지·지난 주 랭킹 결과가 바뀔 수 있음 | 내기 결과가 사후에 뒤집힐 수 있음 | 지인 간 사용이라 1차 허용. 필요 시 drink_logs에 created_at을 두고 마감 이후 생성 기록을 그룹 집계에서 제외(2차) |
| 갱신이 수동(새로고침) | 친구 기록이 즉시 보이지 않음 | 탭 진입 시 재조회, 2차 푸시 |
