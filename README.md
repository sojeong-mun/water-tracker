# Water Tracking App

일일 수분 섭취를 기록하고 추적하는 웹 애플리케이션.

## 시작하기

### 사전 요구사항

- Node.js v20 이상
- npm
- Supabase 프로젝트 (Auth + PostgreSQL)

### 설치 및 실행

```bash
# 의존성 설치
npm install

# 환경 변수 설정
cp .env.example .env
# .env 파일에 Supabase URL과 anon key 입력
# (Supabase 대시보드 > Project Settings > API 에서 확인)

# 개발 서버 실행
npm run dev
```

### 사용 가능한 스크립트

| 스크립트 | 설명 |
|----------|------|
| `npm run dev` | Vite 개발 서버 실행 (HMR 지원) |
| `npm run build` | TypeScript 컴파일 + 프로덕션 빌드 |
| `npm run preview` | 빌드 결과물 미리보기 |
| `npm run typecheck` | TypeScript 타입 검사 (`tsc --noEmit`) |
| `npm run lint` | ESLint 실행 |
| `npm run format` | Prettier 자동 포맷팅 |

---

## 프로젝트 구조

```
water-tracking/
├─ docs/                    # 기획안 등 참고 문서
│  └─ planning.md
├─ public/
├─ src/
│  ├─ types/index.ts        # 도메인 타입 정의
│  ├─ constants/
│  │  └─ categories.ts      # 음료 카테고리 + 수분 환산 계수
│  ├─ utils/
│  │  └─ calcEffectiveMl.ts # 실효 수분량 계산 순수 함수
│  ├─ services/             # Supabase API 호출 레이어
│  │  ├─ supabaseClient.ts  # Supabase 클라이언트 초기화
│  │  ├─ authService.ts     # 로그인/회원가입/로그아웃
│  │  ├─ drinkService.ts    # 음료 기록 CRUD
│  │  ├─ profileService.ts  # 사용자 프로필 관리
│  │  ├─ badgeService.ts    # 배지 조회/갱신
│  │  └─ notificationService.ts # 브라우저 알림
│  ├─ contexts/
│  │  └─ AuthContext.tsx    # 인증 상태 전역 관리
│  ├─ hooks/                # 커스텀 훅 (예정)
│  ├─ components/           # 공통 UI 컴포넌트 (예정)
│  ├─ pages/                # 라우트 단위 페이지
│  │  ├─ Home.tsx           # 오늘의 음료 기록 + 달성률
│  │  ├─ Report.tsx         # 일간/주간/월간 리포트
│  │  ├─ MyPage.tsx         # 프로필, 설정, 배지
│  │  └─ Login.tsx          # 로그인/회원가입
│  ├─ routes/
│  │  ├─ Router.tsx         # 라우터 설정
│  │  └─ ProtectedRoute.tsx # 인증 보호 라우트
│  ├─ styles/
│  │  └─ global.css         # 전역 CSS 변수 + 리셋
│  ├─ App.tsx               # 루트 컴포넌트
│  ├─ main.tsx              # 엔트리 포인트
│  └─ vite-env.d.ts         # Vite 환경 타입
├─ .env.example             # 환경 변수 템플릿
├─ eslint.config.js         # ESLint 설정
├─ .prettierrc              # Prettier 설정
├─ tsconfig.json            # TypeScript 루트 설정
├─ tsconfig.app.json        # 앱 TypeScript 설정 (strict: true)
├─ tsconfig.node.json       # Node 환경 TypeScript 설정
├─ vite.config.ts           # Vite 설정
└─ package.json
```

---

## 주요 설정 파일

### `tsconfig.app.json`
- `strict: true` — 엄격 타입 검사 활성화
- `target: ES2020`, `module: ESNext`
- `noUnusedLocals`, `noUnusedParameters` 활성화

### `eslint.config.js`
- Flat config 형식 (ESLint 9+)
- `typescript-eslint` recommended 규칙
- `react-hooks`, `react-refresh` 플러그인
- `eslint-config-prettier` 로 Prettier 충돌 방지
- `_` 접두사 매개변수는 미사용 허용 (`argsIgnorePattern: '^_'`)

### `.prettierrc`
- 세미콜론 사용, 싱글쿼트, trailing comma
- 2칸 들여쓰기, printWidth 100

### `vite.config.ts`
- `@vitejs/plugin-react` 사용
- 환경 변수는 `VITE_` 접두사 필요

---

## 주요 TypeScript 파일 안내

### 타입 (`src/types/index.ts`)

| 타입 | 설명 |
|------|------|
| `UserProfile` | 사용자 프로필 (체중, 목표, 알림 설정 등) |
| `DrinkLog` | 음료 섭취 기록 (카테고리, 원래량, 실효 수분량) |
| `Category` | 음료 카테고리 (이름, 환산 계수, 아이콘, 색상) |
| `Badge` | 배지 (조건 유형, 달성 여부) |
| `BadgeConditionType` | `'daily_goal' \| 'streak' \| 'total_days'` |

### 서비스 (`src/services/`)
모든 서비스는 함수 시그니처와 반환 타입이 정의된 **스텁 상태**이며, Supabase 연동 시 구현 필요.

| 파일 | 주요 함수 |
|------|----------|
| `authService.ts` | `getCurrentUser()`, `signIn()`, `signUp()`, `signOut()` |
| `drinkService.ts` | `addDrinkLog()`, `getDrinkLogsByDate()`, `deleteDrinkLog()`, `getDrinkLogsByDateRange()` |
| `profileService.ts` | `getProfile()`, `updateProfile()`, `calcDailyGoal()` |
| `badgeService.ts` | `getBadges()`, `checkAndUpdateBadges()` |
| `notificationService.ts` | `requestNotificationPermission()`, `scheduleNotification()`, `cancelNotifications()` |

### 상수 (`src/constants/categories.ts`)
6종 음료 카테고리와 수분 환산 계수가 `DEFAULT_CATEGORIES` 배열로 정의되어 있음.

### 유틸 (`src/utils/calcEffectiveMl.ts`)
`calcEffectiveMl(amountMl, factor)` — 섭취량과 계수를 곱하여 실효 수분량을 반환하는 순수 함수.

---

## 기술 스택

- **Frontend**: React 18 + TypeScript + Vite
- **Backend/DB**: Supabase (Auth + PostgreSQL)
- **라우팅**: React Router v7
- **상태관리**: React Context
- **코드 품질**: ESLint + Prettier + TypeScript strict mode
