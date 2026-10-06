# water-tracker Spring Boot 서버 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Flutter 앱이 사용할 자체 인증·기록·배지 REST API 서버를 `server/`에 만든다.

**Architecture:** Spring Boot 4 단일 애플리케이션. 도메인별 패키지(auth, profile, drinklog, badge, stats, subtype, common)에 controller → service → repository 레이어. 인증은 Spring Security OAuth2 Resource Server(HS256 JWT) + DB 저장 refresh 토큰 회전. 스키마는 Flyway로 관리하고 웹 `supabase/schema.sql` 구조를 계승한다.

**Tech Stack:** Java 21, Spring Boot 4.1.1, Gradle Kotlin DSL, Spring Web MVC, Spring Security (oauth2-resource-server), Spring Data JPA (Hibernate), Flyway, PostgreSQL 16, Spring Mail, springdoc-openapi, JUnit 5, Testcontainers.

**Spec:** `docs/superpowers/specs/2026-10-06-spring-server-design.md`

## Global Constraints

- Java 21 (Temurin 21.0.11 설치 확인됨), Spring Boot `4.1.1`, Gradle wrapper 사용 (전역 Gradle 설치 불필요)
- 패키지 루트 `com.watertracker`, 서버 코드는 전부 `server/` 아래
- 모든 API prefix `/api/v1`. `/api/v1/auth/**` 외에는 Bearer access JWT 필수
- 날짜 기준 타임존 `Asia/Seoul` 고정. "지금"은 반드시 주입된 `Clock`에서 읽는다 (`Instant.now()`, `LocalDate.now()` 직접 호출 금지)
- 진행률·목표 달성·배지 판정은 `effective_ml` 합계 기준 (웹의 `amount_ml` 기준과 의도적으로 다름)
- 응답 시각은 ISO-8601 문자열(`Instant.toString()`), 날짜는 `yyyy-MM-dd` 문자열로 내보낸다 (Jackson 날짜 설정에 의존하지 않기 위함)
- 오류 응답 형식 `{ "code", "message", "fieldErrors" }` 고정
- 모든 리소스 쿼리에 JWT subject(userId) 조건 포함. 타인 리소스는 404
- 비밀값은 환경변수로만 주입. 운영 비밀값을 저장소에 커밋 금지. 로그에 비밀번호·토큰·이메일 원문 금지
- 코드 주석은 "코드만 봐서는 모를 이유"가 있을 때만, 한국어로
- 커밋 메시지는 `feat(server):`, `test(server):`, `docs(server):` prefix. 메시지 끝에 `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` 줄을 붙인다
- 작업 브랜치 `feat/app-server` (이미 생성됨)

## 사전 준비 (사용자 직접)

- **Docker Desktop 설치 필요** — 현재 미설치 확인됨. Testcontainers 통합 테스트와 로컬 Postgres·Mailpit 실행에 필수. Windows는 WSL2 백엔드 사용. 설치 후 `docker info`가 동작해야 Task 1의 통합 테스트가 통과한다
- Task 2의 순수 로직 단위 테스트는 Docker 없이 실행 가능

## 스펙 대비 구현 세부 결정 (계획 단계에서 확정)

| 항목 | 결정 | 이유 |
|---|---|---|
| JWT 라이브러리 | Spring Security `oauth2-resource-server` (Nimbus) | 별도 라이브러리 없이 HS256 발급·검증 + Google ID 토큰(JWKS) 검증까지 한 라이브러리로 처리 |
| 요청 제한 | Bucket4j 대신 자체 고정 윈도 `RateLimiter` (약 40줄) | 단일 서버 인메모리 요구만 있음. 의존성 추가 불필요 |
| `users.email` | nullable unique, **이메일 가입 계정만 저장** | 소셜 계정 이메일을 같은 컬럼에 넣으면 "자동 병합 안 함" 규칙과 unique 제약이 충돌. 소셜 이메일은 `user_identities.email`에 저장 |
| 세부 종류 "비움" 상태 | `sub_type_customizations` 테이블로 카테고리별 사용자 지정 여부 기록 | 웹은 빈 목록을 저장할 수 있음. 행이 0개일 때 "기본값"과 "직접 비움"을 구분해야 함 |
| 배지 시드 | `BadgeSeeder`가 웹 트리거와 같은 `insert … select … on conflict do nothing` SQL 실행 | 트리거 로직을 그대로 옮겨 동작 일치 |
| `PATCH /drink-logs/{id}` 본문 | 전체 필드 전달 (부분 수정 아님). `loggedAt`만 생략 시 기존 값 유지 | 세부 종류를 null로 지우는 경우와 "변경 없음"을 구분하기 위함 |
| `DELETE /drink-logs/{id}` 응답 | 200 `{ "streak": n }` | 삭제 후 연속일 갱신을 앱에 전달 |
| 서버 측 입력 한도 (웹엔 상한 없음) | 체중 0 초과 500 이하, 목표 100~10000ml, 알림 간격 1~1440분, 세부 종류 카테고리당 최대 20개·id 40자 | 비정상 값 방어. 웹 UI 정상 범위는 모두 포함 |
| `ddl-auto` | `none` | 스키마는 Flyway가 단일 근거. 엔티티-스키마 불일치는 통합 테스트에서 드러남 |

## File Structure

```
server/
├── build.gradle.kts, settings.gradle.kts, gradlew, gradlew.bat, gradle/   # Initializr 생성
├── docker-compose.yml          # 로컬 Postgres 16 + Mailpit
├── .env.example                # 환경변수 키 목록 (값 없음)
├── README.md
└── src/
    ├── main/java/com/watertracker/
    │   ├── WaterTrackerApplication.java
    │   ├── common/
    │   │   ├── AppProperties.java          # app.* 설정 바인딩
    │   │   ├── ClockConfig.java            # Clock 빈
    │   │   ├── KstDates.java               # Instant → KST LocalDate
    │   │   ├── ErrorCode.java, ApiException.java, ErrorResponse.java
    │   │   ├── GlobalExceptionHandler.java
    │   │   ├── SecurityConfig.java         # 필터 체인, JWT 인코더/디코더, PasswordEncoder
    │   │   ├── JsonAuthEntryPoint.java     # 401 JSON (UNAUTHORIZED / TOKEN_EXPIRED)
    │   │   ├── CurrentUser.java            # Jwt → userId
    │   │   └── RateLimiter.java
    │   ├── auth/
    │   │   ├── User.java, UserRepository.java
    │   │   ├── UserIdentity.java, UserIdentityRepository.java
    │   │   ├── RefreshToken.java, RefreshTokenRepository.java
    │   │   ├── EmailVerification.java, EmailVerificationRepository.java
    │   │   ├── TokenHasher.java            # 랜덤 토큰 생성, SHA-256
    │   │   ├── JwtService.java             # access JWT 발급
    │   │   ├── RefreshTokenService.java    # 발급·회전·재사용 감지·폐기
    │   │   ├── TokenIssuer.java            # access + refresh 묶음 발급
    │   │   ├── AccountService.java         # 사용자 + 프로필 + 배지 생성
    │   │   ├── VerificationMailer.java, SmtpVerificationMailer.java
    │   │   ├── EmailVerificationService.java, VerifyPage.java
    │   │   ├── PasswordAuthService.java
    │   │   ├── SocialProfile.java, GoogleTokenVerifier.java, NimbusGoogleTokenVerifier.java
    │   │   ├── KakaoTokenVerifier.java, RestKakaoTokenVerifier.java, SocialAuthService.java
    │   │   ├── AuthDtos.java
    │   │   └── AuthController.java
    │   ├── profile/
    │   │   ├── Profile.java, ProfileRepository.java
    │   │   ├── GoalCalculator.java
    │   │   ├── ProfileDtos.java, ProfileService.java, ProfileController.java
    │   ├── drinklog/
    │   │   ├── DrinkCategory.java
    │   │   ├── DrinkLog.java, DrinkLogRepository.java
    │   │   ├── DrinkLogDtos.java, DrinkLogService.java, DrinkLogController.java
    │   │   ├── SummaryController.java
    │   │   └── DataResetService.java, DataResetController.java
    │   ├── badge/
    │   │   ├── Badge.java, BadgeRepository.java, BadgeSeeder.java
    │   │   ├── BadgeEvaluation.java, BadgeService.java
    │   │   └── BadgeResponse.java, BadgeController.java
    │   ├── stats/
    │   │   ├── StreakCalculator.java
    │   │   ├── DailyTotal.java, DailyStats.java, DailyStatsService.java
    │   └── subtype/
    │       ├── DefaultSubTypes.java
    │       ├── SubType.java, SubTypeRepository.java
    │       ├── SubTypeCustomization.java, SubTypeCustomizationRepository.java
    │       ├── SubTypeDtos.java, SubTypeService.java, SubTypeController.java
    ├── main/resources/
    │   ├── application.yml, application-local.yml, application-prod.yml
    │   └── db/migration/V1__init.sql, V2__seed_badge_templates.sql
    └── test/
        ├── java/com/watertracker/
        │   ├── TestcontainersConfiguration.java, TestWaterTrackerApplication.java
        │   ├── WaterTrackerApplicationTests.java
        │   ├── support/ MutableClock.java, TestFakesConfig.java, IntegrationTest.java,
        │   │            FakeVerificationMailer.java, FakeGoogleTokenVerifier.java, FakeKakaoTokenVerifier.java
        │   ├── common/  KstDatesTest.java, SecurityTest.java, RateLimiterTest.java
        │   ├── drinklog/ DrinkCategoryTest.java, DrinkLogApiTest.java, SummaryApiTest.java, DataResetApiTest.java
        │   ├── profile/ GoalCalculatorTest.java, ProfileApiTest.java
        │   ├── stats/   StreakCalculatorTest.java
        │   ├── badge/   BadgeServiceTest.java
        │   ├── auth/    SchemaTest.java, SignupFlowTest.java, LoginRefreshTest.java, SocialLoginTest.java, RateLimitApiTest.java
        │   └── subtype/ SubTypeApiTest.java
        └── resources/application-test.yml
```

## 명령 실행 규칙

- 모든 Gradle 명령은 `server/` 디렉터리에서 실행: Git Bash는 `./gradlew …`, PowerShell은 `.\gradlew.bat …`
- 특정 테스트: `./gradlew test --tests "com.watertracker.stats.StreakCalculatorTest"`
- 통합 테스트(`IntegrationTest` 상속)는 Docker 실행 중이어야 한다

---

### Task 1: 프로젝트 스캐폴딩·설정·테스트 기반

**Files:**
- Create: `server/` (Spring Initializr 생성물)
- Create: `server/src/main/java/com/watertracker/common/AppProperties.java`
- Create: `server/src/main/java/com/watertracker/common/ClockConfig.java`
- Modify: `server/src/main/java/com/watertracker/WaterTrackerApplication.java`
- Create: `server/src/main/resources/application.yml`, `application-local.yml`, `application-prod.yml`
- Delete: `server/src/main/resources/application.properties`, `server/HELP.md`
- Create: `server/docker-compose.yml`, `server/.env.example`
- Create: `server/src/test/resources/application-test.yml`
- Modify: `server/src/test/java/com/watertracker/TestcontainersConfiguration.java`
- Create: `server/src/test/java/com/watertracker/support/MutableClock.java`, `TestFakesConfig.java`, `IntegrationTest.java`
- Modify: `server/src/test/java/com/watertracker/WaterTrackerApplicationTests.java`

**Interfaces:**
- Produces:
  - `record AppProperties(String publicBaseUrl, String mailFrom, Jwt jwt, Google google, Kakao kakao)` / `Jwt(String secret, Duration accessTtl, Duration refreshTtl)` / `Google(List<String> clientIds)` / `Kakao(long appId)`
  - `Clock` 빈 (운영: `Clock.systemUTC()`)
  - 테스트: `MutableClock` (`DEFAULT = 2026-10-06T03:00:00Z` = KST 12:00, `set(Instant)`, `advance(Duration)`, `reset()`), `TestFakesConfig` (`@Primary MutableClock`), 추상 클래스 `IntegrationTest` (`protected MockMvc mvc`, `protected JdbcTemplate jdbc`, `protected MutableClock clock`)

- [ ] **Step 1: Initializr로 프로젝트 생성** (저장소 루트에서)

```bash
curl -s https://start.spring.io/starter.zip -d type=gradle-project-kotlin -d language=java -d bootVersion=4.1.1 -d javaVersion=21 -d groupId=com.watertracker -d artifactId=server -d name=WaterTracker -d packageName=com.watertracker -d dependencies=web,security,data-jpa,validation,flyway,postgresql,mail,testcontainers,oauth2-resource-server -o server.zip
mkdir server && unzip -q server.zip -d server && rm server.zip
rm server/HELP.md server/src/main/resources/application.properties
```

생성 확인: `server/src/main/java/com/watertracker/WaterTrackerApplication.java`, `server/src/test/java/com/watertracker/{WaterTrackerApplicationTests,TestcontainersConfiguration,TestWaterTrackerApplication}.java`가 있어야 한다. 클래스명이 다르면 이후 단계의 클래스명을 실제 생성물에 맞춘다.

`server/build.gradle.kts`의 dependencies는 아래와 같아야 한다 (Initializr 생성 결과, 2026-10-06 확인):

```kotlin
dependencies {
	implementation("org.springframework.boot:spring-boot-starter-data-jpa")
	implementation("org.springframework.boot:spring-boot-starter-flyway")
	implementation("org.springframework.boot:spring-boot-starter-mail")
	implementation("org.springframework.boot:spring-boot-starter-security")
	implementation("org.springframework.boot:spring-boot-starter-security-oauth2-resource-server")
	implementation("org.springframework.boot:spring-boot-starter-validation")
	implementation("org.springframework.boot:spring-boot-starter-webmvc")
	implementation("org.flywaydb:flyway-database-postgresql")
	runtimeOnly("org.postgresql:postgresql")
	testImplementation("org.springframework.boot:spring-boot-starter-data-jpa-test")
	testImplementation("org.springframework.boot:spring-boot-starter-flyway-test")
	testImplementation("org.springframework.boot:spring-boot-starter-mail-test")
	testImplementation("org.springframework.boot:spring-boot-starter-security-oauth2-resource-server-test")
	testImplementation("org.springframework.boot:spring-boot-starter-security-test")
	testImplementation("org.springframework.boot:spring-boot-starter-validation-test")
	testImplementation("org.springframework.boot:spring-boot-starter-webmvc-test")
	testImplementation("org.springframework.boot:spring-boot-testcontainers")
	testImplementation("org.testcontainers:testcontainers-junit-jupiter")
	testImplementation("org.testcontainers:testcontainers-postgresql")
	testRuntimeOnly("org.junit.platform:junit-platform-launcher")
}
```

`server/settings.gradle.kts`의 `rootProject.name`을 `"water-tracker-server"`로 바꾼다.

- [ ] **Step 2: 설정 바인딩·Clock 작성**

`server/src/main/java/com/watertracker/common/AppProperties.java`

```java
package com.watertracker.common;

import java.time.Duration;
import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties("app")
public record AppProperties(String publicBaseUrl, String mailFrom, Jwt jwt, Google google, Kakao kakao) {

    public record Jwt(String secret, Duration accessTtl, Duration refreshTtl) {
    }

    public record Google(List<String> clientIds) {
    }

    public record Kakao(long appId) {
    }
}
```

`server/src/main/java/com/watertracker/common/ClockConfig.java`

```java
package com.watertracker.common;

import java.time.Clock;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class ClockConfig {

    @Bean
    public Clock clock() {
        return Clock.systemUTC();
    }
}
```

`server/src/main/java/com/watertracker/WaterTrackerApplication.java`

```java
package com.watertracker;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class WaterTrackerApplication {

    public static void main(String[] args) {
        SpringApplication.run(WaterTrackerApplication.class, args);
    }
}
```

- [ ] **Step 3: application 설정 파일 작성**

`server/src/main/resources/application.yml`

```yaml
spring:
  application:
    name: water-tracker-server
  profiles:
    default: local
  datasource:
    url: ${DB_URL:jdbc:postgresql://localhost:5432/watertracker}
    username: ${DB_USERNAME:watertracker}
    password: ${DB_PASSWORD:watertracker}
  jpa:
    open-in-view: false
    hibernate:
      ddl-auto: none
  mail:
    host: ${SMTP_HOST:localhost}
    port: ${SMTP_PORT:1025}
    username: ${SMTP_USERNAME:}
    password: ${SMTP_PASSWORD:}

app:
  public-base-url: ${PUBLIC_BASE_URL:http://localhost:8080}
  mail-from: ${MAIL_FROM:no-reply@watertracker.local}
  jwt:
    secret: ${JWT_SECRET:}
    access-ttl: 30m
    refresh-ttl: 14d
  google:
    client-ids: ${GOOGLE_CLIENT_IDS:}
  kakao:
    app-id: ${KAKAO_APP_ID:0}
```

`server/src/main/resources/application-local.yml`

```yaml
# 로컬 개발 전용 값. 운영에서는 prod 프로필 + 환경변수를 쓴다.
app:
  jwt:
    secret: ${JWT_SECRET:bG9jYWwtZGV2LW9ubHktand0LXNlY3JldC1rZXktbm90LWZvci1wcm9kISE=}
```

`server/src/main/resources/application-prod.yml`

```yaml
server:
  # Caddy 리버스 프록시 뒤에서 실제 클라이언트 IP(X-Forwarded-For)를 요청 제한 키로 쓰기 위함
  forward-headers-strategy: native
spring:
  mail:
    properties:
      mail.smtp.auth: true
      mail.smtp.starttls.enable: true
```

`server/src/test/resources/application-test.yml`

```yaml
app:
  public-base-url: http://localhost:8080
  mail-from: test@watertracker.local
  jwt:
    secret: dGVzdC1vbmx5LWp3dC1zZWNyZXQta2V5LWZvci1pbnRlZ3JhdGlvbi10ZXN0cw==
  google:
    client-ids: test-google-client
  kakao:
    app-id: 1234
```

- [ ] **Step 4: 로컬 인프라·환경변수 예시 작성**

`server/docker-compose.yml`

```yaml
services:
  postgres:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: watertracker
      POSTGRES_USER: watertracker
      POSTGRES_PASSWORD: watertracker
    ports:
      - "127.0.0.1:5432:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data
  mailpit:
    image: axllent/mailpit:latest
    ports:
      - "127.0.0.1:1025:1025"
      - "127.0.0.1:8025:8025"

volumes:
  pgdata:
```

`server/.env.example`

```dotenv
SPRING_PROFILES_ACTIVE=
DB_URL=
DB_USERNAME=
DB_PASSWORD=
JWT_SECRET=
PUBLIC_BASE_URL=
MAIL_FROM=
SMTP_HOST=
SMTP_PORT=
SMTP_USERNAME=
SMTP_PASSWORD=
GOOGLE_CLIENT_IDS=
KAKAO_APP_ID=
```

- [ ] **Step 5: 테스트 기반 작성**

`server/src/test/java/com/watertracker/TestcontainersConfiguration.java` (생성물 교체 — public으로 바꾸고 이미지 고정)

```java
package com.watertracker;

import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.context.annotation.Bean;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

@TestConfiguration(proxyBeanMethods = false)
public class TestcontainersConfiguration {

    @Bean
    @ServiceConnection
    PostgreSQLContainer postgresContainer() {
        return new PostgreSQLContainer(DockerImageName.parse("postgres:16-alpine"));
    }
}
```

`server/src/test/java/com/watertracker/support/MutableClock.java`

```java
package com.watertracker.support;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;

public class MutableClock extends Clock {

    public static final Instant DEFAULT = Instant.parse("2026-10-06T03:00:00Z");

    private volatile Instant now = DEFAULT;

    public void set(Instant instant) {
        this.now = instant;
    }

    public void advance(Duration duration) {
        this.now = now.plus(duration);
    }

    public void reset() {
        this.now = DEFAULT;
    }

    @Override
    public ZoneId getZone() {
        return ZoneOffset.UTC;
    }

    @Override
    public Clock withZone(ZoneId zone) {
        return this;
    }

    @Override
    public Instant instant() {
        return now;
    }
}
```

`server/src/test/java/com/watertracker/support/TestFakesConfig.java`

```java
package com.watertracker.support;

import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Primary;

@TestConfiguration(proxyBeanMethods = false)
public class TestFakesConfig {

    @Bean
    @Primary
    MutableClock testClock() {
        return new MutableClock();
    }
}
```

`server/src/test/java/com/watertracker/support/IntegrationTest.java`

```java
package com.watertracker.support;

import com.watertracker.TestcontainersConfiguration;
import java.nio.charset.StandardCharsets;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@SpringBootTest
@ActiveProfiles("test")
@Import({TestcontainersConfiguration.class, TestFakesConfig.class})
public abstract class IntegrationTest {

    @Autowired
    protected WebApplicationContext context;

    @Autowired
    protected JdbcTemplate jdbc;

    @Autowired
    protected MutableClock clock;

    protected MockMvc mvc;

    @BeforeEach
    void setUpIntegrationBase() {
        mvc = MockMvcBuilders.webAppContextSetup(context)
                .apply(SecurityMockMvcConfigurers.springSecurity())
                .defaultResponseCharacterEncoding(StandardCharsets.UTF_8)
                .build();
        clock.reset();
    }
}
```

`server/src/test/java/com/watertracker/WaterTrackerApplicationTests.java`

```java
package com.watertracker;

import static org.assertj.core.api.Assertions.assertThat;

import com.watertracker.support.IntegrationTest;
import java.time.Clock;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class WaterTrackerApplicationTests extends IntegrationTest {

    @Autowired
    Clock injectedClock;

    @Test
    void contextLoadsWithTestClock() {
        assertThat(injectedClock.instant()).isEqualTo(com.watertracker.support.MutableClock.DEFAULT);
    }
}
```

- [ ] **Step 6: 테스트 실행**

Run: `./gradlew test --tests "com.watertracker.WaterTrackerApplicationTests"`
Expected: PASS. (Docker 미실행이면 `Could not find a valid Docker environment`로 실패 → 사전 준비 확인)

Spring Security가 클래스패스에 있으면 기본 생성 사용자 비밀번호 경고 로그가 나올 수 있다 (Task 4에서 보안 설정으로 대체됨). 무시한다.

- [ ] **Step 7: 커밋**

```bash
git add server
git commit -m "feat(server): Spring Boot 프로젝트 스캐폴딩과 테스트 기반 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: 도메인 규칙 (순수 로직)

웹 Vitest 케이스(`src/utils/streak.test.ts`, `calcEffectiveMl.test.ts`, `toLocalDateStr.test.ts`)를 JUnit으로 옮긴다. Docker 없이 실행된다.

**Files:**
- Create: `server/src/main/java/com/watertracker/drinklog/DrinkCategory.java`
- Create: `server/src/main/java/com/watertracker/profile/GoalCalculator.java`
- Create: `server/src/main/java/com/watertracker/stats/StreakCalculator.java`
- Create: `server/src/main/java/com/watertracker/common/KstDates.java`
- Test: `server/src/test/java/com/watertracker/drinklog/DrinkCategoryTest.java`
- Test: `server/src/test/java/com/watertracker/profile/GoalCalculatorTest.java`
- Test: `server/src/test/java/com/watertracker/stats/StreakCalculatorTest.java`
- Test: `server/src/test/java/com/watertracker/common/KstDatesTest.java`

**Interfaces:**
- Produces:
  - `enum DrinkCategory { WATER, COFFEE, TEA, DRINK }` — `String id()`, `double factor()`, `int effectiveMl(int amountMl)`, `static Optional<DrinkCategory> fromId(String id)`, `static final int MAX_AMOUNT_ML = 5000`
  - `GoalCalculator.dailyGoal(BigDecimal weightKg): int`, `GoalCalculator.DEFAULT_GOAL_ML = 2000`, `GoalCalculator.DEFAULT_WEIGHT_KG = new BigDecimal("60")`
  - `StreakCalculator.calc(List<LocalDate> achievedAsc, LocalDate today): int`
  - `KstDates.ZONE`, `KstDates.dateOf(Instant): LocalDate`, `KstDates.today(Clock): LocalDate`

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/drinklog/DrinkCategoryTest.java`

