# Video Toolkit

> **외부 도구 연동 실행기 · Work in progress**

자동 컷편집, 자막, 음원 분리와 다운로드 도구를 연결한 데스크톱 실행기. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

Python · Tkinter · FFmpeg

## 실행과 확인

`app.py`는 Tkinter UI, `worker.py`는 개별 도구 실행 담당입니다. 원래 개발 환경의 `runtime/ai`, FFmpeg, WhisperX, Demucs, auto-editor, yt-dlp 구성이 필요하며 [사용법](사용법.md)을 참고하세요.

## 구현 범위와 제한

외부 프로그램 자체를 개발한 프로젝트가 아니라, 여러 도구를 연결한 실행기입니다. 실행 파일·모델·설치 런타임·입력 영상·결과 영상을 포함하지 않습니다. 바로 실행 가능한 배포 패키지가 아닌 소스 스냅샷입니다.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
