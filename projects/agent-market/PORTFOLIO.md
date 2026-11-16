# Agent Market

> **로컬 거래 시뮬레이션 · Work in progress**

판매·구매 조건에 따라 협상하고 양측 승인으로 거래를 진행하는 로컬 마켓 데모. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

Next.js · React · TypeScript · Prisma · SQLite

## 실행과 확인

Node.js 24 권장. `npm ci --ignore-scripts` 후 `.env.example`을 `.env`로 복사하고 `npm run setup`, `npm run dev`를 실행합니다. 설치 환경에 맞는 Prisma 엔진이 필요합니다.

## 구현 범위와 제한

데이터베이스는 비어 있는 상태에서 시작합니다. 기본 결제 모드는 OFF입니다. 실제 결제·상용 거래·외부 계정은 이 포트폴리오에서 검증하지 않았습니다. 외부 접속 실행기에 필요한 바이너리는 포함하지 않습니다.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
