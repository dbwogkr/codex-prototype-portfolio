# Bubble Arena

> **게임 엔진 테스트 검증 · Work in progress**

물풍선 대전 규칙, 연습 봇과 소규모 멀티플레이를 구현한 웹게임. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

React · TypeScript · Vinext · Cloudflare D1

## 실행과 확인

Node.js 24 권장. `npm ci --ignore-scripts` 후 `npm run dev`. 로비·계정·멀티플레이에는 Sites 인증 및 D1 설정이 필요합니다. 독립 규칙 검증: `node scripts/test-game.mjs`.

## 구현 범위와 제한

소규모 캐주얼 대전용 실험입니다. 실제 사용자 로그인, 멀티플레이 부하와 모바일 기기 검증은 이번 공개 작업의 범위에 포함하지 않습니다. 그래픽과 구현 출처는 기존 README와 라이선스를 확인하세요.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