```java
package com.watertracker.drinklog;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Arrays;
import org.junit.jupiter.api.Test;

class DrinkCategoryTest {

    @Test
    void 계수_1이면_그대로() {
        assertThat(DrinkCategory.WATER.effectiveMl(500)).isEqualTo(500);
    }

    @Test
    void 커피_계수_0_8을_적용한다() {
        assertThat(DrinkCategory.COFFEE.effectiveMl(355)).isEqualTo(284);
    }

    @Test
    void 소수점은_반올림한다() {
        assertThat(DrinkCategory.TEA.effectiveMl(355)).isEqualTo(320);
    }

    @Test
    void 모든_카테고리에서_effective는_amount_이하다() {
        // DB 제약 drink_logs_effective_check(effective_ml <= amount_ml)와 같은 조건
        for (DrinkCategory category : DrinkCategory.values()) {
            for (int amount : new int[] {1, 10, 199, 200, 355, 473, 999, DrinkCategory.MAX_AMOUNT_ML}) {
                int effective = category.effectiveMl(amount);
                assertThat(effective).as(category + " " + amount).isBetween(0, amount);
            }
        }
    }

    @Test
    void 카테고리_id는_DB_CHECK_제약과_같은_4종이다() {
        assertThat(Arrays.stream(DrinkCategory.values()).map(DrinkCategory::id).sorted())
                .containsExactly("coffee", "drink", "tea", "water");
    }

    @Test
    void id로_찾는다() {
        assertThat(DrinkCategory.fromId("tea")).contains(DrinkCategory.TEA);
        assertThat(DrinkCategory.fromId("milk")).isEmpty();
        assertThat(DrinkCategory.fromId(null)).isEmpty();
    }
}
```

`server/src/test/java/com/watertracker/profile/GoalCalculatorTest.java`

```java
package com.watertracker.profile;

import static org.assertj.core.api.Assertions.assertThat;

import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class GoalCalculatorTest {

    @Test
    void 체중에_33을_곱한다() {
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("60"))).isEqualTo(1980);
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("70"))).isEqualTo(2310);
    }

    @Test
    void 소수점은_반올림한다() {
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("72.5"))).isEqualTo(2393);
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("72.4"))).isEqualTo(2389);
    }
}
```

`server/src/test/java/com/watertracker/stats/StreakCalculatorTest.java`

```java
package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

class StreakCalculatorTest {

    private static List<LocalDate> dates(String... values) {
        return Arrays.stream(values).map(LocalDate::parse).toList();
    }

    private static LocalDate d(String value) {
        return LocalDate.parse(value);
    }

    @Test
    void 달성일이_없으면_0() {
        assertThat(StreakCalculator.calc(List.of(), d("2026-08-31"))).isZero();
    }

    @Test
    void 오늘_하루만_달성했으면_1() {
        assertThat(StreakCalculator.calc(dates("2026-08-31"), d("2026-08-31"))).isEqualTo(1);
    }

    @Test
    void 연속_3일이면_3() {
        assertThat(StreakCalculator.calc(dates("2026-08-29", "2026-08-30", "2026-08-31"), d("2026-08-31")))
                .isEqualTo(3);
    }

    @Test
    void 중간에_하루_빠지면_그_이후만_센다() {
        List<LocalDate> achieved =
                dates("2026-08-25", "2026-08-26", "2026-08-28", "2026-08-29", "2026-08-30", "2026-08-31");
        assertThat(StreakCalculator.calc(achieved, d("2026-08-31"))).isEqualTo(4);
    }

    @Test
    void 마지막_달성일이_어제면_연속을_유지한다() {
        assertThat(StreakCalculator.calc(dates("2026-08-29", "2026-08-30"), d("2026-08-31"))).isEqualTo(2);
    }

    @Test
    void 마지막_달성일이_이틀_전이면_끊긴_것으로_본다() {
        assertThat(StreakCalculator.calc(dates("2026-08-28", "2026-08-29"), d("2026-08-31"))).isZero();
    }

    @Test
    void 월을_넘는_연속을_이어서_센다() {
        assertThat(StreakCalculator.calc(dates("2026-08-30", "2026-08-31", "2026-09-01"), d("2026-09-01")))
                .isEqualTo(3);
    }

    @Test
    void 연도를_넘는_연속을_이어서_센다() {
        assertThat(StreakCalculator.calc(dates("2026-12-30", "2026-12-31", "2027-01-01"), d("2027-01-01")))
                .isEqualTo(3);
    }

    @Test
    void 윤년_2월_29일을_건너뛰지_않는다() {
        assertThat(StreakCalculator.calc(dates("2028-02-28", "2028-02-29", "2028-03-01"), d("2028-03-01")))
                .isEqualTo(3);
        assertThat(StreakCalculator.calc(dates("2028-02-28", "2028-03-01"), d("2028-03-01"))).isEqualTo(1);
    }

    @Test
    void 아주_오래된_달성_기록만_있으면_0() {
        assertThat(StreakCalculator.calc(dates("2026-01-01", "2026-01-02"), d("2026-08-31"))).isZero();
    }
}
```

`server/src/test/java/com/watertracker/common/KstDatesTest.java`

```java
package com.watertracker.common;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import org.junit.jupiter.api.Test;

class KstDatesTest {

    // UTC 기준 날짜를 쓰면 KST 00:00~08:59 기록이 전날로 밀린다. 이 경계를 고정한다.
    @Test
    void KST_자정은_그날이다() {
        assertThat(KstDates.dateOf(Instant.parse("2026-08-30T15:00:00Z"))).isEqualTo(LocalDate.parse("2026-08-31"));
    }

    @Test
    void KST_오전_8시대는_그날이다() {
        assertThat(KstDates.dateOf(Instant.parse("2026-08-30T23:59:00Z"))).isEqualTo(LocalDate.parse("2026-08-31"));
    }

    @Test
    void KST_자정_직전은_그날이다() {
        assertThat(KstDates.dateOf(Instant.parse("2026-08-31T14:59:59Z"))).isEqualTo(LocalDate.parse("2026-08-31"));
    }

    @Test
    void KST_다음날_자정은_다음날이다() {
        assertThat(KstDates.dateOf(Instant.parse("2026-08-31T15:00:00Z"))).isEqualTo(LocalDate.parse("2026-09-01"));
    }

    @Test
    void today는_Clock을_KST로_해석한다() {
        Clock clock = Clock.fixed(Instant.parse("2026-10-05T16:30:00Z"), ZoneOffset.UTC);
        assertThat(KstDates.today(clock)).isEqualTo(LocalDate.parse("2026-10-06"));
    }
}
```

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.drinklog.DrinkCategoryTest" --tests "com.watertracker.profile.GoalCalculatorTest" --tests "com.watertracker.stats.StreakCalculatorTest" --tests "com.watertracker.common.KstDatesTest"`
Expected: FAIL — 컴파일 오류 (`cannot find symbol DrinkCategory` 등)

- [ ] **Step 3: 구현**

`server/src/main/java/com/watertracker/drinklog/DrinkCategory.java`

```java
package com.watertracker.drinklog;

import java.util.Arrays;
import java.util.Optional;

public enum DrinkCategory {
    WATER("water", 1.0),
    COFFEE("coffee", 0.8),
    TEA("tea", 0.9),
    DRINK("drink", 0.9);

    public static final int MAX_AMOUNT_ML = 5000;

    private final String id;
    private final double factor;

    DrinkCategory(String id, double factor) {
        this.id = id;
        this.factor = factor;
    }

    public String id() {
        return id;
    }

    public double factor() {
        return factor;
    }

    public int effectiveMl(int amountMl) {
        return (int) Math.round(amountMl * factor);
    }

    public static Optional<DrinkCategory> fromId(String id) {
        return Arrays.stream(values()).filter(c -> c.id.equals(id)).findFirst();
    }
}
```

`server/src/main/java/com/watertracker/profile/GoalCalculator.java`

```java
package com.watertracker.profile;

import java.math.BigDecimal;
import java.math.RoundingMode;

public final class GoalCalculator {

    public static final int DEFAULT_GOAL_ML = 2000;
    public static final BigDecimal DEFAULT_WEIGHT_KG = new BigDecimal("60");

    private static final BigDecimal ML_PER_KG = new BigDecimal("33");

    private GoalCalculator() {
    }

    public static int dailyGoal(BigDecimal weightKg) {
        return weightKg.multiply(ML_PER_KG).setScale(0, RoundingMode.HALF_UP).intValueExact();
    }
}
```

`server/src/main/java/com/watertracker/stats/StreakCalculator.java`

```java
package com.watertracker.stats;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;

public final class StreakCalculator {

    private StreakCalculator() {
    }

    /**
     * 마지막 달성일이 오늘도 어제도 아니면 끊긴 것으로 본다.
     * 오늘 아직 목표 전인 상태를 0으로 떨어뜨리면 하루 중에 연속일이 사라졌다 되살아나기 때문이다 (웹 streak.ts와 동일).
     *
     * @param achievedAsc 오름차순, 중복 없는 목표 달성일
     */
    public static int calc(List<LocalDate> achievedAsc, LocalDate today) {
        if (achievedAsc.isEmpty()) {
            return 0;
        }
        LocalDate last = achievedAsc.get(achievedAsc.size() - 1);
        if (ChronoUnit.DAYS.between(last, today) > 1) {
            return 0;
        }
        int streak = 1;
        for (int i = achievedAsc.size() - 1; i > 0; i--) {
            if (ChronoUnit.DAYS.between(achievedAsc.get(i - 1), achievedAsc.get(i)) == 1) {
                streak++;
            } else {
                break;
            }
        }
        return streak;
    }
}
```

`server/src/main/java/com/watertracker/common/KstDates.java`

```java
package com.watertracker.common;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;

public final class KstDates {

    public static final ZoneId ZONE = ZoneId.of("Asia/Seoul");

    private KstDates() {
    }

    public static LocalDate dateOf(Instant instant) {
        return LocalDate.ofInstant(instant, ZONE);
    }

    public static LocalDate today(Clock clock) {
        return dateOf(clock.instant());
    }
}
```

- [ ] **Step 4: 통과 확인**

Run: Step 2와 같은 명령
Expected: PASS (4개 클래스 전부)

- [ ] **Step 5: 커밋**

```bash
git add server/src
git commit -m "feat(server): 수분 환산·목표·연속일·KST 날짜 규칙 이식

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: DB 스키마·엔티티·저장소

**Files:**
- Create: `server/src/main/resources/db/migration/V1__init.sql`, `V2__seed_badge_templates.sql`
- Create: `server/src/main/java/com/watertracker/auth/{User,UserRepository,UserIdentity,UserIdentityRepository,RefreshToken,RefreshTokenRepository,EmailVerification,EmailVerificationRepository}.java`
- Create: `server/src/main/java/com/watertracker/profile/{Profile,ProfileRepository}.java`
- Create: `server/src/main/java/com/watertracker/drinklog/{DrinkLog,DrinkLogRepository}.java`
- Create: `server/src/main/java/com/watertracker/badge/{Badge,BadgeRepository,BadgeSeeder}.java`
- Create: `server/src/main/java/com/watertracker/subtype/{SubType,SubTypeRepository,SubTypeCustomization,SubTypeCustomizationRepository}.java`
- Modify: `server/src/test/java/com/watertracker/support/IntegrationTest.java` (매 테스트 전 데이터 비우기)
- Test: `server/src/test/java/com/watertracker/auth/SchemaTest.java`

**Interfaces:**
- Consumes: `GoalCalculator.DEFAULT_*`, `GoalCalculator.dailyGoal` (Task 2)
- Produces:
  - `User`: `static User emailUser(String email, String passwordHash, boolean marketingConsent, Instant now)`, `static User socialUser(Instant now)`, `markEmailVerified()`, getters `getId(): UUID`, `getEmail()`, `getPasswordHash()`, `isEmailVerified()`
  - `UserRepository extends JpaRepository<User, UUID>`: `Optional<User> findByEmail(String)`, `boolean existsByEmail(String)`
  - `UserIdentity(UUID userId, String provider, String providerUserId, String email, Instant now)`, `getUserId()`
  - `UserIdentityRepository`: `Optional<UserIdentity> findByProviderAndProviderUserId(String, String)`
  - `RefreshToken(UUID userId, String tokenHash, Instant expiresAt, Instant now)`, `getUserId()`, `getExpiresAt()`, `isRevoked()`, `revoke(Instant)`
  - `RefreshTokenRepository`: `Optional<RefreshToken> findByTokenHash(String)`, `int revokeAllForUser(UUID userId, Instant now)`
  - `EmailVerification(UUID userId, String tokenHash, Instant expiresAt, Instant now)`, `getUserId()`, `getCreatedAt()`, `isUsable(Instant now)`, `markUsed(Instant now)`
  - `EmailVerificationRepository`: `Optional<EmailVerification> findByTokenHash(String)`, `Optional<EmailVerification> findTopByUserIdOrderByCreatedAtDesc(UUID)`
  - `Profile`: `static Profile create(UUID userId, String nickname, BigDecimal weightKgOrNull, Instant now)`, 전 필드 getter/setter
  - `ProfileRepository`: `Optional<Profile> findByUserId(UUID)`
  - `DrinkLog`: `static DrinkLog create(UUID userId, String categoryId, int amountMl, int effectiveMl, Instant loggedAt, LocalDate logDate, String subTypeId, String subTypeLabel)`, `update(String categoryId, int amountMl, int effectiveMl, Instant loggedAt, LocalDate logDate, String subTypeId, String subTypeLabel)`, getters
  - `DrinkLogRepository`: `findByUserIdAndLogDateOrderByLoggedAtAsc`, `findByUserIdAndLogDateBetweenOrderByLoggedAtAsc`, `findByIdAndUserId`, `countByUserId`
  - `Badge`: `achieve(Instant)`, getters `getId()`, `getLabel()`, `getDescription()`, `getConditionType()`, `getConditionValue()`, `isAchieved()`, `getAchievedAt()`, `getSortOrder()`
  - `BadgeRepository`: `List<Badge> findByUserIdOrderBySortOrderAsc(UUID)`, `List<Badge> findByUserIdAndAchievedFalse(UUID)`
  - `BadgeSeeder.seedFor(UUID userId)`
  - `SubType(UUID userId, String categoryId, String subTypeId, String label, int sortOrder)`, getters; `SubTypeRepository`: `List<SubType> findByUserIdOrderBySortOrderAsc(UUID)`
  - `SubTypeCustomization(UUID userId, String categoryId)`, `getCategoryId()`; `SubTypeCustomizationRepository`: `List<SubTypeCustomization> findByUserId(UUID)`, `boolean existsByUserIdAndCategoryId(UUID, String)`
  - 테스트: `IntegrationTest`가 매 테스트 전 `TRUNCATE TABLE users CASCADE` 실행

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/auth/SchemaTest.java`

```java
package com.watertracker.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.watertracker.badge.BadgeRepository;
import com.watertracker.badge.BadgeSeeder;
import com.watertracker.profile.Profile;
import com.watertracker.profile.ProfileRepository;
import com.watertracker.support.IntegrationTest;
import java.time.Instant;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataIntegrityViolationException;

class SchemaTest extends IntegrationTest {

    @Autowired UserRepository users;
    @Autowired ProfileRepository profiles;
    @Autowired BadgeRepository badges;
    @Autowired BadgeSeeder badgeSeeder;

    @Test
    void 배지_템플릿_6종이_시드된다() {
        Integer count = jdbc.queryForObject("select count(*) from badge_templates", Integer.class);
        assertThat(count).isEqualTo(6);
    }

    @Test
    void 사용자_프로필_배지를_저장하고_조회한다() {
        Instant now = Instant.parse("2026-10-06T03:00:00Z");
        User user = users.saveAndFlush(User.emailUser("a@test.com", "hash", false, now));
        profiles.saveAndFlush(Profile.create(user.getId(), "테스터", null, now));
        badgeSeeder.seedFor(user.getId());
        badgeSeeder.seedFor(user.getId());

        Profile profile = profiles.findByUserId(user.getId()).orElseThrow();
        assertThat(profile.getDailyGoalMl()).isEqualTo(2000);
        assertThat(profile.getWeightKg()).isEqualByComparingTo("60");
        assertThat(badges.findByUserIdOrderBySortOrderAsc(user.getId()))
                .extracting("label")
                .containsExactly("이제 마셔야지", "오늘도 마셔야지", "계속 마셔야지", "자주 마셔야지", "꾸준히 마셔야지", "늘 마셔야지");
    }

    @Test
    void 기록량_CHECK_제약이_동작한다() {
        User user = users.saveAndFlush(User.emailUser("b@test.com", "hash", false, Instant.now()));
        assertThatThrownBy(() -> jdbc.update(
                        "insert into drink_logs (user_id, category_id, amount_ml, effective_ml, log_date) values (?, 'water', 0, 0, '2026-10-06')",
                        user.getId()))
                .isInstanceOf(DataIntegrityViolationException.class);
    }

    @Test
    void 이메일_없는_소셜_사용자를_여러_명_저장할_수_있다() {
        users.saveAndFlush(User.socialUser(Instant.now()));
        users.saveAndFlush(User.socialUser(Instant.now()));
        assertThat(users.count()).isEqualTo(2);
    }
}
```

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.auth.SchemaTest"`
Expected: FAIL — 컴파일 오류 (`cannot find symbol UserRepository` 등)

- [ ] **Step 3: Flyway 마이그레이션 작성**

`server/src/main/resources/db/migration/V1__init.sql`

```sql
-- 웹 supabase/schema.sql 구조를 계승한다. auth.users → users, RLS → 서버 쿼리 필터, 배지 지급 트리거 → BadgeSeeder.

create table users (
  id                uuid primary key default gen_random_uuid(),
  -- 이메일 가입 계정만 저장한다. 소셜 계정 이메일은 user_identities.email에 둔다 (자동 병합 금지 규칙과 unique 충돌 방지).
  email             text unique,
  password_hash     text,
  email_verified    boolean not null default false,
  marketing_consent boolean not null default false,
  created_at        timestamptz not null default now()
);

create table user_identities (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references users(id) on delete cascade,
  provider         text not null check (provider in ('google', 'kakao')),
  provider_user_id text not null,
  email            text,
  created_at       timestamptz not null default now(),
  unique (provider, provider_user_id)
);

create table refresh_tokens (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references users(id) on delete cascade,
  token_hash  text not null unique,
  expires_at  timestamptz not null,
  revoked_at  timestamptz,
  created_at  timestamptz not null default now()
);
create index idx_refresh_tokens_user on refresh_tokens (user_id);

create table email_verifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references users(id) on delete cascade,
  token_hash  text not null unique,
  expires_at  timestamptz not null,
  used_at     timestamptz,
  created_at  timestamptz not null default now()
);
create index idx_email_verifications_user on email_verifications (user_id, created_at);

create table profiles (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null unique references users(id) on delete cascade,
  weight_kg         numeric not null default 60,
  gender            text not null default 'male' check (gender in ('male', 'female')),
  wake_time         text not null default '07:00',
  sleep_time        text not null default '23:00',
  daily_goal_ml     integer not null default 2000,
  goal_is_manual    boolean not null default false,
  nickname          text not null default '',
  noti_enabled      boolean not null default false,
  noti_start        text not null default '08:00',
  noti_end          text not null default '22:00',
  noti_interval_min integer not null default 60,
  created_at        timestamptz not null default now()
);

-- log_date 기본값 없음: 서버가 KST 날짜를 항상 명시한다.
create table drink_logs (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references users(id) on delete cascade,
  logged_at      timestamptz not null default now(),
  category_id    text not null check (category_id in ('water', 'coffee', 'tea', 'drink')),
  amount_ml      integer not null check (amount_ml > 0 and amount_ml <= 5000),
  effective_ml   integer not null,
  log_date       date not null,
  sub_type_id    text,
  sub_type_label text,
  constraint drink_logs_effective_check check (effective_ml >= 0 and effective_ml <= amount_ml)
);
create index idx_drink_logs_user_date on drink_logs (user_id, log_date);

create table badge_templates (
  condition_type  text not null check (condition_type in ('daily_goal', 'streak', 'total_days', 'first_log')),
  condition_value integer not null,
  label           text not null,
  description     text not null default '',
  sort_order      integer not null default 0,
  primary key (condition_type, condition_value)
);

create table badges (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references users(id) on delete cascade,
  label           text not null,
  description     text not null default '',
  condition_type  text not null check (condition_type in ('daily_goal', 'streak', 'total_days', 'first_log')),
  condition_value integer not null,
  achieved        boolean not null default false,
  achieved_at     timestamptz,
  sort_order      integer not null default 0
);
create unique index uq_badges_user_condition on badges (user_id, condition_type, condition_value);
create index idx_badges_user on badges (user_id);

-- 웹 localStorage(water-tracker-subtypes-v3)를 대체한다.
create table sub_types (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references users(id) on delete cascade,
  category_id  text not null check (category_id in ('coffee', 'tea', 'drink')),
  sub_type_id  text not null,
  label        text not null check (char_length(label) between 1 and 12),
  sort_order   integer not null default 0,
  unique (user_id, category_id, sub_type_id)
);

-- 행이 있으면 "사용자가 이 카테고리 목록을 직접 정했다"는 뜻이다. 목록을 전부 지운 상태와 기본값 상태를 구분한다.
create table sub_type_customizations (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references users(id) on delete cascade,
  category_id  text not null check (category_id in ('coffee', 'tea', 'drink')),
  unique (user_id, category_id)
);
```

`server/src/main/resources/db/migration/V2__seed_badge_templates.sql`

```sql
insert into badge_templates (condition_type, condition_value, label, description, sort_order) values
  ('first_log',   1,  '이제 마셔야지',   '처음으로 음료를 기록했을 때 획득',  1),
  ('daily_goal',  1,  '오늘도 마셔야지', '하루 목표량을 처음 달성했을 때 획득', 2),
  ('streak',      5,  '계속 마셔야지',   '연속 5일 이상 목표 달성 시 획득',   3),
  ('total_days',  10, '자주 마셔야지',   '목표 달성일이 10일 쌓였을 때 획득',  4),
  ('streak',      30, '꾸준히 마셔야지', '연속 30일 목표 달성 시 획득',      5),
  ('total_days',  30, '늘 마셔야지',     '목표 달성일이 30일 쌓였을 때 획득',  6)
on conflict (condition_type, condition_value) do nothing;
```

- [ ] **Step 4: auth 엔티티·저장소 작성**

`server/src/main/java/com/watertracker/auth/User.java`

```java
package com.watertracker.auth;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "users")
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private String email;
    private String passwordHash;
    private boolean emailVerified;
    private boolean marketingConsent;
    private Instant createdAt;

    protected User() {
    }

    public static User emailUser(String email, String passwordHash, boolean marketingConsent, Instant now) {
        User user = new User();
        user.email = email;
        user.passwordHash = passwordHash;
        user.marketingConsent = marketingConsent;
        user.createdAt = now;
        return user;
    }

    public static User socialUser(Instant now) {
        User user = new User();
        user.emailVerified = true;
        user.createdAt = now;
        return user;
    }

    public void markEmailVerified() {
        this.emailVerified = true;
    }

    public UUID getId() {
        return id;
    }

    public String getEmail() {
        return email;
    }

    public String getPasswordHash() {
        return passwordHash;
    }

    public boolean isEmailVerified() {
        return emailVerified;
    }
}
```

`server/src/main/java/com/watertracker/auth/UserRepository.java`

```java
package com.watertracker.auth;

import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserRepository extends JpaRepository<User, UUID> {

    Optional<User> findByEmail(String email);

    boolean existsByEmail(String email);
}
```

`server/src/main/java/com/watertracker/auth/UserIdentity.java`

```java
package com.watertracker.auth;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "user_identities")
public class UserIdentity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String provider;
    private String providerUserId;
    private String email;
    private Instant createdAt;

    protected UserIdentity() {
    }

    public UserIdentity(UUID userId, String provider, String providerUserId, String email, Instant now) {
        this.userId = userId;
        this.provider = provider;
        this.providerUserId = providerUserId;
        this.email = email;
        this.createdAt = now;
    }

    public UUID getUserId() {
        return userId;
    }
}
```

