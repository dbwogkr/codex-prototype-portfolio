# 에그 다이브 (Egg Dive)

> **모의 엔진 테스트 검증 · 그림 업로드와 스튜디오 실기 확인 전**

타이밍을 맞춰 알을 내리치고, 땅속 7개 층을 뚫고 내려가 펫을 부화시키는 로블록스 게임. AI 코딩 도구를 활용한 개발 결과를 정리한 소스입니다.

![장면 모음](preview/scenes.jpg)

위 그림은 게임이 배치한 모형과 화면을 별도 도구로 그린 미리보기이며, 로블록스 실행 화면이 아닙니다. 회색 인형 자리에는 실제로 접속한 사람의 로블록스 아바타가 나옵니다.

## 기술 구성

Luau · Rojo · Lune · ProfileStore · Blender(Python 모델링)

## 구현 범위

- 7개 층, 펫 35종(변형 5단계, 크기 5단계), 내리치기 컷신 7종, 꼬리빛 7종, 모루 7종, 보물 7종
- 만화책 네 컷이 3D로 이어지는 오프닝, 새 층 돌파, 희귀도별 부화, 보물, 결말 컷신과 7단계 튜토리얼
- 코드로 만든 3D 모형 128개와 그림 267개(이 중 아이콘과 상점 카드, 1~3층 펫 그림 48개는 ChatGPT로 생성), 그림이 없을 때 쓰는 기본 도형
- 눈을 곱하는 주사위, 그림자 룰렛 부화, 펫을 들고 와서 놓기, 장면에서 나가 부화 기다리기, 날씨 3종, 출근 도장, 전체 순위표 3개
- 보상·확률·구매를 서버에서 결정하고, 요청 값과 횟수를 검사
- 유료 상품과 거래는 포함하지 않음

## 실행과 확인

[README](README.md)를 따라 `EggDive.rbxl`을 로블록스 스튜디오에서 엽니다. 자동 시험은 로블록스 공식 API 목록과 대조하는 모의 엔진에서 실행했습니다. 실제 엔진의 조명·소리·성능과 다중 접속은 확인하지 않았습니다.

## 출처

- 진행 방식, 화면 배치, 카메라 구도는 로블록스 게임 *Crazy Egg Smash*(제작: and Collect Balloon Pets)를 참고했습니다. 코드, 이름, 펫, 모형, 그림, 이야기, 층 구성, 문구는 새로 만들었으며 원작의 파일은 사용하지 않았습니다.
- 저장: [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) (MAD STUDIO, Apache License 2.0). npm 패키지 `@rbxts/profile-store` 1.0.3에 든 파일을 수정 없이 사용했습니다. [라이선스](licenses/ProfileStore-LICENSE.txt)
- 음악과 효과음: 로블록스 Creator Store의 APM Music, Pro Sound Effects 음원을 번호로 불러옵니다. 음원 파일은 이 저장소에 없으며 로블록스 안에서만 사용할 수 있습니다.
- 글꼴: [Black Han Sans](https://fonts.google.com/specimen/Black+Han+Sans) (SIL Open Font License 1.1). 글자 그림을 만드는 데 사용했습니다.
