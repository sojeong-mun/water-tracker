# 운영 배포 (Oracle Cloud VM)

설계: `docs/superpowers/specs/2026-10-07-deploy-design.md`

구성: `caddy`(HTTPS, `/api/*`만 프록시) + `server`(VM에서 빌드) + `postgres` / 호스트 cron(백업 04:00, DuckDNS 갱신)

> 아래 Oracle·DuckDNS·Google 화면 이름은 서비스 개편으로 바뀔 수 있다. 메뉴가 다르면 같은 기능의 항목을 찾는다.

## 1. 사전 준비 (PC, 사용자 직접)

1. **SSH 키** (Git Bash): `ssh-keygen -t ed25519 -f ~/.ssh/oracle_water_tracker -C water-tracker`
   - 개인 키 `~/.ssh/oracle_water_tracker`는 PC에만 둔다. 공개 키(`.pub`)를 VM 생성 때 붙여 넣는다
2. **Oracle Cloud 가입**: 카드 인증, 홈 리전 선택(나중에 못 바꿈. 서울 `ap-seoul-1` 또는 춘천 `ap-chuncheon-1`. 가입 화면에 없으면 도쿄 `ap-tokyo-1`(Japan East) — 2026-10-12 실제 선택. 서버·VM 시간대는 `Asia/Seoul` 고정이라 리전과 무관)
3. **VM 생성**: Compute → Instances → Create instance
   - Image: Canonical Ubuntu (최신 LTS), Shape: Ampere(ARM) `VM.Standard.A1.Flex` — 무료 한도 안에서 OCPU 1~2, 메모리 6~12GB (가입 시점 무료 한도를 화면에서 확인)
   - SSH keys: 1번의 `.pub` 내용 붙여 넣기
   - 재고 부족(Out of capacity)이면 시간대를 바꿔 다시 시도
4. **공인 IP 고정**: 인스턴스 → Attached VNICs → IPv4 Addresses → 공인 IP를 Reserved로 변경 (무료 등급에서 불가하면 5-4의 DuckDNS cron 사용)
5. **VCN 보안 목록**: Networking → Virtual Cloud Networks → (VM의 VCN) → Security Lists → Default → Ingress Rules에 추가
   - Source `0.0.0.0/0`, TCP, Destination Port `80`
   - Source `0.0.0.0/0`, TCP, Destination Port `443`
6. **DuckDNS**: https://www.duckdns.org 로그인 → 하위 도메인 생성 → current ip에 VM 공인 IP 입력 → 화면의 token 보관
7. **Gmail 앱 비밀번호**: Google 계정 → 보안 → 2단계 인증 켜기 → 앱 비밀번호 생성(16자). 필요하면 서비스 전용 Gmail 계정을 새로 만든다

## 2. VM 초기 설정 (VM에서 명령 복사 실행)

PC Git Bash: `ssh -i ~/.ssh/oracle_water_tracker ubuntu@<VM 공인 IP>`

```bash
sudo timedatectl set-timezone Asia/Seoul
sudo systemctl restart cron
sudo apt-get update
sudo apt-get install -y ca-certificates curl git rclone unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades   # Yes 선택
```

VM 방화벽(80·443) 확인:

```bash
sudo iptables -L INPUT --line-numbers -n
```

`REJECT` 규칙이 있으면 그 줄 번호(N) 앞에 허용 규칙을 넣고 저장한다:

```bash
sudo iptables -I INPUT N -m state --state NEW -p tcp --dport 80 -j ACCEPT
sudo iptables -I INPUT N -m state --state NEW -p tcp --dport 443 -j ACCEPT
sudo netfilter-persistent save
```

배포 후에도 80·443 접속이 안 되면 `sudo iptables -L FORWARD -n` 도 확인한다 (Docker 게시 포트는 FORWARD 체인을 지난다).

```bash
# Docker 공식 설치 스크립트
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker "$USER"
exit   # 다시 접속해야 docker 그룹이 적용된다
```

다시 접속 후 SSH 비밀번호 로그인이 꺼져 있는지 확인: `sudo sshd -T | grep -i passwordauthentication` → `no`

## 3. 저장소 받기 (배포 키, 읽기 전용)

```bash
ssh-keygen -t ed25519 -f ~/.ssh/water_tracker_deploy -N "" -C vm-deploy
cat ~/.ssh/water_tracker_deploy.pub
```

GitHub 저장소 → Settings → Deploy keys → Add deploy key: 위 공개 키 붙여 넣기, **Allow write access 체크 안 함**

```bash
cat >> ~/.ssh/config <<'EOF'
Host github.com
  IdentityFile ~/.ssh/water_tracker_deploy
  IdentitiesOnly yes
EOF
chmod 600 ~/.ssh/config
git clone git@github.com:SoJeongMun/water-tracker.git ~/water-tracker
```