`server/src/main/java/com/watertracker/auth/UserIdentityRepository.java`

```java
package com.watertracker.auth;

import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserIdentityRepository extends JpaRepository<UserIdentity, UUID> {

    Optional<UserIdentity> findByProviderAndProviderUserId(String provider, String providerUserId);
}
```

`server/src/main/java/com/watertracker/auth/RefreshToken.java`

```java
package com.watertracker.auth;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "refresh_tokens")
public class RefreshToken {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String tokenHash;
    private Instant expiresAt;
    private Instant revokedAt;
    private Instant createdAt;

    protected RefreshToken() {
    }

    public RefreshToken(UUID userId, String tokenHash, Instant expiresAt, Instant now) {
        this.userId = userId;
        this.tokenHash = tokenHash;
        this.expiresAt = expiresAt;
        this.createdAt = now;
    }

    public boolean isRevoked() {
        return revokedAt != null;
    }

    public void revoke(Instant now) {
        this.revokedAt = now;
    }

    public UUID getUserId() {
        return userId;
    }

    public Instant getExpiresAt() {
        return expiresAt;
    }
}
```

`server/src/main/java/com/watertracker/auth/RefreshTokenRepository.java`

```java
package com.watertracker.auth;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface RefreshTokenRepository extends JpaRepository<RefreshToken, UUID> {

    Optional<RefreshToken> findByTokenHash(String tokenHash);

    @Modifying
    @Query("update RefreshToken t set t.revokedAt = :now where t.userId = :userId and t.revokedAt is null")
    int revokeAllForUser(@Param("userId") UUID userId, @Param("now") Instant now);
}
```

`server/src/main/java/com/watertracker/auth/EmailVerification.java`

```java
package com.watertracker.auth;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "email_verifications")
public class EmailVerification {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String tokenHash;
    private Instant expiresAt;
    private Instant usedAt;
    private Instant createdAt;

    protected EmailVerification() {
    }

    public EmailVerification(UUID userId, String tokenHash, Instant expiresAt, Instant now) {
        this.userId = userId;
        this.tokenHash = tokenHash;
        this.expiresAt = expiresAt;
        this.createdAt = now;
    }

    public boolean isUsable(Instant now) {
        return usedAt == null && now.isBefore(expiresAt);
    }

    public void markUsed(Instant now) {
        this.usedAt = now;
    }

    public UUID getUserId() {
        return userId;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
```

`server/src/main/java/com/watertracker/auth/EmailVerificationRepository.java`

```java
package com.watertracker.auth;

import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface EmailVerificationRepository extends JpaRepository<EmailVerification, UUID> {

    Optional<EmailVerification> findByTokenHash(String tokenHash);

    Optional<EmailVerification> findTopByUserIdOrderByCreatedAtDesc(UUID userId);
}
```

- [ ] **Step 5: profile·drinklog 엔티티·저장소 작성**

`server/src/main/java/com/watertracker/profile/Profile.java`

```java
package com.watertracker.profile;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "profiles")
public class Profile {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private BigDecimal weightKg;
    private String gender;
    private String wakeTime;
    private String sleepTime;
    private int dailyGoalMl;
    private boolean goalIsManual;
    private String nickname;
    private boolean notiEnabled;
    private String notiStart;
    private String notiEnd;
    private int notiIntervalMin;
    private Instant createdAt;

    protected Profile() {
    }

    /** 체중 미입력 가입은 웹과 같이 체중 60kg·목표 2000ml로 시작한다. */
    public static Profile create(UUID userId, String nickname, BigDecimal weightKgOrNull, Instant now) {
        Profile p = new Profile();
        p.userId = userId;
        p.nickname = nickname;
        p.weightKg = weightKgOrNull != null ? weightKgOrNull : GoalCalculator.DEFAULT_WEIGHT_KG;
        p.dailyGoalMl = weightKgOrNull != null ? GoalCalculator.dailyGoal(weightKgOrNull) : GoalCalculator.DEFAULT_GOAL_ML;
        p.gender = "male";
        p.wakeTime = "07:00";
        p.sleepTime = "23:00";
        p.notiStart = "08:00";
        p.notiEnd = "22:00";
        p.notiIntervalMin = 60;
        p.createdAt = now;
        return p;
    }

    public UUID getUserId() { return userId; }
    public BigDecimal getWeightKg() { return weightKg; }
    public void setWeightKg(BigDecimal weightKg) { this.weightKg = weightKg; }
    public String getGender() { return gender; }
    public void setGender(String gender) { this.gender = gender; }
    public String getWakeTime() { return wakeTime; }
    public void setWakeTime(String wakeTime) { this.wakeTime = wakeTime; }
    public String getSleepTime() { return sleepTime; }
    public void setSleepTime(String sleepTime) { this.sleepTime = sleepTime; }
    public int getDailyGoalMl() { return dailyGoalMl; }
    public void setDailyGoalMl(int dailyGoalMl) { this.dailyGoalMl = dailyGoalMl; }
    public boolean isGoalIsManual() { return goalIsManual; }
    public void setGoalIsManual(boolean goalIsManual) { this.goalIsManual = goalIsManual; }
    public String getNickname() { return nickname; }
    public void setNickname(String nickname) { this.nickname = nickname; }
    public boolean isNotiEnabled() { return notiEnabled; }
    public void setNotiEnabled(boolean notiEnabled) { this.notiEnabled = notiEnabled; }
    public String getNotiStart() { return notiStart; }
    public void setNotiStart(String notiStart) { this.notiStart = notiStart; }
    public String getNotiEnd() { return notiEnd; }
    public void setNotiEnd(String notiEnd) { this.notiEnd = notiEnd; }
    public int getNotiIntervalMin() { return notiIntervalMin; }
    public void setNotiIntervalMin(int notiIntervalMin) { this.notiIntervalMin = notiIntervalMin; }
}
```

`server/src/main/java/com/watertracker/profile/ProfileRepository.java`

```java
package com.watertracker.profile;

import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProfileRepository extends JpaRepository<Profile, UUID> {

    Optional<Profile> findByUserId(UUID userId);
}
```

`server/src/main/java/com/watertracker/drinklog/DrinkLog.java`

```java
package com.watertracker.drinklog;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "drink_logs")
public class DrinkLog {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private Instant loggedAt;
    private String categoryId;
    private int amountMl;
    private int effectiveMl;
    private LocalDate logDate;
    private String subTypeId;
    private String subTypeLabel;

    protected DrinkLog() {
    }

    public static DrinkLog create(UUID userId, String categoryId, int amountMl, int effectiveMl, Instant loggedAt,
            LocalDate logDate, String subTypeId, String subTypeLabel) {
        DrinkLog log = new DrinkLog();
        log.userId = userId;
        log.update(categoryId, amountMl, effectiveMl, loggedAt, logDate, subTypeId, subTypeLabel);
        return log;
    }

    public void update(String categoryId, int amountMl, int effectiveMl, Instant loggedAt, LocalDate logDate,
            String subTypeId, String subTypeLabel) {
        this.categoryId = categoryId;
        this.amountMl = amountMl;
        this.effectiveMl = effectiveMl;
        this.loggedAt = loggedAt;
        this.logDate = logDate;
        this.subTypeId = subTypeId;
        this.subTypeLabel = subTypeLabel;
    }

    public UUID getId() { return id; }
    public UUID getUserId() { return userId; }
    public Instant getLoggedAt() { return loggedAt; }
    public String getCategoryId() { return categoryId; }
    public int getAmountMl() { return amountMl; }
    public int getEffectiveMl() { return effectiveMl; }
    public LocalDate getLogDate() { return logDate; }
    public String getSubTypeId() { return subTypeId; }
    public String getSubTypeLabel() { return subTypeLabel; }
}
```

`server/src/main/java/com/watertracker/drinklog/DrinkLogRepository.java`

```java
package com.watertracker.drinklog;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DrinkLogRepository extends JpaRepository<DrinkLog, UUID> {

    List<DrinkLog> findByUserIdAndLogDateOrderByLoggedAtAsc(UUID userId, LocalDate logDate);

    List<DrinkLog> findByUserIdAndLogDateBetweenOrderByLoggedAtAsc(UUID userId, LocalDate from, LocalDate to);

    Optional<DrinkLog> findByIdAndUserId(UUID id, UUID userId);

    long countByUserId(UUID userId);
}
```

- [ ] **Step 6: badge·subtype 엔티티·저장소 작성**

`server/src/main/java/com/watertracker/badge/Badge.java`

```java
package com.watertracker.badge;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "badges")
public class Badge {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String label;
    private String description;
    private String conditionType;
    private int conditionValue;
    private boolean achieved;
    private Instant achievedAt;
    private int sortOrder;

    protected Badge() {
    }

    public void achieve(Instant now) {
        this.achieved = true;
        this.achievedAt = now;
    }

    public UUID getId() { return id; }
    public String getLabel() { return label; }
    public String getDescription() { return description; }
    public String getConditionType() { return conditionType; }
    public int getConditionValue() { return conditionValue; }
    public boolean isAchieved() { return achieved; }
    public Instant getAchievedAt() { return achievedAt; }
    public int getSortOrder() { return sortOrder; }
}
```

`server/src/main/java/com/watertracker/badge/BadgeRepository.java`

```java
package com.watertracker.badge;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BadgeRepository extends JpaRepository<Badge, UUID> {

    List<Badge> findByUserIdOrderBySortOrderAsc(UUID userId);

    List<Badge> findByUserIdAndAchievedFalse(UUID userId);
}
```

`server/src/main/java/com/watertracker/badge/BadgeSeeder.java`

```java
package com.watertracker.badge;

import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/** 웹의 seed_badges_for_profile 트리거와 같은 SQL. 템플릿 추가 시 코드 수정 없이 신규 가입자에게 지급된다. */
@Component
public class BadgeSeeder {

    private final JdbcTemplate jdbc;

    public BadgeSeeder(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public void seedFor(UUID userId) {
        jdbc.update("""
                insert into badges (user_id, label, description, condition_type, condition_value, sort_order)
                select ?, t.label, t.description, t.condition_type, t.condition_value, t.sort_order
                from badge_templates t
                on conflict (user_id, condition_type, condition_value) do nothing
                """, userId);
    }
}
```

`server/src/main/java/com/watertracker/subtype/SubType.java`

```java
package com.watertracker.subtype;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.util.UUID;

@Entity
@Table(name = "sub_types")
public class SubType {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String categoryId;
    private String subTypeId;
    private String label;
    private int sortOrder;

    protected SubType() {
    }

    public SubType(UUID userId, String categoryId, String subTypeId, String label, int sortOrder) {
        this.userId = userId;
        this.categoryId = categoryId;
        this.subTypeId = subTypeId;
        this.label = label;
        this.sortOrder = sortOrder;
    }

    public String getCategoryId() { return categoryId; }
    public String getSubTypeId() { return subTypeId; }
    public String getLabel() { return label; }
    public int getSortOrder() { return sortOrder; }
}
```

`server/src/main/java/com/watertracker/subtype/SubTypeRepository.java`

```java
package com.watertracker.subtype;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubTypeRepository extends JpaRepository<SubType, UUID> {

    List<SubType> findByUserIdOrderBySortOrderAsc(UUID userId);
}
```

`server/src/main/java/com/watertracker/subtype/SubTypeCustomization.java`

```java
package com.watertracker.subtype;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.util.UUID;

@Entity
@Table(name = "sub_type_customizations")
public class SubTypeCustomization {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String categoryId;

    protected SubTypeCustomization() {
    }

    public SubTypeCustomization(UUID userId, String categoryId) {
        this.userId = userId;
        this.categoryId = categoryId;
    }

    public String getCategoryId() {
        return categoryId;
    }
}
```

`server/src/main/java/com/watertracker/subtype/SubTypeCustomizationRepository.java`

```java
package com.watertracker.subtype;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubTypeCustomizationRepository extends JpaRepository<SubTypeCustomization, UUID> {

    List<SubTypeCustomization> findByUserId(UUID userId);

    boolean existsByUserIdAndCategoryId(UUID userId, String categoryId);
}
```

- [ ] **Step 7: 테스트 기반에 데이터 비우기 추가**

`server/src/test/java/com/watertracker/support/IntegrationTest.java`의 `setUpIntegrationBase()` 끝에 한 줄 추가:

```java
        jdbc.execute("TRUNCATE TABLE users CASCADE");
```

(`badge_templates`는 users를 참조하지 않으므로 시드가 유지된다)

- [ ] **Step 8: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.auth.SchemaTest" --tests "com.watertracker.WaterTrackerApplicationTests"`
Expected: PASS

- [ ] **Step 9: 커밋**

```bash
git add server/src
git commit -m "feat(server): Flyway 스키마와 JPA 엔티티·저장소 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: 보안·오류 처리 공통

**Files:**
- Create: `server/src/main/java/com/watertracker/common/{ErrorCode,ApiException,ErrorResponse,GlobalExceptionHandler,SecurityConfig,JsonAuthEntryPoint,CurrentUser}.java`
- Create: `server/src/main/java/com/watertracker/auth/JwtService.java`
- Test: `server/src/test/java/com/watertracker/common/SecurityTest.java`

**Interfaces:**
- Consumes: `AppProperties` (Task 1), `Clock`
- Produces:
  - `enum ErrorCode` — `VALIDATION_ERROR(400)`, `UNAUTHORIZED(401)`, `TOKEN_EXPIRED(401)`, `INVALID_CREDENTIALS(401)`, `INVALID_REFRESH_TOKEN(401)`, `INVALID_SOCIAL_TOKEN(401)`, `EMAIL_NOT_VERIFIED(403)`, `NOT_FOUND(404)`, `EMAIL_ALREADY_EXISTS(409)`, `TOO_MANY_REQUESTS(429)`, `INTERNAL_ERROR(500)`; `int status()`, `String message()`
  - `class ApiException extends RuntimeException` — `ApiException(ErrorCode)`, `ErrorCode getCode()`
  - `record ErrorResponse(String code, String message, Map<String, String> fieldErrors)`
  - `JwtService.issueAccessToken(UUID userId): String`
  - `CurrentUser.id(Jwt jwt): UUID`
  - 빈: `SecurityFilterChain`, `JwtDecoder`, `JwtEncoder`, `PasswordEncoder`(BCrypt)
  - `/api/v1/auth/**`는 Bearer 헤더를 무시한다 (만료 토큰이 붙어 와도 refresh·login이 401이 되지 않게)

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/common/SecurityTest.java`

```java
package com.watertracker.common;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.auth.JwtService;
import com.watertracker.support.IntegrationTest;
import java.time.Duration;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class SecurityTest extends IntegrationTest {

    @Autowired JwtService jwtService;

    @Test
    void 토큰이_없으면_401_UNAUTHORIZED() throws Exception {
        mvc.perform(get("/api/v1/me/anything"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("UNAUTHORIZED"));
    }

    @Test
    void 위조_토큰은_401_UNAUTHORIZED() throws Exception {
        mvc.perform(get("/api/v1/me/anything").header("Authorization", "Bearer not-a-jwt"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("UNAUTHORIZED"));
    }

    @Test
    void 만료된_토큰은_401_TOKEN_EXPIRED() throws Exception {
        String token = jwtService.issueAccessToken(UUID.randomUUID());
        clock.advance(Duration.ofMinutes(31));

        mvc.perform(get("/api/v1/me/anything").header("Authorization", "Bearer " + token))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("TOKEN_EXPIRED"));
    }

    @Test
    void 유효한_토큰이면_인증을_통과한다() throws Exception {
        String token = jwtService.issueAccessToken(UUID.randomUUID());

        mvc.perform(get("/api/v1/me/anything").header("Authorization", "Bearer " + token))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("NOT_FOUND"));
    }

    @Test
    void auth_경로는_만료된_Bearer_헤더를_무시한다() throws Exception {
        String token = jwtService.issueAccessToken(UUID.randomUUID());
        clock.advance(Duration.ofMinutes(31));

        // 아직 없는 경로라 404여야 한다. 헤더를 해석했다면 401이 나온다.
        mvc.perform(get("/api/v1/auth/not-exist").header("Authorization", "Bearer " + token))
                .andExpect(status().isNotFound());
    }
}
```

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.common.SecurityTest"`
Expected: FAIL — 컴파일 오류 (`cannot find symbol JwtService`)

- [ ] **Step 3: 오류 타입 작성**

`server/src/main/java/com/watertracker/common/ErrorCode.java`

```java
package com.watertracker.common;

public enum ErrorCode {
    VALIDATION_ERROR(400, "입력값을 확인해 주세요."),
    UNAUTHORIZED(401, "로그인이 필요합니다."),
    TOKEN_EXPIRED(401, "로그인이 만료되었습니다."),
    INVALID_CREDENTIALS(401, "이메일 또는 비밀번호가 올바르지 않습니다."),
    INVALID_REFRESH_TOKEN(401, "다시 로그인해 주세요."),
    INVALID_SOCIAL_TOKEN(401, "소셜 로그인 정보를 확인할 수 없습니다."),
    EMAIL_NOT_VERIFIED(403, "이메일 인증이 필요합니다."),
    NOT_FOUND(404, "대상을 찾을 수 없습니다."),
    EMAIL_ALREADY_EXISTS(409, "이미 가입된 이메일입니다."),
    TOO_MANY_REQUESTS(429, "요청이 너무 많습니다. 잠시 후 다시 시도해 주세요."),
    INTERNAL_ERROR(500, "일시적인 오류가 발생했습니다.");

    private final int status;
    private final String message;

    ErrorCode(int status, String message) {
        this.status = status;
        this.message = message;
    }

    public int status() {
        return status;
    }

    public String message() {
        return message;
    }
}
```

`server/src/main/java/com/watertracker/common/ApiException.java`

```java
package com.watertracker.common;

public class ApiException extends RuntimeException {

    private final ErrorCode code;

    public ApiException(ErrorCode code) {
        super(code.name());
        this.code = code;
    }

    public ErrorCode getCode() {
        return code;
    }
}
```

`server/src/main/java/com/watertracker/common/ErrorResponse.java`

```java
package com.watertracker.common;

import java.util.Map;

public record ErrorResponse(String code, String message, Map<String, String> fieldErrors) {

    public static ErrorResponse of(ErrorCode code) {
        return new ErrorResponse(code.name(), code.message(), null);
    }
}
```

`server/src/main/java/com/watertracker/common/GlobalExceptionHandler.java`

```java
package com.watertracker.common;

import java.util.LinkedHashMap;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    @ExceptionHandler(ApiException.class)
    ResponseEntity<ErrorResponse> handleApi(ApiException e) {
        return respond(e.getCode(), null);
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    ResponseEntity<ErrorResponse> handleInvalid(MethodArgumentNotValidException e) {
        Map<String, String> fieldErrors = new LinkedHashMap<>();
        e.getBindingResult().getFieldErrors()
                .forEach(fe -> fieldErrors.putIfAbsent(fe.getField(), fe.getDefaultMessage()));
        return respond(ErrorCode.VALIDATION_ERROR, fieldErrors);
    }

    @ExceptionHandler({
        HttpMessageNotReadableException.class,
        MissingServletRequestParameterException.class,
        MethodArgumentTypeMismatchException.class
    })
    ResponseEntity<ErrorResponse> handleBadRequest(Exception e) {
        return respond(ErrorCode.VALIDATION_ERROR, null);
    }

    @ExceptionHandler({NoResourceFoundException.class, HttpRequestMethodNotSupportedException.class})
    ResponseEntity<ErrorResponse> handleNotFound(Exception e) {
        return respond(ErrorCode.NOT_FOUND, null);
    }

    @ExceptionHandler(Exception.class)
    ResponseEntity<ErrorResponse> handleUnexpected(Exception e) {
        log.error("처리되지 않은 예외", e);
        return respond(ErrorCode.INTERNAL_ERROR, null);
    }

    private ResponseEntity<ErrorResponse> respond(ErrorCode code, Map<String, String> fieldErrors) {
        return ResponseEntity.status(code.status())
                .body(new ErrorResponse(code.name(), code.message(), fieldErrors));
    }
}
```

- [ ] **Step 4: JWT·보안 설정 작성**

`server/src/main/java/com/watertracker/auth/JwtService.java`

```java
package com.watertracker.auth;

import com.watertracker.common.AppProperties;
import java.time.Clock;
import java.time.Instant;
import java.util.UUID;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Component;

@Component
public class JwtService {

    private final JwtEncoder encoder;
    private final AppProperties props;
    private final Clock clock;

    public JwtService(JwtEncoder encoder, AppProperties props, Clock clock) {
        this.encoder = encoder;
        this.props = props;
        this.clock = clock;
    }

    public String issueAccessToken(UUID userId) {
        Instant now = clock.instant();
        JwtClaimsSet claims = JwtClaimsSet.builder()
                .subject(userId.toString())
                .issuedAt(now)
                .expiresAt(now.plus(props.jwt().accessTtl()))
                .build();
        JwsHeader header = JwsHeader.with(MacAlgorithm.HS256).build();
        return encoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue();
    }
}
```

`server/src/main/java/com/watertracker/common/JsonAuthEntryPoint.java`

```java
package com.watertracker.common;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.stereotype.Component;

@Component
public class JsonAuthEntryPoint implements AuthenticationEntryPoint {

    @Override
    public void commence(HttpServletRequest request, HttpServletResponse response, AuthenticationException ex)
            throws IOException {
        // Nimbus 타임스탬프 검증 실패 메시지가 "Jwt expired at ..." 형태다. 앱이 refresh 시도 여부를 판단하는 근거.
        String message = ex.getMessage() == null ? "" : ex.getMessage();
        ErrorCode code = message.contains("expired") ? ErrorCode.TOKEN_EXPIRED : ErrorCode.UNAUTHORIZED;

        response.setStatus(code.status());
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        response.setContentType("application/json");
        response.getWriter().write(
                "{\"code\":\"" + code.name() + "\",\"message\":\"" + code.message() + "\",\"fieldErrors\":null}");
    }
}
```

`server/src/main/java/com/watertracker/common/CurrentUser.java`

```java
package com.watertracker.common;

import java.util.UUID;
import org.springframework.security.oauth2.jwt.Jwt;

public final class CurrentUser {

    private CurrentUser() {
    }

    public static UUID id(Jwt jwt) {
        return UUID.fromString(jwt.getSubject());
    }
}
```

`server/src/main/java/com/watertracker/common/SecurityConfig.java`

```java
package com.watertracker.common;

import com.nimbusds.jose.jwk.source.ImmutableSecret;
import java.time.Clock;
import java.time.Duration;
import java.util.Base64;
import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.security.oauth2.server.resource.web.BearerTokenResolver;
import org.springframework.security.oauth2.server.resource.web.DefaultBearerTokenResolver;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
public class SecurityConfig {

    private static final String AUTH_PATH_PREFIX = "/api/v1/auth/";

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http, JsonAuthEntryPoint entryPoint) throws Exception {
        http.csrf(c -> c.disable())
                .cors(c -> c.disable())
                .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(a -> a
                        .requestMatchers("/api/v1/auth/**").permitAll()
                        .requestMatchers("/swagger-ui/**", "/swagger-ui.html", "/v3/api-docs/**").permitAll()
                        .requestMatchers("/error").permitAll()
                        .anyRequest().authenticated())
                .oauth2ResourceServer(o -> o
                        .jwt(Customizer.withDefaults())
                        .bearerTokenResolver(authPathIgnoringResolver())
                        .authenticationEntryPoint(entryPoint))
                .exceptionHandling(e -> e.authenticationEntryPoint(entryPoint));
        return http.build();
    }

    /** permitAll 경로라도 Bearer 헤더가 있으면 검증이 먼저 돌아 401이 난다. 만료 토큰을 단 refresh 요청을 살리기 위해 무시한다. */
    private BearerTokenResolver authPathIgnoringResolver() {
        DefaultBearerTokenResolver delegate = new DefaultBearerTokenResolver();
        return request -> request.getRequestURI().startsWith(AUTH_PATH_PREFIX) ? null : delegate.resolve(request);
    }

    @Bean
    SecretKey jwtSecretKey(AppProperties props) {
        String secret = props.jwt().secret();
        if (secret == null || secret.isBlank()) {
            throw new IllegalStateException("app.jwt.secret(JWT_SECRET)이 비어 있습니다");
        }
        byte[] bytes = Base64.getDecoder().decode(secret);
        if (bytes.length < 32) {
            throw new IllegalStateException("app.jwt.secret은 base64 디코딩 후 32바이트 이상이어야 합니다");
        }
        return new SecretKeySpec(bytes, "HmacSHA256");
    }

    @Bean
    JwtDecoder jwtDecoder(SecretKey key, Clock clock) {
        NimbusJwtDecoder decoder = NimbusJwtDecoder.withSecretKey(key).macAlgorithm(MacAlgorithm.HS256).build();
        JwtTimestampValidator timestampValidator = new JwtTimestampValidator(Duration.ZERO);
        timestampValidator.setClock(clock);
        decoder.setJwtValidator(timestampValidator);
        return decoder;
    }

    @Bean
    JwtEncoder jwtEncoder(SecretKey key) {
        return new NimbusJwtEncoder(new ImmutableSecret<>(key));
    }

    @Bean
    PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }
}
```

- [ ] **Step 5: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.common.SecurityTest"`
Expected: PASS (5건)

