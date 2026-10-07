# 친구 그룹(현황판·주간 랭킹·기간 챌린지) 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 친구끼리 그룹을 만들어 오늘 현황·주간 랭킹·기간 챌린지(내기 문구)를 공유하는 기능을 서버와 Flutter 앱에 추가한다.

**Architecture:** 서버는 `group/`·`challenge/` 패키지를 새로 만들고, `stats/`에 일별 목표 스냅샷(`daily_goals`)과 그룹 판정 계산(순수 함수)을 둔다. 집계는 조회 시 계산한다. 앱은 하단 탭에 "그룹"을 추가하고 기존 Repository·Riverpod provider 패턴으로 화면을 붙인다.

**Tech Stack:** Spring Boot 4.1 / Java 21 / JPA / Flyway / PostgreSQL / Testcontainers, Flutter / Riverpod 3.4 / go_router 18 / dio, `share_plus`(신규)

**Spec:** `docs/superpowers/specs/2026-10-07-friend-groups-design.md`

## Global Constraints

- 그룹 인원 최대 10명, 1인 최대 3그룹(생성+참여 합산)
- 그룹 이름 trim 후 1~20자, 챌린지 제목 trim 후 1~20자, 내기 문구 trim 후 0~50자
- 초대코드 8자, 문자 집합 `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` (`0`·`O`·`1`·`I` 제외)
- 그룹 참여 요청 제한: 사용자당 1분 10회
- 그룹 판정 목표 = `max(그날 스냅샷 또는 현재 목표, 1000)`, 일 달성률 = `min(effective_ml 합계 / 판정 목표, 1)`
- 퍼센트 표시는 내림 정수(`floor`)
- 주는 월요일~일요일, 날짜는 모두 KST(`KstDates`)
- 챌린지: 그룹당 진행 중+예정 최대 1개, 시작일 ≥ 내일, 기간 ≤ 31일, 1 ≤ target_days ≤ 기간, 참여·취소·삭제는 예정 상태에서만
- 비멤버 접근 404, 방장 전용 작업 403 `NOT_GROUP_OWNER`
- 개인 streak·배지·홈 진행률 로직은 바꾸지 않는다
- 응답에 다른 멤버의 email·체중·성별을 넣지 않는다
- 코드 주석은 "코드만으로 알 수 없는 이유"에만 한국어로 단다
- 커밋 메시지 형식: `feat(server): …`, `feat(app): …` (기존 이력과 동일), 끝에 `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`

## 실행 방법

- 서버 테스트: Docker Desktop 실행 상태에서 `cd server` 후 `./gradlew test --tests '<클래스명>'` (PowerShell은 `.\gradlew.bat test --tests "<클래스명>"`)
- 앱 테스트: `cd app` 후 `flutter test <경로>`
- 브랜치: `feat/friend-groups` (설계 문서 커밋 `dc63c73` 위에서 작업)

## 파일 구조

### 서버 (`server/src/main/java/com/watertracker/`)

| 파일 | 책임 |
|---|---|
| `resources/db/migration/V3__friend_groups.sql` | 5개 테이블 |
| `stats/DailyGoal.java`, `DailyGoalRepository.java`, `DailyGoalService.java` | 일별 목표 스냅샷 기록 |
| `stats/GroupJudge.java` | 판정 목표·달성률·퍼센트 상수/함수 |
| `stats/MemberHistory.java` | 한 멤버의 기간 기록 + 판정 (순수) |
| `stats/GroupRanking.java` | 주간 랭킹·챌린지 결과 정렬 (순수) |
| `stats/UserDailyTotal.java`, `GroupStatsService.java` | 여러 멤버의 기록·스냅샷·프로필을 읽어 `MemberHistory` 생성 |
| `group/FriendGroup.java`, `GroupMember.java`, 리포지토리 2개 | 그룹 엔티티 |
| `group/InviteCodeGenerator.java` | 초대코드 생성 |
| `group/GroupService.java`, `GroupController.java`, `GroupDtos.java` | 그룹 API |
| `challenge/Challenge.java`, `ChallengeParticipant.java`, 리포지토리 2개, `ChallengeStatus.java` | 챌린지 엔티티 |
| `challenge/ChallengeService.java`, `ChallengeController.java`, `ChallengeDtos.java` | 챌린지 API |
| 수정: `common/ErrorCode.java`, `auth/UserRepository.java`, `drinklog/DrinkLogService.java`, `drinklog/DrinkLogRepository.java`, `profile/ProfileService.java`, `profile/ProfileRepository.java` | |

### 앱 (`app/lib/`)

| 파일 | 책임 |
|---|---|
| `data/models/group.dart`, `data/models/challenge.dart` | 모델 |
| `data/repositories/group_repository.dart`, `challenge_repository.dart` | API 호출 |
| `features/groups/group_providers.dart` | Riverpod provider |
| `features/groups/group_actions.dart` | 그룹 만들기·참여 흐름, 공용 검증·스낵바 |
| `features/groups/invite_sharer.dart` | 시스템 공유 래퍼 (테스트 대체용) |
| `features/groups/groups_screen.dart` | 그룹 목록 |
| `features/groups/group_detail_screen.dart` | 탭(오늘·랭킹·챌린지) + 초대·설정 진입 |
| `features/groups/widgets/today_board.dart`, `ranking_view.dart`, `challenge_list_view.dart`, `challenge_create_sheet.dart`, `invite_dialog.dart` | 화면 조각 |
| `features/groups/challenge_detail_screen.dart`, `group_settings_screen.dart` | 상세 화면 |
| 수정: `core/router.dart`, `features/shell/app_shell.dart`, `core/error_messages.dart`, `features/home/today_controller.dart`, `pubspec.yaml` | |
| 테스트 지원: `test/support/group_fakes.dart`, 수정 `test/support/test_app.dart` | |

---

### Task 1: 스키마와 일별 목표 스냅샷

**Files:**
- Create: `server/src/main/resources/db/migration/V3__friend_groups.sql`
- Create: `server/src/main/java/com/watertracker/stats/DailyGoal.java`
- Create: `server/src/main/java/com/watertracker/stats/DailyGoalRepository.java`
- Create: `server/src/main/java/com/watertracker/stats/DailyGoalService.java`
- Modify: `server/src/main/java/com/watertracker/drinklog/DrinkLogService.java`
- Modify: `server/src/main/java/com/watertracker/profile/ProfileService.java`
- Test: `server/src/test/java/com/watertracker/stats/DailyGoalSnapshotTest.java`

**Interfaces:**
- Produces: 테이블 `friend_groups`, `group_members`, `daily_goals`, `challenges`, `challenge_participants`
- Produces: `DailyGoalService.ensure(UUID userId, LocalDate date)`, `DailyGoalService.upsertToday(UUID userId, int goalMl)`
- Produces: `DailyGoalRepository.findByUserIdInAndLogDateBetween(Collection<UUID>, LocalDate, LocalDate): List<DailyGoal>`
- Produces: `DailyGoal#getUserId(): UUID`, `#getLogDate(): LocalDate`, `#getGoalMl(): int`

- [ ] **Step 1: 실패하는 통합 테스트 작성**

`server/src/test/java/com/watertracker/stats/DailyGoalSnapshotTest.java`

```java
package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import java.time.LocalDate;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class DailyGoalSnapshotTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("goal@test.com");
    }

    private Integer snapshot(String date) {
        List<Integer> rows = jdbc.queryForList(
                "select goal_ml from daily_goals where user_id = ? and log_date = ?",
                Integer.class, user.id(), LocalDate.parse(date));
        return rows.isEmpty() ? null : rows.get(0);
    }

    private void postLog(String loggedAt) throws Exception {
        String body = loggedAt == null
                ? "{\"categoryId\":\"water\",\"amountMl\":300}"
                : "{\"categoryId\":\"water\",\"amountMl\":300,\"loggedAt\":\"" + loggedAt + "\"}";
        mvc.perform(post("/api/v1/drink-logs").header("Authorization", bearer(user))
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
    }

    private void patchProfile(String body) throws Exception {
        mvc.perform(patch("/api/v1/me/profile").header("Authorization", bearer(user))
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk());
    }

    @Test
    void 기록하면_그날_목표를_남긴다() throws Exception {
        postLog(null);

        assertThat(snapshot("2026-10-06")).isEqualTo(2000);
    }

    @Test
    void 지난_날_기록도_그날_행이_없으면_현재_목표로_남긴다() throws Exception {
        postLog("2026-10-04T10:00:00+09:00");

        assertThat(snapshot("2026-10-04")).isEqualTo(2000);
    }

    @Test
    void 목표를_바꾸면_오늘만_바뀌고_지난_날은_그대로다() throws Exception {
        postLog("2026-10-05T10:00:00+09:00");

        patchProfile("{\"goalIsManual\":true,\"dailyGoalMl\":2500}");

        assertThat(snapshot("2026-10-05")).isEqualTo(2000);
        assertThat(snapshot("2026-10-06")).isEqualTo(2500);
    }

    @Test
    void 이미_있는_날은_기록을_더해도_바뀌지_않는다() throws Exception {
        postLog("2026-10-05T10:00:00+09:00");
        patchProfile("{\"goalIsManual\":true,\"dailyGoalMl\":3000}");

        postLog("2026-10-05T11:00:00+09:00");

        assertThat(snapshot("2026-10-05")).isEqualTo(2000);
    }

    @Test
    void 목표가_그대로면_스냅샷을_만들지_않는다() throws Exception {
        patchProfile("{\"nickname\":\"새이름\"}");

        assertThat(snapshot("2026-10-06")).isNull();
    }

    @Test
    void 체중_변경으로_자동_목표가_바뀌어도_오늘을_갱신한다() throws Exception {
        patchProfile("{\"weightKg\":70}");

        assertThat(snapshot("2026-10-06")).isEqualTo(2310);
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.stats.DailyGoalSnapshotTest'`
Expected: FAIL — `relation "daily_goals" does not exist`

- [ ] **Step 3: 마이그레이션 작성**

`server/src/main/resources/db/migration/V3__friend_groups.sql`

```sql
-- 테이블명 groups는 SQL 키워드(GROUPS)와 겹쳐 friend_groups로 둔다.
create table friend_groups (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 1 and 20),
  invite_code text not null unique,
  owner_id    uuid not null references users(id) on delete cascade,
  created_at  timestamptz not null default now()
);

create table group_members (
  id        uuid primary key default gen_random_uuid(),
  group_id  uuid not null references friend_groups(id) on delete cascade,
  user_id   uuid not null references users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  unique (group_id, user_id)
);
create index idx_group_members_user on group_members (user_id);

-- 그룹 판정 전용. 그날 처음 기록하거나 목표를 바꾼 시점의 목표를 남겨 지난 날 판정을 고정한다.
create table daily_goals (
  id       uuid primary key default gen_random_uuid(),
  user_id  uuid not null references users(id) on delete cascade,
  log_date date not null,
  goal_ml  integer not null check (goal_ml between 100 and 10000),
  unique (user_id, log_date)
);

create table challenges (
  id          uuid primary key default gen_random_uuid(),
  group_id    uuid not null references friend_groups(id) on delete cascade,
  creator_id  uuid not null references users(id) on delete cascade,
  title       text not null check (char_length(title) between 1 and 20),
  bet_text    text not null default '' check (char_length(bet_text) <= 50),
  start_date  date not null,
  end_date    date not null,
  target_days integer not null,
  created_at  timestamptz not null default now(),
  constraint challenges_period_check check (end_date >= start_date and end_date - start_date < 31),
  constraint challenges_target_check check (target_days >= 1 and target_days <= end_date - start_date + 1)
);
create index idx_challenges_group on challenges (group_id, end_date);

create table challenge_participants (
  id           uuid primary key default gen_random_uuid(),
  challenge_id uuid not null references challenges(id) on delete cascade,
  user_id      uuid not null references users(id) on delete cascade,
  joined_at    timestamptz not null default now(),
  unique (challenge_id, user_id)
);
```

- [ ] **Step 4: 엔티티·리포지토리·서비스 작성**

`server/src/main/java/com/watertracker/stats/DailyGoal.java`

```java
package com.watertracker.stats;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

/** 쓰기는 DailyGoalRepository의 on conflict 쿼리로만 한다. */
@Entity
@Table(name = "daily_goals")
public class DailyGoal {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private LocalDate logDate;
    private int goalMl;

    protected DailyGoal() {
    }

    public UUID getUserId() { return userId; }
    public LocalDate getLogDate() { return logDate; }
    public int getGoalMl() { return goalMl; }
}
```

`server/src/main/java/com/watertracker/stats/DailyGoalRepository.java`

```java
package com.watertracker.stats;

import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface DailyGoalRepository extends JpaRepository<DailyGoal, UUID> {

    List<DailyGoal> findByUserIdInAndLogDateBetween(Collection<UUID> userIds, LocalDate from, LocalDate to);

    @Modifying
    @Query(value = """
            insert into daily_goals (user_id, log_date, goal_ml) values (:userId, :date, :goalMl)
            on conflict (user_id, log_date) do nothing
            """, nativeQuery = true)
    int insertIfAbsent(@Param("userId") UUID userId, @Param("date") LocalDate date, @Param("goalMl") int goalMl);

    @Modifying
    @Query(value = """
            insert into daily_goals (user_id, log_date, goal_ml) values (:userId, :date, :goalMl)
            on conflict (user_id, log_date) do update set goal_ml = excluded.goal_ml
            """, nativeQuery = true)
    int upsert(@Param("userId") UUID userId, @Param("date") LocalDate date, @Param("goalMl") int goalMl);
}
```

`server/src/main/java/com/watertracker/stats/DailyGoalService.java`

```java
package com.watertracker.stats;

import com.watertracker.common.KstDates;
import com.watertracker.profile.ProfileRepository;
import java.time.Clock;
import java.time.LocalDate;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class DailyGoalService {

    private final DailyGoalRepository dailyGoals;
    private final ProfileRepository profiles;
    private final Clock clock;

    public DailyGoalService(DailyGoalRepository dailyGoals, ProfileRepository profiles, Clock clock) {
        this.dailyGoals = dailyGoals;
        this.profiles = profiles;
        this.clock = clock;
    }

    /** 이미 있는 날은 건드리지 않는다. 목표를 나중에 바꿔도 그날 판정이 소급 변경되지 않게 하기 위해서다. */
    @Transactional
    public void ensure(UUID userId, LocalDate date) {
        profiles.findByUserId(userId)
                .ifPresent(p -> dailyGoals.insertIfAbsent(userId, date, p.getDailyGoalMl()));
    }

    @Transactional
    public void upsertToday(UUID userId, int goalMl) {
        dailyGoals.upsert(userId, KstDates.today(clock), goalMl);
    }
}
```

- [ ] **Step 5: 기록·프로필 서비스에 연결**

`DrinkLogService` — 필드·생성자에 `DailyGoalService` 추가, `create`·`update`에서 호출:

```java
    private final DrinkLogRepository drinkLogs;
    private final BadgeService badgeService;
    private final DailyGoalService dailyGoalService;
    private final Clock clock;

    public DrinkLogService(DrinkLogRepository drinkLogs, BadgeService badgeService,
            DailyGoalService dailyGoalService, Clock clock) {
        this.drinkLogs = drinkLogs;
        this.badgeService = badgeService;
        this.dailyGoalService = dailyGoalService;
        this.clock = clock;
    }

    @Transactional
    public Change create(UUID userId, DrinkLogRequest req) {
        Instant loggedAt = req.loggedAt() == null ? clock.instant() : parseLoggedAt(req.loggedAt());
        DrinkCategory category = category(req.categoryId());
        DrinkLog log = drinkLogs.saveAndFlush(DrinkLog.create(userId, category.id(), req.amountMl(),
                category.effectiveMl(req.amountMl()), loggedAt, KstDates.dateOf(loggedAt),
                blankToNull(req.subTypeId()), blankToNull(req.subTypeLabel())));
        dailyGoalService.ensure(userId, log.getLogDate());
        return new Change(log, badgeService.evaluate(userId));
    }

    @Transactional
    public Change update(UUID userId, UUID id, DrinkLogRequest req) {
        DrinkLog log = find(userId, id);
        Instant loggedAt = req.loggedAt() == null ? log.getLoggedAt() : parseLoggedAt(req.loggedAt());
        DrinkCategory category = category(req.categoryId());
        log.update(category.id(), req.amountMl(), category.effectiveMl(req.amountMl()), loggedAt,
                KstDates.dateOf(loggedAt), blankToNull(req.subTypeId()), blankToNull(req.subTypeLabel()));
        drinkLogs.flush();
        dailyGoalService.ensure(userId, log.getLogDate());
        return new Change(log, badgeService.evaluate(userId));
    }
```

import 추가: `import com.watertracker.stats.DailyGoalService;`

`ProfileService` — 생성자에 `DailyGoalService` 추가, `update`에서 목표 변화 시 호출:

```java
    private final ProfileRepository profiles;
    private final DailyGoalService dailyGoalService;

    public ProfileService(ProfileRepository profiles, DailyGoalService dailyGoalService) {
        this.profiles = profiles;
        this.dailyGoalService = dailyGoalService;
    }
```

`update` 메서드: 첫 줄 `Profile p = get(userId);` 바로 다음에 `int goalBefore = p.getDailyGoalMl();` 추가, 마지막 `return p;` 직전에 다음 추가:

```java
        if (p.getDailyGoalMl() != goalBefore) {
            dailyGoalService.upsertToday(userId, p.getDailyGoalMl());
        }
```

import 추가: `import com.watertracker.stats.DailyGoalService;`

- [ ] **Step 6: 테스트 통과 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.stats.DailyGoalSnapshotTest'`
Expected: PASS (6 tests)

- [ ] **Step 7: 기존 테스트 회귀 확인**

Run: `cd server && ./gradlew test`
Expected: 전부 PASS (`ProfileService`·`DrinkLogService`를 직접 생성하는 테스트는 없음 — 실패 시 생성자 인자 누락 확인)

- [ ] **Step 8: Commit**