## 4. 환경변수

```bash
cd ~/water-tracker/deploy
cp .env.example .env
chmod 600 .env
openssl rand -hex 24          # → POSTGRES_PASSWORD
openssl rand -base64 48       # → JWT_SECRET (한 줄로)
nano .env
```

| 키 | 값 |
|---|---|
| `DOMAIN` | `<이름>.duckdns.org` |
| `DUCKDNS_TOKEN` | DuckDNS token |
| `POSTGRES_PASSWORD`, `JWT_SECRET` | 위 명령 출력 |
| `MAIL_FROM`, `SMTP_USERNAME` | Gmail 주소 |
| `SMTP_PASSWORD` | Gmail 앱 비밀번호(공백 제거) |
| `GOOGLE_CLIENT_IDS`, `KAKAO_APP_ID` | 소셜 로그인을 쓸 때만 (안 쓰면 빈 값 / `0`) |

`.env` 사본을 비밀번호 관리자에 보관해 두면 VM을 잃었을 때 이전이 쉽다.

## 5. 첫 배포와 예약 작업

### 5-1. Google Drive 백업 원격 (rclone crypt)

VM에는 브라우저가 없으므로 PC에서 인증 토큰을 만든다.

1. PC에 rclone 설치(https://rclone.org/downloads/) 후 Git Bash에서 `rclone authorize "drive"` → 브라우저 로그인 → 출력된 토큰 JSON 복사
2. VM에서 `rclone config`
   - `n` → 이름 `gdrive` → Storage `drive` → client_id·secret 빈 값 → scope `1`(전체) → 나머지 기본 → "Use web browser" 질문에 `n` → 1번 토큰 붙여 넣기 → Shared Drive `n`
   - `n` → 이름 `gdrive-crypt` → Storage `crypt` → remote `gdrive:water-tracker-crypt` → filename encryption `standard` → password·salt 모두 `g`(생성)로 만든다
3. **crypt password와 salt(password2)를 VM 밖(비밀번호 관리자 등)에 반드시 저장한다. 잃으면 Drive 백업을 복원할 수 없다.**
4. `chmod 600 ~/.config/rclone/rclone.conf`
5. 확인: `rclone mkdir gdrive-crypt:water-tracker-backups && rclone lsd gdrive-crypt:`

### 5-2. 첫 배포

```bash
cd ~/water-tracker
bash deploy/scripts/deploy.sh
```

PC에서 확인:

```bash
curl -s -o /dev/null -w "%{http_code}\n" -X POST https://<이름>.duckdns.org/api/v1/auth/login -H "Content-Type: application/json" -d '{"email":"nobody@example.com","password":"wrong-password"}'   # 401
curl -s -o /dev/null -w "%{http_code}\n" https://<이름>.duckdns.org/actuator/health   # 404
```

인증서 발급 실패(Caddy 로그 `docker compose -f deploy/docker-compose.yml logs caddy`에 timeout·connection refused)면 1장 5번 보안 목록, 2장 iptables, DuckDNS IP를 확인한다.

### 5-3. 백업 cron

```bash
mkdir -p ~/backups && chmod 700 ~/backups
bash ~/water-tracker/deploy/scripts/backup.sh   # 수동 1회 확인 (마지막 줄 BACKUP_FILE=...)
crontab -e
```

```
0 4 * * * /usr/bin/env bash /home/ubuntu/water-tracker/deploy/scripts/backup.sh >> /home/ubuntu/backups/backup.log 2>&1
```

### 5-4. DuckDNS cron (공인 IP를 Reserved로 못 바꾼 경우만)

```
*/5 * * * * /usr/bin/env bash /home/ubuntu/water-tracker/deploy/scripts/duckdns-update.sh >> /home/ubuntu/backups/duckdns.log 2>&1
```

## 6. 운영 명령

| 작업 | 명령 (`~/water-tracker`에서) |
|---|---|
| 업데이트 배포 | `bash deploy/scripts/deploy.sh` |
| 업로드 실패로 배포가 멈출 때 | `SKIP_UPLOAD=1 bash deploy/scripts/deploy.sh` (로컬 배포 직전 백업은 남는다) |
| 상태 | `docker compose -f deploy/docker-compose.yml ps` |
| 서버 로그 | `docker compose -f deploy/docker-compose.yml logs --tail 200 server` |
| 재시작 | `docker compose -f deploy/docker-compose.yml restart server` |
| 수동 백업 | `bash deploy/scripts/backup.sh manual` |
| 백업 로그 | `tail -n 50 ~/backups/backup.log` |

## 7. 복구

- VM 로컬 백업으로: `bash deploy/scripts/restore.sh ~/backups/<파일>.dump`
- Drive 백업으로:
  ```bash
  rclone ls gdrive-crypt:water-tracker-backups
  rclone copy gdrive-crypt:water-tracker-backups/<파일>.dump ~/restore/
  bash deploy/scripts/restore.sh ~/restore/<파일>.dump
  ```
- 복원은 먼저 현재 상태를 `*-prerestore.dump`로 남긴다. 되돌리려면 그 파일로 다시 복원한다
- 복원이 실패하면 DB는 그대로 유지되고, 서버를 다시 시작한 뒤 복원 전 백업 경로를 출력한다

### 코드 되돌리기

```bash
git log --oneline -5
git checkout <이전 커밋>
```

배포에 Flyway 마이그레이션(`server/src/main/resources/db/migration/V*.sql` 추가)이 있었다면, 이전 코드를 띄우기 전에 배포 직전 백업으로 DB를 되돌린다. 복원 후 서버를 새 코드로 다시 띄우면 마이그레이션이 다시 적용되므로 `NO_START=1`로 서버를 멈춘 채 복원한다:

```bash
NO_START=1 bash deploy/scripts/restore.sh ~/backups/<파일>-predeploy.dump
```

복원이 실패하면(종료 코드 1) 다음 단계(deploy.sh)로 넘어가지 않는다. DB는 새 스키마 그대로이므로, 원인을 해결한 뒤 복원부터 다시 한다.

그다음(마이그레이션이 없었다면 바로) 이전 코드를 배포한다:

```bash
SKIP_PULL=1 bash deploy/scripts/deploy.sh
```

정상화 후 `git checkout main`.

## 8. 새 VM으로 이전

1. 1·2·3·4장으로 새 VM 준비 (`.env`: `POSTGRES_PASSWORD`는 새로 생성해도 된다(`--no-owner` 복원). `JWT_SECRET`을 새로 만들면 기존 로그인이 풀려 사용자가 다시 로그인해야 한다. Gmail 앱 비밀번호·DuckDNS 토큰은 각 서비스에서 다시 확인한다)
2. 5-1 rclone 설정 — crypt는 **기존 password·salt를 그대로 입력**(`y`로 직접 입력)
3. `bash deploy/scripts/deploy.sh` (빈 DB로 기동)
4. 7장 Drive 백업 복원
5. DuckDNS IP를 새 VM IP로 변경 → 5장 cron 등록

## 9. 점검 항목

| 주기 | 항목 |
|---|---|
| 주 1회 | `tail ~/backups/backup.log`에 최근 7일 "원격 업로드 완료", `rclone ls gdrive-crypt:water-tracker-backups`에 최근 파일 |
| 분기 1회 | Drive 백업 하나를 받아 복원 시험 (운영에서 할 때는 직후 `*-prerestore.dump`로 원복) |
| 수시 | `df -h`(디스크), `docker system df`(이미지 누적 시 `docker image prune -f`) |

## 10. 배포 완료 체크리스트

실기기용 release APK 빌드는 `app/README.md`의 "release 빌드 (지인 배포)" 절을 따른다 (`API_BASE_URL=https://<이름>.duckdns.org`).

- [ ] `https://<이름>.duckdns.org` 인증서 정상(브라우저 경고 없음)
- [ ] `/actuator/health` 외부 404
- [ ] 실제 Gmail로 인증 메일 수신, 링크로 인증 완료
- [ ] 실기기 release APK: 가입·로그인 → 기록·리포트·내 정보 동작
- [ ] 요청 제한이 실제 클라이언트 IP 기준: PC에서 아래 명령으로 resend-verification 429를 받은 직후, 휴대폰(Wi-Fi 끄고 모바일 데이터)으로 앱의 인증 대기 화면에서 "재전송"을 눌러 성공 안내가 나오는지 확인 (같은 IP로 묶였다면 휴대폰도 429)
  ```bash
  for i in 1 2 3 4 5 6; do curl -s -o /dev/null -w "%{http_code}\n" -X POST https://<이름>.duckdns.org/api/v1/auth/resend-verification -H "Content-Type: application/json" -d '{"email":"nobody@example.com"}'; done   # 마지막이 429
  ```
- [ ] 다음 날 백업 파일이 VM과 Drive(암호화)에 모두 존재
- [ ] Drive 백업으로 복원 시험 1회 성공
- [ ] VM 재부팅(`sudo reboot`) 후 세 컨테이너 자동 기동
- [ ] 작은 변경 `main` 병합 → `deploy.sh`로 반영, `*-predeploy.dump` 생성

## 11. PC 리허설 (저장소 변경 검증, Git Bash)

```bash
bash deploy/scripts/rehearse.sh      # compose·Caddy·백업·복원 (ALL PASS)
bash deploy/scripts/test-duckdns.sh  # DuckDNS 스크립트 (ALL PASS)
```
