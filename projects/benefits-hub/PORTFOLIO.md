# 혜택모아

> **호스팅 연동형 개발본 · Work in progress**

혜택 목록, 북마크, 메시지 붙여넣기 초안을 관리하는 한국어 웹 보드. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

React · TypeScript · Vinext · Cloudflare D1

## 실행과 확인

Node.js 24 권장. `npm ci --ignore-scripts`, `npm run dev`. 서버 저장과 인증에는 Sites/Vinext 및 Cloudflare D1 설정이 별도로 필요합니다.

## 구현 범위와 제한

카카오톡 자동 수집이나 안드로이드 알림 연동은 미구현입니다. 수동 등록·메시지 붙여넣기와 가상 예시 목록을 중심으로 만든 프로토타입입니다. 기존 비공개 사이트의 연결 정보는 포함하지 않습니다.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