```bash
git add server/src/main/resources/db/migration/V3__friend_groups.sql server/src/main/java/com/watertracker/stats/DailyGoal.java server/src/main/java/com/watertracker/stats/DailyGoalRepository.java server/src/main/java/com/watertracker/stats/DailyGoalService.java server/src/main/java/com/watertracker/drinklog/DrinkLogService.java server/src/main/java/com/watertracker/profile/ProfileService.java server/src/test/java/com/watertracker/stats/DailyGoalSnapshotTest.java
git commit -m "feat(server): 그룹 스키마와 일별 목표 스냅샷 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: 그룹 판정·랭킹 순수 계산

**Files:**
- Create: `server/src/main/java/com/watertracker/stats/GroupJudge.java`
- Create: `server/src/main/java/com/watertracker/stats/MemberHistory.java`
- Create: `server/src/main/java/com/watertracker/stats/GroupRanking.java`
- Test: `server/src/test/java/com/watertracker/stats/MemberHistoryTest.java`
- Test: `server/src/test/java/com/watertracker/stats/GroupRankingTest.java`

**Interfaces:**
- Consumes: `StreakCalculator.calc(List<LocalDate>, LocalDate): int` (기존)
- Produces: `GroupJudge.GROUP_MIN_GOAL_ML = 1000`, `GroupJudge.judgedGoal(Integer snapshotMl, int currentGoalMl): int`, `GroupJudge.rate(long totalMl, int goalMl): double`, `GroupJudge.percent(double rate): int`
- Produces: `record MemberHistory(UUID userId, String nickname, int currentGoalMl, Map<LocalDate, Long> totals, Map<LocalDate, Integer> snapshots)` + `total(LocalDate): long`, `judgedGoal(LocalDate): int`, `achieved(LocalDate): boolean`, `rate(LocalDate): double`, `achievedDays(LocalDate from, LocalDate to): int`, `averageRate(LocalDate from, LocalDate to): double`, `streak(LocalDate today): int`
- Produces: `GroupRanking.rank(Collection<MemberHistory>, LocalDate from, LocalDate to): List<GroupRanking.RankingEntry>`, `record RankingEntry(UUID userId, String nickname, int rank, int achievedDays, int averageRatePercent)`
- Produces: `GroupRanking.challenge(Collection<MemberHistory>, LocalDate start, LocalDate lastCountedDay, int targetDays): List<GroupRanking.ChallengeEntry>`, `record ChallengeEntry(UUID userId, String nickname, int rank, int achievedDays, boolean success)`

- [ ] **Step 1: 실패하는 단위 테스트 작성**

`server/src/test/java/com/watertracker/stats/MemberHistoryTest.java`

```java
package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class MemberHistoryTest {

    private static LocalDate d(String value) {
        return LocalDate.parse(value);
    }

    private static MemberHistory history(int currentGoal, Map<LocalDate, Long> totals, Map<LocalDate, Integer> snapshots) {
        return new MemberHistory(UUID.randomUUID(), "가", currentGoal, totals, snapshots);
    }

    @Test
    void 스냅샷이_있으면_그_목표로_판정한다() {
        MemberHistory h = history(3000, Map.of(d("2026-10-05"), 2000L), Map.of(d("2026-10-05"), 2000));

        assertThat(h.judgedGoal(d("2026-10-05"))).isEqualTo(2000);
        assertThat(h.achieved(d("2026-10-05"))).isTrue();
    }

    @Test
    void 스냅샷이_없으면_현재_목표로_판정한다() {
        MemberHistory h = history(3000, Map.of(d("2026-10-05"), 2000L), Map.of());

        assertThat(h.judgedGoal(d("2026-10-05"))).isEqualTo(3000);
        assertThat(h.achieved(d("2026-10-05"))).isFalse();
    }

    @Test
    void 판정_목표는_1000ml_밑으로_내려가지_않는다() {
        MemberHistory h = history(500, Map.of(d("2026-10-05"), 800L), Map.of(d("2026-10-04"), 100));

        assertThat(h.judgedGoal(d("2026-10-05"))).isEqualTo(1000);
        assertThat(h.judgedGoal(d("2026-10-04"))).isEqualTo(1000);
        assertThat(h.achieved(d("2026-10-05"))).isFalse();
    }

    @Test
    void 달성률은_1을_넘지_않고_기록_없는_날은_0() {
        MemberHistory h = history(2000, Map.of(d("2026-10-05"), 3000L), Map.of());

        assertThat(h.rate(d("2026-10-05"))).isEqualTo(1.0);
        assertThat(h.rate(d("2026-10-06"))).isZero();
        assertThat(h.total(d("2026-10-06"))).isZero();
    }

    @Test
    void 기간_달성_일수와_평균_달성률() {
        MemberHistory h = history(2000, Map.of(
                d("2026-10-05"), 2000L,
                d("2026-10-06"), 1000L,
                d("2026-10-01"), 2000L), Map.of());

        assertThat(h.achievedDays(d("2026-10-05"), d("2026-10-07"))).isEqualTo(1);
        assertThat(h.averageRate(d("2026-10-05"), d("2026-10-06"))).isEqualTo(0.75);
        assertThat(h.averageRate(d("2026-10-06"), d("2026-10-05"))).isZero();
    }

    @Test
    void streak은_판정_목표_기준으로_센다() {
        MemberHistory h = history(500, Map.of(
                d("2026-10-04"), 1200L,
                d("2026-10-05"), 600L,
                d("2026-10-06"), 1000L), Map.of());

        assertThat(h.streak(d("2026-10-06"))).isEqualTo(1);
    }

    @Test
    void 퍼센트는_내림() {
        assertThat(GroupJudge.percent(0.999)).isEqualTo(99);
        assertThat(GroupJudge.percent(0.29)).isEqualTo(29);
        assertThat(GroupJudge.percent(1.0)).isEqualTo(100);
    }
}
```

`server/src/test/java/com/watertracker/stats/GroupRankingTest.java`

```java
package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class GroupRankingTest {

    private static final LocalDate MON = LocalDate.parse("2026-10-05");
    private static final LocalDate TUE = LocalDate.parse("2026-10-06");

    private static MemberHistory member(String nickname, long monTotal, long tueTotal) {
        return new MemberHistory(UUID.randomUUID(), nickname, 2000, Map.of(MON, monTotal, TUE, tueTotal), Map.of());
    }

    @Test
    void 달성_일수_평균_달성률_닉네임_순으로_정렬한다() {
        List<GroupRanking.RankingEntry> entries = GroupRanking.rank(List.of(
                member("다", 2000, 0),
                member("가", 2000, 2000),
                member("나", 2000, 1000)), MON, TUE);

        assertThat(entries).extracting(GroupRanking.RankingEntry::nickname).containsExactly("가", "나", "다");
        assertThat(entries).extracting(GroupRanking.RankingEntry::rank).containsExactly(1, 2, 3);
        assertThat(entries).extracting(GroupRanking.RankingEntry::achievedDays).containsExactly(2, 1, 1);
        assertThat(entries).extracting(GroupRanking.RankingEntry::averageRatePercent).containsExactly(100, 75, 50);
    }

    @Test
    void 달성_일수와_평균이_같으면_같은_순위() {
        List<GroupRanking.RankingEntry> entries = GroupRanking.rank(List.of(
                member("나", 2000, 1000),
                member("가", 1000, 2000),
                member("다", 0, 0)), MON, TUE);

        assertThat(entries).extracting(GroupRanking.RankingEntry::nickname).containsExactly("가", "나", "다");
        assertThat(entries).extracting(GroupRanking.RankingEntry::rank).containsExactly(1, 1, 3);
    }

    @Test
    void 챌린지는_달성_일수로_순위와_성공을_정한다() {
        List<GroupRanking.ChallengeEntry> entries = GroupRanking.challenge(List.of(
                member("나", 2000, 0),
                member("가", 2000, 2000)), MON, TUE, 2);

        assertThat(entries).extracting(GroupRanking.ChallengeEntry::nickname).containsExactly("가", "나");
        assertThat(entries).extracting(GroupRanking.ChallengeEntry::success).containsExactly(true, false);
        assertThat(entries).extracting(GroupRanking.ChallengeEntry::rank).containsExactly(1, 2);
    }

    @Test
    void 시작_전_챌린지는_모두_0일_공동_1위() {
        List<GroupRanking.ChallengeEntry> entries = GroupRanking.challenge(List.of(
                member("나", 2000, 2000),
                member("가", 2000, 2000)), TUE, MON, 1);

        assertThat(entries).extracting(GroupRanking.ChallengeEntry::achievedDays).containsExactly(0, 0);
        assertThat(entries).extracting(GroupRanking.ChallengeEntry::rank).containsExactly(1, 1);
        assertThat(entries).extracting(GroupRanking.ChallengeEntry::success).containsExactly(false, false);
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.stats.MemberHistoryTest' --tests 'com.watertracker.stats.GroupRankingTest'`
Expected: FAIL — 컴파일 오류 (`MemberHistory`, `GroupJudge`, `GroupRanking` 없음)

- [ ] **Step 3: 구현**

`server/src/main/java/com/watertracker/stats/GroupJudge.java`

```java
package com.watertracker.stats;

public final class GroupJudge {

    /** 수동 목표를 100ml까지 낮춰 랭킹·내기를 쉽게 이기는 것을 막는 하한 (스펙 3.1). */
    public static final int GROUP_MIN_GOAL_ML = 1000;

    private GroupJudge() {
    }

    public static int judgedGoal(Integer snapshotMl, int currentGoalMl) {
        return Math.max(snapshotMl != null ? snapshotMl : currentGoalMl, GROUP_MIN_GOAL_ML);
    }

    public static double rate(long totalMl, int goalMl) {
        return Math.min(1.0, (double) totalMl / goalMl);
    }

    /** 99.6%를 100%로 보여 주면 미달성인데 달성처럼 보이므로 내림한다. 1e-9는 0.29*100 같은 부동소수 오차 보정. */
    public static int percent(double rate) {
        return (int) Math.floor(rate * 100 + 1e-9);
    }
}
```

`server/src/main/java/com/watertracker/stats/MemberHistory.java`

```java
package com.watertracker.stats;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public record MemberHistory(
        UUID userId,
        String nickname,
        int currentGoalMl,
        Map<LocalDate, Long> totals,
        Map<LocalDate, Integer> snapshots) {

    public long total(LocalDate date) {
        return totals.getOrDefault(date, 0L);
    }

    public int judgedGoal(LocalDate date) {
        return GroupJudge.judgedGoal(snapshots.get(date), currentGoalMl);
    }

    public boolean achieved(LocalDate date) {
        return total(date) >= judgedGoal(date);
    }

    public double rate(LocalDate date) {
        return GroupJudge.rate(total(date), judgedGoal(date));
    }

    public int achievedDays(LocalDate from, LocalDate to) {
        return (int) totals.keySet().stream()
                .filter(d -> !d.isBefore(from) && !d.isAfter(to))
                .filter(this::achieved)
                .count();
    }

    public double averageRate(LocalDate from, LocalDate to) {
        if (to.isBefore(from)) {
            return 0;
        }
        long days = ChronoUnit.DAYS.between(from, to) + 1;
        double sum = 0;
        for (LocalDate d = from; !d.isAfter(to); d = d.plusDays(1)) {
            sum += rate(d);
        }
        return sum / days;
    }

    public int streak(LocalDate today) {
        List<LocalDate> achievedAsc = totals.keySet().stream()
                .filter(d -> !d.isAfter(today))
                .filter(this::achieved)
                .sorted()
                .toList();
        return StreakCalculator.calc(achievedAsc, today);
    }
}
```

`server/src/main/java/com/watertracker/stats/GroupRanking.java`

```java
package com.watertracker.stats;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;

public final class GroupRanking {

    public record RankingEntry(UUID userId, String nickname, int rank, int achievedDays, int averageRatePercent) {
    }

    public record ChallengeEntry(UUID userId, String nickname, int rank, int achievedDays, boolean success) {
    }

    private GroupRanking() {
    }

    /** 화면에 보이는 정수 퍼센트로 비교해야 "같은 87%인데 순위가 다름"이 생기지 않는다. */
    public static List<RankingEntry> rank(Collection<MemberHistory> members, LocalDate from, LocalDate to) {
        List<RankingEntry> sorted = members.stream()
                .map(m -> new RankingEntry(m.userId(), m.nickname(), 0, m.achievedDays(from, to),
                        GroupJudge.percent(m.averageRate(from, to))))
                .sorted(Comparator.comparingInt(RankingEntry::achievedDays).reversed()
                        .thenComparing(Comparator.comparingInt(RankingEntry::averageRatePercent).reversed())
                        .thenComparing(RankingEntry::nickname))
                .toList();
        List<RankingEntry> ranked = new ArrayList<>();
        for (int i = 0; i < sorted.size(); i++) {
            RankingEntry e = sorted.get(i);
            RankingEntry prev = i > 0 ? ranked.get(i - 1) : null;
            boolean tie = prev != null && prev.achievedDays() == e.achievedDays()
                    && prev.averageRatePercent() == e.averageRatePercent();
            ranked.add(new RankingEntry(e.userId(), e.nickname(), tie ? prev.rank() : i + 1,
                    e.achievedDays(), e.averageRatePercent()));
        }
        return ranked;
    }

    /** lastCountedDay가 start보다 앞이면(시작 전) 모두 0일로 본다. */
    public static List<ChallengeEntry> challenge(Collection<MemberHistory> members, LocalDate start,
            LocalDate lastCountedDay, int targetDays) {
        List<ChallengeEntry> sorted = members.stream()
                .map(m -> {
                    int days = lastCountedDay.isBefore(start) ? 0 : m.achievedDays(start, lastCountedDay);
                    return new ChallengeEntry(m.userId(), m.nickname(), 0, days, days >= targetDays);
                })
                .sorted(Comparator.comparingInt(ChallengeEntry::achievedDays).reversed()
                        .thenComparing(ChallengeEntry::nickname))
                .toList();
        List<ChallengeEntry> ranked = new ArrayList<>();
        for (int i = 0; i < sorted.size(); i++) {
            ChallengeEntry e = sorted.get(i);
            ChallengeEntry prev = i > 0 ? ranked.get(i - 1) : null;
            boolean tie = prev != null && prev.achievedDays() == e.achievedDays();
            ranked.add(new ChallengeEntry(e.userId(), e.nickname(), tie ? prev.rank() : i + 1,
                    e.achievedDays(), e.success()));
        }
        return ranked;
    }
}
```

- [ ] **Step 4: 테스트 통과 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.stats.MemberHistoryTest' --tests 'com.watertracker.stats.GroupRankingTest'`
Expected: PASS (11 tests)

- [ ] **Step 5: Commit**

```bash
git add server/src/main/java/com/watertracker/stats/GroupJudge.java server/src/main/java/com/watertracker/stats/MemberHistory.java server/src/main/java/com/watertracker/stats/GroupRanking.java server/src/test/java/com/watertracker/stats/MemberHistoryTest.java server/src/test/java/com/watertracker/stats/GroupRankingTest.java
git commit -m "feat(server): 그룹 판정 목표·랭킹 순수 계산 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: 멤버 기록 묶음 조회 (GroupStatsService)

**Files:**
- Create: `server/src/main/java/com/watertracker/stats/UserDailyTotal.java`
- Create: `server/src/main/java/com/watertracker/stats/GroupStatsService.java`
- Modify: `server/src/main/java/com/watertracker/drinklog/DrinkLogRepository.java`
- Modify: `server/src/main/java/com/watertracker/profile/ProfileRepository.java`
- Create: `server/src/test/java/com/watertracker/support/GroupTestSupport.java`
- Test: `server/src/test/java/com/watertracker/stats/GroupStatsServiceTest.java`

**Interfaces:**
- Consumes: `DailyGoalRepository.findByUserIdInAndLogDateBetween` (Task 1), `MemberHistory` (Task 2)
- Produces: `GroupStatsService.HISTORY_START: LocalDate` (= 2020-01-01), `GroupStatsService.load(Collection<UUID> userIds, LocalDate from, LocalDate to): Map<UUID, MemberHistory>` — 입력 순서를 유지하는 `LinkedHashMap`, 프로필 없는 id는 빠짐
- Produces (테스트 지원): `GroupTestSupport.user(String nickname): TestUser`, `user(String nickname, int goalMl): TestUser`, `insertLog(UUID userId, String date, int effectiveMl)`, `insertSnapshot(UUID userId, String date, int goalMl)`, `insertMember(UUID groupId, UUID userId, String joinedAtIso)`

- [ ] **Step 1: 테스트 지원 클래스와 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/support/GroupTestSupport.java`

```java
package com.watertracker.support;

import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** 가입 API(bcrypt)를 거치지 않고 사용자·프로필을 바로 넣어 그룹 테스트를 빠르게 한다. 배지는 만들지 않는다. */
public abstract class GroupTestSupport extends IntegrationTest {

    protected TestUser user(String nickname) {
        return user(nickname, 2000);
    }

    protected TestUser user(String nickname, int goalMl) {
        UUID id = UUID.randomUUID();
        jdbc.update("insert into users (id, email, email_verified) values (?, ?, true)", id, id + "@test.com");
        jdbc.update("insert into profiles (user_id, nickname, daily_goal_ml) values (?, ?, ?)", id, nickname, goalMl);
        return new TestUser(id, jwtService.issueAccessToken(id));
    }

    protected void insertLog(UUID userId, String date, int effectiveMl) {
        jdbc.update("""
                insert into drink_logs (user_id, logged_at, category_id, amount_ml, effective_ml, log_date)
                values (?, now(), 'water', ?, ?, ?)
                """, userId, effectiveMl, effectiveMl, LocalDate.parse(date));
    }

    protected void insertSnapshot(UUID userId, String date, int goalMl) {
        jdbc.update("insert into daily_goals (user_id, log_date, goal_ml) values (?, ?, ?)",
                userId, LocalDate.parse(date), goalMl);
    }

    protected void insertMember(UUID groupId, UUID userId, String joinedAtIso) {
        jdbc.update("insert into group_members (group_id, user_id, joined_at) values (?, ?, ?)",
                groupId, userId, Timestamp.from(Instant.parse(joinedAtIso)));
    }
}
```

`server/src/test/java/com/watertracker/stats/GroupStatsServiceTest.java`

```java
package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;

import com.watertracker.support.GroupTestSupport;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class GroupStatsServiceTest extends GroupTestSupport {

    @Autowired
    private GroupStatsService stats;

    private static LocalDate d(String value) {
        return LocalDate.parse(value);
    }

    @Test
    void 기간_합계와_스냅샷과_현재_목표를_묶는다() {
        TestUser a = user("가", 2000);
        TestUser b = user("나", 500);
        insertLog(a.id(), "2026-10-05", 1500);
        insertLog(a.id(), "2026-10-05", 600);
        insertLog(a.id(), "2026-10-06", 300);
        insertLog(a.id(), "2026-09-01", 3000);
        insertSnapshot(a.id(), "2026-10-05", 2500);
        insertLog(b.id(), "2026-10-06", 1000);

        Map<UUID, MemberHistory> result = stats.load(List.of(a.id(), b.id()), d("2026-10-05"), d("2026-10-06"));

        assertThat(result.keySet()).containsExactly(a.id(), b.id());
        MemberHistory ha = result.get(a.id());
        assertThat(ha.nickname()).isEqualTo("가");
        assertThat(ha.total(d("2026-10-05"))).isEqualTo(2100);
        assertThat(ha.judgedGoal(d("2026-10-05"))).isEqualTo(2500);
        assertThat(ha.achieved(d("2026-10-05"))).isFalse();
        assertThat(ha.judgedGoal(d("2026-10-06"))).isEqualTo(2000);
        assertThat(ha.total(d("2026-09-01"))).isZero();
        MemberHistory hb = result.get(b.id());
        assertThat(hb.judgedGoal(d("2026-10-06"))).isEqualTo(1000);
        assertThat(hb.achieved(d("2026-10-06"))).isTrue();
    }

    @Test
    void 빈_목록이면_빈_결과() {
        assertThat(stats.load(List.of(), d("2026-10-05"), d("2026-10-06"))).isEmpty();
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.stats.GroupStatsServiceTest'`
Expected: FAIL — 컴파일 오류 (`GroupStatsService` 없음)

- [ ] **Step 3: 쿼리와 서비스 구현**

`server/src/main/java/com/watertracker/stats/UserDailyTotal.java`

```java
package com.watertracker.stats;

import java.time.LocalDate;
import java.util.UUID;

public record UserDailyTotal(UUID userId, LocalDate logDate, Long total) {
}
```

`DrinkLogRepository`에 추가 (import `com.watertracker.stats.UserDailyTotal`, `java.util.Collection`):

```java
    @Query("select new com.watertracker.stats.UserDailyTotal(d.userId, d.logDate, sum(d.effectiveMl)) "
            + "from DrinkLog d where d.userId in :userIds and d.logDate between :from and :to "
            + "group by d.userId, d.logDate")
    List<UserDailyTotal> sumEffectiveByUserAndDate(@Param("userIds") Collection<UUID> userIds,
            @Param("from") LocalDate from, @Param("to") LocalDate to);
```

`ProfileRepository`에 추가 (import `java.util.Collection`, `java.util.List`):

```java
    List<Profile> findByUserIdIn(Collection<UUID> userIds);
```

`server/src/main/java/com/watertracker/stats/GroupStatsService.java`

```java
package com.watertracker.stats;

import com.watertracker.drinklog.DrinkLogRepository;
import com.watertracker.profile.Profile;
import com.watertracker.profile.ProfileRepository;
import java.time.LocalDate;
import java.util.Collection;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class GroupStatsService {

    /** streak 계산용 전체 기간 시작. 기록 허용 하한(DrinkLogService.MIN_LOGGED_AT)과 같다. */
    public static final LocalDate HISTORY_START = LocalDate.of(2020, 1, 1);

    private final DrinkLogRepository drinkLogs;
    private final DailyGoalRepository dailyGoals;
    private final ProfileRepository profiles;

    public GroupStatsService(DrinkLogRepository drinkLogs, DailyGoalRepository dailyGoals, ProfileRepository profiles) {
        this.drinkLogs = drinkLogs;
        this.dailyGoals = dailyGoals;
        this.profiles = profiles;
    }

    @Transactional(readOnly = true)
    public Map<UUID, MemberHistory> load(Collection<UUID> userIds, LocalDate from, LocalDate to) {
        if (userIds.isEmpty()) {
            return Map.of();
        }
        Map<UUID, Map<LocalDate, Long>> totals = new HashMap<>();
        for (UserDailyTotal t : drinkLogs.sumEffectiveByUserAndDate(userIds, from, to)) {
            totals.computeIfAbsent(t.userId(), k -> new HashMap<>()).put(t.logDate(), t.total());
        }
        Map<UUID, Map<LocalDate, Integer>> snapshots = new HashMap<>();
        for (DailyGoal g : dailyGoals.findByUserIdInAndLogDateBetween(userIds, from, to)) {
            snapshots.computeIfAbsent(g.getUserId(), k -> new HashMap<>()).put(g.getLogDate(), g.getGoalMl());
        }
        Map<UUID, Profile> profileById = profiles.findByUserIdIn(userIds).stream()
                .collect(Collectors.toMap(Profile::getUserId, Function.identity()));

        Map<UUID, MemberHistory> result = new LinkedHashMap<>();
        for (UUID id : userIds) {
            Profile p = profileById.get(id);
            if (p == null) {
                continue;
            }
            result.put(id, new MemberHistory(id, p.getNickname(), p.getDailyGoalMl(),
                    totals.getOrDefault(id, Map.of()), snapshots.getOrDefault(id, Map.of())));
        }
        return result;
    }
}
```

- [ ] **Step 4: 테스트 통과 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.stats.GroupStatsServiceTest'`
Expected: PASS (2 tests)

- [ ] **Step 5: Commit**

```bash
git add server/src/main/java/com/watertracker/stats/UserDailyTotal.java server/src/main/java/com/watertracker/stats/GroupStatsService.java server/src/main/java/com/watertracker/drinklog/DrinkLogRepository.java server/src/main/java/com/watertracker/profile/ProfileRepository.java server/src/test/java/com/watertracker/support/GroupTestSupport.java server/src/test/java/com/watertracker/stats/GroupStatsServiceTest.java
git commit -m "feat(server): 멤버 기록·목표 묶음 조회 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: 그룹 생성·참여·목록·현황판 API

**Files:**
- Create: `server/src/main/java/com/watertracker/group/FriendGroup.java`
- Create: `server/src/main/java/com/watertracker/group/GroupMember.java`
- Create: `server/src/main/java/com/watertracker/group/FriendGroupRepository.java`
- Create: `server/src/main/java/com/watertracker/group/GroupMemberRepository.java`
- Create: `server/src/main/java/com/watertracker/group/InviteCodeGenerator.java`
- Create: `server/src/main/java/com/watertracker/group/GroupService.java`
- Create: `server/src/main/java/com/watertracker/group/GroupDtos.java`
- Create: `server/src/main/java/com/watertracker/group/GroupController.java`
- Modify: `server/src/main/java/com/watertracker/common/ErrorCode.java`
- Modify: `server/src/main/java/com/watertracker/auth/UserRepository.java`
- Modify: `server/src/test/java/com/watertracker/support/GroupTestSupport.java`
- Test: `server/src/test/java/com/watertracker/group/InviteCodeGeneratorTest.java`
- Test: `server/src/test/java/com/watertracker/group/GroupApiTest.java`
- Test: `server/src/test/java/com/watertracker/group/GroupConcurrencyTest.java`

**Interfaces:**
- Consumes: `GroupStatsService.load`, `HISTORY_START` (Task 3), `MemberHistory`, `GroupJudge.percent` (Task 2)
- Produces: `ErrorCode.NOT_GROUP_OWNER`, `INVALID_INVITE_CODE`, `GROUP_FULL`, `GROUP_LIMIT_EXCEEDED`, `ALREADY_GROUP_MEMBER`
- Produces: `GroupService.requireMember(UUID userId, UUID groupId): FriendGroup` (404), `GroupService.lockMember(UUID userId, UUID groupId): FriendGroup` (행 잠금 + 404), `GroupService.checkOwner(FriendGroup g, UUID userId)` (403), `GroupService.memberIds(UUID groupId): List<UUID>` (가입순)
- Produces: `FriendGroup#getId()`, `#getName()`, `#getInviteCode()`, `#getOwnerId()`, `#isOwnedBy(UUID)`, `#rename(String)`, `#changeInviteCode(String)`, `#transferOwnership(UUID)`
- Produces: `GroupMemberRepository.deleteMember(UUID groupId, UUID userId)`, `deleteChallengeParticipations(UUID groupId, UUID userId)` (Task 5에서 사용)
- Produces: `GroupDtos.GroupDetailResponse.from(GroupService.Board, UUID me)`
- Produces (테스트 지원): `GroupTestSupport.createGroup(TestUser owner, String name): CreatedGroup(UUID id, String inviteCode)`, `join(TestUser user, String code): ResultActions`
- API 응답 JSON:
  - 목록 `GET /api/v1/groups` → `[{id, name, memberCount, achievedTodayCount, owner}]`
  - 상세 `GET /api/v1/groups/{id}`, `POST /api/v1/groups`(201), `POST /api/v1/groups/join`(200) → `{id, name, inviteCode, owner, date, members:[{userId, nickname, totalMl, goalMl, ratePercent, streak, owner, me}]}` (members는 가입순)

- [ ] **Step 1: 초대코드 생성기 실패 테스트 작성**

`server/src/test/java/com/watertracker/group/InviteCodeGeneratorTest.java`

```java
package com.watertracker.group;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class InviteCodeGeneratorTest {

    @Test
    void 헷갈리는_문자_없이_8자() {
        InviteCodeGenerator generator = new InviteCodeGenerator();
        for (int i = 0; i < 1000; i++) {
            assertThat(generator.next()).matches("[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}");
        }
    }
}
```

- [ ] **Step 2: 테스트 지원 확장과 API 실패 테스트 작성**

`GroupTestSupport`에 추가 (import `static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post`, `static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status`, `com.jayway.jsonpath.JsonPath`, `java.time.Duration`, `org.springframework.http.MediaType`, `org.springframework.test.web.servlet.ResultActions`):

```java
    protected record CreatedGroup(UUID id, String inviteCode) {
    }

    protected CreatedGroup createGroup(TestUser owner, String name) throws Exception {
        String body = mvc.perform(post("/api/v1/groups").header("Authorization", bearer(owner))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"" + name + "\"}"))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return new CreatedGroup(UUID.fromString(JsonPath.read(body, "$.id")), JsonPath.read(body, "$.inviteCode"));
    }

    /** MutableClock이 고정이라 가입 시각이 같아지면 멤버 순서가 비결정적이 된다. 참여마다 1초씩 진행한다. */
    protected ResultActions join(TestUser user, String code) throws Exception {
        clock.advance(Duration.ofSeconds(1));
        return mvc.perform(post("/api/v1/groups/join").header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content("{\"inviteCode\":\"" + code + "\"}"));
    }
```

`server/src/test/java/com/watertracker/group/GroupApiTest.java`

```java
package com.watertracker.group;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.GroupTestSupport;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class GroupApiTest extends GroupTestSupport {

    private TestUser owner;
    private TestUser friend;

    @BeforeEach
    void setUp() {
        owner = user("방장");
        friend = user("친구", 500);
    }

    private ResultActions postGroup(TestUser user, String name) throws Exception {
        return mvc.perform(post("/api/v1/groups").header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"" + name + "\"}"));
    }

    @Test
    void 그룹을_만들면_방장으로_참여하고_코드를_준다() throws Exception {
        postGroup(owner, "  물친구  ")
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.name").value("물친구"))
                .andExpect(jsonPath("$.owner").value(true))
                .andExpect(jsonPath("$.inviteCode").value(org.hamcrest.Matchers.matchesPattern(
                        "[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}")))
                .andExpect(jsonPath("$.date").value("2026-10-06"))
                .andExpect(jsonPath("$.members.length()").value(1))
                .andExpect(jsonPath("$.members[0].me").value(true))
                .andExpect(jsonPath("$.members[0].owner").value(true));
    }

    @Test
    void 이름은_trim_후_1에서_20자() throws Exception {
        postGroup(owner, "   ").andExpect(status().isBadRequest());
        postGroup(owner, "가".repeat(21)).andExpect(status().isBadRequest());
    }

    @Test
    void 소문자_코드로도_참여하고_현황판에_보인다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");

        join(friend, group.inviteCode().toLowerCase())
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(group.id().toString()))
                .andExpect(jsonPath("$.owner").value(false))
                .andExpect(jsonPath("$.members.length()").value(2))
                .andExpect(jsonPath("$.members[1].nickname").value("친구"))
                .andExpect(jsonPath("$.members[1].me").value(true));
    }

    @Test
    void 잘못된_코드는_404() throws Exception {
        join(friend, "ZZZZZZZZ")
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("INVALID_INVITE_CODE"));
    }

    @Test
    void 이미_참여했으면_409() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");

        join(owner, group.inviteCode())
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("ALREADY_GROUP_MEMBER"));
    }

    @Test
    void 열_명이면_더_참여할_수_없다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");
        for (int i = 0; i < 9; i++) {
            insertMember(group.id(), user("멤버" + i).id(), "2026-10-06T00:00:00Z");
        }

        join(friend, group.inviteCode())
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("GROUP_FULL"));
    }

    @Test
    void 한_사람은_세_그룹까지() throws Exception {
        createGroup(owner, "하나");
        createGroup(owner, "둘");
        CreatedGroup third = createGroup(friend, "셋");
        join(owner, third.inviteCode()).andExpect(status().isOk());

        postGroup(owner, "넷")
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("GROUP_LIMIT_EXCEEDED"));
    }

    @Test
    void 세_그룹이면_참여도_막는다() throws Exception {
        createGroup(friend, "하나");
        createGroup(friend, "둘");
        createGroup(friend, "셋");
        CreatedGroup other = createGroup(owner, "넷");

        join(friend, other.inviteCode())
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("GROUP_LIMIT_EXCEEDED"));
    }

    @Test
    void 비멤버는_조회할_수_없다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");

        mvc.perform(get("/api/v1/groups/" + group.id()).header("Authorization", bearer(friend)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("NOT_FOUND"));
    }

    @Test
    void 현황판은_그룹_판정_목표로_계산한다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");
        join(friend, group.inviteCode());
        insertLog(friend.id(), "2026-10-05", 1200);
        insertLog(friend.id(), "2026-10-06", 1500);
        insertLog(owner.id(), "2026-10-06", 500);

        mvc.perform(get("/api/v1/groups/" + group.id()).header("Authorization", bearer(owner)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.members[0].totalMl").value(500))
                .andExpect(jsonPath("$.members[0].goalMl").value(2000))
                .andExpect(jsonPath("$.members[0].ratePercent").value(25))
                .andExpect(jsonPath("$.members[0].streak").value(0))
                .andExpect(jsonPath("$.members[1].totalMl").value(1500))
                .andExpect(jsonPath("$.members[1].goalMl").value(1000))
                .andExpect(jsonPath("$.members[1].ratePercent").value(100))
                .andExpect(jsonPath("$.members[1].streak").value(2))
                .andExpect(jsonPath("$.members[1].weightKg").doesNotExist());
    }

    @Test
    void 목록은_인원과_오늘_달성_인원을_준다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");
        join(friend, group.inviteCode());
        insertLog(friend.id(), "2026-10-06", 1000);

        mvc.perform(get("/api/v1/groups").header("Authorization", bearer(owner)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].name").value("물친구"))
                .andExpect(jsonPath("$[0].memberCount").value(2))
                .andExpect(jsonPath("$[0].achievedTodayCount").value(1))
                .andExpect(jsonPath("$[0].owner").value(true));
    }

    @Test
    void 참여_시도는_1분에_10번까지() throws Exception {
        for (int i = 0; i < 10; i++) {
            join(friend, "ZZZZZZZZ").andExpect(status().isNotFound());
        }
        join(friend, "ZZZZZZZZ")
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("TOO_MANY_REQUESTS"));
    }
}
```

`server/src/test/java/com/watertracker/group/GroupConcurrencyTest.java`

```java
package com.watertracker.group;

import static org.assertj.core.api.Assertions.assertThat;

import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.support.GroupTestSupport;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class GroupConcurrencyTest extends GroupTestSupport {

    @Autowired
    private GroupService groupService;

    @Test
    void 동시에_참여해도_열_명을_넘지_않는다() throws Exception {
        TestUser owner = user("방장");
        CreatedGroup group = createGroup(owner, "물친구");
        for (int i = 0; i < 8; i++) {
            insertMember(group.id(), user("멤버" + i).id(), "2026-10-06T00:00:00Z");
        }
        TestUser a = user("가");
        TestUser b = user("나");
        CountDownLatch start = new CountDownLatch(1);
        Callable<String> joinA = () -> attempt(start, a, group.inviteCode());
        Callable<String> joinB = () -> attempt(start, b, group.inviteCode());

        ExecutorService pool = Executors.newFixedThreadPool(2);
        try {
            List<Future<String>> results = List.of(pool.submit(joinA), pool.submit(joinB));
            start.countDown();
            assertThat(List.of(results.get(0).get(), results.get(1).get()))
                    .containsExactlyInAnyOrder("OK", ErrorCode.GROUP_FULL.name());
        } finally {
            pool.shutdownNow();
        }
        Integer count = jdbc.queryForObject("select count(*) from group_members where group_id = ?",
                Integer.class, group.id());
        assertThat(count).isEqualTo(10);
    }

    private String attempt(CountDownLatch start, TestUser user, String code) throws InterruptedException {
        start.await();
        try {
            groupService.join(user.id(), code);
            return "OK";
        } catch (ApiException e) {
            return e.getCode().name();
        }
    }
}
```

- [ ] **Step 3: 테스트 실패 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.group.*'`
Expected: FAIL — 컴파일 오류 (`InviteCodeGenerator`, `GroupService` 없음)

- [ ] **Step 4: ErrorCode·잠금 쿼리 추가**

`ErrorCode` — 기존 상수 사이에 상태 코드 순서대로 추가:

```java
    EMAIL_NOT_VERIFIED(403, "이메일 인증이 필요합니다."),
    NOT_GROUP_OWNER(403, "방장만 할 수 있습니다."),
    NOT_FOUND(404, "대상을 찾을 수 없습니다."),
    INVALID_INVITE_CODE(404, "초대코드를 확인해 주세요."),
    EMAIL_ALREADY_EXISTS(409, "이미 가입된 이메일입니다."),
    GROUP_FULL(409, "그룹 인원이 가득 찼습니다."),
    GROUP_LIMIT_EXCEEDED(409, "참여할 수 있는 그룹 수를 넘었습니다."),
    ALREADY_GROUP_MEMBER(409, "이미 참여 중인 그룹입니다."),
```

`UserRepository`에 추가 (import `jakarta.persistence.LockModeType`, `org.springframework.data.jpa.repository.Lock`, `org.springframework.data.jpa.repository.Query`, `org.springframework.data.repository.query.Param`):

```java
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select u from User u where u.id = :id")
    Optional<User> lockById(@Param("id") UUID id);
```

- [ ] **Step 5: 엔티티·리포지토리·코드 생성기 작성**

`server/src/main/java/com/watertracker/group/FriendGroup.java`

```java
package com.watertracker.group;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "friend_groups")
public class FriendGroup {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private String name;
    private String inviteCode;
    private UUID ownerId;
    private Instant createdAt;

    protected FriendGroup() {
    }

    public static FriendGroup create(String name, String inviteCode, UUID ownerId, Instant now) {
        FriendGroup g = new FriendGroup();
        g.name = name;
        g.inviteCode = inviteCode;
        g.ownerId = ownerId;
        g.createdAt = now;
        return g;
    }

    public boolean isOwnedBy(UUID userId) {
        return ownerId.equals(userId);
    }

    public void rename(String name) { this.name = name; }
    public void changeInviteCode(String inviteCode) { this.inviteCode = inviteCode; }
    public void transferOwnership(UUID ownerId) { this.ownerId = ownerId; }

    public UUID getId() { return id; }
    public String getName() { return name; }
    public String getInviteCode() { return inviteCode; }
    public UUID getOwnerId() { return ownerId; }
}
```

`server/src/main/java/com/watertracker/group/GroupMember.java`

```java
package com.watertracker.group;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "group_members")
public class GroupMember {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID groupId;
    private UUID userId;
    private Instant joinedAt;

    protected GroupMember() {
    }

    public static GroupMember create(UUID groupId, UUID userId, Instant now) {
        GroupMember m = new GroupMember();
        m.groupId = groupId;
        m.userId = userId;
        m.joinedAt = now;
        return m;
    }

    public UUID getGroupId() { return groupId; }
    public UUID getUserId() { return userId; }
}
```

`server/src/main/java/com/watertracker/group/FriendGroupRepository.java`

```java
package com.watertracker.group;

import jakarta.persistence.LockModeType;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface FriendGroupRepository extends JpaRepository<FriendGroup, UUID> {

    /** 엔티티 대신 id만 읽는다. 엔티티를 먼저 올리면 뒤이은 lockById가 잠금 후 최신 값이 아닌 캐시를 돌려준다. */
    @Query("select g.id from FriendGroup g where g.inviteCode = :code")
    Optional<UUID> findIdByInviteCode(@Param("code") String code);

    boolean existsByInviteCode(String inviteCode);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from FriendGroup g where g.id = :id")
    Optional<FriendGroup> lockById(@Param("id") UUID id);
}
```

`server/src/main/java/com/watertracker/group/GroupMemberRepository.java`

```java
package com.watertracker.group;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface GroupMemberRepository extends JpaRepository<GroupMember, UUID> {

    long countByUserId(UUID userId);

    long countByGroupId(UUID groupId);

    boolean existsByGroupIdAndUserId(UUID groupId, UUID userId);

    List<GroupMember> findByUserIdOrderByJoinedAtAsc(UUID userId);

    List<GroupMember> findByGroupIdOrderByJoinedAtAsc(UUID groupId);

    @Modifying
    @Query("delete from GroupMember m where m.groupId = :groupId and m.userId = :userId")
    int deleteMember(@Param("groupId") UUID groupId, @Param("userId") UUID userId);

    @Modifying
    @Query(value = """
            delete from challenge_participants p using challenges c
            where p.challenge_id = c.id and c.group_id = :groupId and p.user_id = :userId
            """, nativeQuery = true)
    int deleteChallengeParticipations(@Param("groupId") UUID groupId, @Param("userId") UUID userId);
}
```

`server/src/main/java/com/watertracker/group/InviteCodeGenerator.java`

```java
package com.watertracker.group;

import java.security.SecureRandom;
import org.springframework.stereotype.Component;

@Component
public class InviteCodeGenerator {

    /** 손으로 옮겨 적을 때 헷갈리는 0·O·1·I는 뺐다. */
    static final String ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    static final int LENGTH = 8;

    private final SecureRandom random = new SecureRandom();

    public String next() {
        StringBuilder sb = new StringBuilder(LENGTH);
        for (int i = 0; i < LENGTH; i++) {
            sb.append(ALPHABET.charAt(random.nextInt(ALPHABET.length())));
        }
        return sb.toString();
    }
}
```

- [ ] **Step 6: 서비스 작성**

`server/src/main/java/com/watertracker/group/GroupService.java`

```java
package com.watertracker.group;

import com.watertracker.auth.UserRepository;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.stats.GroupJudge;
import com.watertracker.stats.GroupStatsService;
import com.watertracker.stats.MemberHistory;
import java.time.Clock;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class GroupService {

    public record MemberToday(UUID userId, String nickname, long totalMl, int goalMl, int ratePercent, int streak,
            boolean owner) {
    }

    public record Board(FriendGroup group, LocalDate date, List<MemberToday> members) {
    }

    public record Summary(FriendGroup group, int memberCount, int achievedTodayCount) {
    }

    static final int MAX_MEMBERS = 10;
    static final int MAX_GROUPS_PER_USER = 3;
    static final int MAX_NAME_LENGTH = 20;
    private static final int CODE_ATTEMPTS = 5;

    private final FriendGroupRepository groups;
    private final GroupMemberRepository members;
    private final UserRepository users;
    private final InviteCodeGenerator codes;
    private final GroupStatsService stats;
    private final Clock clock;

    public GroupService(FriendGroupRepository groups, GroupMemberRepository members, UserRepository users,
            InviteCodeGenerator codes, GroupStatsService stats, Clock clock) {
        this.groups = groups;
        this.members = members;
        this.users = users;
        this.codes = codes;
        this.stats = stats;
        this.clock = clock;
    }

    /** 1인 그룹 수 제한은 사용자 행 잠금으로, 그룹 인원 제한은 그룹 행 잠금으로 직렬화한다 (스펙 4장 동시성). */
    @Transactional
    public FriendGroup create(UUID userId, String rawName) {
        String name = normalizeName(rawName);
        lockUser(userId);
        if (members.countByUserId(userId) >= MAX_GROUPS_PER_USER) {
            throw new ApiException(ErrorCode.GROUP_LIMIT_EXCEEDED);
        }
        FriendGroup group = groups.save(FriendGroup.create(name, uniqueCode(), userId, clock.instant()));
        members.save(GroupMember.create(group.getId(), userId, clock.instant()));
        return group;
    }

    @Transactional
    public FriendGroup join(UUID userId, String rawCode) {
        String code = rawCode == null ? "" : rawCode.trim().toUpperCase(Locale.ROOT);
        UUID groupId = groups.findIdByInviteCode(code)
                .orElseThrow(() -> new ApiException(ErrorCode.INVALID_INVITE_CODE));
        lockUser(userId);
        FriendGroup group = groups.lockById(groupId)
                .orElseThrow(() -> new ApiException(ErrorCode.INVALID_INVITE_CODE));
        // 잠금을 기다리는 사이 코드가 재발급됐을 수 있다
        if (!group.getInviteCode().equals(code)) {
            throw new ApiException(ErrorCode.INVALID_INVITE_CODE);
        }
        if (members.existsByGroupIdAndUserId(groupId, userId)) {
            throw new ApiException(ErrorCode.ALREADY_GROUP_MEMBER);
        }
        if (members.countByGroupId(groupId) >= MAX_MEMBERS) {
            throw new ApiException(ErrorCode.GROUP_FULL);
        }
        if (members.countByUserId(userId) >= MAX_GROUPS_PER_USER) {
            throw new ApiException(ErrorCode.GROUP_LIMIT_EXCEEDED);
        }
        members.save(GroupMember.create(groupId, userId, clock.instant()));
        return group;
    }

    @Transactional(readOnly = true)
    public List<Summary> list(UUID userId) {
        LocalDate today = KstDates.today(clock);
        List<Summary> result = new ArrayList<>();
        for (GroupMember mine : members.findByUserIdOrderByJoinedAtAsc(userId)) {
            FriendGroup group = groups.findById(mine.getGroupId()).orElseThrow();
            List<UUID> ids = memberIds(group.getId());
            int achieved = (int) stats.load(ids, today, today).values().stream()
                    .filter(h -> h.achieved(today))
                    .count();
            result.add(new Summary(group, ids.size(), achieved));
        }
        return result;
    }

    @Transactional(readOnly = true)
    public Board board(UUID userId, UUID groupId) {
        FriendGroup group = requireMember(userId, groupId);
        LocalDate today = KstDates.today(clock);
        Map<UUID, MemberHistory> histories = stats.load(memberIds(groupId), GroupStatsService.HISTORY_START, today);
        List<MemberToday> rows = histories.values().stream()
                .map(h -> new MemberToday(h.userId(), h.nickname(), h.total(today), h.judgedGoal(today),
                        GroupJudge.percent(h.rate(today)), h.streak(today), group.isOwnedBy(h.userId())))
                .toList();
        return new Board(group, today, rows);
    }

    public FriendGroup requireMember(UUID userId, UUID groupId) {
        return groups.findById(groupId)
                .filter(g -> members.existsByGroupIdAndUserId(groupId, userId))
                .orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    public FriendGroup lockMember(UUID userId, UUID groupId) {
        return groups.lockById(groupId)
                .filter(g -> members.existsByGroupIdAndUserId(groupId, userId))
                .orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    public void checkOwner(FriendGroup group, UUID userId) {
        if (!group.isOwnedBy(userId)) {
            throw new ApiException(ErrorCode.NOT_GROUP_OWNER);
        }
    }

    public List<UUID> memberIds(UUID groupId) {
        return members.findByGroupIdOrderByJoinedAtAsc(groupId).stream().map(GroupMember::getUserId).toList();
    }

    String uniqueCode() {
        for (int i = 0; i < CODE_ATTEMPTS; i++) {
            String code = codes.next();
            if (!groups.existsByInviteCode(code)) {
                return code;
            }
        }
        throw new IllegalStateException("초대코드 생성 실패");
    }

    static String normalizeName(String raw) {
        String name = raw == null ? "" : raw.trim();
        if (name.isEmpty() || name.length() > MAX_NAME_LENGTH) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        return name;
    }

    private void lockUser(UUID userId) {
        users.lockById(userId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }
}
```

- [ ] **Step 7: DTO·컨트롤러 작성**

`server/src/main/java/com/watertracker/group/GroupDtos.java`

```java
package com.watertracker.group;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public final class GroupDtos {

    private GroupDtos() {
    }

    /** 길이 상한은 trim 전 원문 기준의 방어선이다. 실제 1~20자 검사는 서비스에서 trim 후 한다. */
    public record GroupNameRequest(@NotNull @Size(max = 100) String name) {
    }

    public record JoinRequest(@NotNull @Size(max = 20) String inviteCode) {
    }

    public record GroupSummaryResponse(UUID id, String name, int memberCount, int achievedTodayCount, boolean owner) {

        public static GroupSummaryResponse from(GroupService.Summary s, UUID me) {
            return new GroupSummaryResponse(s.group().getId(), s.group().getName(), s.memberCount(),
                    s.achievedTodayCount(), s.group().isOwnedBy(me));
        }
    }

    public record MemberTodayResponse(UUID userId, String nickname, long totalMl, int goalMl, int ratePercent,
            int streak, boolean owner, boolean me) {
    }

    public record GroupDetailResponse(UUID id, String name, String inviteCode, boolean owner, String date,
            List<MemberTodayResponse> members) {

        public static GroupDetailResponse from(GroupService.Board b, UUID me) {
            List<MemberTodayResponse> rows = b.members().stream()
                    .map(m -> new MemberTodayResponse(m.userId(), m.nickname(), m.totalMl(), m.goalMl(),
                            m.ratePercent(), m.streak(), m.owner(), m.userId().equals(me)))
                    .toList();
            return new GroupDetailResponse(b.group().getId(), b.group().getName(), b.group().getInviteCode(),
                    b.group().isOwnedBy(me), b.date().toString(), rows);
        }
    }

    public record InviteCodeResponse(String inviteCode) {
    }
}
```

`server/src/main/java/com/watertracker/group/GroupController.java`

```java
package com.watertracker.group;

import com.watertracker.common.CurrentUser;
import com.watertracker.common.RateLimiter;
import com.watertracker.group.GroupDtos.GroupDetailResponse;
import com.watertracker.group.GroupDtos.GroupNameRequest;
import com.watertracker.group.GroupDtos.GroupSummaryResponse;
import com.watertracker.group.GroupDtos.JoinRequest;
import jakarta.validation.Valid;
import java.time.Duration;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/groups")
public class GroupController {

    /** 8자 코드 무차별 대입 방지 (스펙 3.2). */
    private static final int JOIN_LIMIT = 10;
    private static final Duration JOIN_WINDOW = Duration.ofMinutes(1);

    private final GroupService groupService;
    private final RateLimiter rateLimiter;

    public GroupController(GroupService groupService, RateLimiter rateLimiter) {
        this.groupService = groupService;
        this.rateLimiter = rateLimiter;
    }

    @GetMapping
    public List<GroupSummaryResponse> list(@AuthenticationPrincipal Jwt jwt) {
        UUID me = CurrentUser.id(jwt);
        return groupService.list(me).stream().map(s -> GroupSummaryResponse.from(s, me)).toList();
    }

    @PostMapping
    public ResponseEntity<GroupDetailResponse> create(@AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody GroupNameRequest request) {
        UUID me = CurrentUser.id(jwt);
        FriendGroup group = groupService.create(me, request.name());
        return ResponseEntity.status(HttpStatus.CREATED).body(detail(me, group.getId()));
    }

    @PostMapping("/join")
    public GroupDetailResponse join(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody JoinRequest request) {
        UUID me = CurrentUser.id(jwt);
        rateLimiter.check("group-join:" + me, JOIN_LIMIT, JOIN_WINDOW);
        FriendGroup group = groupService.join(me, request.inviteCode());
        return detail(me, group.getId());
    }

    @GetMapping("/{id}")
    public GroupDetailResponse get(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return detail(CurrentUser.id(jwt), id);
    }

    private GroupDetailResponse detail(UUID me, UUID groupId) {
        return GroupDetailResponse.from(groupService.board(me, groupId), me);
    }
}
```

- [ ] **Step 8: 테스트 통과 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.group.*'`
Expected: PASS (InviteCodeGeneratorTest 1, GroupApiTest 11, GroupConcurrencyTest 1)

- [ ] **Step 9: Commit**

```bash
git add server/src/main/java/com/watertracker/group server/src/main/java/com/watertracker/common/ErrorCode.java server/src/main/java/com/watertracker/auth/UserRepository.java server/src/test/java/com/watertracker/support/GroupTestSupport.java server/src/test/java/com/watertracker/group
git commit -m "feat(server): 그룹 생성·참여·목록·현황판 API 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: 그룹 관리 API (이름·코드 재발급·삭제·탈퇴·강퇴)

**Files:**
- Modify: `server/src/main/java/com/watertracker/group/GroupService.java`
- Modify: `server/src/main/java/com/watertracker/group/GroupController.java`
- Test: `server/src/test/java/com/watertracker/group/GroupManageApiTest.java`

**Interfaces:**
- Consumes: `GroupService.lockMember`, `checkOwner`, `uniqueCode`, `normalizeName`, `GroupMemberRepository.deleteMember`, `deleteChallengeParticipations` (Task 4)
- Produces: `PATCH /api/v1/groups/{id}` `{name}` → 그룹 상세, `DELETE /api/v1/groups/{id}` → 204, `POST /api/v1/groups/{id}/invite-code` → `{inviteCode}`, `DELETE /api/v1/groups/{id}/members/me` → 204, `DELETE /api/v1/groups/{id}/members/{userId}` → 204

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/group/GroupManageApiTest.java`

```java
package com.watertracker.group;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.watertracker.support.GroupTestSupport;
import java.time.Duration;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class GroupManageApiTest extends GroupTestSupport {

    private TestUser owner;
    private TestUser first;
    private TestUser second;
    private CreatedGroup group;

    @BeforeEach
    void setUp() throws Exception {
        owner = user("방장");
        first = user("첫째");
        second = user("둘째");
        group = createGroup(owner, "물친구");
        clock.advance(Duration.ofMinutes(1));
        join(first, group.inviteCode());
        clock.advance(Duration.ofMinutes(1));
        join(second, group.inviteCode());
    }

    private String url(String suffix) {
        return "/api/v1/groups/" + group.id() + suffix;
    }

    private UUID insertChallengeWithParticipant(UUID userId) {
        UUID challengeId = UUID.randomUUID();
        jdbc.update("""
                insert into challenges (id, group_id, creator_id, title, start_date, end_date, target_days)
                values (?, ?, ?, '7일', ?, ?, 3)
                """, challengeId, group.id(), owner.id(), LocalDate.parse("2026-10-07"), LocalDate.parse("2026-10-13"));
        jdbc.update("insert into challenge_participants (challenge_id, user_id) values (?, ?)", challengeId, userId);
        return challengeId;
    }

    private int participantCount(UUID challengeId) {
        return jdbc.queryForObject("select count(*) from challenge_participants where challenge_id = ?",
                Integer.class, challengeId);
    }

    @Test
    void 방장은_이름을_바꾼다() throws Exception {
        mvc.perform(patch(url("")).header("Authorization", bearer(owner))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\" 새이름 \"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("새이름"));
    }

    @Test
    void 멤버는_이름을_못_바꾸고_비멤버는_404() throws Exception {
        mvc.perform(patch(url("")).header("Authorization", bearer(first))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"새이름\"}"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("NOT_GROUP_OWNER"));
        mvc.perform(patch(url("")).header("Authorization", bearer(user("남")))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"새이름\"}"))
                .andExpect(status().isNotFound());
    }

    @Test
    void 코드를_재발급하면_예전_코드는_못_쓴다() throws Exception {
        String body = mvc.perform(post(url("/invite-code")).header("Authorization", bearer(owner)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        String newCode = JsonPath.read(body, "$.inviteCode");

        assertThat(newCode).isNotEqualTo(group.inviteCode());
        join(user("새친구"), group.inviteCode())
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("INVALID_INVITE_CODE"));
        join(user("새친구2"), newCode).andExpect(status().isOk());
    }

    @Test
    void 멤버가_나가면_챌린지_참여도_사라진다() throws Exception {
        UUID challengeId = insertChallengeWithParticipant(first.id());

        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(first)))
                .andExpect(status().isNoContent());

        assertThat(participantCount(challengeId)).isZero();
        mvc.perform(get(url("")).header("Authorization", bearer(first)))
                .andExpect(status().isNotFound());
    }

    @Test
    void 방장이_나가면_가장_먼저_들어온_멤버가_방장이_된다() throws Exception {
        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());

        mvc.perform(get(url("")).header("Authorization", bearer(first)))
                .andExpect(jsonPath("$.owner").value(true))
                .andExpect(jsonPath("$.members.length()").value(2));
    }

    @Test
    void 마지막_사람이_나가면_그룹이_사라진다() throws Exception {
        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(second)));
        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(first)));
        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());

        Integer count = jdbc.queryForObject("select count(*) from friend_groups", Integer.class);
        assertThat(count).isZero();
    }

    @Test
    void 방장은_멤버를_내보낸다() throws Exception {
        UUID challengeId = insertChallengeWithParticipant(second.id());

        mvc.perform(delete(url("/members/" + second.id())).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());

        assertThat(participantCount(challengeId)).isZero();
        mvc.perform(get(url("")).header("Authorization", bearer(owner)))
                .andExpect(jsonPath("$.members.length()").value(2));
    }

    @Test
    void 강퇴_권한과_대상_검증() throws Exception {
        mvc.perform(delete(url("/members/" + second.id())).header("Authorization", bearer(first)))
                .andExpect(status().isForbidden());
        mvc.perform(delete(url("/members/" + owner.id())).header("Authorization", bearer(owner)))
                .andExpect(status().isBadRequest());
        mvc.perform(delete(url("/members/" + user("남").id())).header("Authorization", bearer(owner)))
                .andExpect(status().isNotFound());
    }

    @Test
    void 방장은_그룹을_삭제한다() throws Exception {
        mvc.perform(delete(url("")).header("Authorization", bearer(first)))
                .andExpect(status().isForbidden());

        mvc.perform(delete(url("")).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());

        mvc.perform(get(url("")).header("Authorization", bearer(owner)))
                .andExpect(status().isNotFound());
        Integer members = jdbc.queryForObject("select count(*) from group_members", Integer.class);
        assertThat(members).isZero();
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.group.GroupManageApiTest'`
Expected: FAIL — PATCH·DELETE·POST invite-code가 404

- [ ] **Step 3: 서비스 메서드 추가**

`GroupService`에 추가:

```java
    @Transactional
    public FriendGroup rename(UUID userId, UUID groupId, String rawName) {
        String name = normalizeName(rawName);
        FriendGroup group = lockMember(userId, groupId);
        checkOwner(group, userId);
        group.rename(name);
        return group;
    }

    @Transactional
    public String regenerateInviteCode(UUID userId, UUID groupId) {
        FriendGroup group = lockMember(userId, groupId);
        checkOwner(group, userId);
        group.changeInviteCode(uniqueCode());
        return group.getInviteCode();
    }

    @Transactional
    public void delete(UUID userId, UUID groupId) {
        FriendGroup group = lockMember(userId, groupId);
        checkOwner(group, userId);
        groups.delete(group);
    }

    @Transactional
    public void leave(UUID userId, UUID groupId) {
        FriendGroup group = lockMember(userId, groupId);
        removeMember(groupId, userId);
        List<GroupMember> rest = members.findByGroupIdOrderByJoinedAtAsc(groupId);
        if (rest.isEmpty()) {
            groups.delete(group);
        } else if (group.isOwnedBy(userId)) {
            group.transferOwnership(rest.get(0).getUserId());
        }
    }

    @Transactional
    public void kick(UUID userId, UUID groupId, UUID targetId) {
        FriendGroup group = lockMember(userId, groupId);
        checkOwner(group, userId);
        if (targetId.equals(userId)) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        if (!members.existsByGroupIdAndUserId(groupId, targetId)) {
            throw new ApiException(ErrorCode.NOT_FOUND);
        }
        removeMember(groupId, targetId);
    }

    /** 탈퇴·강퇴로 내기를 피할 수 있는 점은 스펙 9장 리스크로 허용했다. */
    private void removeMember(UUID groupId, UUID userId) {
        members.deleteChallengeParticipations(groupId, userId);
        members.deleteMember(groupId, userId);
    }
```

- [ ] **Step 4: 컨트롤러 엔드포인트 추가**

`GroupController`에 추가 (import `org.springframework.web.bind.annotation.DeleteMapping`, `PatchMapping`, `ResponseStatus`, `com.watertracker.group.GroupDtos.InviteCodeResponse`):

```java
    @PatchMapping("/{id}")
    public GroupDetailResponse rename(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
            @Valid @RequestBody GroupNameRequest request) {
        UUID me = CurrentUser.id(jwt);
        groupService.rename(me, id, request.name());
        return detail(me, id);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        groupService.delete(CurrentUser.id(jwt), id);
    }

    @PostMapping("/{id}/invite-code")
    public InviteCodeResponse regenerateInviteCode(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return new InviteCodeResponse(groupService.regenerateInviteCode(CurrentUser.id(jwt), id));
    }

    @DeleteMapping("/{id}/members/me")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void leave(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        groupService.leave(CurrentUser.id(jwt), id);
    }

    @DeleteMapping("/{id}/members/{userId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void kick(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID userId) {
        groupService.kick(CurrentUser.id(jwt), id, userId);
    }
```

- [ ] **Step 5: 테스트 통과 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.group.*'`
Expected: PASS (GroupManageApiTest 9 포함 전부)

- [ ] **Step 6: Commit**

```bash
git add server/src/main/java/com/watertracker/group/GroupService.java server/src/main/java/com/watertracker/group/GroupController.java server/src/test/java/com/watertracker/group/GroupManageApiTest.java
git commit -m "feat(server): 그룹 이름·초대코드·삭제·탈퇴·강퇴 API 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: 주간 랭킹 API

**Files:**
- Modify: `server/src/main/java/com/watertracker/group/GroupService.java`
- Modify: `server/src/main/java/com/watertracker/group/GroupDtos.java`
- Modify: `server/src/main/java/com/watertracker/group/GroupController.java`
- Test: `server/src/test/java/com/watertracker/group/RankingApiTest.java`

**Interfaces:**
- Consumes: `GroupRanking.rank` (Task 2), `GroupStatsService.load` (Task 3), `requireMember`, `memberIds` (Task 4)
- Produces: `GET /api/v1/groups/{id}/ranking?week=this|last` → `{weekStart, weekEnd, entries:[{userId, nickname, rank, achievedDays, avgRatePercent, me}]}`

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/group/RankingApiTest.java`

```java
package com.watertracker.group;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.GroupTestSupport;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;

class RankingApiTest extends GroupTestSupport {

    private TestUser a;
    private TestUser b;
    private TestUser c;
    private CreatedGroup group;

    @BeforeEach
    void setUp() throws Exception {
        a = user("가");
        b = user("나");
        c = user("다");
        group = createGroup(a, "물친구");
        join(b, group.inviteCode());
        join(c, group.inviteCode());
    }

    private ResultActions ranking(TestUser viewer, String week) throws Exception {
        var request = get("/api/v1/groups/" + group.id() + "/ranking").header("Authorization", bearer(viewer));
        return mvc.perform(week == null ? request : request.param("week", week));
    }

    @Test
    void 이번_주는_월요일부터_오늘까지_집계한다() throws Exception {
        insertLog(a.id(), "2026-10-05", 2000);
        insertLog(a.id(), "2026-10-06", 2000);
        insertLog(b.id(), "2026-10-05", 2000);
        insertLog(b.id(), "2026-10-06", 1000);
        insertLog(c.id(), "2026-10-04", 2000);

        ranking(b, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.weekStart").value("2026-10-05"))
                .andExpect(jsonPath("$.weekEnd").value("2026-10-11"))
                .andExpect(jsonPath("$.entries[0].nickname").value("가"))
                .andExpect(jsonPath("$.entries[0].rank").value(1))
                .andExpect(jsonPath("$.entries[0].achievedDays").value(2))
                .andExpect(jsonPath("$.entries[0].avgRatePercent").value(100))
                .andExpect(jsonPath("$.entries[1].nickname").value("나"))
                .andExpect(jsonPath("$.entries[1].avgRatePercent").value(75))
                .andExpect(jsonPath("$.entries[1].me").value(true))
                .andExpect(jsonPath("$.entries[2].nickname").value("다"))
                .andExpect(jsonPath("$.entries[2].achievedDays").value(0));
    }

    @Test
    void 지난_주는_7일로_나눈다() throws Exception {
        insertLog(c.id(), "2026-10-04", 2000);
        insertLog(c.id(), "2026-09-28", 2000);

        ranking(a, "last")
                .andExpect(jsonPath("$.weekStart").value("2026-09-28"))
                .andExpect(jsonPath("$.weekEnd").value("2026-10-04"))
                .andExpect(jsonPath("$.entries[0].nickname").value("다"))
                .andExpect(jsonPath("$.entries[0].achievedDays").value(2))
                .andExpect(jsonPath("$.entries[0].avgRatePercent").value(28))
                .andExpect(jsonPath("$.entries[1].rank").value(2))
                .andExpect(jsonPath("$.entries[2].rank").value(2));
    }

    @Test
    void 잘못된_week는_400_비멤버는_404() throws Exception {
        ranking(a, "next").andExpect(status().isBadRequest());
        ranking(user("남"), null).andExpect(status().isNotFound());
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.group.RankingApiTest'`
Expected: FAIL — `/ranking` 404

- [ ] **Step 3: 서비스·DTO·컨트롤러 구현**

`GroupService`에 추가 (import `com.watertracker.stats.GroupRanking`, `java.time.DayOfWeek`, `java.time.temporal.TemporalAdjusters`):

```java
    public record WeekRanking(LocalDate start, LocalDate end, List<GroupRanking.RankingEntry> entries) {
    }

    @Transactional(readOnly = true)
    public WeekRanking ranking(UUID userId, UUID groupId, String week) {
        boolean last = switch (week) {
            case "this" -> false;
            case "last" -> true;
            default -> throw new ApiException(ErrorCode.VALIDATION_ERROR);
        };
        requireMember(userId, groupId);
        LocalDate today = KstDates.today(clock);
        LocalDate monday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        LocalDate start = last ? monday.minusWeeks(1) : monday;
        LocalDate end = start.plusDays(6);
        // 이번 주 평균 달성률은 아직 오지 않은 날을 0%로 세지 않도록 오늘까지만 나눈다
        LocalDate lastCounted = last ? end : today;
        Map<UUID, MemberHistory> histories = stats.load(memberIds(groupId), start, lastCounted);
        return new WeekRanking(start, end, GroupRanking.rank(histories.values(), start, lastCounted));
    }
```

`GroupDtos`에 추가 (import `com.watertracker.stats.GroupRanking`):

```java
    public record RankingEntryResponse(UUID userId, String nickname, int rank, int achievedDays, int avgRatePercent,
            boolean me) {
    }

    public record RankingResponse(String weekStart, String weekEnd, List<RankingEntryResponse> entries) {

        public static RankingResponse from(GroupService.WeekRanking r, UUID me) {
            List<RankingEntryResponse> rows = r.entries().stream()
                    .map((GroupRanking.RankingEntry e) -> new RankingEntryResponse(e.userId(), e.nickname(), e.rank(),
                            e.achievedDays(), e.averageRatePercent(), e.userId().equals(me)))
                    .toList();
            return new RankingResponse(r.start().toString(), r.end().toString(), rows);
        }
    }
```

`GroupController`에 추가 (import `org.springframework.web.bind.annotation.RequestParam`, `com.watertracker.group.GroupDtos.RankingResponse`):

```java
    @GetMapping("/{id}/ranking")
    public RankingResponse ranking(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
            @RequestParam(defaultValue = "this") String week) {
        UUID me = CurrentUser.id(jwt);
        return RankingResponse.from(groupService.ranking(me, id, week), me);
    }
```

- [ ] **Step 4: 테스트 통과 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.group.RankingApiTest'`
Expected: PASS (3 tests). `avgRatePercent` 28 = floor(2/7×100)

- [ ] **Step 5: Commit**

```bash
git add server/src/main/java/com/watertracker/group/GroupService.java server/src/main/java/com/watertracker/group/GroupDtos.java server/src/main/java/com/watertracker/group/GroupController.java server/src/test/java/com/watertracker/group/RankingApiTest.java
git commit -m "feat(server): 그룹 주간 랭킹 API 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: 챌린지 API

**Files:**
- Create: `server/src/main/java/com/watertracker/challenge/Challenge.java`
- Create: `server/src/main/java/com/watertracker/challenge/ChallengeParticipant.java`
- Create: `server/src/main/java/com/watertracker/challenge/ChallengeRepository.java`
- Create: `server/src/main/java/com/watertracker/challenge/ChallengeParticipantRepository.java`
- Create: `server/src/main/java/com/watertracker/challenge/ChallengeStatus.java`
- Create: `server/src/main/java/com/watertracker/challenge/ChallengeService.java`
- Create: `server/src/main/java/com/watertracker/challenge/ChallengeDtos.java`
- Create: `server/src/main/java/com/watertracker/challenge/ChallengeController.java`
- Modify: `server/src/main/java/com/watertracker/common/ErrorCode.java`
- Test: `server/src/test/java/com/watertracker/challenge/ChallengeStatusTest.java`
- Test: `server/src/test/java/com/watertracker/challenge/ChallengeApiTest.java`

**Interfaces:**
- Consumes: `GroupService.requireMember`, `lockMember`, `checkOwner` (Task 4), `GroupRanking.challenge` (Task 2), `GroupStatsService.load` (Task 3)
- Produces: `ErrorCode.ACTIVE_CHALLENGE_EXISTS`, `CHALLENGE_NOT_JOINABLE`
- Produces API:
  - `GET /api/v1/groups/{groupId}/challenges` → `[{id, title, betText, startDate, endDate, targetDays, status, participantCount, joined}]` (최근 생성순, status는 `upcoming`/`active`/`ended`)
  - `POST /api/v1/groups/{groupId}/challenges` `{title, betText, startDate, endDate, targetDays}` → 201 위와 같은 단건
  - `GET /api/v1/challenges/{id}` → `{id, groupId, title, betText, startDate, endDate, targetDays, status, joined, owner, participants:[{userId, nickname, rank, achievedDays, success, me}]}`
  - `DELETE /api/v1/challenges/{id}` → 204, `POST|DELETE /api/v1/challenges/{id}/participants/me` → 204

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/challenge/ChallengeStatusTest.java`

```java
package com.watertracker.challenge;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;

class ChallengeStatusTest {

    private static final LocalDate START = LocalDate.parse("2026-10-07");
    private static final LocalDate END = LocalDate.parse("2026-10-13");

    @Test
    void 날짜로_상태를_계산한다() {
        assertThat(ChallengeStatus.of(START, END, LocalDate.parse("2026-10-06"))).isEqualTo(ChallengeStatus.UPCOMING);
        assertThat(ChallengeStatus.of(START, END, START)).isEqualTo(ChallengeStatus.ACTIVE);
        assertThat(ChallengeStatus.of(START, END, END)).isEqualTo(ChallengeStatus.ACTIVE);
        assertThat(ChallengeStatus.of(START, END, LocalDate.parse("2026-10-14"))).isEqualTo(ChallengeStatus.ENDED);
        assertThat(ChallengeStatus.ACTIVE.json()).isEqualTo("active");
    }
}
```

`server/src/test/java/com/watertracker/challenge/ChallengeApiTest.java`

```java
package com.watertracker.challenge;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.watertracker.support.GroupTestSupport;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class ChallengeApiTest extends GroupTestSupport {

    private TestUser owner;
    private TestUser member;
    private CreatedGroup group;

    @BeforeEach
    void setUp() throws Exception {
        owner = user("방장");
        member = user("멤버");
        group = createGroup(owner, "물친구");
        join(member, group.inviteCode());
    }

    private static String body(String title, String start, String end, int target) {
        return "{\"title\":\"" + title + "\",\"betText\":\" 진 사람 커피 \",\"startDate\":\"" + start
                + "\",\"endDate\":\"" + end + "\",\"targetDays\":" + target + "}";
    }

    private ResultActions create(TestUser user, String json) throws Exception {
        return mvc.perform(post("/api/v1/groups/" + group.id() + "/challenges").header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private UUID createDefault() throws Exception {
        String res = create(owner, body("7일 챌린지", "2026-10-07", "2026-10-13", 5))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return UUID.fromString(JsonPath.read(res, "$.id"));
    }

    private ResultActions participate(TestUser user, UUID challengeId) throws Exception {
        return mvc.perform(post("/api/v1/challenges/" + challengeId + "/participants/me")
                .header("Authorization", bearer(user)));
    }

    private ResultActions detail(TestUser user, UUID challengeId) throws Exception {
        return mvc.perform(get("/api/v1/challenges/" + challengeId).header("Authorization", bearer(user)));
    }

    private void setToday(String kstDate) {
        clock.set(Instant.parse(kstDate + "T03:00:00Z"));
    }

    @Test
    void 방장이_만들면_예정_상태로_보인다() throws Exception {
        create(owner, body(" 7일 챌린지 ", "2026-10-07", "2026-10-13", 5))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.title").value("7일 챌린지"))
                .andExpect(jsonPath("$.betText").value("진 사람 커피"))
                .andExpect(jsonPath("$.status").value("upcoming"))
                .andExpect(jsonPath("$.participantCount").value(0))
                .andExpect(jsonPath("$.joined").value(false));

        mvc.perform(get("/api/v1/groups/" + group.id() + "/challenges").header("Authorization", bearer(member)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1));
    }

    @Test
    void 멤버는_만들_수_없다() throws Exception {
        create(member, body("7일", "2026-10-07", "2026-10-13", 5))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("NOT_GROUP_OWNER"));
    }

    @Test
    void 입력_검증() throws Exception {
        create(owner, body("오늘시작", "2026-10-06", "2026-10-12", 3)).andExpect(status().isBadRequest());
        create(owner, body("32일", "2026-10-07", "2026-11-07", 3)).andExpect(status().isBadRequest());
        create(owner, body("목표초과", "2026-10-07", "2026-10-09", 4)).andExpect(status().isBadRequest());
        create(owner, body("역순", "2026-10-09", "2026-10-07", 1)).andExpect(status().isBadRequest());
        create(owner, body("   ", "2026-10-07", "2026-10-09", 1)).andExpect(status().isBadRequest());
        create(owner, body("날짜", "2026/10/07", "2026-10-09", 1)).andExpect(status().isBadRequest());
    }

    @Test
    void 진행_중이거나_예정인_챌린지가_있으면_409() throws Exception {
        createDefault();

        create(owner, body("또", "2026-10-20", "2026-10-21", 1))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("ACTIVE_CHALLENGE_EXISTS"));
    }

    @Test
    void 끝난_챌린지만_있으면_새로_만들_수_있다() throws Exception {
        createDefault();
        setToday("2026-10-14");

        create(owner, body("2회차", "2026-10-15", "2026-10-21", 3)).andExpect(status().isCreated());
    }

    @Test
    void 시작_전에만_참여하고_취소한다() throws Exception {
        UUID id = createDefault();

        participate(member, id).andExpect(status().isNoContent());
        participate(member, id).andExpect(status().isNoContent());
        detail(member, id)
                .andExpect(jsonPath("$.joined").value(true))
                .andExpect(jsonPath("$.participants.length()").value(1));
        mvc.perform(delete("/api/v1/challenges/" + id + "/participants/me").header("Authorization", bearer(member)))
                .andExpect(status().isNoContent());
        detail(member, id).andExpect(jsonPath("$.joined").value(false));

        setToday("2026-10-07");
        participate(member, id)
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CHALLENGE_NOT_JOINABLE"));
    }

    @Test
    void 끝나면_달성_일수로_성공과_순위를_준다() throws Exception {
        UUID id = createDefault();
        participate(owner, id);
        participate(member, id);
        for (String day : new String[] {"2026-10-07", "2026-10-08", "2026-10-09", "2026-10-10", "2026-10-11"}) {
            insertLog(member.id(), day, 2000);
        }
        insertLog(owner.id(), "2026-10-07", 2000);
        insertLog(member.id(), "2026-10-14", 2000);
        setToday("2026-10-14");

        detail(owner, id)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("ended"))
                .andExpect(jsonPath("$.owner").value(true))
                .andExpect(jsonPath("$.participants[0].nickname").value("멤버"))
                .andExpect(jsonPath("$.participants[0].rank").value(1))
                .andExpect(jsonPath("$.participants[0].achievedDays").value(5))
                .andExpect(jsonPath("$.participants[0].success").value(true))
                .andExpect(jsonPath("$.participants[1].achievedDays").value(1))
                .andExpect(jsonPath("$.participants[1].success").value(false))
                .andExpect(jsonPath("$.participants[1].me").value(true));
    }

    @Test
    void 삭제는_방장이_예정_상태에서만() throws Exception {
        UUID id = createDefault();
        mvc.perform(delete("/api/v1/challenges/" + id).header("Authorization", bearer(member)))
                .andExpect(status().isForbidden());

        setToday("2026-10-07");
        mvc.perform(delete("/api/v1/challenges/" + id).header("Authorization", bearer(owner)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CHALLENGE_NOT_JOINABLE"));

        setToday("2026-10-06");
        mvc.perform(delete("/api/v1/challenges/" + id).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());
    }

    @Test
    void 비멤버는_볼_수_없다() throws Exception {
        UUID id = createDefault();
        TestUser stranger = user("남");

        detail(stranger, id).andExpect(status().isNotFound());
        participate(stranger, id).andExpect(status().isNotFound());
        mvc.perform(get("/api/v1/groups/" + group.id() + "/challenges").header("Authorization", bearer(stranger)))
                .andExpect(status().isNotFound());
    }

    @Test
    void 날짜_검증은_KST_기준이다() throws Exception {
        clock.set(Instant.parse("2026-10-06T15:30:00Z"));

        create(owner, body("자정넘김", "2026-10-07", "2026-10-08", 1)).andExpect(status().isBadRequest());
        create(owner, body("내일", "2026-10-08", "2026-10-09", 1)).andExpect(status().isCreated());
    }
}
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.challenge.*'`
Expected: FAIL — 컴파일 오류 (`ChallengeStatus` 없음)

- [ ] **Step 3: ErrorCode 추가**

`ErrorCode`의 `ALREADY_GROUP_MEMBER` 다음에 추가:

```java
    ACTIVE_CHALLENGE_EXISTS(409, "진행 중이거나 예정된 챌린지가 있습니다."),
    CHALLENGE_NOT_JOINABLE(409, "이미 시작된 챌린지입니다."),
```

- [ ] **Step 4: 엔티티·리포지토리·상태 작성**

`server/src/main/java/com/watertracker/challenge/ChallengeStatus.java`

```java
package com.watertracker.challenge;

import java.time.LocalDate;
import java.util.Locale;

public enum ChallengeStatus {
    UPCOMING, ACTIVE, ENDED;

    public static ChallengeStatus of(LocalDate start, LocalDate end, LocalDate today) {
        if (today.isBefore(start)) {
            return UPCOMING;
        }
        return today.isAfter(end) ? ENDED : ACTIVE;
    }

    public String json() {
        return name().toLowerCase(Locale.ROOT);
    }
}
```

`server/src/main/java/com/watertracker/challenge/Challenge.java`

```java
package com.watertracker.challenge;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "challenges")
public class Challenge {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID groupId;
    private UUID creatorId;
    private String title;
    private String betText;
    private LocalDate startDate;
    private LocalDate endDate;
    private int targetDays;
    private Instant createdAt;

    protected Challenge() {
    }

    public static Challenge create(UUID groupId, UUID creatorId, String title, String betText, LocalDate startDate,
            LocalDate endDate, int targetDays, Instant now) {
        Challenge c = new Challenge();
        c.groupId = groupId;
        c.creatorId = creatorId;
        c.title = title;
        c.betText = betText;
        c.startDate = startDate;
        c.endDate = endDate;
        c.targetDays = targetDays;
        c.createdAt = now;
        return c;
    }

    public ChallengeStatus status(LocalDate today) {
        return ChallengeStatus.of(startDate, endDate, today);
    }

    public UUID getId() { return id; }
    public UUID getGroupId() { return groupId; }
    public String getTitle() { return title; }
    public String getBetText() { return betText; }
    public LocalDate getStartDate() { return startDate; }
    public LocalDate getEndDate() { return endDate; }
    public int getTargetDays() { return targetDays; }
}
```

`server/src/main/java/com/watertracker/challenge/ChallengeParticipant.java`

```java
package com.watertracker.challenge;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/** 쓰기는 ChallengeParticipantRepository의 쿼리로만 한다. */
@Entity
@Table(name = "challenge_participants")
public class ChallengeParticipant {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID challengeId;
    private UUID userId;
    private Instant joinedAt;

    protected ChallengeParticipant() {
    }

    public UUID getUserId() { return userId; }
}
```

`server/src/main/java/com/watertracker/challenge/ChallengeRepository.java`

```java
package com.watertracker.challenge;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ChallengeRepository extends JpaRepository<Challenge, UUID> {

    List<Challenge> findByGroupIdOrderByCreatedAtDesc(UUID groupId);

    boolean existsByGroupIdAndEndDateGreaterThanEqual(UUID groupId, LocalDate date);
}
```

`server/src/main/java/com/watertracker/challenge/ChallengeParticipantRepository.java`

```java
package com.watertracker.challenge;

import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ChallengeParticipantRepository extends JpaRepository<ChallengeParticipant, UUID> {

    long countByChallengeId(UUID challengeId);

    boolean existsByChallengeIdAndUserId(UUID challengeId, UUID userId);

    List<ChallengeParticipant> findByChallengeIdOrderByJoinedAtAsc(UUID challengeId);

    @Modifying
    @Query(value = """
            insert into challenge_participants (challenge_id, user_id, joined_at) values (:challengeId, :userId, :at)
            on conflict (challenge_id, user_id) do nothing
            """, nativeQuery = true)
    int insertIfAbsent(@Param("challengeId") UUID challengeId, @Param("userId") UUID userId, @Param("at") Instant at);

    @Modifying
    @Query("delete from ChallengeParticipant p where p.challengeId = :challengeId and p.userId = :userId")
    int deleteParticipant(@Param("challengeId") UUID challengeId, @Param("userId") UUID userId);
}
```

- [ ] **Step 5: 서비스 작성**

`server/src/main/java/com/watertracker/challenge/ChallengeService.java`

```java
package com.watertracker.challenge;

import com.watertracker.challenge.ChallengeDtos.ChallengeCreateRequest;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.group.FriendGroup;
import com.watertracker.group.GroupService;
import com.watertracker.stats.GroupRanking;
import com.watertracker.stats.GroupStatsService;
import java.time.Clock;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ChallengeService {

    public record ChallengeView(Challenge challenge, ChallengeStatus status, int participantCount, boolean joined) {
    }

    public record ChallengeResult(Challenge challenge, ChallengeStatus status, boolean joined, boolean groupOwner,
            List<GroupRanking.ChallengeEntry> entries) {
    }

    static final int MAX_DAYS = 31;
    static final int MAX_TITLE_LENGTH = 20;
    static final int MAX_BET_LENGTH = 50;

    private final ChallengeRepository challenges;
    private final ChallengeParticipantRepository participants;
    private final GroupService groupService;
    private final GroupStatsService stats;
    private final Clock clock;

    public ChallengeService(ChallengeRepository challenges, ChallengeParticipantRepository participants,
            GroupService groupService, GroupStatsService stats, Clock clock) {
        this.challenges = challenges;
        this.participants = participants;
        this.groupService = groupService;
        this.stats = stats;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<ChallengeView> list(UUID userId, UUID groupId) {
        groupService.requireMember(userId, groupId);
        LocalDate today = KstDates.today(clock);
        return challenges.findByGroupIdOrderByCreatedAtDesc(groupId).stream()
                .map(c -> view(c, userId, today))
                .toList();
    }

    @Transactional
    public ChallengeView create(UUID userId, UUID groupId, ChallengeCreateRequest req) {
        LocalDate today = KstDates.today(clock);
        LocalDate start = parseDate(req.startDate());
        LocalDate end = parseDate(req.endDate());
        long days = ChronoUnit.DAYS.between(start, end) + 1;
        if (!start.isAfter(today) || days < 1 || days > MAX_DAYS || req.targetDays() > days) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        String title = req.title().trim();
        String bet = req.betText() == null ? "" : req.betText().trim();
        if (title.isEmpty() || title.length() > MAX_TITLE_LENGTH || bet.length() > MAX_BET_LENGTH) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        FriendGroup group = groupService.lockMember(userId, groupId);
        groupService.checkOwner(group, userId);
        if (challenges.existsByGroupIdAndEndDateGreaterThanEqual(groupId, today)) {
            throw new ApiException(ErrorCode.ACTIVE_CHALLENGE_EXISTS);
        }
        Challenge saved = challenges.save(Challenge.create(groupId, userId, title, bet, start, end,
                req.targetDays(), clock.instant()));
        return view(saved, userId, today);
    }

    @Transactional(readOnly = true)
    public ChallengeResult detail(UUID userId, UUID challengeId) {
        Challenge c = find(challengeId);
        FriendGroup group = groupService.requireMember(userId, c.getGroupId());
        LocalDate today = KstDates.today(clock);
        LocalDate lastCounted = today.isBefore(c.getEndDate()) ? today : c.getEndDate();
        List<UUID> ids = participants.findByChallengeIdOrderByJoinedAtAsc(challengeId).stream()
                .map(ChallengeParticipant::getUserId)
                .toList();
        List<GroupRanking.ChallengeEntry> entries = GroupRanking.challenge(
                stats.load(ids, c.getStartDate(), lastCounted).values(), c.getStartDate(), lastCounted,
                c.getTargetDays());
        return new ChallengeResult(c, c.status(today), ids.contains(userId), group.isOwnedBy(userId), entries);
    }

    @Transactional
    public void delete(UUID userId, UUID challengeId) {
        Challenge c = find(challengeId);
        FriendGroup group = groupService.lockMember(userId, c.getGroupId());
        groupService.checkOwner(group, userId);
        requireUpcoming(c);
        challenges.delete(c);
    }

    @Transactional
    public void join(UUID userId, UUID challengeId) {
        Challenge c = find(challengeId);
        groupService.requireMember(userId, c.getGroupId());
        requireUpcoming(c);
        participants.insertIfAbsent(challengeId, userId, clock.instant());
    }

    @Transactional
    public void cancel(UUID userId, UUID challengeId) {
        Challenge c = find(challengeId);
        groupService.requireMember(userId, c.getGroupId());
        requireUpcoming(c);
        participants.deleteParticipant(challengeId, userId);
    }

    private ChallengeView view(Challenge c, UUID userId, LocalDate today) {
        return new ChallengeView(c, c.status(today), (int) participants.countByChallengeId(c.getId()),
                participants.existsByChallengeIdAndUserId(c.getId(), userId));
    }

    private void requireUpcoming(Challenge c) {
        if (c.status(KstDates.today(clock)) != ChallengeStatus.UPCOMING) {
            throw new ApiException(ErrorCode.CHALLENGE_NOT_JOINABLE);
        }
    }

    private Challenge find(UUID challengeId) {
        return challenges.findById(challengeId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    private static LocalDate parseDate(String value) {
        try {
            return LocalDate.parse(value);
        } catch (DateTimeParseException e) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
    }
}
```

- [ ] **Step 6: DTO·컨트롤러 작성**

`server/src/main/java/com/watertracker/challenge/ChallengeDtos.java`

```java
package com.watertracker.challenge;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public final class ChallengeDtos {

    private ChallengeDtos() {
    }

    /** 길이 상한은 trim 전 방어선이다. 실제 제목 1~20자·내기 0~50자 검사는 서비스에서 trim 후 한다. */
    public record ChallengeCreateRequest(
            @NotNull @Size(max = 100) String title,
            @Size(max = 200) String betText,
            @NotNull String startDate,
            @NotNull String endDate,
            @NotNull @Min(1) @Max(31) Integer targetDays) {
    }

    public record ChallengeSummaryResponse(UUID id, String title, String betText, String startDate, String endDate,
            int targetDays, String status, int participantCount, boolean joined) {

        public static ChallengeSummaryResponse from(ChallengeService.ChallengeView v) {
            Challenge c = v.challenge();
            return new ChallengeSummaryResponse(c.getId(), c.getTitle(), c.getBetText(), c.getStartDate().toString(),
                    c.getEndDate().toString(), c.getTargetDays(), v.status().json(), v.participantCount(), v.joined());
        }
    }

    public record ChallengeParticipantResponse(UUID userId, String nickname, int rank, int achievedDays,
            boolean success, boolean me) {
    }

    public record ChallengeDetailResponse(UUID id, UUID groupId, String title, String betText, String startDate,
            String endDate, int targetDays, String status, boolean joined, boolean owner,
            List<ChallengeParticipantResponse> participants) {

        public static ChallengeDetailResponse from(ChallengeService.ChallengeResult r, UUID me) {
            Challenge c = r.challenge();
            List<ChallengeParticipantResponse> rows = r.entries().stream()
                    .map(e -> new ChallengeParticipantResponse(e.userId(), e.nickname(), e.rank(), e.achievedDays(),
                            e.success(), e.userId().equals(me)))
                    .toList();
            return new ChallengeDetailResponse(c.getId(), c.getGroupId(), c.getTitle(), c.getBetText(),
                    c.getStartDate().toString(), c.getEndDate().toString(), c.getTargetDays(), r.status().json(),
                    r.joined(), r.groupOwner(), rows);
        }
    }
}
```

`server/src/main/java/com/watertracker/challenge/ChallengeController.java`

```java
package com.watertracker.challenge;

import com.watertracker.challenge.ChallengeDtos.ChallengeCreateRequest;
import com.watertracker.challenge.ChallengeDtos.ChallengeDetailResponse;
import com.watertracker.challenge.ChallengeDtos.ChallengeSummaryResponse;
import com.watertracker.common.CurrentUser;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class ChallengeController {

    private final ChallengeService challengeService;

    public ChallengeController(ChallengeService challengeService) {
        this.challengeService = challengeService;
    }

    @GetMapping("/api/v1/groups/{groupId}/challenges")
    public List<ChallengeSummaryResponse> list(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID groupId) {
        return challengeService.list(CurrentUser.id(jwt), groupId).stream()
                .map(ChallengeSummaryResponse::from)
                .toList();
    }

    @PostMapping("/api/v1/groups/{groupId}/challenges")
    public ResponseEntity<ChallengeSummaryResponse> create(@AuthenticationPrincipal Jwt jwt,
            @PathVariable UUID groupId, @Valid @RequestBody ChallengeCreateRequest request) {
        ChallengeService.ChallengeView created = challengeService.create(CurrentUser.id(jwt), groupId, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(ChallengeSummaryResponse.from(created));
    }

    @GetMapping("/api/v1/challenges/{id}")
    public ChallengeDetailResponse detail(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        UUID me = CurrentUser.id(jwt);
        return ChallengeDetailResponse.from(challengeService.detail(me, id), me);
    }

    @DeleteMapping("/api/v1/challenges/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        challengeService.delete(CurrentUser.id(jwt), id);
    }

    @PostMapping("/api/v1/challenges/{id}/participants/me")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void join(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        challengeService.join(CurrentUser.id(jwt), id);
    }

    @DeleteMapping("/api/v1/challenges/{id}/participants/me")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        challengeService.cancel(CurrentUser.id(jwt), id);
    }
}
```

- [ ] **Step 7: 테스트 통과 확인**

Run: `cd server && ./gradlew test --tests 'com.watertracker.challenge.*'`
Expected: PASS (ChallengeStatusTest 1, ChallengeApiTest 10)

- [ ] **Step 8: 서버 전체 회귀 확인**

Run: `cd server && ./gradlew test`
Expected: 전부 PASS

- [ ] **Step 9: Commit**

```bash
git add server/src/main/java/com/watertracker/challenge server/src/main/java/com/watertracker/common/ErrorCode.java server/src/test/java/com/watertracker/challenge
git commit -m "feat(server): 그룹 기간 챌린지 API 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 8: 앱 모델·Repository·오류 문구·테스트 가짜 구현

**Files:**
- Create: `app/lib/data/models/group.dart`
- Create: `app/lib/data/models/challenge.dart`
- Create: `app/lib/data/repositories/group_repository.dart`
- Create: `app/lib/data/repositories/challenge_repository.dart`
- Create: `app/lib/features/groups/invite_sharer.dart`
- Modify: `app/lib/core/error_messages.dart`
- Modify: `app/pubspec.yaml`
- Create: `app/test/support/group_fakes.dart`
- Modify: `app/test/support/test_app.dart`
- Test: `app/test/data/group_repositories_test.dart`
- Test: `app/test/core/error_messages_test.dart` (추가)

**Interfaces:**
- Consumes: 서버 API JSON (Task 4~7 Interfaces)
- Produces (모델):
  - `GroupSummary{id, name, memberCount, achievedTodayCount, owner}`
  - `MemberToday{userId, nickname, totalMl, goalMl, ratePercent, streak, owner, me}`
  - `GroupDetail{id, name, inviteCode, owner, date, members}`
  - `enum RankingWeek { thisWeek('this'), lastWeek('last') }` + `query`
  - `RankingEntry{userId, nickname, rank, achievedDays, avgRatePercent, me}`, `Ranking{weekStart, weekEnd, entries}`
  - `enum ChallengeStatus { upcoming, active, ended }`
  - `ChallengeSummary{id, title, betText, startDate, endDate, targetDays, status, participantCount, joined}`
  - `ChallengeParticipant{userId, nickname, rank, achievedDays, success, me}`
  - `ChallengeDetail{id, groupId, title, betText, startDate, endDate, targetDays, status, joined, owner, participants}`
  - `ChallengeInput{title, betText, startDate, endDate, targetDays}` + `toJson()`
- Produces (Repository): `groupRepositoryProvider`, `GroupRepository.list/create/join/detail/rename/delete/regenerateCode/leave/kick/ranking`; `challengeRepositoryProvider`, `ChallengeRepository.list/create/detail/delete/join/cancel` (시그니처는 아래 코드)
- Produces: `inviteSharerProvider`, `InviteSharer.share(String text)`
- Produces (테스트): `FakeGroupRepository`, `FakeChallengeRepository`, `FakeInviteSharer`, `sampleMember`, `sampleGroupDetail`, `sampleChallenge`, `sampleChallengeDetail`; `TestBackend.groups`, `.challenges`, `.sharer`

- [ ] **Step 1: share_plus 추가**

Run: `cd app && flutter pub add share_plus`
그 다음 `pubspec.yaml`의 `share_plus: ^x.y.z`를 다른 의존성처럼 `^` 없는 고정 버전(`flutter pub add`가 넣은 버전 그대로)으로 바꾸고 `flutter pub get`.
Expected: `pubspec.lock`에 share_plus 추가. 설치된 버전의 README에서 공유 API를 확인한다 — 11.x 이상은 `SharePlus.instance.share(ShareParams(text: ...))`, 그 이전은 `Share.share(text)` (불확실: 설치 시점 최신 버전에 따라 다름).

- [ ] **Step 2: 실패하는 Repository 테스트 작성**

`app/test/data/group_repositories_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/api_client.dart';
import 'package:water_tracker/core/api/api_dio.dart';
import 'package:water_tracker/data/models/challenge.dart';
import 'package:water_tracker/data/models/group.dart';
import 'package:water_tracker/data/repositories/challenge_repository.dart';
import 'package:water_tracker/data/repositories/group_repository.dart';

import '../support/fake_adapter.dart';
import '../support/memory_token_storage.dart';

const _detailJson = {
  'id': 'g-1',
  'name': '물친구',
  'inviteCode': 'ABCD2345',
  'owner': true,
  'date': '2026-10-06',
  'members': [
    {
      'userId': 'u-1',
      'nickname': '물요정',
      'totalMl': 1500,
      'goalMl': 2000,
      'ratePercent': 75,
      'streak': 3,
      'owner': true,
      'me': true,
    },
  ],
};

const _challengeJson = {
  'id': 'c-1',
  'title': '7일 챌린지',
  'betText': '커피',
  'startDate': '2026-10-07',
  'endDate': '2026-10-13',
  'targetDays': 5,
  'status': 'upcoming',
  'participantCount': 2,
  'joined': true,
};

void main() {
  late FakeAdapter adapter;
  late ApiClient api;

  setUp(() {
    adapter = FakeAdapter((_) => const FakeResponse(200));
    api = ApiClient(createApiDio(
      baseUrl: 'http://test',
      storage: MemoryTokenStorage(),
      onSessionExpired: () {},
      adapter: adapter,
    ));
  });

  test('그룹 목록을 읽는다', () async {
    adapter.handler = (_) => const FakeResponse(200, [
          {'id': 'g-1', 'name': '물친구', 'memberCount': 3, 'achievedTodayCount': 1, 'owner': false},
        ]);

    final groups = await GroupRepository(api).list();

    expect(adapter.requests.single.path, '/api/v1/groups');
    expect(groups.single.name, '물친구');
    expect(groups.single.memberCount, 3);
    expect(groups.single.achievedTodayCount, 1);
    expect(groups.single.owner, isFalse);
  });

  test('그룹을 만들면 상세를 돌려준다', () async {
    adapter.handler = (_) => const FakeResponse(201, _detailJson);

    final detail = await GroupRepository(api).create('물친구');

    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.data, {'name': '물친구'});
    expect(detail.inviteCode, 'ABCD2345');
    expect(detail.members.single.ratePercent, 75);
    expect(detail.members.single.me, isTrue);
  });

  test('코드로 참여한다', () async {
    adapter.handler = (_) => const FakeResponse(200, _detailJson);

    await GroupRepository(api).join('ABCD2345');

    expect(adapter.requests.single.path, '/api/v1/groups/join');
    expect(adapter.requests.single.data, {'inviteCode': 'ABCD2345'});
  });

  test('관리 요청 경로', () async {
    adapter.handler = (req) => req.path.endsWith('/invite-code')
        ? const FakeResponse(200, {'inviteCode': 'NEWC0DE2'})
        : req.method == 'PATCH'
            ? const FakeResponse(200, _detailJson)
            : const FakeResponse(204);
    final repo = GroupRepository(api);

    await repo.rename('g-1', '새이름');
    expect(await repo.regenerateCode('g-1'), 'NEWC0DE2');
    await repo.leave('g-1');
    await repo.kick('g-1', 'u-2');
    await repo.delete('g-1');

    expect(adapter.requests.map((r) => '${r.method} ${r.path}'), [
      'PATCH /api/v1/groups/g-1',
      'POST /api/v1/groups/g-1/invite-code',
      'DELETE /api/v1/groups/g-1/members/me',
      'DELETE /api/v1/groups/g-1/members/u-2',
      'DELETE /api/v1/groups/g-1',
    ]);
  });

  test('랭킹은 week 쿼리를 보낸다', () async {
    adapter.handler = (_) => const FakeResponse(200, {
          'weekStart': '2026-09-28',
          'weekEnd': '2026-10-04',
          'entries': [
            {'userId': 'u-1', 'nickname': '물요정', 'rank': 1, 'achievedDays': 5, 'avgRatePercent': 90, 'me': true},
          ],
        });

    final ranking = await GroupRepository(api).ranking('g-1', RankingWeek.lastWeek);

    expect(adapter.requests.single.path, '/api/v1/groups/g-1/ranking');
    expect(adapter.requests.single.queryParameters, {'week': 'last'});
    expect(ranking.entries.single.avgRatePercent, 90);
  });

  test('챌린지 목록·생성·참여', () async {
    adapter.handler = (req) => switch (req.method) {
          'GET' => const FakeResponse(200, [_challengeJson]),
          'POST' when req.path.endsWith('/challenges') => const FakeResponse(201, _challengeJson),
          _ => const FakeResponse(204),
        };
    final repo = ChallengeRepository(api);

    final list = await repo.list('g-1');
    final created = await repo.create(
      'g-1',
      const ChallengeInput(
          title: '7일 챌린지', betText: '커피', startDate: '2026-10-07', endDate: '2026-10-13', targetDays: 5),
    );
    await repo.join('c-1');
    await repo.cancel('c-1');
    await repo.delete('c-1');

    expect(list.single.status, ChallengeStatus.upcoming);
    expect(list.single.joined, isTrue);
    expect(created.targetDays, 5);
    expect(adapter.requests[1].data, {
      'title': '7일 챌린지',
      'betText': '커피',
      'startDate': '2026-10-07',
      'endDate': '2026-10-13',
      'targetDays': 5,
    });
    expect(adapter.requests.skip(2).map((r) => '${r.method} ${r.path}'), [
      'POST /api/v1/challenges/c-1/participants/me',
      'DELETE /api/v1/challenges/c-1/participants/me',
      'DELETE /api/v1/challenges/c-1',
    ]);
  });

  test('챌린지 상세', () async {
    adapter.handler = (_) => const FakeResponse(200, {
          ..._challengeJson,
          'groupId': 'g-1',
          'status': 'ended',
          'owner': false,
          'participants': [
            {'userId': 'u-1', 'nickname': '물요정', 'rank': 1, 'achievedDays': 5, 'success': true, 'me': true},
          ],
        });

    final detail = await ChallengeRepository(api).detail('c-1');

    expect(detail.status, ChallengeStatus.ended);
    expect(detail.groupId, 'g-1');
    expect(detail.participants.single.success, isTrue);
  });
}
```

`FakeAdapter.requests`는 dio `RequestOptions` 목록이라 `method`·`path`·`data`·`queryParameters`를 그대로 쓴다. body 없는 응답(204)은 `ApiClient._send`가 `null`로 바꾼다.

`app/test/core/error_messages_test.dart`에 테스트 추가:

```dart
  test('그룹 오류 코드를 문구로 바꾼다', () {
    expect(errorMessageOf(const ApiException(statusCode: 409, code: 'GROUP_FULL', message: '')),
        '그룹 인원이 가득 찼어요. (최대 10명)');
    expect(errorMessageOf(const ApiException(statusCode: 404, code: 'INVALID_INVITE_CODE', message: '')),
        '초대코드를 다시 확인해 주세요.');
  });
```

(필요한 import는 파일에 이미 있다)

- [ ] **Step 3: 테스트 실패 확인**

Run: `cd app && flutter test test/data/group_repositories_test.dart test/core/error_messages_test.dart`
Expected: FAIL — `group.dart` 등 import 실패

- [ ] **Step 4: 모델 작성**

`app/lib/data/models/group.dart`

```dart
class GroupSummary {
  const GroupSummary({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.achievedTodayCount,
    required this.owner,
  });

  factory GroupSummary.fromJson(Map<String, dynamic> json) => GroupSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        memberCount: json['memberCount'] as int,
        achievedTodayCount: json['achievedTodayCount'] as int,
        owner: json['owner'] as bool,
      );

  final String id;
  final String name;
  final int memberCount;
  final int achievedTodayCount;
  final bool owner;
}