`만료된_토큰은_401_TOKEN_EXPIRED`만 실패하고 code가 `UNAUTHORIZED`로 나오면: `JsonAuthEntryPoint`에서 `ex.getMessage()`와 `ex.getCause()`를 로그로 찍어 실제 메시지를 확인하고, 만료 판정을 `ex.getCause()` 메시지까지 포함해 검사하도록 고친다.

- [ ] **Step 6: 전체 테스트 회귀 확인**

Run: `./gradlew test`
Expected: PASS

- [ ] **Step 7: 커밋**

```bash
git add server/src
git commit -m "feat(server): JWT 인증 필터·전역 오류 응답 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: 이메일 가입·인증 메일

**Files:**
- Create: `server/src/main/java/com/watertracker/auth/{TokenHasher,AccountService,VerificationMailer,SmtpVerificationMailer,EmailVerificationService,VerifyPage,AuthDtos,AuthController}.java`
- Create: `server/src/test/java/com/watertracker/support/FakeVerificationMailer.java`
- Modify: `server/src/test/java/com/watertracker/support/TestFakesConfig.java`, `IntegrationTest.java`
- Test: `server/src/test/java/com/watertracker/auth/SignupFlowTest.java`

**Interfaces:**
- Consumes: `UserRepository`, `ProfileRepository`, `Profile.create`, `BadgeSeeder.seedFor`, `EmailVerificationRepository` (Task 3), `ApiException`/`ErrorCode`, `JwtService` (Task 4)
- Produces:
  - `TokenHasher.newToken(): String` (32바이트 URL-safe base64), `TokenHasher.sha256(String): String` (hex)
  - `AccountService.createEmailUser(String email, String rawPassword, String nickname, BigDecimal weightKg, boolean marketingConsent): User` — 이메일은 trim + 소문자로 정규화
  - `AccountService.createSocialUser(SocialProfile profile): User` — **Task 7에서 추가**
  - `AccountService.normalizeEmail(String): String` (static)
  - `interface VerificationMailer { void sendVerification(String to, String verifyLink); }`
  - `EmailVerificationService.sendVerification(User)`, `boolean verify(String rawToken)`, `void resend(String email)`
  - `AuthDtos.SignupRequest`, `AuthDtos.ResendRequest`
  - `POST /api/v1/auth/signup` → 201, `GET /api/v1/auth/verify?token=` → HTML, `POST /api/v1/auth/resend-verification` → 204
  - 테스트: `FakeVerificationMailer` (`List<Sent> sent()`, `String lastToken()`, `clear()`), `IntegrationTest.createVerifiedUser(String email): TestUser`, `record TestUser(UUID id, String accessToken)`

- [ ] **Step 1: 테스트용 가짜 메일러 작성**

`server/src/test/java/com/watertracker/support/FakeVerificationMailer.java`

```java
package com.watertracker.support;

import com.watertracker.auth.VerificationMailer;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

public class FakeVerificationMailer implements VerificationMailer {

    public record Sent(String to, String link) {
    }

    private final List<Sent> sent = new CopyOnWriteArrayList<>();

    @Override
    public void sendVerification(String to, String verifyLink) {
        sent.add(new Sent(to, verifyLink));
    }

    public List<Sent> sent() {
        return List.copyOf(sent);
    }

    public String lastToken() {
        String link = sent.get(sent.size() - 1).link();
        return link.substring(link.indexOf("token=") + "token=".length());
    }

    public void clear() {
        sent.clear();
    }
}
```

`TestFakesConfig`에 빈 추가:

```java
    @Bean
    @Primary
    FakeVerificationMailer fakeVerificationMailer() {
        return new FakeVerificationMailer();
    }
```

`IntegrationTest`를 아래 전체로 교체 (필드·헬퍼 추가):

```java
package com.watertracker.support;

import com.watertracker.TestcontainersConfiguration;
import com.watertracker.auth.AccountService;
import com.watertracker.auth.JwtService;
import com.watertracker.auth.User;
import java.nio.charset.StandardCharsets;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@SpringBootTest
@ActiveProfiles("test")
@Import({TestcontainersConfiguration.class, TestFakesConfig.class})
public abstract class IntegrationTest {

    public record TestUser(UUID id, String accessToken) {
    }

    @Autowired
    protected WebApplicationContext context;

    @Autowired
    protected JdbcTemplate jdbc;

    @Autowired
    protected MutableClock clock;

    @Autowired
    protected FakeVerificationMailer mailer;

    @Autowired
    protected AccountService accountService;

    @Autowired
    protected JwtService jwtService;

    protected MockMvc mvc;

    @BeforeEach
    void setUpIntegrationBase() {
        mvc = MockMvcBuilders.webAppContextSetup(context)
                .apply(SecurityMockMvcConfigurers.springSecurity())
                .defaultResponseCharacterEncoding(StandardCharsets.UTF_8)
                .build();
        clock.reset();
        mailer.clear();
        jdbc.execute("TRUNCATE TABLE users CASCADE");
    }

    protected TestUser createVerifiedUser(String email) {
        User user = accountService.createEmailUser(email, "password123", "테스터", null, false);
        jdbc.update("update users set email_verified = true where id = ?", user.getId());
        return new TestUser(user.getId(), jwtService.issueAccessToken(user.getId()));
    }

    protected static String bearer(TestUser user) {
        return "Bearer " + user.accessToken();
    }
}
```

- [ ] **Step 2: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/auth/SignupFlowTest.java`

```java
package com.watertracker.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class SignupFlowTest extends IntegrationTest {

    private void signup(String body) throws Exception {
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
    }

    @Test
    void 가입하면_사용자_프로필_배지가_생기고_인증_메일이_발송된다() throws Exception {
        signup("""
                {"email":"New@Test.com","password":"password123","nickname":" 물요정 ","weightKg":70,"marketingConsent":true}
                """);

        assertThat(jdbc.queryForObject("select email from users", String.class)).isEqualTo("new@test.com");
        assertThat(jdbc.queryForObject("select email_verified from users", Boolean.class)).isFalse();
        assertThat(jdbc.queryForObject("select marketing_consent from users", Boolean.class)).isTrue();
        assertThat(jdbc.queryForObject("select nickname from profiles", String.class)).isEqualTo("물요정");
        assertThat(jdbc.queryForObject("select daily_goal_ml from profiles", Integer.class)).isEqualTo(2310);
        assertThat(jdbc.queryForObject("select count(*) from badges", Integer.class)).isEqualTo(6);
        assertThat(mailer.sent()).hasSize(1);
        assertThat(mailer.sent().get(0).to()).isEqualTo("new@test.com");
        assertThat(mailer.sent().get(0).link()).startsWith("http://localhost:8080/api/v1/auth/verify?token=");
    }

    @Test
    void 체중_없이_가입하면_목표는_2000() throws Exception {
        signup("""
                {"email":"a@test.com","password":"password123","nickname":"a","marketingConsent":false}
                """);
        assertThat(jdbc.queryForObject("select daily_goal_ml from profiles", Integer.class)).isEqualTo(2000);
    }

    @Test
    void 대소문자만_다른_이메일은_중복으로_409() throws Exception {
        signup("""
                {"email":"dup@test.com","password":"password123","nickname":"a","marketingConsent":false}
                """);
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"DUP@test.com","password":"password123","nickname":"b","marketingConsent":false}
                        """))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("EMAIL_ALREADY_EXISTS"));
    }

    @Test
    void 비밀번호가_8자_미만이면_400() throws Exception {
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"a@test.com","password":"short","nickname":"a","marketingConsent":false}
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.password").exists());
    }

    @Test
    void 닉네임이_12자를_넘으면_400() throws Exception {
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"a@test.com","password":"password123","nickname":"열세글자닉네임입니다요요요","marketingConsent":false}
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fieldErrors.nickname").exists());
    }

    @Test
    void 인증_링크를_열면_인증되고_재사용은_실패한다() throws Exception {
        signup("""
                {"email":"v@test.com","password":"password123","nickname":"v","marketingConsent":false}
                """);
        String token = mailer.lastToken();

        mvc.perform(get("/api/v1/auth/verify").param("token", token))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("인증이 완료되었습니다")));
        assertThat(jdbc.queryForObject("select email_verified from users", Boolean.class)).isTrue();

        mvc.perform(get("/api/v1/auth/verify").param("token", token))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("유효하지 않거나 만료된")));
    }

    @Test
    void 인증_링크는_24시간_후_만료된다() throws Exception {
        signup("""
                {"email":"e@test.com","password":"password123","nickname":"e","marketingConsent":false}
                """);
        clock.advance(Duration.ofHours(24).plusSeconds(1));

        mvc.perform(get("/api/v1/auth/verify").param("token", mailer.lastToken()))
                .andExpect(content().string(containsString("유효하지 않거나 만료된")));
        assertThat(jdbc.queryForObject("select email_verified from users", Boolean.class)).isFalse();
    }

    @Test
    void 재발송은_1분에_한_번만_허용된다() throws Exception {
        signup("""
                {"email":"r@test.com","password":"password123","nickname":"r","marketingConsent":false}
                """);

        mvc.perform(post("/api/v1/auth/resend-verification").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"r@test.com\"}"))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("TOO_MANY_REQUESTS"));

        clock.advance(Duration.ofSeconds(61));
        mvc.perform(post("/api/v1/auth/resend-verification").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"r@test.com\"}"))
                .andExpect(status().isNoContent());
        assertThat(mailer.sent()).hasSize(2);
    }

    @Test
    void 없는_이메일로_재발송하면_204지만_메일은_보내지_않는다() throws Exception {
        mvc.perform(post("/api/v1/auth/resend-verification").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"nobody@test.com\"}"))
                .andExpect(status().isNoContent());
        assertThat(mailer.sent()).isEmpty();
    }
}
```

- [ ] **Step 3: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.auth.SignupFlowTest"`
Expected: FAIL — 컴파일 오류 (`cannot find symbol VerificationMailer`, `AccountService`)

- [ ] **Step 4: 토큰·계정 서비스 구현**

`server/src/main/java/com/watertracker/auth/TokenHasher.java`

```java
package com.watertracker.auth;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.HexFormat;

/** DB에는 원문 토큰 대신 해시만 저장한다. DB가 유출돼도 토큰을 재사용할 수 없게 하기 위함. */
public final class TokenHasher {

    private static final SecureRandom RANDOM = new SecureRandom();

    private TokenHasher() {
    }

    public static String newToken() {
        byte[] bytes = new byte[32];
        RANDOM.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    public static String sha256(String raw) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return HexFormat.of().formatHex(digest.digest(raw.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
```

`server/src/main/java/com/watertracker/auth/AccountService.java`

```java
package com.watertracker.auth;

import com.watertracker.badge.BadgeSeeder;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.profile.Profile;
import com.watertracker.profile.ProfileRepository;
import java.math.BigDecimal;
import java.time.Clock;
import java.util.Locale;
import java.util.UUID;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AccountService {

    private final UserRepository users;
    private final ProfileRepository profiles;
    private final BadgeSeeder badgeSeeder;
    private final PasswordEncoder passwordEncoder;
    private final Clock clock;

    public AccountService(UserRepository users, ProfileRepository profiles, BadgeSeeder badgeSeeder,
            PasswordEncoder passwordEncoder, Clock clock) {
        this.users = users;
        this.profiles = profiles;
        this.badgeSeeder = badgeSeeder;
        this.passwordEncoder = passwordEncoder;
        this.clock = clock;
    }

    public static String normalizeEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }

    @Transactional
    public User createEmailUser(String email, String rawPassword, String nickname, BigDecimal weightKg,
            boolean marketingConsent) {
        String normalized = normalizeEmail(email);
        if (users.existsByEmail(normalized)) {
            throw new ApiException(ErrorCode.EMAIL_ALREADY_EXISTS);
        }
        User user;
        try {
            user = users.saveAndFlush(User.emailUser(
                    normalized, passwordEncoder.encode(rawPassword), marketingConsent, clock.instant()));
        } catch (DataIntegrityViolationException e) {
            // existsByEmail 확인과 저장 사이에 같은 이메일 가입이 끼어든 경우
            throw new ApiException(ErrorCode.EMAIL_ALREADY_EXISTS);
        }
        initializeUserData(user.getId(), nickname.trim(), weightKg);
        return user;
    }

    void initializeUserData(UUID userId, String nickname, BigDecimal weightKg) {
        profiles.saveAndFlush(Profile.create(userId, nickname, weightKg, clock.instant()));
        badgeSeeder.seedFor(userId);
    }
}
```

- [ ] **Step 5: 메일·인증 서비스 구현**

`server/src/main/java/com/watertracker/auth/VerificationMailer.java`

```java
package com.watertracker.auth;

public interface VerificationMailer {

    void sendVerification(String to, String verifyLink);
}
```

`server/src/main/java/com/watertracker/auth/SmtpVerificationMailer.java`

```java
package com.watertracker.auth;

import com.watertracker.common.AppProperties;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Component;

@Component
public class SmtpVerificationMailer implements VerificationMailer {

    private final JavaMailSender mailSender;
    private final AppProperties props;

    public SmtpVerificationMailer(JavaMailSender mailSender, AppProperties props) {
        this.mailSender = mailSender;
        this.props = props;
    }

    @Override
    public void sendVerification(String to, String verifyLink) {
        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(props.mailFrom());
        message.setTo(to);
        message.setSubject("[water-tracker] 이메일 인증을 완료해 주세요");
        message.setText("""
                water-tracker 가입을 환영합니다.

                아래 링크를 눌러 이메일 인증을 완료해 주세요. 링크는 24시간 동안 유효합니다.

                %s

                본인이 요청하지 않았다면 이 메일을 무시해 주세요.
                """.formatted(verifyLink));
        mailSender.send(message);
    }
}
```

`server/src/main/java/com/watertracker/auth/EmailVerificationService.java`

```java
package com.watertracker.auth;

import com.watertracker.common.ApiException;
import com.watertracker.common.AppProperties;
import com.watertracker.common.ErrorCode;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.mail.MailException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class EmailVerificationService {

    private static final Logger log = LoggerFactory.getLogger(EmailVerificationService.class);
    private static final Duration TOKEN_TTL = Duration.ofHours(24);
    private static final Duration RESEND_INTERVAL = Duration.ofMinutes(1);

    private final EmailVerificationRepository verifications;
    private final UserRepository users;
    private final VerificationMailer mailer;
    private final AppProperties props;
    private final Clock clock;

    public EmailVerificationService(EmailVerificationRepository verifications, UserRepository users,
            VerificationMailer mailer, AppProperties props, Clock clock) {
        this.verifications = verifications;
        this.users = users;
        this.mailer = mailer;
        this.props = props;
        this.clock = clock;
    }

    /** 메일 발송 실패는 가입을 실패시키지 않는다. 사용자는 재발송으로 복구할 수 있다. */
    @Transactional
    public void sendVerification(User user) {
        String raw = TokenHasher.newToken();
        Instant now = clock.instant();
        verifications.save(new EmailVerification(user.getId(), TokenHasher.sha256(raw), now.plus(TOKEN_TTL), now));
        String link = props.publicBaseUrl() + "/api/v1/auth/verify?token=" + raw;
        try {
            mailer.sendVerification(user.getEmail(), link);
        } catch (MailException e) {
            log.warn("인증 메일 발송 실패 userId={}", user.getId(), e);
        }
    }

    @Transactional
    public boolean verify(String rawToken) {
        Instant now = clock.instant();
        return verifications.findByTokenHash(TokenHasher.sha256(rawToken))
                .filter(v -> v.isUsable(now))
                .map(v -> {
                    v.markUsed(now);
                    users.findById(v.getUserId()).ifPresent(User::markEmailVerified);
                    return true;
                })
                .orElse(false);
    }

    /** 가입 여부를 드러내지 않도록 없는 이메일·이미 인증된 이메일도 조용히 성공 처리한다. */
    @Transactional
    public void resend(String email) {
        User user = users.findByEmail(AccountService.normalizeEmail(email)).orElse(null);
        if (user == null || user.isEmailVerified()) {
            return;
        }
        Instant now = clock.instant();
        verifications.findTopByUserIdOrderByCreatedAtDesc(user.getId())
                .filter(last -> last.getCreatedAt().plus(RESEND_INTERVAL).isAfter(now))
                .ifPresent(last -> {
                    throw new ApiException(ErrorCode.TOO_MANY_REQUESTS);
                });
        sendVerification(user);
    }
}
```

`server/src/main/java/com/watertracker/auth/VerifyPage.java`

```java
package com.watertracker.auth;

final class VerifyPage {

    private VerifyPage() {
    }

    static String render(boolean success) {
        String title = success ? "인증이 완료되었습니다" : "인증에 실패했습니다";
        String body = success
                ? "앱으로 돌아가 로그인해 주세요."
                : "유효하지 않거나 만료된 링크입니다. 앱에서 인증 메일을 다시 요청해 주세요.";
        return """
                <!doctype html>
                <html lang="ko">
                <head>
                <meta charset="utf-8">
                <meta name="viewport" content="width=device-width, initial-scale=1">
                <title>water-tracker 이메일 인증</title>
                <style>
                  body { font-family: 'Noto Sans KR', sans-serif; margin: 0; padding: 48px 16px; background: #f5f7fc; color: #1c2340; text-align: center; }
                  h1 { color: #334eac; font-size: 22px; }
                  p { font-size: 15px; line-height: 1.6; }
                </style>
                </head>
                <body>
                <h1>%s</h1>
                <p>%s</p>
                </body>
                </html>
                """.formatted(title, body);
    }
}
```

- [ ] **Step 6: DTO·컨트롤러 구현**

`server/src/main/java/com/watertracker/auth/AuthDtos.java`

```java
package com.watertracker.auth;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;

public final class AuthDtos {

    private AuthDtos() {
    }

    // BCrypt는 72바이트까지만 사용하므로 비밀번호 상한을 72로 둔다
    public record SignupRequest(
            @NotBlank @Email @Size(max = 254) String email,
            @NotBlank @Size(min = 8, max = 72) String password,
            @NotBlank @Size(max = 12) String nickname,
            @DecimalMin(value = "0", inclusive = false) @DecimalMax("500") BigDecimal weightKg,
            boolean marketingConsent) {
    }

    public record ResendRequest(@NotBlank @Email String email) {
    }
}
```

`server/src/main/java/com/watertracker/auth/AuthController.java`

```java
package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.ResendRequest;
import com.watertracker.auth.AuthDtos.SignupRequest;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private final AccountService accountService;
    private final EmailVerificationService emailVerificationService;

    public AuthController(AccountService accountService, EmailVerificationService emailVerificationService) {
        this.accountService = accountService;
        this.emailVerificationService = emailVerificationService;
    }

    @PostMapping("/signup")
    public ResponseEntity<Void> signup(@Valid @RequestBody SignupRequest request) {
        User user = accountService.createEmailUser(
                request.email(), request.password(), request.nickname(), request.weightKg(), request.marketingConsent());
        emailVerificationService.sendVerification(user);
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }

    @GetMapping(value = "/verify", produces = "text/html;charset=UTF-8")
    public String verify(@RequestParam String token) {
        return VerifyPage.render(emailVerificationService.verify(token));
    }

    @PostMapping("/resend-verification")
    public ResponseEntity<Void> resend(@Valid @RequestBody ResendRequest request) {
        emailVerificationService.resend(request.email());
        return ResponseEntity.noContent().build();
    }
}
```

- [ ] **Step 7: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.auth.SignupFlowTest"`
Expected: PASS (9건)

- [ ] **Step 8: 전체 회귀 확인 후 커밋**

Run: `./gradlew test` → PASS

```bash
git add server/src
git commit -m "feat(server): 이메일 가입과 인증 메일 흐름 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: 로그인·토큰 갱신·로그아웃

**Files:**
- Create: `server/src/main/java/com/watertracker/auth/{RefreshTokenService,TokenIssuer,PasswordAuthService}.java`
- Modify: `server/src/main/java/com/watertracker/auth/AuthDtos.java`, `AuthController.java`
- Test: `server/src/test/java/com/watertracker/auth/LoginRefreshTest.java`

**Interfaces:**
- Consumes: `RefreshTokenRepository`, `UserRepository` (Task 3), `JwtService` (Task 4), `TokenHasher`, `AccountService.normalizeEmail` (Task 5)
- Produces:
  - `RefreshTokenService.issue(UUID userId): String`, `rotate(String raw): Rotation` (`record Rotation(UUID userId, String refreshToken)`), `revoke(String raw)`
  - `TokenIssuer.issueFor(UUID userId): AuthDtos.TokenResponse`, `TokenIssuer.refresh(String rawRefresh): AuthDtos.TokenResponse`
  - `PasswordAuthService.login(String email, String password): AuthDtos.TokenResponse`
  - `AuthDtos.LoginRequest(email, password)`, `RefreshRequest(refreshToken)`, `TokenResponse(String accessToken, String refreshToken)`
  - `POST /api/v1/auth/login` → 200 TokenResponse, `POST /api/v1/auth/refresh` → 200 TokenResponse, `POST /api/v1/auth/logout` → 204

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/auth/LoginRefreshTest.java`

```java
package com.watertracker.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.watertracker.support.IntegrationTest;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class LoginRefreshTest extends IntegrationTest {

    private ResultActions login(String email, String password) throws Exception {
        return mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"" + email + "\",\"password\":\"" + password + "\"}"));
    }

    private ResultActions refresh(String refreshToken) throws Exception {
        return mvc.perform(post("/api/v1/auth/refresh").contentType(MediaType.APPLICATION_JSON)
                .content("{\"refreshToken\":\"" + refreshToken + "\"}"));
    }

    private static String read(ResultActions result, String path) throws Exception {
        return JsonPath.read(result.andReturn().getResponse().getContentAsString(), path);
    }

    @Test
    void 미인증_계정은_403_EMAIL_NOT_VERIFIED() throws Exception {
        accountService.createEmailUser("u@test.com", "password123", "u", null, false);
        login("u@test.com", "password123")
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("EMAIL_NOT_VERIFIED"));
    }

    @Test
    void 인증된_계정은_토큰을_받고_보호된_API를_통과한다() throws Exception {
        createVerifiedUser("ok@test.com");
        ResultActions result = login("OK@test.com", "password123").andExpect(status().isOk());
        String access = read(result, "$.accessToken");

        // 아직 없는 경로라 404. 인증이 실패했다면 401이다.
        mvc.perform(get("/api/v1/me/anything").header("Authorization", "Bearer " + access))
                .andExpect(status().isNotFound());
    }

    @Test
    void 비밀번호가_틀리거나_없는_이메일이면_401_INVALID_CREDENTIALS() throws Exception {
        createVerifiedUser("ok@test.com");
        login("ok@test.com", "wrong-password")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
        login("nobody@test.com", "password123")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
    }

    @Test
    void refresh는_새_토큰을_주고_이전_토큰을_폐기한다() throws Exception {
        createVerifiedUser("r@test.com");
        String first = read(login("r@test.com", "password123"), "$.refreshToken");

        String second = read(refresh(first).andExpect(status().isOk()), "$.refreshToken");

        // 폐기된 토큰 재사용 = 탈취 의심 → 사용자의 refresh 전체 폐기
        refresh(first)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_REFRESH_TOKEN"));
        refresh(second)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_REFRESH_TOKEN"));
    }

    @Test
    void refresh는_14일_후_만료된다() throws Exception {
        createVerifiedUser("x@test.com");
        String token = read(login("x@test.com", "password123"), "$.refreshToken");
        clock.advance(Duration.ofDays(14).plusSeconds(1));

        refresh(token).andExpect(status().isUnauthorized());
    }

    @Test
    void 로그아웃하면_refresh를_쓸_수_없다() throws Exception {
        createVerifiedUser("o@test.com");
        String token = read(login("o@test.com", "password123"), "$.refreshToken");

        mvc.perform(post("/api/v1/auth/logout").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"" + token + "\"}"))
                .andExpect(status().isNoContent());
        refresh(token).andExpect(status().isUnauthorized());
    }

    @Test
    void 만료된_access를_헤더에_달아도_refresh는_동작한다() throws Exception {
        createVerifiedUser("h@test.com");
        ResultActions result = login("h@test.com", "password123");
        String access = read(result, "$.accessToken");
        String token = read(result, "$.refreshToken");
        clock.advance(Duration.ofMinutes(31));

        mvc.perform(post("/api/v1/auth/refresh").header("Authorization", "Bearer " + access)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"" + token + "\"}"))
                .andExpect(status().isOk());
    }
}
```

