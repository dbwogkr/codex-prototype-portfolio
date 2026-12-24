# 모형 제작 코드

블렌더의 파이썬 모듈(`bpy` 5.3)로 모형과 그림을 만듭니다.

```bash
python icons.py <저장 폴더> hammer boss dragon
```

```bash
python scenes.py town <저장 폴더>
```

게임에 넣을 파일을 만드는 순서입니다.

```bash
python export.py upload
```

```bash
python pack.py <아이콘 폴더> <글자 폴더> <만화 컷 폴더> upload
```

```bash
python upload.py upload <로블록스 사용자 번호>
```

- `export.py`: 모형 묶음 4개(.glb), 색표 5장, `ArtData.luau`
- `ui.js`, `ui.html`, `letters.json`: 글자와 버튼 그림
- `pack.py`: 그림 238개를 12장으로 모으고 `ArtSprites.luau` 작성
- `upload.py`: 로블록스에 올리고 `ArtIds.luau` 작성. API 키는 파일에 적지 않습니다.
- `remote.py`, `check.luau`: 올린 모형을 로블록스 서버에서 검사
- `lib.py`: 도형, 외곽선, 색, 카메라
- `cast.py`: 꼬 사장, 펫, 조각 알
- `props.py`: 도구, 아이콘, 마을 건물
- `scenes.py`: 견본 장면