class MemberToday {
  const MemberToday({
    required this.userId,
    required this.nickname,
    required this.totalMl,
    required this.goalMl,
    required this.ratePercent,
    required this.streak,
    required this.owner,
    required this.me,
  });

  factory MemberToday.fromJson(Map<String, dynamic> json) => MemberToday(
        userId: json['userId'] as String,
        nickname: json['nickname'] as String,
        totalMl: (json['totalMl'] as num).toInt(),
        goalMl: json['goalMl'] as int,
        ratePercent: json['ratePercent'] as int,
        streak: json['streak'] as int,
        owner: json['owner'] as bool,
        me: json['me'] as bool,
      );

  final String userId;
  final String nickname;
  final int totalMl;

  /// 그룹 판정 목표(그날 스냅샷, 최소 1,000ml). 개인 목표와 다를 수 있다.
  final int goalMl;
  final int ratePercent;
  final int streak;
  final bool owner;
  final bool me;
}

class GroupDetail {
  const GroupDetail({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.owner,
    required this.date,
    required this.members,
  });

  factory GroupDetail.fromJson(Map<String, dynamic> json) => GroupDetail(
        id: json['id'] as String,
        name: json['name'] as String,
        inviteCode: json['inviteCode'] as String,
        owner: json['owner'] as bool,
        date: json['date'] as String,
        members: [
          for (final m in json['members'] as List) MemberToday.fromJson(m as Map<String, dynamic>),
        ],
      );