`com.jayway.jsonpath.JsonPath`는 `spring-boot-starter-webmvc-test`가 끌어오는 `spring-boot-starter-test`에 포함된다. 컴파일 오류가 나면 `testImplementation("com.jayway.jsonpath:json-path")`를 `build.gradle.kts`에 추가한다 (버전은 Boot BOM이 관리).

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.auth.LoginRefreshTest"`
Expected: FAIL — 로그인 경로가 없어 404 (예: `Status expected:<403> but was:<404>`)

- [ ] **Step 3: 구현**

`AuthDtos`에 레코드 추가:

```java
    public record LoginRequest(@NotBlank @Email String email, @NotBlank String password) {
    }

    public record RefreshRequest(@NotBlank String refreshToken) {
    }

    public record TokenResponse(String accessToken, String refreshToken) {
    }
```

`server/src/main/java/com/watertracker/auth/RefreshTokenService.java`

```java
package com.watertracker.auth;

import com.watertracker.common.ApiException;
import com.watertracker.common.AppProperties;
import com.watertracker.common.ErrorCode;
import java.time.Clock;
import java.time.Instant;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// 재사용 감지 시 전체 폐기를 커밋한 뒤 예외를 던져야 하므로 ApiException에는 롤백하지 않는다
@Service
@Transactional(noRollbackFor = ApiException.class)
public class RefreshTokenService {

    public record Rotation(UUID userId, String refreshToken) {
    }

    private final RefreshTokenRepository tokens;
    private final AppProperties props;
    private final Clock clock;

    public RefreshTokenService(RefreshTokenRepository tokens, AppProperties props, Clock clock) {
        this.tokens = tokens;
        this.props = props;
        this.clock = clock;
    }

    public String issue(UUID userId) {
        String raw = TokenHasher.newToken();
        Instant now = clock.instant();
        tokens.save(new RefreshToken(userId, TokenHasher.sha256(raw), now.plus(props.jwt().refreshTtl()), now));
        return raw;
    }

    public Rotation rotate(String raw) {
        Instant now = clock.instant();
        RefreshToken token = tokens.findByTokenHash(TokenHasher.sha256(raw))
                .orElseThrow(() -> new ApiException(ErrorCode.INVALID_REFRESH_TOKEN));
        if (token.isRevoked()) {
            tokens.revokeAllForUser(token.getUserId(), now);
            throw new ApiException(ErrorCode.INVALID_REFRESH_TOKEN);
        }
        if (!now.isBefore(token.getExpiresAt())) {
            throw new ApiException(ErrorCode.INVALID_REFRESH_TOKEN);
        }
        token.revoke(now);
        return new Rotation(token.getUserId(), issue(token.getUserId()));
    }

    public void revoke(String raw) {
        tokens.findByTokenHash(TokenHasher.sha256(raw))
                .filter(t -> !t.isRevoked())
                .ifPresent(t -> t.revoke(clock.instant()));
    }
}
```

`server/src/main/java/com/watertracker/auth/TokenIssuer.java`

```java
package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.TokenResponse;
import java.util.UUID;
import org.springframework.stereotype.Component;

@Component
public class TokenIssuer {

    private final JwtService jwtService;
    private final RefreshTokenService refreshTokenService;

    public TokenIssuer(JwtService jwtService, RefreshTokenService refreshTokenService) {
        this.jwtService = jwtService;
        this.refreshTokenService = refreshTokenService;
    }

    public TokenResponse issueFor(UUID userId) {
        return new TokenResponse(jwtService.issueAccessToken(userId), refreshTokenService.issue(userId));
    }

    public TokenResponse refresh(String rawRefresh) {
        RefreshTokenService.Rotation rotation = refreshTokenService.rotate(rawRefresh);
        return new TokenResponse(jwtService.issueAccessToken(rotation.userId()), rotation.refreshToken());
    }
}
```

`server/src/main/java/com/watertracker/auth/PasswordAuthService.java`

```java
package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.TokenResponse;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

@Service
public class PasswordAuthService {

    private final UserRepository users;
    private final PasswordEncoder passwordEncoder;
    private final TokenIssuer tokenIssuer;

    public PasswordAuthService(UserRepository users, PasswordEncoder passwordEncoder, TokenIssuer tokenIssuer) {
        this.users = users;
        this.passwordEncoder = passwordEncoder;
        this.tokenIssuer = tokenIssuer;
    }

    public TokenResponse login(String email, String password) {
        User user = users.findByEmail(AccountService.normalizeEmail(email))
                .filter(u -> u.getPasswordHash() != null && passwordEncoder.matches(password, u.getPasswordHash()))
                .orElseThrow(() -> new ApiException(ErrorCode.INVALID_CREDENTIALS));
        if (!user.isEmailVerified()) {
            throw new ApiException(ErrorCode.EMAIL_NOT_VERIFIED);
        }
        return tokenIssuer.issueFor(user.getId());
    }
}
```

`AuthController` 수정 — 생성자에 `PasswordAuthService passwordAuthService`, `TokenIssuer tokenIssuer`, `RefreshTokenService refreshTokenService`를 추가(필드도 추가)하고 아래 메서드를 넣는다. import에 `AuthDtos.LoginRequest`, `AuthDtos.RefreshRequest`, `AuthDtos.TokenResponse` 추가.

```java
    @PostMapping("/login")
    public TokenResponse login(@Valid @RequestBody LoginRequest request) {
        return passwordAuthService.login(request.email(), request.password());
    }

    @PostMapping("/refresh")
    public TokenResponse refresh(@Valid @RequestBody RefreshRequest request) {
        return tokenIssuer.refresh(request.refreshToken());
    }

    @PostMapping("/logout")
    public ResponseEntity<Void> logout(@Valid @RequestBody RefreshRequest request) {
        refreshTokenService.revoke(request.refreshToken());
        return ResponseEntity.noContent().build();
    }
```

- [ ] **Step 4: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.auth.LoginRefreshTest"`
Expected: PASS (7건)

- [ ] **Step 5: 전체 회귀 확인 후 커밋**

Run: `./gradlew test` → PASS

```bash
git add server/src
git commit -m "feat(server): 로그인·refresh 회전·로그아웃 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: 소셜 로그인 (Google·Kakao)

외부 검증은 인터페이스 뒤에 두고 테스트는 가짜 구현으로 돌린다. 실제 Google·Kakao 검증은 Task 13 README의 수동 확인 체크리스트로 검증한다.

**Files:**
- Create: `server/src/main/java/com/watertracker/auth/{SocialProfile,GoogleTokenVerifier,NimbusGoogleTokenVerifier,KakaoTokenVerifier,RestKakaoTokenVerifier,SocialAuthService}.java`
- Modify: `server/src/main/java/com/watertracker/auth/AccountService.java`, `AuthDtos.java`, `AuthController.java`
- Create: `server/src/test/java/com/watertracker/support/{FakeGoogleTokenVerifier,FakeKakaoTokenVerifier}.java`
- Modify: `server/src/test/java/com/watertracker/support/TestFakesConfig.java`, `IntegrationTest.java`
- Test: `server/src/test/java/com/watertracker/auth/SocialLoginTest.java`

**Interfaces:**
- Consumes: `UserIdentityRepository`, `User.socialUser` (Task 3), `AccountService.initializeUserData` (Task 5), `TokenIssuer.issueFor` (Task 6)
- Produces:
  - `record SocialProfile(String provider, String providerUserId, String email, String nickname)`
  - `interface GoogleTokenVerifier { SocialProfile verify(String idToken); }`, `interface KakaoTokenVerifier { SocialProfile verify(String accessToken); }` — 검증 실패 시 `ApiException(INVALID_SOCIAL_TOKEN)`
  - `AccountService.createSocialUser(SocialProfile): User`, `AccountService.socialNickname(String): String` (static, trim 후 12자 절단, 비면 `"사용자"`)
  - `SocialAuthService.login(SocialProfile): TokenResponse`
  - `AuthDtos.GoogleLoginRequest(idToken)`, `KakaoLoginRequest(accessToken)`
  - `POST /api/v1/auth/social/google`, `POST /api/v1/auth/social/kakao` → 200 TokenResponse
  - 테스트: `FakeGoogleTokenVerifier`/`FakeKakaoTokenVerifier` — `register(String token, SocialProfile profile)`, `clear()`

- [ ] **Step 1: 가짜 검증기 작성**

`server/src/test/java/com/watertracker/support/FakeGoogleTokenVerifier.java`

```java
package com.watertracker.support;

import com.watertracker.auth.GoogleTokenVerifier;
import com.watertracker.auth.SocialProfile;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

public class FakeGoogleTokenVerifier implements GoogleTokenVerifier {

    private final Map<String, SocialProfile> tokens = new ConcurrentHashMap<>();

    public void register(String token, SocialProfile profile) {
        tokens.put(token, profile);
    }

    public void clear() {
        tokens.clear();
    }

    @Override
    public SocialProfile verify(String idToken) {
        SocialProfile profile = tokens.get(idToken);
        if (profile == null) {
            throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
        }
        return profile;
    }
}
```

`server/src/test/java/com/watertracker/support/FakeKakaoTokenVerifier.java`

```java
package com.watertracker.support;

import com.watertracker.auth.KakaoTokenVerifier;
import com.watertracker.auth.SocialProfile;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

public class FakeKakaoTokenVerifier implements KakaoTokenVerifier {

    private final Map<String, SocialProfile> tokens = new ConcurrentHashMap<>();

    public void register(String token, SocialProfile profile) {
        tokens.put(token, profile);
    }

    public void clear() {
        tokens.clear();
    }

    @Override
    public SocialProfile verify(String accessToken) {
        SocialProfile profile = tokens.get(accessToken);
        if (profile == null) {
            throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
        }
        return profile;
    }
}
```

`TestFakesConfig`에 빈 추가:

```java
    @Bean
    @Primary
    FakeGoogleTokenVerifier fakeGoogleTokenVerifier() {
        return new FakeGoogleTokenVerifier();
    }

    @Bean
    @Primary
    FakeKakaoTokenVerifier fakeKakaoTokenVerifier() {
        return new FakeKakaoTokenVerifier();
    }
```

`IntegrationTest`에 필드 추가:

```java
    @Autowired
    protected FakeGoogleTokenVerifier googleVerifier;

    @Autowired
    protected FakeKakaoTokenVerifier kakaoVerifier;
```

`setUpIntegrationBase()`의 `mailer.clear();` 다음 줄에 추가:

```java
        googleVerifier.clear();
        kakaoVerifier.clear();
```

- [ ] **Step 2: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/auth/SocialLoginTest.java`

```java
package com.watertracker.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class SocialLoginTest extends IntegrationTest {

    private ResultActions google(String idToken) throws Exception {
        return mvc.perform(post("/api/v1/auth/social/google").contentType(MediaType.APPLICATION_JSON)
                .content("{\"idToken\":\"" + idToken + "\"}"));
    }

    private ResultActions kakao(String accessToken) throws Exception {
        return mvc.perform(post("/api/v1/auth/social/kakao").contentType(MediaType.APPLICATION_JSON)
                .content("{\"accessToken\":\"" + accessToken + "\"}"));
    }

    @Test
    void 구글_첫_로그인은_사용자_프로필_배지를_만들고_토큰을_준다() throws Exception {
        googleVerifier.register("g-token",
                new SocialProfile("google", "g-sub-1", "g@gmail.com", "아주아주긴구글사용자이름입니다"));

        google("g-token")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.refreshToken").isNotEmpty());

        assertThat(jdbc.queryForObject("select email from users", String.class)).isNull();
        assertThat(jdbc.queryForObject("select email_verified from users", Boolean.class)).isTrue();
        assertThat(jdbc.queryForObject("select email from user_identities", String.class)).isEqualTo("g@gmail.com");
        assertThat(jdbc.queryForObject("select nickname from profiles", String.class)).isEqualTo("아주아주긴구글사용자이름");
        assertThat(jdbc.queryForObject("select count(*) from badges", Integer.class)).isEqualTo(6);
    }

    @Test
    void 같은_구글_계정으로_다시_로그인하면_같은_사용자다() throws Exception {
        googleVerifier.register("g-token", new SocialProfile("google", "g-sub-1", "g@gmail.com", "g"));
        google("g-token").andExpect(status().isOk());
        google("g-token").andExpect(status().isOk());

        assertThat(jdbc.queryForObject("select count(*) from users", Integer.class)).isEqualTo(1);
    }

    @Test
    void 이메일이_같은_이메일_가입_계정과_자동으로_합치지_않는다() throws Exception {
        createVerifiedUser("same@gmail.com");
        googleVerifier.register("g-token", new SocialProfile("google", "g-sub-2", "same@gmail.com", "g"));

        google("g-token").andExpect(status().isOk());

        assertThat(jdbc.queryForObject("select count(*) from users", Integer.class)).isEqualTo(2);
    }

    @Test
    void 검증_실패_토큰은_401_INVALID_SOCIAL_TOKEN() throws Exception {
        google("unknown")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_SOCIAL_TOKEN"));
        kakao("unknown")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_SOCIAL_TOKEN"));
    }

    @Test
    void 카카오_닉네임이_없으면_사용자로_저장한다() throws Exception {
        kakaoVerifier.register("k-token", new SocialProfile("kakao", "12345", null, "  "));

        kakao("k-token").andExpect(status().isOk());

        assertThat(jdbc.queryForObject("select nickname from profiles", String.class)).isEqualTo("사용자");
        assertThat(jdbc.queryForObject("select provider from user_identities", String.class)).isEqualTo("kakao");
    }

    @Test
    void 구글과_카카오의_같은_사용자_ID는_다른_계정이다() throws Exception {
        googleVerifier.register("g-token", new SocialProfile("google", "777", null, "g"));
        kakaoVerifier.register("k-token", new SocialProfile("kakao", "777", null, "k"));

        google("g-token").andExpect(status().isOk());
        kakao("k-token").andExpect(status().isOk());

        assertThat(jdbc.queryForObject("select count(*) from users", Integer.class)).isEqualTo(2);
    }
}
```

- [ ] **Step 3: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.auth.SocialLoginTest"`
Expected: FAIL — 컴파일 오류 (`cannot find symbol GoogleTokenVerifier`)

- [ ] **Step 4: 인터페이스·서비스 구현**

`server/src/main/java/com/watertracker/auth/SocialProfile.java`

```java
package com.watertracker.auth;

public record SocialProfile(String provider, String providerUserId, String email, String nickname) {
}
```

`server/src/main/java/com/watertracker/auth/GoogleTokenVerifier.java`

```java
package com.watertracker.auth;

public interface GoogleTokenVerifier {

    SocialProfile verify(String idToken);
}
```

`server/src/main/java/com/watertracker/auth/KakaoTokenVerifier.java`

```java
package com.watertracker.auth;

public interface KakaoTokenVerifier {

    SocialProfile verify(String accessToken);
}
```

`AccountService`에 추가 (생성자에 `UserIdentityRepository identities` 주입 추가, 필드 추가):

```java
    private static final int MAX_NICKNAME_LENGTH = 12;
    private static final String FALLBACK_NICKNAME = "사용자";

    public static String socialNickname(String raw) {
        String trimmed = raw == null ? "" : raw.trim();
        if (trimmed.isEmpty()) {
            return FALLBACK_NICKNAME;
        }
        return trimmed.length() > MAX_NICKNAME_LENGTH ? trimmed.substring(0, MAX_NICKNAME_LENGTH) : trimmed;
    }

    @Transactional
    public User createSocialUser(SocialProfile profile) {
        User user = users.saveAndFlush(User.socialUser(clock.instant()));
        identities.saveAndFlush(new UserIdentity(
                user.getId(), profile.provider(), profile.providerUserId(), profile.email(), clock.instant()));
        initializeUserData(user.getId(), socialNickname(profile.nickname()), null);
        return user;
    }
```

`server/src/main/java/com/watertracker/auth/SocialAuthService.java`

```java
package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.TokenResponse;
import java.util.UUID;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;

@Service
public class SocialAuthService {

    private final UserIdentityRepository identities;
    private final AccountService accountService;
    private final TokenIssuer tokenIssuer;

    public SocialAuthService(UserIdentityRepository identities, AccountService accountService, TokenIssuer tokenIssuer) {
        this.identities = identities;
        this.accountService = accountService;
        this.tokenIssuer = tokenIssuer;
    }

    public TokenResponse login(SocialProfile profile) {
        UUID userId = identities.findByProviderAndProviderUserId(profile.provider(), profile.providerUserId())
                .map(UserIdentity::getUserId)
                .orElseGet(() -> createOrFindConcurrent(profile));
        return tokenIssuer.issueFor(userId);
    }

    // 같은 소셜 계정의 첫 로그인 요청이 동시에 두 번 오면 unique 제약에 걸린다. 그 경우 먼저 만든 쪽을 쓴다.
    private UUID createOrFindConcurrent(SocialProfile profile) {
        try {
            return accountService.createSocialUser(profile).getId();
        } catch (DataIntegrityViolationException e) {
            return identities.findByProviderAndProviderUserId(profile.provider(), profile.providerUserId())
                    .map(UserIdentity::getUserId)
                    .orElseThrow(() -> e);
        }
    }
}
```

- [ ] **Step 5: 실제 검증기 구현**

`server/src/main/java/com/watertracker/auth/NimbusGoogleTokenVerifier.java`

```java
package com.watertracker.auth;

import com.watertracker.common.ApiException;
import com.watertracker.common.AppProperties;
import com.watertracker.common.ErrorCode;
import java.time.Clock;
import java.util.List;
import java.util.Set;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.stereotype.Component;

@Component
public class NimbusGoogleTokenVerifier implements GoogleTokenVerifier {

    private static final String JWK_SET_URI = "https://www.googleapis.com/oauth2/v3/certs";
    private static final Set<String> ISSUERS = Set.of("accounts.google.com", "https://accounts.google.com");

    private final NimbusJwtDecoder decoder;

    public NimbusGoogleTokenVerifier(AppProperties props, Clock clock) {
        List<String> allowedClientIds = props.google().clientIds();
        JwtTimestampValidator timestamp = new JwtTimestampValidator();
        timestamp.setClock(clock);
        OAuth2TokenValidator<Jwt> issuer = jwt -> ISSUERS.contains(jwt.getClaimAsString("iss"))
                ? OAuth2TokenValidatorResult.success()
                : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "issuer 불일치", null));
        // aud가 우리 앱 클라이언트 ID가 아니면 다른 앱에서 발급된 토큰을 재사용한 것이다
        OAuth2TokenValidator<Jwt> audience = jwt -> jwt.getAudience() != null
                        && jwt.getAudience().stream().anyMatch(allowedClientIds::contains)
                ? OAuth2TokenValidatorResult.success()
                : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "audience 불일치", null));

        this.decoder = NimbusJwtDecoder.withJwkSetUri(JWK_SET_URI).build();
        this.decoder.setJwtValidator(new DelegatingOAuth2TokenValidator<>(timestamp, issuer, audience));
    }

    @Override
    public SocialProfile verify(String idToken) {
        try {
            Jwt jwt = decoder.decode(idToken);
            boolean emailVerified = Boolean.TRUE.equals(jwt.getClaimAsBoolean("email_verified"));
            return new SocialProfile(
                    "google",
                    jwt.getSubject(),
                    emailVerified ? jwt.getClaimAsString("email") : null,
                    jwt.getClaimAsString("name"));
        } catch (JwtException e) {
            throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
        }
    }
}
```

`server/src/main/java/com/watertracker/auth/RestKakaoTokenVerifier.java`

```java
package com.watertracker.auth;

import com.watertracker.common.ApiException;
import com.watertracker.common.AppProperties;
import com.watertracker.common.ErrorCode;
import java.time.Duration;
import java.util.Map;
import org.springframework.http.HttpHeaders;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

@Component
public class RestKakaoTokenVerifier implements KakaoTokenVerifier {

    private final RestClient client;
    private final AppProperties props;

    public RestKakaoTokenVerifier(AppProperties props) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(5));
        factory.setReadTimeout(Duration.ofSeconds(5));
        this.client = RestClient.builder().baseUrl("https://kapi.kakao.com").requestFactory(factory).build();
        this.props = props;
    }

    @Override
    public SocialProfile verify(String accessToken) {
        try {
            Map<?, ?> info = get("/v1/user/access_token_info", accessToken);
            // 다른 카카오 앱에서 발급된 토큰 재사용 차단
            if (info == null || toLong(info.get("app_id")) != props.kakao().appId()) {
                throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
            }
            Map<?, ?> me = get("/v2/user/me", accessToken);
            if (me == null || me.get("id") == null) {
                throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
            }
            Map<?, ?> account = me.get("kakao_account") instanceof Map<?, ?> m ? m : Map.of();
            Map<?, ?> profile = account.get("profile") instanceof Map<?, ?> m ? m : Map.of();
            String email = Boolean.TRUE.equals(account.get("is_email_verified")) ? (String) account.get("email") : null;
            return new SocialProfile("kakao", String.valueOf(me.get("id")), email, (String) profile.get("nickname"));
        } catch (RestClientException | ClassCastException e) {
            throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
        }
    }

    private Map<?, ?> get(String path, String accessToken) {
        return client.get()
                .uri(path)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken)
                .retrieve()
                .body(Map.class);
    }

    private static long toLong(Object value) {
        return value instanceof Number n ? n.longValue() : -1L;
    }
}
```

- [ ] **Step 6: DTO·컨트롤러 추가**

`AuthDtos`에 추가:

```java
    public record GoogleLoginRequest(@NotBlank String idToken) {
    }

    public record KakaoLoginRequest(@NotBlank String accessToken) {
    }
```

`AuthController` 수정 — 생성자에 `SocialAuthService socialAuthService`, `GoogleTokenVerifier googleTokenVerifier`, `KakaoTokenVerifier kakaoTokenVerifier` 추가(필드도 추가), import에 `AuthDtos.GoogleLoginRequest`, `AuthDtos.KakaoLoginRequest` 추가, 메서드 추가:

```java
    @PostMapping("/social/google")
    public TokenResponse google(@Valid @RequestBody GoogleLoginRequest request) {
        return socialAuthService.login(googleTokenVerifier.verify(request.idToken()));
    }

    @PostMapping("/social/kakao")
    public TokenResponse kakao(@Valid @RequestBody KakaoLoginRequest request) {
        return socialAuthService.login(kakaoTokenVerifier.verify(request.accessToken()));
    }
```

