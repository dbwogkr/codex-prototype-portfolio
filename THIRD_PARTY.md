# 외부 코드와 출처

AI 보조 개발 결과에도 프레임워크·스타터·오픈소스 코드가 포함됩니다. 외부 프로젝트의 전체 기능을 독자 개발 실적으로 제시하지 않습니다.

- React/Vinext 기반 프로젝트에는 Sites 스타터, shadcn 계열 UI 구성 요소와 npm 패키지를 사용했습니다. 각 package.json 및 vendor 라이선스를 확인하세요.
- Floorplan 3D 원본: https://github.com/wy51ai/floorplan-3d — 오프라인 번들링, 실행기와 한국어 안내를 추가했습니다. 원본 MIT 및 Three.js 라이선스를 보존했습니다.
- API Atlas의 디렉터리 출처와 이용 조건: [catalog-sources.txt](projects/api-atlas/public/catalog-sources.txt). 가격 자료는 과거 스냅샷이며 현재 조건은 제공자에게 확인해야 합니다.
- Video Toolkit은 auto-editor, WhisperX, Demucs, yt-dlp, FFmpeg를 연결하는 실행기입니다. 외부 도구와 모델은 포함하지 않습니다.
- Finance Tools는 Tabula, xlwings, OpenBB, ERPNext 연동을 실험한 소스입니다. 각 외부 프로그램의 원본 배포물과 개인 설정은 포함하지 않습니다.
- Local AI Launchers가 호출하는 외부 프로젝트는 [apps.json](projects/local-ai-launchers/apps.json)에 명시했습니다.
- HyperFrames 모션 예제는 HyperFrames와 GSAP를 사용합니다.
- Gradle wrapper JAR은 빌드 도구이며 두 Java 프로젝트에 포함돼 있습니다. 기존 Gradle 안내 및 적용 라이선스를 따릅니다.

하위 폴더의 기존 LICENSE·NOTICE·저작권 표시는 유지합니다. 저장소 전체에 새로운 단일 라이선스를 일괄 부여하지 않았습니다.