  final String id;
  final String name;
  final String inviteCode;
  final bool owner;

  /// 서버 기준(KST) 오늘 'yyyy-MM-dd'.
  final String date;

  /// 가입순.
  final List<MemberToday> members;
}

enum RankingWeek {
  thisWeek('this'),
  lastWeek('last');

  const RankingWeek(this.query);

  final String query;
}

class RankingEntry {
  const RankingEntry({
    required this.userId,
    required this.nickname,
    required this.rank,
    required this.achievedDays,
    required this.avgRatePercent,
    required this.me,
  });

  factory RankingEntry.fromJson(Map<String, dynamic> json) => RankingEntry(
        userId: json['userId'] as String,
        nickname: json['nickname'] as String,
        rank: json['rank'] as int,
        achievedDays: json['achievedDays'] as int,
        avgRatePercent: json['avgRatePercent'] as int,
        me: json['me'] as bool,
      );

  final String userId;
  final String nickname;
  final int rank;
  final int achievedDays;
  final int avgRatePercent;
  final bool me;
}

class Ranking {
  const Ranking({required this.weekStart, required this.weekEnd, required this.entries});

  factory Ranking.fromJson(Map<String, dynamic> json) => Ranking(
        weekStart: json['weekStart'] as String,
        weekEnd: json['weekEnd'] as String,
        entries: [
          for (final e in json['entries'] as List) RankingEntry.fromJson(e as Map<String, dynamic>),
        ],
      );