`GoogleTokenVerifier`는 운영 빈(`NimbusGoogleTokenVerifier`)과 테스트 `@Primary` 가짜가 함께 존재한다. 테스트에서는 `@Primary`가 주입된다.

- [ ] **Step 7: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.auth.SocialLoginTest"`
Expected: PASS (6건)

- [ ] **Step 8: 전체 회귀 확인 후 커밋**

Run: `./gradlew test` → PASS

```bash
git add server/src
git commit -m "feat(server): Google·Kakao 소셜 로그인 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 8: 인증 API 요청 제한

**Files:**
- Create: `server/src/main/java/com/watertracker/common/RateLimiter.java`
- Modify: `server/src/main/java/com/watertracker/auth/AuthController.java`
- Modify: `server/src/test/java/com/watertracker/support/IntegrationTest.java`
- Test: `server/src/test/java/com/watertracker/common/RateLimiterTest.java`, `server/src/test/java/com/watertracker/auth/RateLimitApiTest.java`

**Interfaces:**
- Consumes: `Clock`, `ApiException`/`ErrorCode.TOO_MANY_REQUESTS`
- Produces:
  - `RateLimiter(Clock)`, `check(String key, int limit, Duration window)` — 초과 시 `ApiException(TOO_MANY_REQUESTS)`, `reset()`
  - 제한값 (AuthController 상수): 가입 IP당 10분 5회, 로그인 IP+이메일당 5분 10회, 재발송 IP당 10분 5회, 소셜 IP당 5분 20회

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/common/RateLimiterTest.java`

```java
package com.watertracker.common;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.watertracker.support.MutableClock;
import java.time.Duration;
import org.junit.jupiter.api.Test;

class RateLimiterTest {

    private final MutableClock clock = new MutableClock();
    private final RateLimiter limiter = new RateLimiter(clock);

    @Test
    void 한도까지는_허용하고_초과하면_429() {
        for (int i = 0; i < 3; i++) {
            limiter.check("k", 3, Duration.ofMinutes(1));
        }
        assertThatThrownBy(() -> limiter.check("k", 3, Duration.ofMinutes(1)))
                .isInstanceOf(ApiException.class)
                .extracting("code").isEqualTo(ErrorCode.TOO_MANY_REQUESTS);
    }

    @Test
    void 윈도가_지나면_다시_허용한다() {
        for (int i = 0; i < 3; i++) {
            limiter.check("k", 3, Duration.ofMinutes(1));
        }
        clock.advance(Duration.ofMinutes(1));
        assertThatCode(() -> limiter.check("k", 3, Duration.ofMinutes(1))).doesNotThrowAnyException();
    }

    @Test
    void 키가_다르면_따로_센다() {
        for (int i = 0; i < 3; i++) {
            limiter.check("a", 3, Duration.ofMinutes(1));
        }
        assertThatCode(() -> limiter.check("b", 3, Duration.ofMinutes(1))).doesNotThrowAnyException();
    }
}
```

`server/src/test/java/com/watertracker/auth/RateLimitApiTest.java`

```java
package com.watertracker.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class RateLimitApiTest extends IntegrationTest {

    @Test
    void 같은_이메일로_로그인을_10번_넘게_시도하면_429() throws Exception {
        String body = "{\"email\":\"x@test.com\",\"password\":\"wrong-password\"}";
        for (int i = 0; i < 10; i++) {
            mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON).content(body))
                    .andExpect(status().isUnauthorized());
        }
        mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("TOO_MANY_REQUESTS"));
    }
}
```

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.common.RateLimiterTest" --tests "com.watertracker.auth.RateLimitApiTest"`
Expected: FAIL — 컴파일 오류 (`cannot find symbol RateLimiter`)

- [ ] **Step 3: 구현**

`server/src/main/java/com/watertracker/common/RateLimiter.java`

```java
package com.watertracker.common;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

/** 단일 서버 인메모리 고정 윈도 제한. 재시작 시 초기화되는 것은 허용한다(스펙 8장). */
@Component
public class RateLimiter {

    private static final int CLEANUP_THRESHOLD = 10_000;

    private record Window(Instant start, Duration length, int count) {
        boolean expired(Instant now) {
            return !now.isBefore(start.plus(length));
        }
    }

    private final Clock clock;
    private final ConcurrentHashMap<String, Window> windows = new ConcurrentHashMap<>();

    public RateLimiter(Clock clock) {
        this.clock = clock;
    }

    public void check(String key, int limit, Duration window) {
        Instant now = clock.instant();
        if (windows.size() > CLEANUP_THRESHOLD) {
            windows.values().removeIf(w -> w.expired(now));
        }
        Window current = windows.compute(key, (k, w) -> w == null || w.expired(now)
                ? new Window(now, window, 1)
                : new Window(w.start(), w.length(), w.count() + 1));
        if (current.count() > limit) {
            throw new ApiException(ErrorCode.TOO_MANY_REQUESTS);
        }
    }

    public void reset() {
        windows.clear();
    }
}
```

`AuthController` 수정 — 생성자에 `RateLimiter rateLimiter` 추가(필드도 추가), 상수 추가, 각 메서드에 `HttpServletRequest http` 파라미터와 제한 호출 추가. 수정 후 해당 메서드들은 아래와 같다 (import `jakarta.servlet.http.HttpServletRequest`, `java.time.Duration`, `com.watertracker.common.RateLimiter` 추가):

```java
    private static final Duration SIGNUP_WINDOW = Duration.ofMinutes(10);
    private static final int SIGNUP_LIMIT = 5;
    private static final Duration LOGIN_WINDOW = Duration.ofMinutes(5);
    private static final int LOGIN_LIMIT = 10;
    private static final Duration RESEND_WINDOW = Duration.ofMinutes(10);
    private static final int RESEND_LIMIT = 5;
    private static final Duration SOCIAL_WINDOW = Duration.ofMinutes(5);
    private static final int SOCIAL_LIMIT = 20;

    @PostMapping("/signup")
    public ResponseEntity<Void> signup(@Valid @RequestBody SignupRequest request, HttpServletRequest http) {
        rateLimiter.check("signup:" + http.getRemoteAddr(), SIGNUP_LIMIT, SIGNUP_WINDOW);
        User user = accountService.createEmailUser(
                request.email(), request.password(), request.nickname(), request.weightKg(), request.marketingConsent());
        emailVerificationService.sendVerification(user);
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }

    @PostMapping("/resend-verification")
    public ResponseEntity<Void> resend(@Valid @RequestBody ResendRequest request, HttpServletRequest http) {
        rateLimiter.check("resend:" + http.getRemoteAddr(), RESEND_LIMIT, RESEND_WINDOW);
        emailVerificationService.resend(request.email());
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/login")
    public TokenResponse login(@Valid @RequestBody LoginRequest request, HttpServletRequest http) {
        String key = "login:" + http.getRemoteAddr() + ":" + AccountService.normalizeEmail(request.email());
        rateLimiter.check(key, LOGIN_LIMIT, LOGIN_WINDOW);
        return passwordAuthService.login(request.email(), request.password());
    }

    @PostMapping("/social/google")
    public TokenResponse google(@Valid @RequestBody GoogleLoginRequest request, HttpServletRequest http) {
        rateLimiter.check("social:" + http.getRemoteAddr(), SOCIAL_LIMIT, SOCIAL_WINDOW);
        return socialAuthService.login(googleTokenVerifier.verify(request.idToken()));
    }

    @PostMapping("/social/kakao")
    public TokenResponse kakao(@Valid @RequestBody KakaoLoginRequest request, HttpServletRequest http) {
        rateLimiter.check("social:" + http.getRemoteAddr(), SOCIAL_LIMIT, SOCIAL_WINDOW);
        return socialAuthService.login(kakaoTokenVerifier.verify(request.accessToken()));
    }
```

`IntegrationTest` 수정 — 필드 추가 후 `setUpIntegrationBase()`에서 초기화 (테스트 간 카운트 누적 방지):

```java
    @Autowired
    protected com.watertracker.common.RateLimiter rateLimiter;
```

`setUpIntegrationBase()`의 `kakaoVerifier.clear();` 다음 줄:

```java
        rateLimiter.reset();
```

- [ ] **Step 4: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.common.RateLimiterTest" --tests "com.watertracker.auth.RateLimitApiTest"`
Expected: PASS (4건)

- [ ] **Step 5: 전체 회귀 확인 후 커밋**

Run: `./gradlew test` → PASS

```bash
git add server/src
git commit -m "feat(server): 인증 API 요청 제한 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 9: 프로필 API

**Files:**
- Create: `server/src/main/java/com/watertracker/profile/{ProfileDtos,ProfileService,ProfileController}.java`
- Test: `server/src/test/java/com/watertracker/profile/ProfileApiTest.java`

**Interfaces:**
- Consumes: `Profile`, `ProfileRepository` (Task 3), `GoalCalculator` (Task 2), `CurrentUser` (Task 4)
- Produces:
  - `ProfileService.get(UUID userId): Profile` (없으면 `NOT_FOUND`), `update(UUID userId, ProfileUpdateRequest): Profile`
  - `ProfileDtos.ProfileResponse(String nickname, BigDecimal weightKg, String gender, String wakeTime, String sleepTime, int dailyGoalMl, boolean goalIsManual, boolean notiEnabled, String notiStart, String notiEnd, int notiIntervalMin)` + `static from(Profile)`
  - `ProfileDtos.ProfileUpdateRequest` (전 필드 nullable)
  - `GET /api/v1/me/profile`, `PATCH /api/v1/me/profile` → 200 ProfileResponse

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/profile/ProfileApiTest.java`

```java
package com.watertracker.profile;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class ProfileApiTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("p@test.com");
    }

    private ResultActions patchProfile(String body) throws Exception {
        return mvc.perform(patch("/api/v1/me/profile").header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content(body));
    }

    @Test
    void 가입_직후_기본값을_조회한다() throws Exception {
        mvc.perform(get("/api/v1/me/profile").header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value("테스터"))
                .andExpect(jsonPath("$.weightKg").value(60))
                .andExpect(jsonPath("$.dailyGoalMl").value(2000))
                .andExpect(jsonPath("$.goalIsManual").value(false))
                .andExpect(jsonPath("$.notiEnabled").value(false))
                .andExpect(jsonPath("$.notiStart").value("08:00"))
                .andExpect(jsonPath("$.notiEnd").value("22:00"))
                .andExpect(jsonPath("$.notiIntervalMin").value(60));
    }

    @Test
    void 닉네임은_trim해서_저장하고_목표는_바꾸지_않는다() throws Exception {
        patchProfile("{\"nickname\":\"  새닉네임  \"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value("새닉네임"))
                .andExpect(jsonPath("$.dailyGoalMl").value(2000));
    }

    @Test
    void 공백_닉네임은_400() throws Exception {
        patchProfile("{\"nickname\":\"   \"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));
    }

    @Test
    void 자동_목표에서_체중을_바꾸면_목표를_다시_계산한다() throws Exception {
        patchProfile("{\"weightKg\":70}")
                .andExpect(jsonPath("$.weightKg").value(70))
                .andExpect(jsonPath("$.dailyGoalMl").value(2310));
    }

    @Test
    void 수동_목표는_체중이_바뀌어도_유지한다() throws Exception {
        patchProfile("{\"goalIsManual\":true,\"dailyGoalMl\":2500}")
                .andExpect(jsonPath("$.goalIsManual").value(true))
                .andExpect(jsonPath("$.dailyGoalMl").value(2500));
        patchProfile("{\"weightKg\":80}")
                .andExpect(jsonPath("$.dailyGoalMl").value(2500));
    }

    @Test
    void 자동으로_되돌리면_체중으로_다시_계산한다() throws Exception {
        patchProfile("{\"goalIsManual\":true,\"dailyGoalMl\":2500}");
        patchProfile("{\"goalIsManual\":false}")
                .andExpect(jsonPath("$.goalIsManual").value(false))
                .andExpect(jsonPath("$.dailyGoalMl").value(1980));
    }

    @Test
    void 알림_설정을_바꾼다() throws Exception {
        patchProfile("{\"notiEnabled\":true,\"notiStart\":\"23:00\",\"notiEnd\":\"01:00\",\"notiIntervalMin\":30}")
                .andExpect(jsonPath("$.notiEnabled").value(true))
                .andExpect(jsonPath("$.notiStart").value("23:00"))
                .andExpect(jsonPath("$.notiEnd").value("01:00"))
                .andExpect(jsonPath("$.notiIntervalMin").value(30));
    }

    @Test
    void 잘못된_값은_400() throws Exception {
        patchProfile("{\"wakeTime\":\"25:00\"}").andExpect(status().isBadRequest());
        patchProfile("{\"gender\":\"x\"}").andExpect(status().isBadRequest());
        patchProfile("{\"notiIntervalMin\":0}").andExpect(status().isBadRequest());
        patchProfile("{\"weightKg\":0}").andExpect(status().isBadRequest());
        patchProfile("{\"dailyGoalMl\":50}").andExpect(status().isBadRequest());
    }
}
```

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.profile.ProfileApiTest"`
Expected: FAIL — `/api/v1/me/profile` 404 (예: `Status expected:<200> but was:<404>`)

- [ ] **Step 3: 구현**

`server/src/main/java/com/watertracker/profile/ProfileDtos.java`

```java
package com.watertracker.profile;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;
import java.math.BigDecimal;

public final class ProfileDtos {

    static final String HH_MM = "^([01]\\d|2[0-3]):[0-5]\\d$";

    private ProfileDtos() {
    }

    public record ProfileResponse(
            String nickname,
            BigDecimal weightKg,
            String gender,
            String wakeTime,
            String sleepTime,
            int dailyGoalMl,
            boolean goalIsManual,
            boolean notiEnabled,
            String notiStart,
            String notiEnd,
            int notiIntervalMin) {

        public static ProfileResponse from(Profile p) {
            return new ProfileResponse(p.getNickname(), p.getWeightKg(), p.getGender(), p.getWakeTime(),
                    p.getSleepTime(), p.getDailyGoalMl(), p.isGoalIsManual(), p.isNotiEnabled(), p.getNotiStart(),
                    p.getNotiEnd(), p.getNotiIntervalMin());
        }
    }

    public record ProfileUpdateRequest(
            String nickname,
            @DecimalMin(value = "0", inclusive = false) @DecimalMax("500") BigDecimal weightKg,
            @Pattern(regexp = "male|female") String gender,
            @Pattern(regexp = HH_MM) String wakeTime,
            @Pattern(regexp = HH_MM) String sleepTime,
            @Min(100) @Max(10000) Integer dailyGoalMl,
            Boolean goalIsManual,
            Boolean notiEnabled,
            @Pattern(regexp = HH_MM) String notiStart,
            @Pattern(regexp = HH_MM) String notiEnd,
            @Min(1) @Max(1440) Integer notiIntervalMin) {
    }
}
```

`server/src/main/java/com/watertracker/profile/ProfileService.java`

```java
package com.watertracker.profile;

import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.profile.ProfileDtos.ProfileUpdateRequest;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProfileService {

    private static final int MAX_NICKNAME_LENGTH = 12;

    private final ProfileRepository profiles;

    public ProfileService(ProfileRepository profiles) {
        this.profiles = profiles;
    }

    @Transactional(readOnly = true)
    public Profile get(UUID userId) {
        return profiles.findByUserId(userId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    @Transactional
    public Profile update(UUID userId, ProfileUpdateRequest req) {
        Profile p = get(userId);
        if (req.nickname() != null) {
            String nickname = req.nickname().trim();
            if (nickname.isEmpty() || nickname.length() > MAX_NICKNAME_LENGTH) {
                throw new ApiException(ErrorCode.VALIDATION_ERROR);
            }
            p.setNickname(nickname);
        }
        if (req.weightKg() != null) p.setWeightKg(req.weightKg());
        if (req.gender() != null) p.setGender(req.gender());
        if (req.wakeTime() != null) p.setWakeTime(req.wakeTime());
        if (req.sleepTime() != null) p.setSleepTime(req.sleepTime());
        if (req.goalIsManual() != null) p.setGoalIsManual(req.goalIsManual());
        if (req.dailyGoalMl() != null) p.setDailyGoalMl(req.dailyGoalMl());
        if (req.notiEnabled() != null) p.setNotiEnabled(req.notiEnabled());
        if (req.notiStart() != null) p.setNotiStart(req.notiStart());
        if (req.notiEnd() != null) p.setNotiEnd(req.notiEnd());
        if (req.notiIntervalMin() != null) p.setNotiIntervalMin(req.notiIntervalMin());

        // 체중이 바뀌었거나 자동 모드로 전환할 때만 재계산한다. 닉네임만 바꿔도 재계산하면
        // 체중 미입력 가입자(60kg·2000ml)의 목표가 1980으로 바뀐다.
        boolean recalc = !p.isGoalIsManual()
                && (req.weightKg() != null || Boolean.FALSE.equals(req.goalIsManual()));
        if (recalc) {
            p.setDailyGoalMl(GoalCalculator.dailyGoal(p.getWeightKg()));
        }
        return p;
    }
}
```

`server/src/main/java/com/watertracker/profile/ProfileController.java`

```java
package com.watertracker.profile;

import com.watertracker.common.CurrentUser;
import com.watertracker.profile.ProfileDtos.ProfileResponse;
import com.watertracker.profile.ProfileDtos.ProfileUpdateRequest;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/me/profile")
public class ProfileController {

    private final ProfileService profileService;

    public ProfileController(ProfileService profileService) {
        this.profileService = profileService;
    }

    @GetMapping
    public ProfileResponse get(@AuthenticationPrincipal Jwt jwt) {
        return ProfileResponse.from(profileService.get(CurrentUser.id(jwt)));
    }

    @PatchMapping
    public ProfileResponse update(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ProfileUpdateRequest request) {
        return ProfileResponse.from(profileService.update(CurrentUser.id(jwt), request));
    }
}
```

- [ ] **Step 4: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.profile.ProfileApiTest"`
Expected: PASS (8건)

`weightKg` 값 비교가 `60` vs `60.0`처럼 실패하면 `BigDecimal` 직렬화 표현 문제다. 응답에서 `weightKg`를 `p.getWeightKg().stripTrailingZeros()`로 내보내도록 `ProfileResponse.from`을 고친다.

- [ ] **Step 5: 전체 회귀 확인 후 커밋**

Run: `./gradlew test` → PASS

```bash
git add server/src
git commit -m "feat(server): 프로필 조회·수정 API 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 10: 통계·배지 판정·요약 API

**Files:**
- Create: `server/src/main/java/com/watertracker/stats/{DailyTotal,DailyStats,DailyStatsService}.java`
- Create: `server/src/main/java/com/watertracker/badge/{BadgeEvaluation,BadgeService,BadgeResponse,BadgeController}.java`
- Create: `server/src/main/java/com/watertracker/drinklog/SummaryController.java`
- Modify: `server/src/main/java/com/watertracker/drinklog/DrinkLogRepository.java`
- Test: `server/src/test/java/com/watertracker/badge/BadgeServiceTest.java`, `server/src/test/java/com/watertracker/drinklog/SummaryApiTest.java`

**Interfaces:**
- Consumes: `StreakCalculator`, `KstDates` (Task 2), `DrinkLogRepository`, `BadgeRepository`, `ProfileRepository` (Task 3), `ProfileService.get` (Task 9)
- Produces:
  - `record DailyTotal(LocalDate logDate, Long total)`
  - `record DailyStats(int streak, int totalDays, boolean todayAchieved, long totalLogs)`
  - `DailyStatsService.load(UUID userId, int goalMl, LocalDate today): DailyStats`
  - `DrinkLogRepository.sumEffectiveByDate(UUID): List<DailyTotal>`, `sumEffectiveOn(UUID, LocalDate): Long` (기록 없으면 null)
  - `record BadgeEvaluation(int streak, List<Badge> newBadges)`
  - `BadgeService.evaluate(UUID userId): BadgeEvaluation` (트랜잭션 내 호출 전제), `BadgeService.list(UUID): List<Badge>`
  - `record BadgeResponse(UUID id, String label, String description, String conditionType, int conditionValue, boolean achieved, String achievedAt, int sortOrder)` + `static from(Badge)`
  - `GET /api/v1/me/badges` → BadgeResponse 배열 (sort_order 순)
  - `GET /api/v1/me/summary?date=yyyy-MM-dd` (생략 시 KST 오늘) → `{ "date", "totalEffectiveMl", "dailyGoalMl", "streak" }`

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/badge/BadgeServiceTest.java`

```java
package com.watertracker.badge;

import static org.assertj.core.api.Assertions.assertThat;

import com.watertracker.support.IntegrationTest;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class BadgeServiceTest extends IntegrationTest {

    // MutableClock.DEFAULT(2026-10-06T03:00Z)는 KST 2026-10-06 12:00
    private static final LocalDate TODAY = LocalDate.parse("2026-10-06");

    @Autowired BadgeService badgeService;

    private UUID userId;

    @BeforeEach
    void setUp() {
        userId = createVerifiedUser("b@test.com").id();
    }

    private void insertLog(LocalDate date, String category, int amount, int effective) {
        jdbc.update("""
                insert into drink_logs (user_id, logged_at, category_id, amount_ml, effective_ml, log_date)
                values (?, now(), ?, ?, ?, ?)
                """, userId, category, amount, effective, date);
    }

    private BadgeEvaluation evaluate() {
        return badgeService.evaluate(userId);
    }

    @Test
    void 첫_기록이면_first_log만_달성한다() {
        insertLog(TODAY, "water", 100, 100);

        BadgeEvaluation result = evaluate();

        assertThat(result.newBadges()).extracting(Badge::getConditionType).containsExactly("first_log");
        assertThat(result.streak()).isZero();
    }

    @Test
    void 오늘_effective_합계가_목표_이상이면_daily_goal을_달성한다() {
        insertLog(TODAY, "water", 1500, 1500);
        insertLog(TODAY, "water", 500, 500);

        BadgeEvaluation result = evaluate();

        assertThat(result.newBadges()).extracting(Badge::getConditionType)
                .containsExactlyInAnyOrder("first_log", "daily_goal");
        assertThat(result.streak()).isEqualTo(1);
    }

    @Test
    void amount가_목표여도_effective가_모자라면_달성하지_않는다() {
        insertLog(TODAY, "coffee", 2000, 1600);

        BadgeEvaluation result = evaluate();

        assertThat(result.newBadges()).extracting(Badge::getConditionType).containsExactly("first_log");
    }

    @Test
    void 연속_5일_달성이면_streak_5_배지를_달성한다() {
        for (int i = 4; i >= 0; i--) {
            insertLog(TODAY.minusDays(i), "water", 2000, 2000);
        }

        BadgeEvaluation result = evaluate();

        assertThat(result.streak()).isEqualTo(5);
        assertThat(result.newBadges()).extracting(Badge::getLabel)
                .containsExactlyInAnyOrder("이제 마셔야지", "오늘도 마셔야지", "계속 마셔야지");
    }

    @Test
    void 이미_달성한_배지는_다시_돌려주지_않는다() {
        insertLog(TODAY, "water", 100, 100);
        evaluate();

        insertLog(TODAY, "water", 100, 100);
        assertThat(evaluate().newBadges()).isEmpty();
    }
}
```

`server/src/test/java/com/watertracker/drinklog/SummaryApiTest.java`

