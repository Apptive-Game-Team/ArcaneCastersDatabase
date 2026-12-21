# ArcaneCasters Database

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=flat-square&logo=postgresql&logoColor=white) ![Flyway](https://img.shields.io/badge/Flyway-CC0200?style=flat-square&logo=flyway&logoColor=white) ![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-2088FF?style=flat-square&logo=githubactions&logoColor=white)

**ArcaneCasters**의 로비·게임·관리 서버가 공유하는 PostgreSQL 스키마와 게임 데이터

[전체 프로젝트](https://github.com/Apptive-Game-Team/ArcaneCasters) · [게임 플레이](https://theevilent.itch.io/arcane-casters) · [아키텍처](#시스템-아키텍처) · [마이그레이션](#마이그레이션) · [검증](#검증) · [데이터 규칙](#데이터-규칙)

<a id="ownership"></a>

## 시스템 아키텍처

![Flyway가 변경하는 공용 게임 DB와 로비·게임·관리 서버의 연결](docs/architecture/database-system.svg)

- **로비 서버** — 덱과 성장 진행도 관리
- **게임 서버** — 전투 설정 조회와 경기 기록 저장
- **관리 서버** — 게임 콘텐츠 수정과 캐시 무효화 요청
- **계정 서버** — [별도 DB와 마이그레이션 관리](https://github.com/Apptive-Game-Team/AccountServer)

<a id="migration-rules"></a>
<a id="layout"></a>

## 마이그레이션

1. [migration/](migration)에 `V<번호>_<YYYYMMDD>__<설명>.sql` 추가
2. 기존 데이터와 중복 여부 확인 후 [정적 검사](#검증) 실행
3. 새 스키마가 필요한 서버보다 DB 먼저 배포

적용한 파일은 그대로 두고 수정 사항은 새 버전으로 추가합니다. [마이그레이션 규칙](docs/database-guide.md#migration-rules) · [수동 SQL](scripts/manual) · [이전 SQL](archive)

<a id="validation"></a>

## 검증

```bash
bash scripts/ci/validate-migrations.sh origin/dev
```

- **로컬** — 파일명, 버전 중복과 순서, 기존 파일 변경, 카운터 태그 누락 검사
- **[CI](docs/database-guide.md#validation)** — 개발 DB에 적용된 마이그레이션의 체크섬 비교

<a id="성장-보상-지급표"></a>
<a id="counter-tags"></a>
<a id="bot-identity-contract"></a>

## 데이터 규칙

- [성장 보상 지급표](docs/database-guide.md#성장-보상-지급표) — 진영별 시작 카드와 레벨별 보상
- [카운터 태그](docs/database-guide.md#counter-tags) — 봇의 마법 선택에 쓰는 오브젝트별 상성
- [봇 계정](docs/database-guide.md#bot-identity-contract) — 사용자 ID, 덱 소유권, 튜토리얼 상대 지정

---

**ArcaneCasters** · [Overview](https://github.com/Apptive-Game-Team/ArcaneCasters) · [Client](https://github.com/Apptive-Game-Team/ArcaneCastersClient) · [Game](https://github.com/Apptive-Game-Team/ArcaneCastersGameRust) · [Lobby](https://github.com/Apptive-Game-Team/ArcaneCastersLobby) · [Account](https://github.com/Apptive-Game-Team/AccountServer) · [Admin](https://github.com/Apptive-Game-Team/ArcaneCastersAdmin) · [Website](https://github.com/Apptive-Game-Team/theevilent) · **Database**