  final String weekStart;
  final String weekEnd;
  final List<RankingEntry> entries;
}
```

`app/lib/data/models/challenge.dart`

```dart
enum ChallengeStatus { upcoming, active, ended }

class ChallengeSummary {
  const ChallengeSummary({
    required this.id,
    required this.title,
    required this.betText,
    required this.startDate,
    required this.endDate,
    required this.targetDays,
    required this.status,
    required this.participantCount,
    required this.joined,
  });

  factory ChallengeSummary.fromJson(Map<String, dynamic> json) => ChallengeSummary(
        id: json['id'] as String,
        title: json['title'] as String,
        betText: json['betText'] as String,
        startDate: json['startDate'] as String,
        endDate: json['endDate'] as String,
        targetDays: json['targetDays'] as int,
        status: ChallengeStatus.values.byName(json['status'] as String),
        participantCount: json['participantCount'] as int,
        joined: json['joined'] as bool,
      );

  final String id;
  final String title;
  final String betText;
  final String startDate;
  final String endDate;
  final int targetDays;
  final ChallengeStatus status;
  final int participantCount;
  final bool joined;
}

class ChallengeParticipant {
  const ChallengeParticipant({
    required this.userId,
    required this.nickname,
    required this.rank,
    required this.achievedDays,
    required this.success,
    required this.me,
  });