```java
package com.watertracker.drinklog;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import java.time.LocalDate;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class SummaryApiTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("s@test.com");
    }

    private void insertLog(String date, int amount, int effective) {
        jdbc.update("""
                insert into drink_logs (user_id, logged_at, category_id, amount_ml, effective_ml, log_date)
                values (?, now(), 'coffee', ?, ?, ?)
                """, user.id(), amount, effective, LocalDate.parse(date));
    }

    @Test
    void 날짜를_생략하면_KST_오늘_요약을_준다() throws Exception {
        insertLog("2026-10-06", 500, 400);
        insertLog("2026-10-05", 2000, 2000);

        mvc.perform(get("/api/v1/me/summary").header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.date").value("2026-10-06"))
                .andExpect(jsonPath("$.totalEffectiveMl").value(400))
                .andExpect(jsonPath("$.dailyGoalMl").value(2000))
                .andExpect(jsonPath("$.streak").value(1));
    }

    @Test
    void 지정한_날짜의_합계를_준다() throws Exception {
        insertLog("2026-10-01", 1000, 800);

        mvc.perform(get("/api/v1/me/summary").param("date", "2026-10-01").header("Authorization", bearer(user)))
                .andExpect(jsonPath("$.date").value("2026-10-01"))
                .andExpect(jsonPath("$.totalEffectiveMl").value(800));
    }

    @Test
    void 기록이_없으면_0() throws Exception {
        mvc.perform(get("/api/v1/me/summary").header("Authorization", bearer(user)))
                .andExpect(jsonPath("$.totalEffectiveMl").value(0))
                .andExpect(jsonPath("$.streak").value(0));
    }

    @Test
    void 잘못된_날짜_형식은_400() throws Exception {
        mvc.perform(get("/api/v1/me/summary").param("date", "2026/10/01").header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void 배지_목록을_정렬해서_준다() throws Exception {
        mvc.perform(get("/api/v1/me/badges").header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(6))
                .andExpect(jsonPath("$[0].label").value("이제 마셔야지"))
                .andExpect(jsonPath("$[0].achieved").value(false))
                .andExpect(jsonPath("$[0].achievedAt").doesNotExist());
    }
}
```

`jsonPath("$[0].achievedAt").doesNotExist()`는 값이 null이면 통과한다 (Spring의 JsonPath 매처는 null 값을 "없음"으로 취급). 실패하면 `.value(org.hamcrest.Matchers.nullValue())`로 바꾼다.

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.badge.BadgeServiceTest" --tests "com.watertracker.drinklog.SummaryApiTest"`
Expected: FAIL — 컴파일 오류 (`cannot find symbol BadgeService`)

- [ ] **Step 3: 통계 구현**

`server/src/main/java/com/watertracker/stats/DailyTotal.java`

```java
package com.watertracker.stats;

import java.time.LocalDate;

public record DailyTotal(LocalDate logDate, Long total) {
}
```

`server/src/main/java/com/watertracker/stats/DailyStats.java`

```java
package com.watertracker.stats;

public record DailyStats(int streak, int totalDays, boolean todayAchieved, long totalLogs) {
}
```

`DrinkLogRepository`에 추가 (import `com.watertracker.stats.DailyTotal`, `org.springframework.data.jpa.repository.Query`, `org.springframework.data.repository.query.Param`):

```java
    @Query("select new com.watertracker.stats.DailyTotal(d.logDate, sum(d.effectiveMl)) "
            + "from DrinkLog d where d.userId = :userId group by d.logDate")
    List<DailyTotal> sumEffectiveByDate(@Param("userId") UUID userId);

    @Query("select sum(d.effectiveMl) from DrinkLog d where d.userId = :userId and d.logDate = :date")
    Long sumEffectiveOn(@Param("userId") UUID userId, @Param("date") LocalDate date);
```

`server/src/main/java/com/watertracker/stats/DailyStatsService.java`

```java
package com.watertracker.stats;

import com.watertracker.drinklog.DrinkLogRepository;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;

@Service
public class DailyStatsService {

    private final DrinkLogRepository drinkLogs;

    public DailyStatsService(DrinkLogRepository drinkLogs) {
        this.drinkLogs = drinkLogs;
    }

    /** 진행률 기준은 effective_ml 합계다 (스펙 7장, 웹의 amount_ml 기준과 의도적으로 다름). */
    public DailyStats load(UUID userId, int goalMl, LocalDate today) {
        List<DailyTotal> totals = drinkLogs.sumEffectiveByDate(userId);
        List<LocalDate> achievedAsc = totals.stream()
                .filter(t -> t.total() >= goalMl)
                .map(DailyTotal::logDate)
                .sorted()
                .toList();
        boolean todayAchieved = achievedAsc.contains(today);
        return new DailyStats(
                StreakCalculator.calc(achievedAsc, today),
                achievedAsc.size(),
                todayAchieved,
                drinkLogs.countByUserId(userId));
    }
}
```

- [ ] **Step 4: 배지 판정·API 구현**

`server/src/main/java/com/watertracker/badge/BadgeEvaluation.java`

```java
package com.watertracker.badge;

import java.util.List;

public record BadgeEvaluation(int streak, List<Badge> newBadges) {
}
```

`server/src/main/java/com/watertracker/badge/BadgeService.java`

```java
package com.watertracker.badge;

import com.watertracker.common.KstDates;
import com.watertracker.profile.ProfileService;
import com.watertracker.stats.DailyStats;
import com.watertracker.stats.DailyStatsService;
import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class BadgeService {

    private final BadgeRepository badges;
    private final ProfileService profileService;
    private final DailyStatsService dailyStatsService;
    private final Clock clock;

    public BadgeService(BadgeRepository badges, ProfileService profileService, DailyStatsService dailyStatsService,
            Clock clock) {
        this.badges = badges;
        this.profileService = profileService;
        this.dailyStatsService = dailyStatsService;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<Badge> list(UUID userId) {
        return badges.findByUserIdOrderBySortOrderAsc(userId);
    }

    /** 기록 변경과 같은 트랜잭션에서 호출해야 방금 저장한 기록이 집계에 포함된다. */
    @Transactional
    public BadgeEvaluation evaluate(UUID userId) {
        int goalMl = profileService.get(userId).getDailyGoalMl();
        DailyStats stats = dailyStatsService.load(userId, goalMl, KstDates.today(clock));
        Instant now = clock.instant();

        List<Badge> achieved = badges.findByUserIdAndAchievedFalse(userId).stream()
                .filter(b -> valueFor(b.getConditionType(), stats) >= b.getConditionValue())
                .toList();
        achieved.forEach(b -> b.achieve(now));
        return new BadgeEvaluation(stats.streak(), achieved);
    }

    private static long valueFor(String conditionType, DailyStats stats) {
        return switch (conditionType) {
            case "first_log" -> stats.totalLogs();
            case "daily_goal" -> stats.todayAchieved() ? 1 : 0;
            case "streak" -> stats.streak();
            case "total_days" -> stats.totalDays();
            default -> 0;
        };
    }
}
```

`server/src/main/java/com/watertracker/badge/BadgeResponse.java`

```java
package com.watertracker.badge;

import java.util.UUID;

public record BadgeResponse(
        UUID id,
        String label,
        String description,
        String conditionType,
        int conditionValue,
        boolean achieved,
        String achievedAt,
        int sortOrder) {

    public static BadgeResponse from(Badge b) {
        return new BadgeResponse(b.getId(), b.getLabel(), b.getDescription(), b.getConditionType(),
                b.getConditionValue(), b.isAchieved(), b.getAchievedAt() == null ? null : b.getAchievedAt().toString(),
                b.getSortOrder());
    }
}
```

`server/src/main/java/com/watertracker/badge/BadgeController.java`

```java
package com.watertracker.badge;

import com.watertracker.common.CurrentUser;
import java.util.List;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class BadgeController {

    private final BadgeService badgeService;

    public BadgeController(BadgeService badgeService) {
        this.badgeService = badgeService;
    }

    @GetMapping("/api/v1/me/badges")
    public List<BadgeResponse> list(@AuthenticationPrincipal Jwt jwt) {
        return badgeService.list(CurrentUser.id(jwt)).stream().map(BadgeResponse::from).toList();
    }
}
```

`server/src/main/java/com/watertracker/drinklog/SummaryController.java`

```java
package com.watertracker.drinklog;

import com.watertracker.common.ApiException;
import com.watertracker.common.CurrentUser;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.profile.ProfileService;
import com.watertracker.stats.DailyStatsService;
import java.time.Clock;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class SummaryController {

    public record SummaryResponse(String date, long totalEffectiveMl, int dailyGoalMl, int streak) {
    }

    private final DrinkLogRepository drinkLogs;
    private final ProfileService profileService;
    private final DailyStatsService dailyStatsService;
    private final Clock clock;

    public SummaryController(DrinkLogRepository drinkLogs, ProfileService profileService,
            DailyStatsService dailyStatsService, Clock clock) {
        this.drinkLogs = drinkLogs;
        this.profileService = profileService;
        this.dailyStatsService = dailyStatsService;
        this.clock = clock;
    }

    @GetMapping("/api/v1/me/summary")
    @Transactional(readOnly = true)
    public SummaryResponse summary(@AuthenticationPrincipal Jwt jwt, @RequestParam(required = false) String date) {
        UUID userId = CurrentUser.id(jwt);
        LocalDate today = KstDates.today(clock);
        LocalDate target = date == null ? today : parseDate(date);
        int goalMl = profileService.get(userId).getDailyGoalMl();
        Long total = drinkLogs.sumEffectiveOn(userId, target);
        int streak = dailyStatsService.load(userId, goalMl, today).streak();
        return new SummaryResponse(target.toString(), total == null ? 0 : total, goalMl, streak);
    }

    static LocalDate parseDate(String value) {
        try {
            return LocalDate.parse(value);
        } catch (DateTimeParseException e) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
    }
}
```

- [ ] **Step 5: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.badge.BadgeServiceTest" --tests "com.watertracker.drinklog.SummaryApiTest"`
Expected: PASS (10건)

- [ ] **Step 6: 전체 회귀 확인 후 커밋**

Run: `./gradlew test` → PASS

```bash
git add server/src
git commit -m "feat(server): 배지 판정·연속일 통계·요약 API 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 11: 음수 기록 CRUD API

**Files:**
- Create: `server/src/main/java/com/watertracker/drinklog/{DrinkLogDtos,DrinkLogService,DrinkLogController}.java`
- Test: `server/src/test/java/com/watertracker/drinklog/DrinkLogApiTest.java`

**Interfaces:**
- Consumes: `DrinkCategory`, `KstDates` (Task 2), `DrinkLog`, `DrinkLogRepository` (Task 3), `BadgeService.evaluate`, `BadgeEvaluation`, `BadgeResponse` (Task 10), `SummaryController.parseDate` (Task 10, package-private static)
- Produces:
  - `DrinkLogDtos.DrinkLogRequest(String categoryId, Integer amountMl, String loggedAt, String subTypeId, String subTypeLabel)`
  - `DrinkLogDtos.DrinkLogResponse(UUID id, String categoryId, int amountMl, int effectiveMl, String loggedAt, String logDate, String subTypeId, String subTypeLabel)` + `static from(DrinkLog)`
  - `DrinkLogDtos.DrinkLogChangeResponse(DrinkLogResponse log, int streak, List<BadgeResponse> newBadges)`
  - `DrinkLogDtos.StreakResponse(int streak)`
  - `DrinkLogService.create/update/delete/findByDate/findByRange`
  - `GET /api/v1/drink-logs?date=` | `?from=&to=` (최대 62일), `POST /api/v1/drink-logs` → 201, `PATCH /api/v1/drink-logs/{id}` → 200, `DELETE /api/v1/drink-logs/{id}` → 200 `{streak}`

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/drinklog/DrinkLogApiTest.java`

```java
package com.watertracker.drinklog;

import static org.hamcrest.Matchers.hasItem;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class DrinkLogApiTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("d@test.com");
    }

    private ResultActions create(TestUser who, String body) throws Exception {
        return mvc.perform(post("/api/v1/drink-logs").header("Authorization", bearer(who))
                .contentType(MediaType.APPLICATION_JSON).content(body));
    }

    private String createAndGetId(String body) throws Exception {
        String json = create(user, body).andReturn().getResponse().getContentAsString();
        return JsonPath.read(json, "$.log.id");
    }

    @Test
    void 물을_기록하면_환산량과_KST_날짜를_서버가_계산한다() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":500}")
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.log.amountMl").value(500))
                .andExpect(jsonPath("$.log.effectiveMl").value(500))
                .andExpect(jsonPath("$.log.logDate").value("2026-10-06"))
                .andExpect(jsonPath("$.log.loggedAt").value("2026-10-06T03:00:00Z"))
                .andExpect(jsonPath("$.newBadges[*].conditionType").value(hasItem("first_log")));
    }

    @Test
    void 커피는_계수_0_8을_적용한다() throws Exception {
        create(user, "{\"categoryId\":\"coffee\",\"amountMl\":355,\"subTypeId\":\"latte\",\"subTypeLabel\":\"라떼\"}")
                .andExpect(jsonPath("$.log.effectiveMl").value(284))
                .andExpect(jsonPath("$.log.subTypeId").value("latte"))
                .andExpect(jsonPath("$.log.subTypeLabel").value("라떼"));
    }

    @Test
    void KST_새벽_기록은_그날로_잡힌다() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":200,\"loggedAt\":\"2026-10-06T00:30:00+09:00\"}")
                .andExpect(jsonPath("$.log.logDate").value("2026-10-06"))
                .andExpect(jsonPath("$.log.loggedAt").value("2026-10-05T15:30:00Z"));
    }

    @Test
    void 목표를_채우면_daily_goal_배지와_streak_1을_돌려준다() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":2000}")
                .andExpect(jsonPath("$.streak").value(1))
                .andExpect(jsonPath("$.newBadges[*].label").value(hasItem("오늘도 마셔야지")));
    }

    @Test
    void 잘못된_입력은_400() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":0}").andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"water\",\"amountMl\":5001}").andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"milk\",\"amountMl\":200}").andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"water\",\"amountMl\":200,\"loggedAt\":\"어제\"}")
                .andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"coffee\",\"amountMl\":200,\"subTypeLabel\":\"열세글자를넘는라벨입니다요\"}")
                .andExpect(status().isBadRequest());
    }

    @Test
    void 날짜별_조회는_그날_기록만_시간순으로_준다() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":300,\"loggedAt\":\"2026-10-06T10:00:00+09:00\"}");
        create(user, "{\"categoryId\":\"water\",\"amountMl\":100,\"loggedAt\":\"2026-10-06T08:00:00+09:00\"}");
        create(user, "{\"categoryId\":\"water\",\"amountMl\":999,\"loggedAt\":\"2026-10-05T22:00:00+09:00\"}");

        mvc.perform(get("/api/v1/drink-logs").param("date", "2026-10-06").header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].amountMl").value(100))
                .andExpect(jsonPath("$[1].amountMl").value(300));
    }

    @Test
    void 기간_조회와_파라미터_검증() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":300,\"loggedAt\":\"2026-10-01T10:00:00+09:00\"}");
        create(user, "{\"categoryId\":\"water\",\"amountMl\":300,\"loggedAt\":\"2026-10-06T10:00:00+09:00\"}");

        mvc.perform(get("/api/v1/drink-logs").param("from", "2026-09-30").param("to", "2026-10-06")
                        .header("Authorization", bearer(user)))
                .andExpect(jsonPath("$.length()").value(2));
        mvc.perform(get("/api/v1/drink-logs").header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
        mvc.perform(get("/api/v1/drink-logs").param("from", "2026-10-06").param("to", "2026-10-01")
                        .header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
        mvc.perform(get("/api/v1/drink-logs").param("from", "2026-01-01").param("to", "2026-10-06")
                        .header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void 수정하면_환산량을_다시_계산하고_시각은_생략_시_유지한다() throws Exception {
        String id = createAndGetId("{\"categoryId\":\"water\",\"amountMl\":500,\"loggedAt\":\"2026-10-06T09:00:00+09:00\"}");

        mvc.perform(patch("/api/v1/drink-logs/" + id).header("Authorization", bearer(user))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"categoryId\":\"tea\",\"amountMl\":355}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.log.categoryId").value("tea"))
                .andExpect(jsonPath("$.log.effectiveMl").value(320))
                .andExpect(jsonPath("$.log.loggedAt").value("2026-10-06T00:00:00Z"));
    }

    @Test
    void 삭제하면_streak을_돌려준다() throws Exception {
        String id = createAndGetId("{\"categoryId\":\"water\",\"amountMl\":2000}");

        mvc.perform(delete("/api/v1/drink-logs/" + id).header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.streak").value(0));
    }

    @Test
    void 다른_사용자의_기록은_404() throws Exception {
        String id = createAndGetId("{\"categoryId\":\"water\",\"amountMl\":500}");
        TestUser other = createVerifiedUser("other@test.com");

        mvc.perform(patch("/api/v1/drink-logs/" + id).header("Authorization", bearer(other))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"categoryId\":\"water\",\"amountMl\":100}"))
                .andExpect(status().isNotFound());
        mvc.perform(delete("/api/v1/drink-logs/" + id).header("Authorization", bearer(other)))
                .andExpect(status().isNotFound());
    }
}
```

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.drinklog.DrinkLogApiTest"`
Expected: FAIL — `/api/v1/drink-logs` 404

- [ ] **Step 3: 구현**

`server/src/main/java/com/watertracker/drinklog/DrinkLogDtos.java`

```java
package com.watertracker.drinklog;

import com.watertracker.badge.BadgeResponse;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public final class DrinkLogDtos {

    private DrinkLogDtos() {
    }

    /** 생성·수정 공용. 수정도 전체 필드를 받는다(세부 종류 null = 지움). loggedAt만 생략 시 생성은 현재 시각, 수정은 기존 값. */
    public record DrinkLogRequest(
            @NotNull @Pattern(regexp = "water|coffee|tea|drink") String categoryId,
            @NotNull @Min(1) @Max(DrinkCategory.MAX_AMOUNT_ML) Integer amountMl,
            String loggedAt,
            @Size(max = 40) String subTypeId,
            @Size(max = 12) String subTypeLabel) {
    }

    public record DrinkLogResponse(
            UUID id,
            String categoryId,
            int amountMl,
            int effectiveMl,
            String loggedAt,
            String logDate,
            String subTypeId,
            String subTypeLabel) {

        public static DrinkLogResponse from(DrinkLog log) {
            return new DrinkLogResponse(log.getId(), log.getCategoryId(), log.getAmountMl(), log.getEffectiveMl(),
                    log.getLoggedAt().toString(), log.getLogDate().toString(), log.getSubTypeId(),
                    log.getSubTypeLabel());
        }
    }

    public record DrinkLogChangeResponse(DrinkLogResponse log, int streak, List<BadgeResponse> newBadges) {
    }

    public record StreakResponse(int streak) {
    }
}
```

`server/src/main/java/com/watertracker/drinklog/DrinkLogService.java`

```java
package com.watertracker.drinklog;

import com.watertracker.badge.BadgeEvaluation;
import com.watertracker.badge.BadgeService;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogRequest;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.format.DateTimeParseException;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class DrinkLogService {

    public record Change(DrinkLog log, BadgeEvaluation evaluation) {
    }

    private static final long MAX_RANGE_DAYS = 62;

    private final DrinkLogRepository drinkLogs;
    private final BadgeService badgeService;
    private final Clock clock;

    public DrinkLogService(DrinkLogRepository drinkLogs, BadgeService badgeService, Clock clock) {
        this.drinkLogs = drinkLogs;
        this.badgeService = badgeService;
        this.clock = clock;
    }

    @Transactional
    public Change create(UUID userId, DrinkLogRequest req) {
        Instant loggedAt = req.loggedAt() == null ? clock.instant() : parseInstant(req.loggedAt());
        DrinkCategory category = category(req.categoryId());
        DrinkLog log = drinkLogs.saveAndFlush(DrinkLog.create(userId, category.id(), req.amountMl(),
                category.effectiveMl(req.amountMl()), loggedAt, KstDates.dateOf(loggedAt),
                blankToNull(req.subTypeId()), blankToNull(req.subTypeLabel())));
        return new Change(log, badgeService.evaluate(userId));
    }

    @Transactional
    public Change update(UUID userId, UUID id, DrinkLogRequest req) {
        DrinkLog log = find(userId, id);
        Instant loggedAt = req.loggedAt() == null ? log.getLoggedAt() : parseInstant(req.loggedAt());
        DrinkCategory category = category(req.categoryId());
        log.update(category.id(), req.amountMl(), category.effectiveMl(req.amountMl()), loggedAt,
                KstDates.dateOf(loggedAt), blankToNull(req.subTypeId()), blankToNull(req.subTypeLabel()));
        drinkLogs.flush();
        return new Change(log, badgeService.evaluate(userId));
    }

    /** 이미 달성한 배지는 기록을 지워도 회수하지 않는다 (웹과 동일). */
    @Transactional
    public int delete(UUID userId, UUID id) {
        drinkLogs.delete(find(userId, id));
        drinkLogs.flush();
        return badgeService.evaluate(userId).streak();
    }

    @Transactional(readOnly = true)
    public List<DrinkLog> findByDate(UUID userId, LocalDate date) {
        return drinkLogs.findByUserIdAndLogDateOrderByLoggedAtAsc(userId, date);
    }

    @Transactional(readOnly = true)
    public List<DrinkLog> findByRange(UUID userId, LocalDate from, LocalDate to) {
        if (from.isAfter(to) || ChronoUnit.DAYS.between(from, to) > MAX_RANGE_DAYS) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        return drinkLogs.findByUserIdAndLogDateBetweenOrderByLoggedAtAsc(userId, from, to);
    }

    private DrinkLog find(UUID userId, UUID id) {
        return drinkLogs.findByIdAndUserId(id, userId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    private static DrinkCategory category(String id) {
        return DrinkCategory.fromId(id).orElseThrow(() -> new ApiException(ErrorCode.VALIDATION_ERROR));
    }

    private static Instant parseInstant(String value) {
        try {
            return OffsetDateTime.parse(value).toInstant();
        } catch (DateTimeParseException e) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
    }

    private static String blankToNull(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
```

`server/src/main/java/com/watertracker/drinklog/DrinkLogController.java`

```java
package com.watertracker.drinklog;

import com.watertracker.badge.BadgeResponse;
import com.watertracker.common.ApiException;
import com.watertracker.common.CurrentUser;
import com.watertracker.common.ErrorCode;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogChangeResponse;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogRequest;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogResponse;
import com.watertracker.drinklog.DrinkLogDtos.StreakResponse;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/drink-logs")
public class DrinkLogController {

    private final DrinkLogService drinkLogService;

    public DrinkLogController(DrinkLogService drinkLogService) {
        this.drinkLogService = drinkLogService;
    }

    @GetMapping
    public List<DrinkLogResponse> list(@AuthenticationPrincipal Jwt jwt,
            @RequestParam(required = false) String date,
            @RequestParam(required = false) String from,
            @RequestParam(required = false) String to) {
        UUID userId = CurrentUser.id(jwt);
        List<DrinkLog> logs;
        if (date != null) {
            logs = drinkLogService.findByDate(userId, SummaryController.parseDate(date));
        } else if (from != null && to != null) {
            logs = drinkLogService.findByRange(userId, SummaryController.parseDate(from), SummaryController.parseDate(to));
        } else {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        return logs.stream().map(DrinkLogResponse::from).toList();
    }

    @PostMapping
    public ResponseEntity<DrinkLogChangeResponse> create(@AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody DrinkLogRequest request) {
        DrinkLogService.Change change = drinkLogService.create(CurrentUser.id(jwt), request);
        return ResponseEntity.status(HttpStatus.CREATED).body(toResponse(change));
    }

    @PatchMapping("/{id}")
    public DrinkLogChangeResponse update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
            @Valid @RequestBody DrinkLogRequest request) {
        return toResponse(drinkLogService.update(CurrentUser.id(jwt), id, request));
    }

    @DeleteMapping("/{id}")
    public StreakResponse delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return new StreakResponse(drinkLogService.delete(CurrentUser.id(jwt), id));
    }

    private static DrinkLogChangeResponse toResponse(DrinkLogService.Change change) {
        return new DrinkLogChangeResponse(
                DrinkLogResponse.from(change.log()),
                change.evaluation().streak(),
                change.evaluation().newBadges().stream().map(BadgeResponse::from).toList());
    }
}
```

`@PathVariable UUID id`에 UUID가 아닌 값이 오면 `MethodArgumentTypeMismatchException` → 400 (Task 4 핸들러).

- [ ] **Step 4: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.drinklog.DrinkLogApiTest"`
Expected: PASS (10건)

- [ ] **Step 5: 전체 회귀 확인 후 커밋**

Run: `./gradlew test` → PASS

```bash
git add server/src
git commit -m "feat(server): 음수 기록 CRUD API 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 12: 세부 음료 종류·데이터 초기화 API

**Files:**
- Create: `server/src/main/java/com/watertracker/subtype/{DefaultSubTypes,SubTypeDtos,SubTypeService,SubTypeController}.java`
- Modify: `server/src/main/java/com/watertracker/subtype/SubTypeRepository.java`
- Create: `server/src/main/java/com/watertracker/drinklog/{DataResetService,DataResetController}.java`
- Modify: `server/src/main/java/com/watertracker/drinklog/DrinkLogRepository.java`, `server/src/main/java/com/watertracker/badge/BadgeRepository.java`
- Test: `server/src/test/java/com/watertracker/subtype/SubTypeApiTest.java`, `server/src/test/java/com/watertracker/drinklog/DataResetApiTest.java`

**Interfaces:**
- Consumes: `SubType`, `SubTypeRepository`, `SubTypeCustomization`, `SubTypeCustomizationRepository` (Task 3)
- Produces:
  - `DefaultSubTypes.CATEGORIES = List.of("coffee", "tea", "drink")`, `DefaultSubTypes.of(String categoryId): List<SubTypeItem>`, `DefaultSubTypes.isDefaultId(String categoryId, String subTypeId): boolean`
  - `SubTypeDtos.SubTypeItem(String id, String label, boolean isDefault)`, `SubTypeInput(String id, String label)`, `SubTypeReplaceRequest(List<SubTypeInput> items)`
  - `GET /api/v1/me/sub-types` → `{ "coffee": [...], "tea": [...], "drink": [...] }`
  - `PUT /api/v1/me/sub-types/{categoryId}` → 해당 카테고리의 새 목록 배열
  - `POST /api/v1/me/reset-data` → 204 (기록 전체 삭제, 배지 미달성으로 초기화. 프로필·세부 종류는 유지 — 웹 `handleDataReset`과 동일 범위)

- [ ] **Step 1: 실패하는 테스트 작성**

`server/src/test/java/com/watertracker/subtype/SubTypeApiTest.java`

```java
package com.watertracker.subtype;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class SubTypeApiTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("st@test.com");
    }

    private ResultActions replace(String category, String body) throws Exception {
        return mvc.perform(put("/api/v1/me/sub-types/" + category).header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content(body));
    }

    private ResultActions getAll() throws Exception {
        return mvc.perform(get("/api/v1/me/sub-types").header("Authorization", bearer(user)));
    }

    @Test
    void 저장값이_없으면_웹과_같은_기본값을_준다() throws Exception {
        getAll()
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.coffee.length()").value(3))
                .andExpect(jsonPath("$.coffee[0].id").value("americano"))
                .andExpect(jsonPath("$.coffee[0].label").value("아메리카노"))
                .andExpect(jsonPath("$.coffee[0].isDefault").value(true))
                .andExpect(jsonPath("$.tea[2].id").value("kombucha"))
                .andExpect(jsonPath("$.drink[1].id").value("ade"))
                .andExpect(jsonPath("$.water").doesNotExist());
    }

    @Test
    void 목록을_교체하면_순서와_기본값_여부를_유지한다() throws Exception {
        replace("coffee", """
                {"items":[{"id":"custom-1","label":" 디카프 "},{"id":"americano","label":"아메리카노"}]}
                """)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2));

        getAll()
                .andExpect(jsonPath("$.coffee[0].id").value("custom-1"))
                .andExpect(jsonPath("$.coffee[0].label").value("디카프"))
                .andExpect(jsonPath("$.coffee[0].isDefault").value(false))
                .andExpect(jsonPath("$.coffee[1].isDefault").value(true))
                .andExpect(jsonPath("$.tea.length()").value(3));
    }

    @Test
    void 빈_목록으로_교체하면_기본값으로_돌아가지_않는다() throws Exception {
        replace("tea", "{\"items\":[]}").andExpect(status().isOk());

        getAll().andExpect(jsonPath("$.tea.length()").value(0));
    }

    @Test
    void 잘못된_입력은_400() throws Exception {
        replace("water", "{\"items\":[]}").andExpect(status().isBadRequest());
        replace("coffee", "{\"items\":[{\"id\":\"a\",\"label\":\"열세글자를넘는라벨입니다요\"}]}")
                .andExpect(status().isBadRequest());
        replace("coffee", "{\"items\":[{\"id\":\"a\",\"label\":\"가\"},{\"id\":\"a\",\"label\":\"나\"}]}")
                .andExpect(status().isBadRequest());
        replace("coffee", "{\"items\":[{\"id\":\"a\",\"label\":\"   \"}]}").andExpect(status().isBadRequest());
    }
}
```

`server/src/test/java/com/watertracker/drinklog/DataResetApiTest.java`

```java
package com.watertracker.drinklog;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class DataResetApiTest extends IntegrationTest {

    @Test
    void 기록을_지우고_배지를_미달성으로_되돌리며_다른_사용자는_건드리지_않는다() throws Exception {
        TestUser user = createVerifiedUser("reset@test.com");
        TestUser other = createVerifiedUser("keep@test.com");
        for (TestUser who : new TestUser[] {user, other}) {
            mvc.perform(post("/api/v1/drink-logs").header("Authorization", bearer(who))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"categoryId\":\"water\",\"amountMl\":2000}"))
                    .andExpect(status().isCreated());
        }

        mvc.perform(post("/api/v1/me/reset-data").header("Authorization", bearer(user)))
                .andExpect(status().isNoContent());

        assertThat(jdbc.queryForObject("select count(*) from drink_logs where user_id = ?", Integer.class, user.id()))
                .isZero();
        assertThat(jdbc.queryForObject(
                        "select count(*) from badges where user_id = ? and (achieved or achieved_at is not null)",
                        Integer.class, user.id()))
                .isZero();
        assertThat(jdbc.queryForObject("select count(*) from profiles where user_id = ?", Integer.class, user.id()))
                .isEqualTo(1);
        assertThat(jdbc.queryForObject("select count(*) from drink_logs where user_id = ?", Integer.class, other.id()))
                .isEqualTo(1);
        assertThat(jdbc.queryForObject("select count(*) from badges where user_id = ? and achieved", Integer.class,
                        other.id()))
                .isEqualTo(2);
    }
}
```

- [ ] **Step 2: 실패 확인**

Run: `./gradlew test --tests "com.watertracker.subtype.SubTypeApiTest" --tests "com.watertracker.drinklog.DataResetApiTest"`
Expected: FAIL — 컴파일 오류 (`cannot find symbol DefaultSubTypes`) 또는 404

- [ ] **Step 2.5: 저장소 메서드 추가**

`SubTypeRepository`에 추가 (import `org.springframework.data.jpa.repository.Modifying`, `Query`, `org.springframework.data.repository.query.Param`):

```java
    @Modifying
    @Query("delete from SubType s where s.userId = :userId and s.categoryId = :categoryId")
    int deleteCategory(@Param("userId") UUID userId, @Param("categoryId") String categoryId);
```

`DrinkLogRepository`에 추가 (import `org.springframework.data.jpa.repository.Modifying`):

```java
    @Modifying
    @Query("delete from DrinkLog d where d.userId = :userId")
    int deleteAllOfUser(@Param("userId") UUID userId);
```

`BadgeRepository`에 추가 (import `org.springframework.data.jpa.repository.Modifying`, `Query`, `org.springframework.data.repository.query.Param`):

```java
    @Modifying
    @Query("update Badge b set b.achieved = false, b.achievedAt = null where b.userId = :userId")
    int resetAllOfUser(@Param("userId") UUID userId);
```

- [ ] **Step 3: 세부 종류 구현**

`server/src/main/java/com/watertracker/subtype/SubTypeDtos.java`

```java
package com.watertracker.subtype;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

public final class SubTypeDtos {

    private SubTypeDtos() {
    }

    public record SubTypeItem(String id, String label, boolean isDefault) {
    }

    public record SubTypeInput(@NotBlank @Size(max = 40) String id, @NotBlank @Size(max = 12) String label) {
    }

    public record SubTypeReplaceRequest(@NotNull @Size(max = 20) List<@Valid SubTypeInput> items) {
    }
}
```

`server/src/main/java/com/watertracker/subtype/DefaultSubTypes.java`

```java
package com.watertracker.subtype;

import com.watertracker.subtype.SubTypeDtos.SubTypeItem;
import java.util.List;
import java.util.Map;

/** 웹 src/constants/subtypes.ts의 DEFAULT_SUBTYPES와 같은 값. */
public final class DefaultSubTypes {

    public static final List<String> CATEGORIES = List.of("coffee", "tea", "drink");

    private static final Map<String, List<SubTypeItem>> DEFAULTS = Map.of(
            "coffee", List.of(
                    new SubTypeItem("americano", "아메리카노", true),
                    new SubTypeItem("latte", "라떼", true),
                    new SubTypeItem("coldbrew", "콜드브루", true)),
            "tea", List.of(
                    new SubTypeItem("green", "녹차", true),
                    new SubTypeItem("black", "홍차", true),
                    new SubTypeItem("kombucha", "콤부차", true)),
            "drink", List.of(
                    new SubTypeItem("juice", "주스", true),
                    new SubTypeItem("ade", "에이드", true),
                    new SubTypeItem("smoothie", "스무디", true)));

    private DefaultSubTypes() {
    }

    public static List<SubTypeItem> of(String categoryId) {
        return DEFAULTS.getOrDefault(categoryId, List.of());
    }

    public static boolean isDefaultId(String categoryId, String subTypeId) {
        return of(categoryId).stream().anyMatch(item -> item.id().equals(subTypeId));
    }
}
```

`server/src/main/java/com/watertracker/subtype/SubTypeService.java`

```java
package com.watertracker.subtype;

import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.subtype.SubTypeDtos.SubTypeInput;
import com.watertracker.subtype.SubTypeDtos.SubTypeItem;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class SubTypeService {

    private final SubTypeRepository subTypes;
    private final SubTypeCustomizationRepository customizations;

    public SubTypeService(SubTypeRepository subTypes, SubTypeCustomizationRepository customizations) {
        this.subTypes = subTypes;
        this.customizations = customizations;
    }

    @Transactional(readOnly = true)
    public Map<String, List<SubTypeItem>> getAll(UUID userId) {
        Set<String> customized = customizations.findByUserId(userId).stream()
                .map(SubTypeCustomization::getCategoryId)
                .collect(Collectors.toSet());
        Map<String, List<SubType>> stored = subTypes.findByUserIdOrderBySortOrderAsc(userId).stream()
                .collect(Collectors.groupingBy(SubType::getCategoryId));

        Map<String, List<SubTypeItem>> result = new LinkedHashMap<>();
        for (String category : DefaultSubTypes.CATEGORIES) {
            result.put(category, customized.contains(category)
                    ? stored.getOrDefault(category, List.of()).stream().map(s -> toItem(category, s)).toList()
                    : DefaultSubTypes.of(category));
        }
        return result;
    }

    @Transactional
    public List<SubTypeItem> replace(UUID userId, String categoryId, List<SubTypeInput> items) {
        if (!DefaultSubTypes.CATEGORIES.contains(categoryId)) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        Set<String> ids = new HashSet<>();
        for (SubTypeInput item : items) {
            if (!ids.add(item.id().trim())) {
                throw new ApiException(ErrorCode.VALIDATION_ERROR);
            }
        }

        subTypes.deleteCategory(userId, categoryId);
        List<SubType> saved = subTypes.saveAll(IntStream.range(0, items.size())
                .mapToObj(i -> new SubType(userId, categoryId, items.get(i).id().trim(), items.get(i).label().trim(), i))
                .toList());
        if (!customizations.existsByUserIdAndCategoryId(userId, categoryId)) {
            customizations.save(new SubTypeCustomization(userId, categoryId));
        }
        return saved.stream().map(s -> toItem(categoryId, s)).toList();
    }

    private static SubTypeItem toItem(String categoryId, SubType s) {
        return new SubTypeItem(s.getSubTypeId(), s.getLabel(), DefaultSubTypes.isDefaultId(categoryId, s.getSubTypeId()));
    }
}
```

`server/src/main/java/com/watertracker/subtype/SubTypeController.java`

```java
package com.watertracker.subtype;

import com.watertracker.common.CurrentUser;
import com.watertracker.subtype.SubTypeDtos.SubTypeItem;
import com.watertracker.subtype.SubTypeDtos.SubTypeReplaceRequest;
import jakarta.validation.Valid;
import java.util.List;
import java.util.Map;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/me/sub-types")
public class SubTypeController {

    private final SubTypeService subTypeService;

    public SubTypeController(SubTypeService subTypeService) {
        this.subTypeService = subTypeService;
    }

    @GetMapping
    public Map<String, List<SubTypeItem>> getAll(@AuthenticationPrincipal Jwt jwt) {
        return subTypeService.getAll(CurrentUser.id(jwt));
    }

    @PutMapping("/{categoryId}")
    public List<SubTypeItem> replace(@AuthenticationPrincipal Jwt jwt, @PathVariable String categoryId,
            @Valid @RequestBody SubTypeReplaceRequest request) {
        return subTypeService.replace(CurrentUser.id(jwt), categoryId, request.items());
    }
}
```

`SubTypeItem`의 `isDefault` 컴포넌트는 Jackson이 `isDefault`로 직렬화한다 (레코드는 접근자 이름 그대로 사용). 테스트에서 `$.coffee[0].isDefault`가 없다고 실패하면 `default`로 나간 것이므로 레코드 컴포넌트에 `@com.fasterxml.jackson.annotation.JsonProperty("isDefault")`를 붙인다.

- [ ] **Step 4: 데이터 초기화 구현**

`server/src/main/java/com/watertracker/drinklog/DataResetService.java`

```java
package com.watertracker.drinklog;

import com.watertracker.badge.BadgeRepository;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class DataResetService {

    private final DrinkLogRepository drinkLogs;
    private final BadgeRepository badges;

    public DataResetService(DrinkLogRepository drinkLogs, BadgeRepository badges) {
        this.drinkLogs = drinkLogs;
        this.badges = badges;
    }

    @Transactional
    public void reset(UUID userId) {
        drinkLogs.deleteAllOfUser(userId);
        badges.resetAllOfUser(userId);
    }
}
```

`server/src/main/java/com/watertracker/drinklog/DataResetController.java`

```java
package com.watertracker.drinklog;

import com.watertracker.common.CurrentUser;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class DataResetController {

    private final DataResetService dataResetService;

    public DataResetController(DataResetService dataResetService) {
        this.dataResetService = dataResetService;
    }

    @PostMapping("/api/v1/me/reset-data")
    public ResponseEntity<Void> reset(@AuthenticationPrincipal Jwt jwt) {
        dataResetService.reset(CurrentUser.id(jwt));
        return ResponseEntity.noContent().build();
    }
}
```

- [ ] **Step 5: 통과 확인**

Run: `./gradlew test --tests "com.watertracker.subtype.SubTypeApiTest" --tests "com.watertracker.drinklog.DataResetApiTest"`
Expected: PASS (5건)

- [ ] **Step 6: 전체 회귀 확인 후 커밋**

Run: `./gradlew test` → PASS

```bash
git add server/src
git commit -m "feat(server): 세부 음료 종류·데이터 초기화 API 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 13: OpenAPI 문서·README·최종 검증

**Files:**
- Modify: `server/build.gradle.kts`
- Modify: `server/src/main/resources/application.yml`, `application-local.yml`
- Create: `server/README.md`

**Interfaces:**
- Produces: local 프로필에서만 `/swagger-ui.html`, `/v3/api-docs` 노출. 하위 프로젝트 2(앱)가 참조할 API 명세

- [ ] **Step 1: springdoc 의존성 추가**

Maven Central에서 `org.springdoc:springdoc-openapi-starter-webmvc-ui`의 최신 **3.x** 버전을 확인한다 (3.x가 Spring Boot 4 / Spring Framework 7 대응 라인. 계획 작성 시점에 정확한 최신 버전은 미확인). `server/build.gradle.kts`의 dependencies에 추가:

```kotlin
	implementation("org.springdoc:springdoc-openapi-starter-webmvc-ui:<확인한 3.x 최신 버전>")
```

`application.yml` 최상위에 추가 (기본 비활성):

```yaml
springdoc:
  api-docs:
    enabled: false
  swagger-ui:
    enabled: false
```

`application-local.yml`에 추가 (local에서만 활성):

```yaml
springdoc:
  api-docs:
    enabled: true
  swagger-ui:
    enabled: true
```

- [ ] **Step 2: 로컬 실행으로 명세 확인**

```bash
docker compose -f server/docker-compose.yml up -d
```

```bash
cd server && ./gradlew bootRun
```

확인:
- `http://localhost:8080/swagger-ui.html` 열림, `/api/v1/auth/*`, `/api/v1/me/*`, `/api/v1/drink-logs` 엔드포인트 표시
- 가입 요청 후 `http://localhost:8025` (Mailpit)에 인증 메일 수신, 링크 클릭 시 "인증이 완료되었습니다" 페이지

springdoc 버전이 Boot 4.1.1과 맞지 않아 기동이 실패하면: 의존성을 제거하고 README에 "OpenAPI 미적용(호환 버전 대기)"로 기록한 뒤 Step 3으로 진행한다. API 명세는 각 컨트롤러와 이 계획 문서로 대체한다.

- [ ] **Step 3: README 작성**

`server/README.md`

````markdown
# water-tracker 서버 (Spring Boot)

Flutter 앱용 REST API. 설계: `docs/superpowers/specs/2026-10-06-spring-server-design.md`

## 필요 도구

- JDK 21
- Docker Desktop (로컬 DB·메일, 통합 테스트)

## 로컬 실행

```bash
docker compose -f server/docker-compose.yml up -d
cd server
./gradlew bootRun
```

- API: `http://localhost:8080/api/v1`
- Swagger UI: `http://localhost:8080/swagger-ui.html` (local 프로필 전용)
- 수신 메일 확인(Mailpit): `http://localhost:8025`
- Android 에뮬레이터에서 접근: `http://10.0.2.2:8080`

## 테스트

```bash
cd server
./gradlew test
```

통합 테스트는 Testcontainers로 PostgreSQL을 띄우므로 Docker가 실행 중이어야 한다.

## 환경변수 (운영: `SPRING_PROFILES_ACTIVE=prod`)

| 키 | 설명 |
|---|---|
| `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` | PostgreSQL 접속 정보 |
| `JWT_SECRET` | base64 인코딩된 32바이트 이상 임의 값. 생성: `openssl rand -base64 48` |
| `PUBLIC_BASE_URL` | 인증 메일 링크의 서버 주소 (예: `https://api.example.com`) |
| `MAIL_FROM` | 발신 주소 |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` | SMTP 계정 |
| `GOOGLE_CLIENT_IDS` | 허용할 Google OAuth 클라이언트 ID 목록 (쉼표 구분, Android·iOS·웹 클라이언트) |
| `KAKAO_APP_ID` | Kakao Developers 앱 ID (숫자) |

값은 저장소에 커밋하지 않는다. 키 목록은 `.env.example` 참고.

## 외부 콘솔 설정

### Google

1. Google Cloud Console → API 및 서비스 → 사용자 인증 정보 → OAuth 클라이언트 ID 생성
2. Android 클라이언트: 패키지명 + 디버그/릴리스 키스토어 SHA-1
3. iOS 클라이언트: 번들 ID (2차 iOS 배포 때)
4. 웹 애플리케이션 클라이언트: 앱의 `serverClientId`로 사용 → ID 토큰의 `aud`가 이 값이 된다
5. 사용하는 클라이언트 ID를 `GOOGLE_CLIENT_IDS`에 쉼표로 등록

### Kakao

1. Kakao Developers → 내 애플리케이션 → 앱 추가
2. 앱 키의 네이티브 앱 키는 Flutter 앱에서 사용, 앱 ID는 `KAKAO_APP_ID`에 등록
3. 플랫폼 → Android: 패키지명 + 키 해시 등록
4. 카카오 로그인 활성화, 동의 항목에 닉네임 설정 (이메일은 비즈 앱 전환 필요 — 없어도 로그인 가능)

## 수동 확인 체크리스트 (외부 연동은 자동 테스트에서 가짜 구현 사용)

- [ ] 실제 SMTP로 인증 메일 수신, 링크 클릭 시 인증 완료
- [ ] 실제 Google ID 토큰으로 `POST /api/v1/auth/social/google` 성공
- [ ] 다른 클라이언트 ID로 발급된 Google 토큰은 401 `INVALID_SOCIAL_TOKEN`
- [ ] 실제 Kakao 액세스 토큰으로 `POST /api/v1/auth/social/kakao` 성공
- [ ] 다른 Kakao 앱의 토큰은 401 `INVALID_SOCIAL_TOKEN`

## API 요약

| 메서드 | 경로 | 인증 |
|---|---|---|
| POST | `/api/v1/auth/signup` | - |
| GET | `/api/v1/auth/verify?token=` | - |
| POST | `/api/v1/auth/resend-verification` | - |
| POST | `/api/v1/auth/login` | - |
| POST | `/api/v1/auth/refresh` | - |
| POST | `/api/v1/auth/logout` | - |
| POST | `/api/v1/auth/social/google` | - |
| POST | `/api/v1/auth/social/kakao` | - |
| GET/PATCH | `/api/v1/me/profile` | Bearer |
| GET | `/api/v1/me/summary?date=` | Bearer |
| GET | `/api/v1/me/badges` | Bearer |
| GET | `/api/v1/me/sub-types` | Bearer |
| PUT | `/api/v1/me/sub-types/{categoryId}` | Bearer |
| POST | `/api/v1/me/reset-data` | Bearer |
| GET | `/api/v1/drink-logs?date=` 또는 `?from=&to=` | Bearer |
| POST | `/api/v1/drink-logs` | Bearer |
| PATCH/DELETE | `/api/v1/drink-logs/{id}` | Bearer |

오류 응답: `{ "code": "...", "message": "...", "fieldErrors": {...} | null }`. 코드 목록은 `common/ErrorCode.java`.
````

- [ ] **Step 4: 최종 전체 테스트**

Run: `./gradlew clean test`
Expected: BUILD SUCCESSFUL, 실패 0건

- [ ] **Step 5: 커밋**

```bash
git add server
git commit -m "docs(server): OpenAPI 설정과 서버 README 추가

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

## 스펙 대비 확인 (self-review 결과)

| 스펙 항목 | 구현 Task |
|---|---|
| 5장 스키마 (신규 4 + 계승 4 + sub_types) | Task 3 (+ `sub_type_customizations` 추가) |
| 6장 인증 API 8종 | Task 5 (signup·verify·resend), 6 (login·refresh·logout), 7 (social 2종) |
| 6장 리소스 API | Task 9 (profile), 10 (summary·badges), 11 (drink-logs), 12 (sub-types·reset-data) |
| 7장 규칙 | Task 2 (환산·목표·streak·KST), 9 (닉네임·목표 재계산), 10 (effective 기준 달성·배지), 12 (라벨) |
| 8장 보안 | Task 4 (JWT·통제), 5 (BCrypt·인증 토큰 해시·1분 재발송), 6 (회전·재사용 감지), 7 (aud·app_id 검증, 자동 병합 금지), 8 (요청 제한), prod `forward-headers-strategy` (Task 1) |
| 9장 오류 코드 | Task 4 (`ErrorCode` 전체 + `INVALID_SOCIAL_TOKEN` 추가) |
| 10장 테스트 | 각 Task의 단위·통합 테스트, 외부 연동 수동 체크리스트 (Task 13 README) |
| 11장 로컬 환경 | Task 1 (docker-compose, 프로필), Task 13 (README, Swagger) |

## 확인 필요 (불확실)

- springdoc-openapi 3.x의 Spring Boot 4.1.1 호환 버전 번호 — Task 13 Step 1에서 확인
- Spring Boot 4(Jackson 3)에서 레코드 `isDefault` 컴포넌트 직렬화 이름 — Task 12 Step 3에 대응 방법 기재
- `BigDecimal` 응답의 `60` vs `60.0` 표현 — Task 9 Step 4에 대응 방법 기재
- Nimbus 만료 메시지 문자열(`expired`) — Task 4 Step 5에 대응 방법 기재