  factory ChallengeParticipant.fromJson(Map<String, dynamic> json) => ChallengeParticipant(
        userId: json['userId'] as String,
        nickname: json['nickname'] as String,
        rank: json['rank'] as int,
        achievedDays: json['achievedDays'] as int,
        success: json['success'] as bool,
        me: json['me'] as bool,
      );

  final String userId;
  final String nickname;
  final int rank;
  final int achievedDays;
  final bool success;
  final bool me;
}

class ChallengeDetail {
  const ChallengeDetail({
    required this.id,
    required this.groupId,
    required this.title,
    required this.betText,
    required this.startDate,
    required this.endDate,
    required this.targetDays,
    required this.status,
    required this.joined,
    required this.owner,
    required this.participants,
  });

  factory ChallengeDetail.fromJson(Map<String, dynamic> json) => ChallengeDetail(
        id: json['id'] as String,
        groupId: json['groupId'] as String,
        title: json['title'] as String,
        betText: json['betText'] as String,
        startDate: json['startDate'] as String,
        endDate: json['endDate'] as String,
        targetDays: json['targetDays'] as int,
        status: ChallengeStatus.values.byName(json['status'] as String),
        joined: json['joined'] as bool,
        owner: json['owner'] as bool,
        participants: [
          for (final p in json['participants'] as List) ChallengeParticipant.fromJson(p as Map<String, dynamic>),
        ],
      );

  final String id;
  final String groupId;
  final String title;
  final String betText;
  final String startDate;
  final String endDate;
  final int targetDays;
  final ChallengeStatus status;
  final bool joined;

  /// 내가 그룹 방장인지. 예정 챌린지 삭제 버튼 노출에 쓴다.
  final bool owner;
  final List<ChallengeParticipant> participants;
}

class ChallengeInput {
  const ChallengeInput({
    required this.title,
    required this.betText,
    required this.startDate,
    required this.endDate,
    required this.targetDays,
  });

  final String title;
  final String betText;
  final String startDate;
  final String endDate;
  final int targetDays;

  Map<String, dynamic> toJson() => {
        'title': title,
        'betText': betText,
        'startDate': startDate,
        'endDate': endDate,
        'targetDays': targetDays,
      };
}
```

- [ ] **Step 5: Repository·공유 래퍼 작성**

`app/lib/data/repositories/group_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/group.dart';

final groupRepositoryProvider = Provider<GroupRepository>((ref) => GroupRepository(ref.watch(apiClientProvider)));

class GroupRepository {
  GroupRepository(this._api);

  final ApiClient _api;

  Future<List<GroupSummary>> list() async => [
        for (final g in await _api.get('/api/v1/groups') as List) GroupSummary.fromJson(g as Map<String, dynamic>),
      ];

  Future<GroupDetail> create(String name) async =>
      GroupDetail.fromJson(await _api.post('/api/v1/groups', body: {'name': name}) as Map<String, dynamic>);

  Future<GroupDetail> join(String inviteCode) async => GroupDetail.fromJson(
      await _api.post('/api/v1/groups/join', body: {'inviteCode': inviteCode}) as Map<String, dynamic>);

  Future<GroupDetail> detail(String id) async =>
      GroupDetail.fromJson(await _api.get('/api/v1/groups/$id') as Map<String, dynamic>);

  Future<GroupDetail> rename(String id, String name) async =>
      GroupDetail.fromJson(await _api.patch('/api/v1/groups/$id', body: {'name': name}) as Map<String, dynamic>);

  Future<void> delete(String id) async => _api.delete('/api/v1/groups/$id');

  Future<String> regenerateCode(String id) async =>
      (await _api.post('/api/v1/groups/$id/invite-code') as Map<String, dynamic>)['inviteCode'] as String;

  Future<void> leave(String id) async => _api.delete('/api/v1/groups/$id/members/me');

  Future<void> kick(String id, String userId) async => _api.delete('/api/v1/groups/$id/members/$userId');

  Future<Ranking> ranking(String id, RankingWeek week) async => Ranking.fromJson(
      await _api.get('/api/v1/groups/$id/ranking', query: {'week': week.query}) as Map<String, dynamic>);
}
```

`app/lib/data/repositories/challenge_repository.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_providers.dart';
import '../models/challenge.dart';

final challengeRepositoryProvider =
    Provider<ChallengeRepository>((ref) => ChallengeRepository(ref.watch(apiClientProvider)));

class ChallengeRepository {
  ChallengeRepository(this._api);

  final ApiClient _api;

  Future<List<ChallengeSummary>> list(String groupId) async => [
        for (final c in await _api.get('/api/v1/groups/$groupId/challenges') as List)
          ChallengeSummary.fromJson(c as Map<String, dynamic>),
      ];

  Future<ChallengeSummary> create(String groupId, ChallengeInput input) async => ChallengeSummary.fromJson(
      await _api.post('/api/v1/groups/$groupId/challenges', body: input.toJson()) as Map<String, dynamic>);

  Future<ChallengeDetail> detail(String id) async =>
      ChallengeDetail.fromJson(await _api.get('/api/v1/challenges/$id') as Map<String, dynamic>);

  Future<void> delete(String id) async => _api.delete('/api/v1/challenges/$id');

  Future<void> join(String id) async => _api.post('/api/v1/challenges/$id/participants/me');

  Future<void> cancel(String id) async => _api.delete('/api/v1/challenges/$id/participants/me');
}
```

`app/lib/features/groups/invite_sharer.dart` (share_plus 11.x 이상 기준. Step 1에서 확인한 버전 API가 다르면 본문 한 줄만 맞춘다)

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

final inviteSharerProvider = Provider<InviteSharer>((ref) => const SharePlusInviteSharer());

/// 위젯 테스트에서 시스템 공유 시트를 대체하기 위한 경계.
abstract interface class InviteSharer {
  Future<void> share(String text);
}

class SharePlusInviteSharer implements InviteSharer {
  const SharePlusInviteSharer();

  @override
  Future<void> share(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }
}
```

`app/lib/core/error_messages.dart`의 `_messages`에 추가:

```dart
  'NOT_GROUP_OWNER': '방장만 할 수 있어요.',
  'INVALID_INVITE_CODE': '초대코드를 다시 확인해 주세요.',
  'GROUP_FULL': '그룹 인원이 가득 찼어요. (최대 10명)',
  'GROUP_LIMIT_EXCEEDED': '그룹은 최대 3개까지 참여할 수 있어요.',
  'ALREADY_GROUP_MEMBER': '이미 참여 중인 그룹이에요.',
  'ACTIVE_CHALLENGE_EXISTS': '진행 중이거나 예정된 챌린지가 이미 있어요.',
  'CHALLENGE_NOT_JOINABLE': '이미 시작된 챌린지예요.',
```

- [ ] **Step 6: 테스트 통과 확인**

Run: `cd app && flutter test test/data/group_repositories_test.dart test/core/error_messages_test.dart`
Expected: PASS

- [ ] **Step 7: 테스트 가짜 구현 작성**

`app/test/support/group_fakes.dart`

```dart
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/data/models/challenge.dart';
import 'package:water_tracker/data/models/group.dart';
import 'package:water_tracker/data/repositories/challenge_repository.dart';
import 'package:water_tracker/data/repositories/group_repository.dart';
import 'package:water_tracker/features/groups/invite_sharer.dart';

MemberToday sampleMember(
  String userId,
  String nickname, {
  int totalMl = 0,
  int goalMl = 2000,
  int ratePercent = 0,
  int streak = 0,
  bool owner = false,
  bool me = false,
}) =>
    MemberToday(
      userId: userId,
      nickname: nickname,
      totalMl: totalMl,
      goalMl: goalMl,
      ratePercent: ratePercent,
      streak: streak,
      owner: owner,
      me: me,
    );

GroupDetail sampleGroupDetail({
  String id = 'g-1',
  String name = '물친구',
  String inviteCode = 'ABCD2345',
  bool owner = true,
  List<MemberToday>? members,
}) =>
    GroupDetail(
      id: id,
      name: name,
      inviteCode: inviteCode,
      owner: owner,
      date: '2026-10-06',
      members: members ?? [sampleMember('u-me', '물요정', owner: owner, me: true)],
    );

GroupDetail _copy(GroupDetail d, {String? name, String? inviteCode, List<MemberToday>? members}) => GroupDetail(
      id: d.id,
      name: name ?? d.name,
      inviteCode: inviteCode ?? d.inviteCode,
      owner: d.owner,
      date: d.date,
      members: members ?? d.members,
    );

ChallengeSummary sampleChallenge({
  String id = 'c-1',
  String title = '7일 챌린지',
  String betText = '진 사람 커피',
  ChallengeStatus status = ChallengeStatus.upcoming,
  int participantCount = 0,
  bool joined = false,
}) =>
    ChallengeSummary(
      id: id,
      title: title,
      betText: betText,
      startDate: '2026-10-07',
      endDate: '2026-10-13',
      targetDays: 5,
      status: status,
      participantCount: participantCount,
      joined: joined,
    );

ChallengeDetail sampleChallengeDetail({
  String id = 'c-1',
  ChallengeStatus status = ChallengeStatus.upcoming,
  bool joined = false,
  bool owner = true,
  List<ChallengeParticipant> participants = const [],
}) =>
    ChallengeDetail(
      id: id,
      groupId: 'g-1',
      title: '7일 챌린지',
      betText: '진 사람 커피',
      startDate: '2026-10-07',
      endDate: '2026-10-13',
      targetDays: 5,
      status: status,
      joined: joined,
      owner: owner,
      participants: participants,
    );

class FakeGroupRepository implements GroupRepository {
  final details = <String, GroupDetail>{};
  final rankings = <String, Ranking>{};
  final calls = <String>[];
  Object? error;
  int detailCalls = 0;
  var _seq = 0;

  void put(GroupDetail detail) => details[detail.id] = detail;

  GroupSummary _summaryOf(GroupDetail d) => GroupSummary(
        id: d.id,
        name: d.name,
        memberCount: d.members.length,
        achievedTodayCount: d.members.where((m) => m.ratePercent >= 100).length,
        owner: d.owner,
      );

  @override
  Future<List<GroupSummary>> list() async {
    if (error != null) throw error!;
    return details.values.map(_summaryOf).toList();
  }

  @override
  Future<GroupDetail> create(String name) async {
    calls.add('create:$name');
    if (error != null) throw error!;
    final detail = sampleGroupDetail(id: 'g-new-${_seq++}', name: name);
    put(detail);
    return detail;
  }

  @override
  Future<GroupDetail> join(String inviteCode) async {
    calls.add('join:$inviteCode');
    if (error != null) throw error!;
    final detail = sampleGroupDetail(id: 'g-joined-${_seq++}', name: '참여한 그룹', owner: false);
    put(detail);
    return detail;
  }

  @override
  Future<GroupDetail> detail(String id) async {
    detailCalls++;
    if (error != null) throw error!;
    return details[id] ?? (throw const ApiException(statusCode: 404, code: 'NOT_FOUND', message: ''));
  }

  @override
  Future<GroupDetail> rename(String id, String name) async {
    calls.add('rename:$id:$name');
    final renamed = _copy(details[id]!, name: name);
    put(renamed);
    return renamed;
  }

  @override
  Future<void> delete(String id) async {
    calls.add('delete:$id');
    details.remove(id);
  }

  @override
  Future<String> regenerateCode(String id) async {
    calls.add('regenerate:$id');
    put(_copy(details[id]!, inviteCode: 'NEWC0DE2'));
    return 'NEWC0DE2';
  }

  @override
  Future<void> leave(String id) async {
    calls.add('leave:$id');
    details.remove(id);
  }

  @override
  Future<void> kick(String id, String userId) async {
    calls.add('kick:$id:$userId');
    final d = details[id]!;
    put(_copy(d, members: d.members.where((m) => m.userId != userId).toList()));
  }

  @override
  Future<Ranking> ranking(String id, RankingWeek week) async {
    calls.add('ranking:$id:${week.query}');
    return rankings['$id:${week.query}'] ??
        const Ranking(weekStart: '2026-10-05', weekEnd: '2026-10-11', entries: []);
  }
}

class FakeChallengeRepository implements ChallengeRepository {
  final byGroup = <String, List<ChallengeSummary>>{};
  final details = <String, ChallengeDetail>{};
  final calls = <String>[];
  final inputs = <ChallengeInput>[];
  Object? error;

  @override
  Future<List<ChallengeSummary>> list(String groupId) async {
    if (error != null) throw error!;
    return byGroup[groupId] ?? const [];
  }

  @override
  Future<ChallengeSummary> create(String groupId, ChallengeInput input) async {
    calls.add('create:$groupId');
    inputs.add(input);
    if (error != null) throw error!;
    final created = ChallengeSummary(
      id: 'c-new',
      title: input.title,
      betText: input.betText,
      startDate: input.startDate,
      endDate: input.endDate,
      targetDays: input.targetDays,
      status: ChallengeStatus.upcoming,
      participantCount: 0,
      joined: false,
    );
    byGroup[groupId] = [created, ...?byGroup[groupId]];
    return created;
  }

  @override
  Future<ChallengeDetail> detail(String id) async {
    if (error != null) throw error!;
    return details[id]!;
  }

  @override
  Future<void> delete(String id) async {
    calls.add('delete:$id');
    byGroup.updateAll((_, list) => list.where((c) => c.id != id).toList());
  }

  @override
  Future<void> join(String id) async {
    calls.add('join:$id');
    if (error != null) throw error!;
  }

  @override
  Future<void> cancel(String id) async => calls.add('cancel:$id');
}

class FakeInviteSharer implements InviteSharer {
  final shared = <String>[];

  @override
  Future<void> share(String text) async => shared.add(text);
}
```

`app/test/support/test_app.dart` 수정 — import 추가:

```dart
import 'package:water_tracker/data/repositories/challenge_repository.dart';
import 'package:water_tracker/data/repositories/group_repository.dart';
import 'package:water_tracker/features/groups/invite_sharer.dart';

import 'group_fakes.dart';
```

`TestBackend` 필드 추가 (`final reminders = ...` 아래):

```dart
  final groups = FakeGroupRepository();
  final challenges = FakeChallengeRepository();
  final sharer = FakeInviteSharer();
```

`overrides`에 추가:

```dart
        groupRepositoryProvider.overrideWithValue(groups),
        challengeRepositoryProvider.overrideWithValue(challenges),
        inviteSharerProvider.overrideWithValue(sharer),
```

- [ ] **Step 8: 앱 전체 회귀 확인**

Run: `cd app && flutter test && flutter analyze`
Expected: 전부 PASS, analyze 이슈 없음

- [ ] **Step 9: Commit**

```bash
git add app/pubspec.yaml app/pubspec.lock app/lib/data/models/group.dart app/lib/data/models/challenge.dart app/lib/data/repositories/group_repository.dart app/lib/data/repositories/challenge_repository.dart app/lib/features/groups/invite_sharer.dart app/lib/core/error_messages.dart app/test/support/group_fakes.dart app/test/support/test_app.dart app/test/data/group_repositories_test.dart app/test/core/error_messages_test.dart
git commit -m "feat(app): 그룹·챌린지 모델과 Repository 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 9: 그룹 탭·목록·만들기/참여·오늘 현황판

**Files:**
- Create: `app/lib/features/groups/group_providers.dart`
- Create: `app/lib/features/groups/group_actions.dart`
- Create: `app/lib/features/groups/groups_screen.dart`
- Create: `app/lib/features/groups/group_detail_screen.dart`
- Create: `app/lib/features/groups/widgets/today_board.dart`
- Modify: `app/lib/core/router.dart`
- Modify: `app/lib/features/shell/app_shell.dart`
- Test: `app/test/features/groups/groups_screen_test.dart`
- Test: `app/test/core/router_test.dart` (추가)

**Interfaces:**
- Consumes: `groupRepositoryProvider`, `challengeRepositoryProvider`, 모델 (Task 8)
- Produces: `groupsProvider`, `groupDetailProvider(String groupId)`, `rankingProvider((String, RankingWeek))`, `challengesProvider(String groupId)`, `challengeDetailProvider(String challengeId)`
- Produces: `maxGroupsPerUser = 3`, `validateGroupName(String): String?`, `showErrorSnack(BuildContext, Object)`, `createGroupFlow(BuildContext, WidgetRef)`, `joinGroupFlow(BuildContext, WidgetRef)`
- Produces: 라우트 `/groups`, `/groups/:groupId`; `GroupDetailScreen`의 탭 목록 `_tabs`(Task 10·11에서 항목 추가)

- [ ] **Step 1: 실패하는 위젯 테스트 작성**

`app/test/features/groups/groups_screen_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';

import '../../support/group_fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openGroups(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
  }

  Future<void> enterDialog(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('dialog-input')), text);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();
  }

  testWidgets('그룹이 없으면 안내와 만들기·참여 버튼', (tester) async {
    await openGroups(tester);

    expect(find.textContaining('아직 참여한 그룹이 없어요'), findsOneWidget);
    expect(find.byKey(const Key('group-create')), findsOneWidget);
    expect(find.byKey(const Key('group-join')), findsOneWidget);
  });

  testWidgets('그룹 카드에 인원과 오늘 달성 인원을 보여 준다', (tester) async {
    backend.groups.put(sampleGroupDetail(members: [
      sampleMember('u-me', '물요정', me: true, owner: true, ratePercent: 100),
      sampleMember('u-2', '친구'),
    ]));
    await openGroups(tester);

    expect(find.text('물친구'), findsOneWidget);
    expect(find.text('2명 · 오늘 달성 1/2'), findsOneWidget);
  });

  testWidgets('만들면 이름을 trim해 보내고 상세로 이동한다', (tester) async {
    await openGroups(tester);

    await tester.tap(find.byKey(const Key('group-create')));
    await tester.pumpAndSettle();
    await enterDialog(tester, '  주말 모임  ');

    expect(backend.groups.calls, ['create:주말 모임']);
    expect(find.text('주말 모임'), findsOneWidget);
    expect(find.byKey(const Key('today-board')), findsOneWidget);
  });

  testWidgets('빈 이름은 막는다', (tester) async {
    await openGroups(tester);

    await tester.tap(find.byKey(const Key('group-create')));
    await tester.pumpAndSettle();
    await enterDialog(tester, '   ');

    expect(find.text('이름은 1~20자로 입력해 주세요.'), findsOneWidget);
    expect(backend.groups.calls, isEmpty);
  });

  testWidgets('코드는 대문자로 바꿔 참여하고 서버 오류는 문구로 보여 준다', (tester) async {
    await openGroups(tester);
    backend.groups.error = const ApiException(statusCode: 409, code: 'GROUP_FULL', message: '');

    await tester.tap(find.byKey(const Key('group-join')));
    await tester.pumpAndSettle();
    await enterDialog(tester, 'abcd2345');

    expect(backend.groups.calls, ['join:ABCD2345']);
    expect(find.text('그룹 인원이 가득 찼어요. (최대 10명)'), findsOneWidget);
  });

  testWidgets('세 그룹이면 만들기·참여를 막는다', (tester) async {
    for (var i = 0; i < 3; i++) {
      backend.groups.put(sampleGroupDetail(id: 'g-$i', name: '그룹$i'));
    }
    await openGroups(tester);

    final create = tester.widget<FilledButton>(find.byKey(const Key('group-create')));
    expect(create.onPressed, isNull);
    expect(find.text('그룹은 최대 3개까지 참여할 수 있어요.'), findsOneWidget);
  });

  testWidgets('현황판은 나를 맨 위에 두고 판정 목표와 연속일을 보여 준다', (tester) async {
    backend.groups.put(sampleGroupDetail(members: [
      sampleMember('u-2', '친구', totalMl: 1500, goalMl: 1000, ratePercent: 100, streak: 3, owner: true),
      sampleMember('u-me', '물요정', totalMl: 500, ratePercent: 25, me: true),
    ]));
    await openGroups(tester);

    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();

    final me = tester.getTopLeft(find.text('물요정 (나)')).dy;
    final friend = tester.getTopLeft(find.text('친구')).dy;
    expect(me, lessThan(friend));
    expect(find.text('1,500ml / 1,000ml · 100%'), findsOneWidget);
    expect(find.text('500ml / 2,000ml · 25%'), findsOneWidget);
    expect(find.text('연속 3일'), findsOneWidget);
  });
}
```

`app/test/core/router_test.dart`에 추가:

```dart
  test('로그인 상태에서 그룹 경로는 그대로 둔다', () {
    expect(redirectFor(AuthStatus.authenticated, '/groups'), isNull);
    expect(redirectFor(AuthStatus.authenticated, '/groups/g-1'), isNull);
    expect(redirectFor(AuthStatus.unauthenticated, '/groups'), '/login');
  });
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd app && flutter test test/features/groups/groups_screen_test.dart`
Expected: FAIL — `nav-groups` 키 없음

- [ ] **Step 3: provider·공용 동작 작성**

`app/lib/features/groups/group_providers.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/challenge.dart';
import '../../data/models/group.dart';
import '../../data/repositories/challenge_repository.dart';
import '../../data/repositories/group_repository.dart';

final groupsProvider =
    FutureProvider.autoDispose<List<GroupSummary>>((ref) => ref.watch(groupRepositoryProvider).list());

final groupDetailProvider = FutureProvider.autoDispose
    .family<GroupDetail, String>((ref, groupId) => ref.watch(groupRepositoryProvider).detail(groupId));

final rankingProvider = FutureProvider.autoDispose.family<Ranking, (String, RankingWeek)>(
    (ref, key) => ref.watch(groupRepositoryProvider).ranking(key.$1, key.$2));

final challengesProvider = FutureProvider.autoDispose
    .family<List<ChallengeSummary>, String>((ref, groupId) => ref.watch(challengeRepositoryProvider).list(groupId));

final challengeDetailProvider = FutureProvider.autoDispose
    .family<ChallengeDetail, String>((ref, challengeId) => ref.watch(challengeRepositoryProvider).detail(challengeId));
```

`app/lib/features/groups/group_actions.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_messages.dart';
import '../../data/models/group.dart';
import '../../data/repositories/group_repository.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'group_providers.dart';

const maxGroupsPerUser = 3;

String? validateGroupName(String value) {
  final name = value.trim();
  return name.isEmpty || name.length > 20 ? '이름은 1~20자로 입력해 주세요.' : null;
}

void showErrorSnack(BuildContext context, Object error) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessageOf(error))));
}

Future<void> createGroupFlow(BuildContext context, WidgetRef ref) async {
  final name = await showTextInputDialog(
    context,
    title: '그룹 만들기',
    initial: '',
    maxLength: 20,
    validator: validateGroupName,
  );
  if (name == null || !context.mounted) return;
  await _enter(context, ref, () => ref.read(groupRepositoryProvider).create(name.trim()));
}

Future<void> joinGroupFlow(BuildContext context, WidgetRef ref) async {
  final code = await showTextInputDialog(
    context,
    title: '초대코드 입력',
    initial: '',
    maxLength: 8,
    validator: (v) => v.trim().length == 8 ? null : '8자리 코드를 입력해 주세요.',
  );
  if (code == null || !context.mounted) return;
  await _enter(context, ref, () => ref.read(groupRepositoryProvider).join(code.trim().toUpperCase()));
}

Future<void> _enter(BuildContext context, WidgetRef ref, Future<GroupDetail> Function() call) async {
  try {
    final detail = await call();
    ref.invalidate(groupsProvider);
    if (context.mounted) context.go('/groups/${detail.id}');
  } catch (e) {
    if (context.mounted) showErrorSnack(context, e);
  }
}
```

- [ ] **Step 4: 화면 작성**

`app/lib/features/groups/groups_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_messages.dart';
import '../../data/models/group.dart';
import '../../shared/widgets/async_states.dart';
import 'group_actions.dart';
import 'group_providers.dart';

class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(groupsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('그룹')),
      body: groups.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(groupsProvider)),
        data: (list) => RefreshIndicator(
          onRefresh: () => ref.refresh(groupsProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (list.isEmpty)
                const EmptyView(message: '아직 참여한 그룹이 없어요.\n친구와 그룹을 만들어 서로의 기록을 응원해 보세요.'),
              for (final group in list) _GroupCard(group: group),
              const SizedBox(height: 16),
              _Actions(full: list.length >= maxGroupsPerUser),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final GroupSummary group;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          title: Text(group.name),
          subtitle: Text('${group.memberCount}명 · 오늘 달성 ${group.achievedTodayCount}/${group.memberCount}'),
          trailing: group.owner
              ? const Icon(Icons.star, semanticLabel: '방장')
              : const Icon(Icons.chevron_right),
          onTap: () => context.go('/groups/${group.id}'),
        ),
      );
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.full});

  final bool full;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            key: const Key('group-create'),
            onPressed: full ? null : () => createGroupFlow(context, ref),
            child: const Text('그룹 만들기'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('group-join'),
            onPressed: full ? null : () => joinGroupFlow(context, ref),
            child: const Text('코드로 참여'),
          ),
          if (full)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '그룹은 최대 3개까지 참여할 수 있어요.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              ),
            ),
        ],
      );
}
```

`app/lib/features/groups/widgets/today_board.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_messages.dart';
import '../../../data/models/group.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/async_states.dart';
import '../group_providers.dart';

const groupGoalNote = '그룹에서는 하루 목표를 최소 1,000ml로 보고, 지난 날은 그날의 목표로 판정해요.';

class TodayBoard extends ConsumerWidget {
  const TodayBoard({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(groupDetailProvider(groupId));
    return detail.when(
      loading: () => const LoadingView(),
      error: (e, _) =>
          ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(groupDetailProvider(groupId))),
      data: (d) {
        final members = [...d.members.where((m) => m.me), ...d.members.where((m) => !m.me)];
        return RefreshIndicator(
          onRefresh: () => ref.refresh(groupDetailProvider(groupId).future),
          child: ListView(
            key: const Key('today-board'),
            padding: const EdgeInsets.all(16),
            children: [
              for (final m in members) _MemberTile(member: m),
              const SizedBox(height: 8),
              Text(groupGoalNote, style: TextStyle(color: Theme.of(context).colorScheme.outline)),
            ],
          ),
        );
      },
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member});

  final MemberToday member;

  @override
  Widget build(BuildContext context) {
    final m = member;
    return Card(
      key: Key('member-${m.userId}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(m.me ? '${m.nickname} (나)' : m.nickname,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              if (m.owner) const Icon(Icons.star, size: 18, semanticLabel: '방장'),
              if (m.streak > 0) ...[const SizedBox(width: 8), Text('연속 ${m.streak}일')],
            ]),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: m.ratePercent / 100, semanticsLabel: '${m.nickname} 달성률'),
            const SizedBox(height: 4),
            Text('${formatMl(m.totalMl)} / ${formatMl(m.goalMl)} · ${m.ratePercent}%'),
          ],
        ),
      ),
    );
  }
}
```

`app/lib/features/groups/group_detail_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group_providers.dart';
import 'widgets/today_board.dart';

class GroupDetailScreen extends ConsumerWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  List<(String, Widget)> get _tabs => [
        ('오늘', TodayBoard(groupId: groupId)),
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(groupDetailProvider(groupId));
    final tabs = _tabs;
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(detail.value?.name ?? ''),
          bottom: TabBar(tabs: [for (final t in tabs) Tab(text: t.$1)]),
        ),
        body: TabBarView(children: [for (final t in tabs) t.$2]),
      ),
    );
  }
}
```

- [ ] **Step 5: 라우터·탭 연결**

`app/lib/core/router.dart` — import 추가 후 `branches`에서 리포트와 내 정보 사이에 그룹 브랜치 추가:

```dart
import '../features/groups/group_detail_screen.dart';
import '../features/groups/groups_screen.dart';
```

```dart
          StatefulShellBranch(routes: [GoRoute(path: '/report', builder: (_, _) => const ReportScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/groups',
              builder: (_, _) => const GroupsScreen(),
              routes: [
                GoRoute(
                  path: ':groupId',
                  builder: (_, state) => GroupDetailScreen(groupId: state.pathParameters['groupId']!),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [GoRoute(path: '/my', builder: (_, _) => const MyScreen())]),
```

`app/lib/features/shell/app_shell.dart` — `destinations`에서 리포트와 내 정보 사이에 추가:

```dart
          NavigationDestination(
              key: Key('nav-groups'), icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: '그룹'),
```

(`destinations: const [...]` 안이므로 `Key`도 const로 동작한다.)

- [ ] **Step 6: 테스트 통과 확인**

Run: `cd app && flutter test test/features/groups/groups_screen_test.dart test/core/router_test.dart`
Expected: PASS

- [ ] **Step 7: 앱 전체 회귀 확인**

Run: `cd app && flutter test && flutter analyze`
Expected: 전부 PASS (탭 인덱스가 바뀌어도 기존 테스트는 탭을 텍스트로 찾으므로 영향 없음 — 실패 시 해당 테스트 확인)

- [ ] **Step 8: Commit**

```bash
git add app/lib/features/groups app/lib/core/router.dart app/lib/features/shell/app_shell.dart app/test/features/groups/groups_screen_test.dart app/test/core/router_test.dart
git commit -m "feat(app): 그룹 탭·목록·만들기/참여·오늘 현황판 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 10: 랭킹 탭

**Files:**
- Create: `app/lib/features/groups/widgets/ranking_view.dart`
- Modify: `app/lib/features/groups/group_detail_screen.dart`
- Test: `app/test/features/groups/ranking_view_test.dart`

**Interfaces:**
- Consumes: `rankingProvider((String, RankingWeek))` (Task 9), `Ranking`, `RankingWeek` (Task 8), `parseYmd` (`shared/dates.dart`)
- Produces: `RankingView(groupId)`; 키 `ranking-this`, `ranking-last`

- [ ] **Step 1: 실패하는 위젯 테스트 작성**

`app/test/features/groups/ranking_view_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/group.dart';

import '../../support/group_fakes.dart';
import '../../support/test_app.dart';

RankingEntry _entry(String id, String nickname, int rank, int days, int avg, {bool me = false}) =>
    RankingEntry(userId: id, nickname: nickname, rank: rank, achievedDays: days, avgRatePercent: avg, me: me);

void main() {
  late TestBackend backend;

  setUp(() {
    backend = TestBackend(loggedIn: true);
    backend.groups.put(sampleGroupDetail());
    backend.groups.rankings['g-1:this'] = Ranking(weekStart: '2026-10-05', weekEnd: '2026-10-11', entries: [
      _entry('u-1', '가', 1, 2, 100),
      _entry('u-me', '물요정', 1, 2, 100, me: true),
      _entry('u-3', '다', 3, 0, 10),
    ]);
    backend.groups.rankings['g-1:last'] = Ranking(weekStart: '2026-09-28', weekEnd: '2026-10-04', entries: [
      _entry('u-3', '다', 1, 7, 100),
    ]);
  });

  Future<void> openRanking(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('랭킹'));
    await tester.pumpAndSettle();
  }

  testWidgets('동점은 같은 순위로 보여 준다', (tester) async {
    await openRanking(tester);

    expect(find.text('10월 5일 – 10월 11일'), findsOneWidget);
    expect(find.text('1위'), findsNWidgets(2));
    expect(find.text('3위'), findsOneWidget);
    expect(find.text('물요정 (나)'), findsOneWidget);
    expect(find.text('2일 달성 · 평균 100%'), findsNWidgets(2));
  });

  testWidgets('지난 주로 바꾸면 지난 주 랭킹을 부른다', (tester) async {
    await openRanking(tester);

    await tester.tap(find.byKey(const Key('ranking-last')));
    await tester.pumpAndSettle();

    expect(backend.groups.calls, contains('ranking:g-1:last'));
    expect(find.text('9월 28일 – 10월 4일'), findsOneWidget);
    expect(find.text('7일 달성 · 평균 100%'), findsOneWidget);
  });
}
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd app && flutter test test/features/groups/ranking_view_test.dart`
Expected: FAIL — `랭킹` 탭 없음

- [ ] **Step 3: 구현**

`app/lib/features/groups/widgets/ranking_view.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_messages.dart';
import '../../../data/models/group.dart';
import '../../../shared/dates.dart';
import '../../../shared/widgets/async_states.dart';
import '../group_providers.dart';

String rankingPeriodLabel(String start, String end) {
  final s = parseYmd(start);
  final e = parseYmd(end);
  return '${s.month}월 ${s.day}일 – ${e.month}월 ${e.day}일';
}

class RankingView extends ConsumerStatefulWidget {
  const RankingView({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<RankingView> createState() => _RankingViewState();
}

class _RankingViewState extends ConsumerState<RankingView> {
  RankingWeek _week = RankingWeek.thisWeek;

  @override
  Widget build(BuildContext context) {
    final key = (widget.groupId, _week);
    final ranking = ref.watch(rankingProvider(key));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<RankingWeek>(
          segments: const [
            ButtonSegment(value: RankingWeek.thisWeek, label: Text('이번 주', key: Key('ranking-this'))),
            ButtonSegment(value: RankingWeek.lastWeek, label: Text('지난 주', key: Key('ranking-last'))),
          ],
          selected: {_week},
          onSelectionChanged: (s) => setState(() => _week = s.first),
        ),
        const SizedBox(height: 12),
        ranking.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(rankingProvider(key))),
          data: (r) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(rankingPeriodLabel(r.weekStart, r.weekEnd), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              if (r.entries.isEmpty) const EmptyView(message: '아직 랭킹이 없어요.'),
              for (final e in r.entries) _RankingTile(entry: e),
            ],
          ),
        ),
      ],
    );
  }
}

class _RankingTile extends StatelessWidget {
  const _RankingTile({required this.entry});

  final RankingEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final top = entry.rank <= 3;
    return Card(
      color: entry.me ? colors.primaryContainer : null,
      child: ListTile(
        leading: Text(
          '${entry.rank}위',
          style: TextStyle(fontWeight: top ? FontWeight.bold : FontWeight.normal, color: top ? colors.primary : null),
        ),
        title: Text(entry.me ? '${entry.nickname} (나)' : entry.nickname),
        subtitle: Text('${entry.achievedDays}일 달성 · 평균 ${entry.avgRatePercent}%'),
      ),
    );
  }
}
```

`group_detail_screen.dart` — import `widgets/ranking_view.dart` 추가, `_tabs`에 항목 추가:

```dart
  List<(String, Widget)> get _tabs => [
        ('오늘', TodayBoard(groupId: groupId)),
        ('랭킹', RankingView(groupId: groupId)),
      ];
```

- [ ] **Step 4: 테스트 통과 확인**

Run: `cd app && flutter test test/features/groups`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add app/lib/features/groups/widgets/ranking_view.dart app/lib/features/groups/group_detail_screen.dart app/test/features/groups/ranking_view_test.dart
git commit -m "feat(app): 그룹 주간 랭킹 탭 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 11: 챌린지 탭·만들기 시트·상세 화면

**Files:**
- Create: `app/lib/features/groups/widgets/challenge_list_view.dart`
- Create: `app/lib/features/groups/widgets/challenge_create_sheet.dart`
- Create: `app/lib/features/groups/challenge_detail_screen.dart`
- Modify: `app/lib/features/groups/group_detail_screen.dart`
- Modify: `app/lib/core/router.dart`
- Test: `app/test/features/groups/challenge_create_sheet_test.dart`
- Test: `app/test/features/groups/challenge_screens_test.dart`

**Interfaces:**
- Consumes: `challengesProvider`, `challengeDetailProvider`, `groupDetailProvider` (Task 9), `challengeRepositoryProvider`, `ChallengeInput` (Task 8), `rankingPeriodLabel` (Task 10), `showErrorSnack` (Task 9), `showConfirmDialog` (`shared/widgets/text_input_dialog.dart`), `clockProvider`, `ymd`, `addDays`, `dateOnly`
- Produces: `showChallengeCreateSheet(BuildContext, String groupId)`, `ChallengeListView(groupId)`, `ChallengeJoinButton(groupId, challengeId, joined)`, `challengeStatusLabel(ChallengeStatus)`, `ChallengeDetailScreen(groupId, challengeId)`; 라우트 `/groups/:groupId/challenges/:challengeId`
- 키: `challenge-create`, `challenge-title`, `challenge-bet`, `challenge-start`, `challenge-days`, `challenge-target`, `challenge-submit`, `challenge-join`, `challenge-cancel`, `challenge-delete`

- [ ] **Step 1: 실패하는 시트 테스트 작성**

`app/test/features/groups/challenge_create_sheet_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/features/groups/widgets/challenge_create_sheet.dart';

import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> open(WidgetTester tester) =>
      pumpHost(tester, backend, (context) => showChallengeCreateSheet(context, 'g-1'));

  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('challenge-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('challenge-submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('기본값은 내일 시작 7일 중 5일', (tester) async {
    await open(tester);
    await type(tester, 'challenge-title', ' 7일 챌린지 ');
    await type(tester, 'challenge-bet', '진 사람 커피');

    await submit(tester);

    final input = backend.challenges.inputs.single;
    expect(input.title, '7일 챌린지');
    expect(input.betText, '진 사람 커피');
    expect(input.startDate, '2026-10-07');
    expect(input.endDate, '2026-10-13');
    expect(input.targetDays, 5);
    expect(find.byKey(const Key('challenge-submit')), findsNothing);
  });

  testWidgets('목표 일수가 기간보다 길면 막는다', (tester) async {
    await open(tester);
    await type(tester, 'challenge-title', '짧은 챌린지');
    await type(tester, 'challenge-days', '3');
    await type(tester, 'challenge-target', '4');

    await submit(tester);

    expect(find.text('목표 일수는 1일부터 기간 이내로 입력해 주세요.'), findsOneWidget);
    expect(backend.challenges.inputs, isEmpty);
  });

  testWidgets('제목이 비면 막는다', (tester) async {
    await open(tester);

    await submit(tester);

    expect(find.text('제목은 1~20자로 입력해 주세요.'), findsOneWidget);
  });

  testWidgets('서버 오류는 시트에 문구로 보여 주고 닫지 않는다', (tester) async {
    backend.challenges.error = const ApiException(statusCode: 409, code: 'ACTIVE_CHALLENGE_EXISTS', message: '');
    await open(tester);
    await type(tester, 'challenge-title', '7일 챌린지');

    await submit(tester);

    expect(find.text('진행 중이거나 예정된 챌린지가 이미 있어요.'), findsOneWidget);
    expect(find.byKey(const Key('challenge-submit')), findsOneWidget);
  });
}
```

- [ ] **Step 2: 실패하는 화면 테스트 작성**

`app/test/features/groups/challenge_screens_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/data/models/challenge.dart';

import '../../support/group_fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openChallenges(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('챌린지'));
    await tester.pumpAndSettle();
  }

  testWidgets('챌린지가 없으면 방장에게 만들기 버튼', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openChallenges(tester);

    expect(find.text('진행 중인 챌린지가 없어요.'), findsOneWidget);
    expect(find.byKey(const Key('challenge-create')), findsOneWidget);
  });

  testWidgets('멤버에게는 만들기 버튼이 없다', (tester) async {
    backend.groups.put(sampleGroupDetail(owner: false));
    await openChallenges(tester);

    expect(find.byKey(const Key('challenge-create')), findsNothing);
  });

  testWidgets('예정 챌린지에 참여한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [sampleChallenge(participantCount: 1)];
    await openChallenges(tester);

    expect(find.text('7일 챌린지'), findsOneWidget);
    expect(find.text('내기: 진 사람 커피'), findsOneWidget);
    expect(find.text('10월 7일 – 10월 13일 · 목표 5일 · 참여 1명'), findsOneWidget);

    await tester.tap(find.byKey(const Key('challenge-join')));
    await tester.pumpAndSettle();

    expect(backend.challenges.calls, ['join:c-1']);
  });

  testWidgets('종료된 챌린지 상세는 성공·실패를 보여 준다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [sampleChallenge(status: ChallengeStatus.ended, joined: true)];
    backend.challenges.details['c-1'] = sampleChallengeDetail(status: ChallengeStatus.ended, participants: const [
      ChallengeParticipant(userId: 'u-2', nickname: '친구', rank: 1, achievedDays: 6, success: true, me: false),
      ChallengeParticipant(userId: 'u-me', nickname: '물요정', rank: 2, achievedDays: 3, success: false, me: true),
    ]);
    await openChallenges(tester);

    await tester.tap(find.text('7일 챌린지'));
    await tester.pumpAndSettle();

    expect(find.text('6/5일 달성'), findsOneWidget);
    expect(find.text('성공'), findsOneWidget);
    expect(find.text('실패'), findsOneWidget);
    expect(find.text('물요정 (나)'), findsOneWidget);
    expect(find.byKey(const Key('challenge-delete')), findsNothing);
  });

  testWidgets('방장은 예정 챌린지를 삭제한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    backend.challenges.byGroup['g-1'] = [sampleChallenge()];
    backend.challenges.details['c-1'] = sampleChallengeDetail();
    await openChallenges(tester);
    await tester.tap(find.text('7일 챌린지'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('challenge-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();

    expect(backend.challenges.calls, ['delete:c-1']);
    expect(find.text('진행 중인 챌린지가 없어요.'), findsOneWidget);
  });
}
```

- [ ] **Step 3: 테스트 실패 확인**

Run: `cd app && flutter test test/features/groups/challenge_create_sheet_test.dart test/features/groups/challenge_screens_test.dart`
Expected: FAIL — `challenge_create_sheet.dart` 없음

- [ ] **Step 4: 만들기 시트 작성**

`app/lib/features/groups/widgets/challenge_create_sheet.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error_messages.dart';
import '../../../data/models/challenge.dart';
import '../../../data/repositories/challenge_repository.dart';
import '../../../shared/clock.dart';
import '../../../shared/dates.dart';
import '../group_providers.dart';

Future<void> showChallengeCreateSheet(BuildContext context, String groupId) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ChallengeCreateSheet(groupId: groupId),
    );

class ChallengeCreateSheet extends ConsumerStatefulWidget {
  const ChallengeCreateSheet({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<ChallengeCreateSheet> createState() => _ChallengeCreateSheetState();
}

class _ChallengeCreateSheetState extends ConsumerState<ChallengeCreateSheet> {
  final _title = TextEditingController();
  final _bet = TextEditingController();
  final _days = TextEditingController(text: '7');
  final _target = TextEditingController(text: '5');

  /// 서버는 KST 기준으로 "시작일 ≥ 내일"을 검사한다. 기기 시간대가 KST가 아니면 400이 날 수 있다.
  late DateTime _start = addDays(_today, 1);
  String? _error;
  bool _saving = false;

  DateTime get _today => dateOnly(ref.read(clockProvider)());

  @override
  void dispose() {
    _title.dispose();
    _bet.dispose();
    _days.dispose();
    _target.dispose();
    super.dispose();
  }

  String? _validate() {
    final title = _title.text.trim();
    if (title.isEmpty || title.length > 20) return '제목은 1~20자로 입력해 주세요.';
    if (_bet.text.trim().length > 50) return '내기 문구는 50자 이내로 입력해 주세요.';
    final days = int.tryParse(_days.text.trim());
    if (days == null || days < 1 || days > 31) return '기간은 1~31일로 입력해 주세요.';
    final target = int.tryParse(_target.text.trim());
    if (target == null || target < 1 || target > days) return '목표 일수는 1일부터 기간 이내로 입력해 주세요.';
    return null;
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: addDays(_today, 1),
      lastDate: addDays(_today, 60),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _submit() async {
    final error = _validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final days = int.parse(_days.text.trim());
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(challengeRepositoryProvider).create(
            widget.groupId,
            ChallengeInput(
              title: _title.text.trim(),
              betText: _bet.text.trim(),
              startDate: ymd(_start),
              endDate: ymd(addDays(_start, days - 1)),
              targetDays: int.parse(_target.text.trim()),
            ),
          );
      ref.invalidate(challengesProvider(widget.groupId));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessageOf(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('챌린지 만들기', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              key: const Key('challenge-title'),
              controller: _title,
              maxLength: 20,
              decoration: const InputDecoration(labelText: '제목'),
            ),
            TextField(
              key: const Key('challenge-bet'),
              controller: _bet,
              maxLength: 50,
              decoration: const InputDecoration(labelText: '내기 (선택)', hintText: '예: 진 사람이 커피 사기'),
            ),
            ListTile(
              key: const Key('challenge-start'),
              contentPadding: EdgeInsets.zero,
              title: const Text('시작일'),
              trailing: Text('${_start.month}월 ${_start.day}일'),
              onTap: _pickStart,
            ),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('challenge-days'),
                  controller: _days,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '기간', suffixText: '일'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('challenge-target'),
                  controller: _target,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '목표 달성', suffixText: '일'),
                ),
              ),
            ]),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('challenge-submit'),
              onPressed: _saving ? null : _submit,
              child: const Text('만들기'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: 목록 탭·상세 화면 작성**

`app/lib/features/groups/widgets/challenge_list_view.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error_messages.dart';
import '../../../data/models/challenge.dart';
import '../../../data/repositories/challenge_repository.dart';
import '../../../shared/widgets/async_states.dart';
import '../group_actions.dart';
import '../group_providers.dart';
import 'challenge_create_sheet.dart';
import 'ranking_view.dart';

String challengeStatusLabel(ChallengeStatus status) => switch (status) {
      ChallengeStatus.upcoming => '예정',
      ChallengeStatus.active => '진행 중',
      ChallengeStatus.ended => '종료',
    };

class ChallengeListView extends ConsumerWidget {
  const ChallengeListView({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenges = ref.watch(challengesProvider(groupId));
    final owner = ref.watch(groupDetailProvider(groupId)).value?.owner ?? false;
    return challenges.when(
      loading: () => const LoadingView(),
      error: (e, _) =>
          ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(challengesProvider(groupId))),
      data: (list) {
        final current = list.where((c) => c.status != ChallengeStatus.ended).toList();
        final ended = list.where((c) => c.status == ChallengeStatus.ended).toList();
        return RefreshIndicator(
          onRefresh: () => ref.refresh(challengesProvider(groupId).future),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (current.isEmpty) ...[
                const EmptyView(message: '진행 중인 챌린지가 없어요.'),
                if (owner)
                  FilledButton.icon(
                    key: const Key('challenge-create'),
                    onPressed: () => showChallengeCreateSheet(context, groupId),
                    icon: const Icon(Icons.add),
                    label: const Text('챌린지 만들기'),
                  ),
              ],
              for (final c in current) _ChallengeCard(groupId: groupId, challenge: c),
              if (ended.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 8),
                  child: Text('지난 챌린지', style: Theme.of(context).textTheme.titleSmall),
                ),
                for (final c in ended) _ChallengeCard(groupId: groupId, challenge: c),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.groupId, required this.challenge});

  final String groupId;
  final ChallengeSummary challenge;

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    return Card(
      child: InkWell(
        onTap: () => context.go('/groups/$groupId/challenges/${c.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(c.title, style: Theme.of(context).textTheme.titleMedium)),
                Text(challengeStatusLabel(c.status)),
              ]),
              if (c.betText.isNotEmpty) Text('내기: ${c.betText}'),
              Text('${rankingPeriodLabel(c.startDate, c.endDate)} · 목표 ${c.targetDays}일 · 참여 ${c.participantCount}명'),
              if (c.status == ChallengeStatus.upcoming)
                Align(
                  alignment: Alignment.centerRight,
                  child: ChallengeJoinButton(groupId: groupId, challengeId: c.id, joined: c.joined),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChallengeJoinButton extends ConsumerWidget {
  const ChallengeJoinButton({super.key, required this.groupId, required this.challengeId, required this.joined});

  final String groupId;
  final String challengeId;
  final bool joined;

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(challengeRepositoryProvider);
    try {
      joined ? await repo.cancel(challengeId) : await repo.join(challengeId);
      ref.invalidate(challengesProvider(groupId));
      ref.invalidate(challengeDetailProvider(challengeId));
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => joined
      ? OutlinedButton(
          key: const Key('challenge-cancel'),
          onPressed: () => _toggle(context, ref),
          child: const Text('참여 취소'),
        )
      : FilledButton(
          key: const Key('challenge-join'),
          onPressed: () => _toggle(context, ref),
          child: const Text('참여하기'),
        );
}
```

`app/lib/features/groups/challenge_detail_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_messages.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/challenge_repository.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'group_actions.dart';
import 'group_providers.dart';
import 'widgets/challenge_list_view.dart';
import 'widgets/ranking_view.dart';

class ChallengeDetailScreen extends ConsumerWidget {
  const ChallengeDetailScreen({super.key, required this.groupId, required this.challengeId});

  final String groupId;
  final String challengeId;

  String _resultLabel(ChallengeStatus status, bool success) {
    if (success) return '성공';
    return switch (status) {
      ChallengeStatus.ended => '실패',
      ChallengeStatus.active => '도전 중',
      ChallengeStatus.upcoming => '',
    };
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(context, title: '챌린지를 삭제할까요?', confirmLabel: '삭제');
    if (!ok) return;
    try {
      await ref.read(challengeRepositoryProvider).delete(challengeId);
      ref.invalidate(challengesProvider(groupId));
      if (context.mounted) context.go('/groups/$groupId');
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(challengeDetailProvider(challengeId));
    final c = detail.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('챌린지'),
        actions: [
          if (c != null && c.owner && c.status == ChallengeStatus.upcoming)
            IconButton(
              key: const Key('challenge-delete'),
              tooltip: '챌린지 삭제',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref),
            ),
        ],
      ),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (e, _) =>
            ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(challengeDetailProvider(challengeId))),
        data: (c) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(c.title, style: Theme.of(context).textTheme.headlineSmall),
            if (c.betText.isNotEmpty) Text('내기: ${c.betText}'),
            Text('${rankingPeriodLabel(c.startDate, c.endDate)} · 목표 ${c.targetDays}일 · '
                '${challengeStatusLabel(c.status)}'),
            if (c.status == ChallengeStatus.upcoming)
              Align(
                alignment: Alignment.centerLeft,
                child: ChallengeJoinButton(groupId: groupId, challengeId: c.id, joined: c.joined),
              ),
            const SizedBox(height: 16),
            Text('참여자', style: Theme.of(context).textTheme.titleSmall),
            if (c.participants.isEmpty) const EmptyView(message: '아직 참여자가 없어요.'),
            for (final p in c.participants)
              ListTile(
                key: Key('participant-${p.userId}'),
                leading: Text('${p.rank}위'),
                title: Text(p.me ? '${p.nickname} (나)' : p.nickname),
                subtitle: Text('${p.achievedDays}/${c.targetDays}일 달성'),
                trailing: Text(_resultLabel(c.status, p.success)),
              ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 6: 탭·라우트 연결**

`group_detail_screen.dart` — import `widgets/challenge_list_view.dart` 추가, `_tabs`:

```dart
  List<(String, Widget)> get _tabs => [
        ('오늘', TodayBoard(groupId: groupId)),
        ('랭킹', RankingView(groupId: groupId)),
        ('챌린지', ChallengeListView(groupId: groupId)),
      ];
```

`router.dart` — import `../features/groups/challenge_detail_screen.dart` 추가, `:groupId` 라우트에 하위 라우트 추가:

```dart
                GoRoute(
                  path: ':groupId',
                  builder: (_, state) => GroupDetailScreen(groupId: state.pathParameters['groupId']!),
                  routes: [
                    GoRoute(
                      path: 'challenges/:challengeId',
                      builder: (_, state) => ChallengeDetailScreen(
                        groupId: state.pathParameters['groupId']!,
                        challengeId: state.pathParameters['challengeId']!,
                      ),
                    ),
                  ],
                ),
```

- [ ] **Step 7: 테스트 통과 확인**

Run: `cd app && flutter test test/features/groups`
Expected: PASS. 삭제 후 `context.go('/groups/g-1')`로 돌아가면 기존 그룹 상세 화면 상태가 유지돼 챌린지 탭이 그대로 보인다.

- [ ] **Step 8: Commit**

```bash
git add app/lib/features/groups app/lib/core/router.dart app/test/features/groups/challenge_create_sheet_test.dart app/test/features/groups/challenge_screens_test.dart
git commit -m "feat(app): 그룹 챌린지 탭·만들기·상세 화면 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 12: 초대·그룹 설정·기록 변경 시 그룹 갱신

**Files:**
- Create: `app/lib/features/groups/widgets/invite_dialog.dart`
- Create: `app/lib/features/groups/group_settings_screen.dart`
- Modify: `app/lib/features/groups/group_detail_screen.dart`
- Modify: `app/lib/core/router.dart`
- Modify: `app/lib/features/home/today_controller.dart`
- Test: `app/test/features/groups/group_settings_test.dart`
- Test: `app/test/features/home/today_controller_test.dart` (추가)

**Interfaces:**
- Consumes: `inviteSharerProvider` (Task 8), `groupDetailProvider`, `groupsProvider`, `rankingProvider`, `challengesProvider`, `challengeDetailProvider`, `validateGroupName`, `showErrorSnack` (Task 9), `showTextInputDialog`, `showConfirmDialog`
- Produces: `showInviteDialog(BuildContext, WidgetRef, GroupDetail)`, `inviteMessage(GroupDetail): String`, `GroupSettingsScreen(groupId)`; 라우트 `/groups/:groupId/settings`
- 키: `group-invite`, `group-settings`, `invite-code`, `invite-copy`, `invite-share`, `settings-rename`, `settings-regenerate`, `settings-leave`, `settings-delete`, `kick-<userId>`

- [ ] **Step 1: 실패하는 테스트 작성**

`app/test/features/groups/group_settings_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/group_fakes.dart';
import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> openGroup(WidgetTester tester) async {
    await pumpTestApp(tester, backend);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('물친구'));
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await openGroup(tester);
    await tester.tap(find.byKey(const Key('group-settings')));
    await tester.pumpAndSettle();
  }

  Future<void> tapAndConfirm(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
  }

  testWidgets('초대 코드를 보여 주고 공유한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openGroup(tester);

    await tester.tap(find.byKey(const Key('group-invite')));
    await tester.pumpAndSettle();
    expect(find.text('ABCD2345'), findsOneWidget);

    await tester.tap(find.byKey(const Key('invite-share')));
    await tester.pumpAndSettle();

    expect(backend.sharer.shared.single, contains('초대코드: ABCD2345'));
    expect(backend.sharer.shared.single, contains('물친구'));
  });

  testWidgets('방장은 멤버를 내보낸다', (tester) async {
    backend.groups.put(sampleGroupDetail(members: [
      sampleMember('u-me', '물요정', owner: true, me: true),
      sampleMember('u-2', '친구'),
    ]));
    await openSettings(tester);

    expect(find.byKey(const Key('kick-u-me')), findsNothing);
    await tapAndConfirm(tester, 'kick-u-2');

    expect(backend.groups.calls, ['kick:g-1:u-2']);
    expect(find.byKey(const Key('kick-u-2')), findsNothing);
  });

  testWidgets('방장은 코드를 재발급한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openSettings(tester);

    await tapAndConfirm(tester, 'settings-regenerate');

    expect(backend.groups.calls, ['regenerate:g-1']);
  });

  testWidgets('방장은 이름을 바꾼다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openSettings(tester);

    await tester.tap(find.byKey(const Key('settings-rename')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('dialog-input')), ' 새이름 ');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dialog-ok')));
    await tester.pumpAndSettle();

    expect(backend.groups.calls, ['rename:g-1:새이름']);
  });

  testWidgets('멤버에게는 관리 항목 없이 나가기만 보인다', (tester) async {
    backend.groups.put(sampleGroupDetail(owner: false, members: [
      sampleMember('u-2', '친구', owner: true),
      sampleMember('u-me', '물요정', me: true),
    ]));
    await openSettings(tester);

    expect(find.byKey(const Key('settings-rename')), findsNothing);
    expect(find.byKey(const Key('settings-delete')), findsNothing);
    expect(find.byKey(const Key('kick-u-2')), findsNothing);

    await tapAndConfirm(tester, 'settings-leave');

    expect(backend.groups.calls, ['leave:g-1']);
    expect(find.textContaining('아직 참여한 그룹이 없어요'), findsOneWidget);
  });

  testWidgets('방장은 그룹을 삭제한다', (tester) async {
    backend.groups.put(sampleGroupDetail());
    await openSettings(tester);

    await tapAndConfirm(tester, 'settings-delete');

    expect(backend.groups.calls, ['delete:g-1']);
    expect(find.textContaining('아직 참여한 그룹이 없어요'), findsOneWidget);
  });
}
```

`app/test/features/home/today_controller_test.dart` — import 추가 후 테스트 추가:

```dart
import 'package:water_tracker/data/repositories/group_repository.dart';
import 'package:water_tracker/features/groups/group_providers.dart';

import '../../support/group_fakes.dart';
```

```dart
  test('기록을 바꾸면 그룹 현황을 다시 불러온다', () async {
    final groups = FakeGroupRepository()..put(sampleGroupDetail());
    container = ProviderContainer.test(overrides: [
      summaryRepositoryProvider.overrideWithValue(FakeSummaryRepository(store)),
      drinkLogRepositoryProvider.overrideWithValue(FakeDrinkLogRepository(store)),
      groupRepositoryProvider.overrideWithValue(groups),
    ]);
    container.listen(groupDetailProvider('g-1'), (_, _) {});
    await container.read(groupDetailProvider('g-1').future);
    final controller = await ready();

    await controller.add(const DrinkLogInput(categoryId: 'water', amountMl: 300));
    await container.read(groupDetailProvider('g-1').future);

    expect(groups.detailCalls, 2);
  });
```

- [ ] **Step 2: 테스트 실패 확인**

Run: `cd app && flutter test test/features/groups/group_settings_test.dart test/features/home/today_controller_test.dart`
Expected: FAIL — `group-invite` 키 없음, `detailCalls` 1

- [ ] **Step 3: 초대 다이얼로그·설정 화면 작성**

`app/lib/features/groups/widgets/invite_dialog.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/group.dart';
import '../invite_sharer.dart';

String inviteMessage(GroupDetail group) =>
    '물 마시기 그룹 "${group.name}"에 초대해요!\n초대코드: ${group.inviteCode}\n앱 > 그룹 > 코드로 참여에서 입력해 주세요.';

Future<void> showInviteDialog(BuildContext context, WidgetRef ref, GroupDetail group) => showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('친구 초대'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('친구가 앱의 그룹 탭에서 이 코드를 입력하면 참여해요.'),
            const SizedBox(height: 16),
            SelectableText(
              group.inviteCode,
              key: const Key('invite-code'),
              style: Theme.of(dialogContext).textTheme.headlineMedium?.copyWith(letterSpacing: 4),
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('invite-copy'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: group.inviteCode));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('초대코드를 복사했어요.')));
              }
            },
            child: const Text('복사'),
          ),
          FilledButton(
            key: const Key('invite-share'),
            onPressed: () async {
              await ref.read(inviteSharerProvider).share(inviteMessage(group));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('공유'),
          ),
        ],
      ),
    );
```

`app/lib/features/groups/group_settings_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_messages.dart';
import '../../data/models/group.dart';
import '../../data/repositories/group_repository.dart';
import '../../shared/widgets/async_states.dart';
import '../../shared/widgets/text_input_dialog.dart';
import 'group_actions.dart';
import 'group_providers.dart';

class GroupSettingsScreen extends ConsumerWidget {
  const GroupSettingsScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) showErrorSnack(context, e);
    }
  }

  void _refreshGroup(WidgetRef ref) {
    ref.invalidate(groupDetailProvider(groupId));
    ref.invalidate(groupsProvider);
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, GroupDetail group) async {
    final name = await showTextInputDialog(
      context,
      title: '그룹 이름 변경',
      initial: group.name,
      maxLength: 20,
      validator: validateGroupName,
    );
    if (name == null || !context.mounted) return;
    await _run(context, () async {
      await ref.read(groupRepositoryProvider).rename(groupId, name.trim());
      _refreshGroup(ref);
    });
  }

  Future<void> _regenerate(BuildContext context, WidgetRef ref) async {
    if (!await showConfirmDialog(context, title: '초대코드를 재발급할까요? 기존 코드는 바로 쓸 수 없게 돼요.', confirmLabel: '재발급')) {
      return;
    }
    if (!context.mounted) return;
    await _run(context, () async {
      await ref.read(groupRepositoryProvider).regenerateCode(groupId);
      ref.invalidate(groupDetailProvider(groupId));
    });
  }

  Future<void> _kick(BuildContext context, WidgetRef ref, MemberToday member) async {
    if (!await showConfirmDialog(context, title: '${member.nickname}님을 내보낼까요?', confirmLabel: '내보내기')) return;
    if (!context.mounted) return;
    await _run(context, () async {
      await ref.read(groupRepositoryProvider).kick(groupId, member.userId);
      _refreshGroup(ref);
      ref.invalidate(rankingProvider);
      ref.invalidate(challengesProvider(groupId));
    });
  }

  Future<void> _exit(BuildContext context, WidgetRef ref, {required bool delete}) async {
    final ok = await showConfirmDialog(
      context,
      title: delete ? '그룹을 삭제할까요? 모든 챌린지 기록도 함께 삭제돼요.' : '그룹에서 나갈까요?',
      confirmLabel: delete ? '삭제' : '나가기',
    );
    if (!ok || !context.mounted) return;
    await _run(context, () async {
      final repo = ref.read(groupRepositoryProvider);
      delete ? await repo.delete(groupId) : await repo.leave(groupId);
      ref.invalidate(groupsProvider);
      if (context.mounted) context.go('/groups');
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(groupDetailProvider(groupId));
    final error = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('그룹 설정')),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (e, _) =>
            ErrorView(message: errorMessageOf(e), onRetry: () => ref.invalidate(groupDetailProvider(groupId))),
        data: (group) => ListView(
          children: [
            if (group.owner) ...[
              ListTile(
                key: const Key('settings-rename'),
                leading: const Icon(Icons.edit_outlined),
                title: const Text('그룹 이름 변경'),
                subtitle: Text(group.name),
                onTap: () => _rename(context, ref, group),
              ),
              ListTile(
                key: const Key('settings-regenerate'),
                leading: const Icon(Icons.refresh),
                title: const Text('초대코드 재발급'),
                subtitle: const Text('기존 코드는 바로 쓸 수 없게 돼요.'),
                onTap: () => _regenerate(context, ref),
              ),
              const Divider(),
              const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 0), child: Text('멤버 관리')),
              for (final m in group.members.where((m) => !m.me))
                ListTile(
                  title: Text(m.nickname),
                  trailing: IconButton(
                    key: Key('kick-${m.userId}'),
                    tooltip: '내보내기',
                    icon: const Icon(Icons.person_remove_outlined),
                    onPressed: () => _kick(context, ref, m),
                  ),
                ),
              const Divider(),
            ],
            ListTile(
              key: const Key('settings-leave'),
              leading: const Icon(Icons.logout),
              title: const Text('그룹 나가기'),
              subtitle: group.owner && group.members.length > 1
                  ? const Text('방장은 가장 먼저 들어온 멤버에게 넘어가요.')
                  : null,
              onTap: () => _exit(context, ref, delete: false),
            ),
            if (group.owner)
              ListTile(
                key: const Key('settings-delete'),
                leading: Icon(Icons.delete_forever, color: error),
                title: Text('그룹 삭제', style: TextStyle(color: error)),
                onTap: () => _exit(context, ref, delete: true),
              ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: 상세 화면 버튼·라우트·홈 갱신 연결**

`group_detail_screen.dart` — import 추가 후 AppBar에 `actions` 추가:

```dart
import 'package:go_router/go_router.dart';

import 'widgets/invite_dialog.dart';
```

```dart
        appBar: AppBar(
          title: Text(detail.value?.name ?? ''),
          actions: [
            if (detail.value != null)
              IconButton(
                key: const Key('group-invite'),
                tooltip: '친구 초대',
                icon: const Icon(Icons.person_add_alt),
                onPressed: () => showInviteDialog(context, ref, detail.value!),
              ),
            IconButton(
              key: const Key('group-settings'),
              tooltip: '그룹 설정',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.go('/groups/$groupId/settings'),
            ),
          ],
          bottom: TabBar(tabs: [for (final t in tabs) Tab(text: t.$1)]),
        ),
```

`router.dart` — import `../features/groups/group_settings_screen.dart` 추가, `:groupId`의 `routes`에 추가:

```dart
                    GoRoute(
                      path: 'settings',
                      builder: (_, state) => GroupSettingsScreen(groupId: state.pathParameters['groupId']!),
                    ),
```

`today_controller.dart` — import `../groups/group_providers.dart` 추가, `_invalidateDependents`:

```dart
  void _invalidateDependents() {
    ref.invalidate(badgesProvider);
    ref.invalidate(reportProvider);
    ref.invalidate(groupsProvider);
    ref.invalidate(groupDetailProvider);
    ref.invalidate(rankingProvider);
    ref.invalidate(challengeDetailProvider);
  }
```

- [ ] **Step 5: 테스트 통과 확인**

Run: `cd app && flutter test test/features/groups test/features/home`
Expected: PASS

- [ ] **Step 6: Commit**

```bash
git add app/lib/features/groups app/lib/core/router.dart app/lib/features/home/today_controller.dart app/test/features/groups/group_settings_test.dart app/test/features/home/today_controller_test.dart
git commit -m "feat(app): 그룹 초대·설정과 기록 변경 시 그룹 갱신 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 13: 최종 검증·문서

**Files:**
- Modify: `app/README.md` (수동 확인 체크리스트에 그룹 항목 추가)
- Modify: `server/README.md` (API 목록이 있으면 그룹·챌린지 경로 추가, 없으면 변경 없음)

- [ ] **Step 1: 전체 자동 검증**

Run: `cd server && ./gradlew test`
Expected: 전부 PASS

Run: `cd app && flutter test && flutter analyze`
Expected: 전부 PASS, analyze 이슈 없음

- [ ] **Step 2: 앱 README 수동 확인 체크리스트 추가**

`app/README.md`의 수동 확인 체크리스트 절 끝에 추가:

```markdown
### 친구 그룹

- [ ] 계정 A가 그룹 생성 → 초대 다이얼로그에서 코드 복사·공유 시트 열림
- [ ] 계정 B가 "코드로 참여"에 소문자로 입력해도 참여되고 상세 화면으로 이동
- [ ] B가 음수를 기록한 뒤 A의 오늘 탭을 당겨서 새로고침하면 B 수치 반영
- [ ] 목표 1,000ml 미만 사용자는 그룹 판정 목표가 1,000ml로 표시
- [ ] 랭킹 이번 주/지난 주 전환, 동점 같은 순위 표시
- [ ] A가 챌린지 생성(시작일 내일) → B 참여·취소, 시작일 이후 참여 버튼 사라짐
- [ ] B 강퇴 → B 화면 그룹 목록에서 사라짐(새로고침 후), A 방장 탈퇴 → B가 방장
- [ ] 초대코드 재발급 후 이전 코드로 참여 시 "초대코드를 다시 확인해 주세요."
```

- [ ] **Step 3: 에뮬레이터 2계정 수동 확인**

로컬 서버(`SPRING_PROFILES_ACTIVE=local`) + 에뮬레이터에서 Step 2 체크리스트 실행. 결과(통과/실패 항목)를 PR 설명에 적는다. 실기기·두 번째 계정이 없으면 "미확인"으로 남긴다.

- [ ] **Step 4: Commit**

```bash
git add app/README.md server/README.md
git commit -m "docs: 친구 그룹 수동 확인 체크리스트 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## 스펙 대비 확인

| 스펙 항목 | Task |
|---|---|
| 2 DB 스키마 | 1 |
| 3.1 목표 스냅샷, 하한 1000 | 1, 2, 3 |
| 3.2 그룹 제한·코드·요청 제한·위임·삭제 | 4, 5 |
| 3.3 현황판 | 4 (서버), 9 (앱) |
| 3.4 주간 랭킹 | 2, 6 (서버), 10 (앱) |
| 3.5 챌린지 | 2, 7 (서버), 11 (앱) |
| 4 API·ErrorCode·동시성 | 4~7 |
| 6 앱 화면·데이터 흐름·share_plus | 8~12 |
| 7 테스트·완료 기준 | 각 Task + 13 |

## 알려진 불확실성

- `share_plus` 최신 버전의 공유 API 이름 — Task 8 Step 1에서 설치 버전 README로 확인
- 기기 시간대가 KST가 아니면 챌린지 시작일 "내일" 계산이 서버와 어긋날 수 있음 — 지인 배포(국내) 전제로 허용, 서버가 400으로 막음
