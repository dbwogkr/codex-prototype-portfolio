# Finance Tools

> **로컬 업무 자동화 소스 · Work in progress**

PDF 표 추출, Excel 자동화, 공개 시세 조회용 로컬 도구 모음. Codex를 활용한 개발·실험 결과를 정리한 소스 스냅샷입니다.

## 기술 구성

Python · PowerShell · xlwings · OpenBB

## 실행과 확인

Python 스크립트별 실행 방법은 기존 README를 참고하세요. PDF 변환은 `pdf_to_excel.py`, Excel 예제는 `excel_demo.py`, 공개 시세 예제는 `openbb_quote.py`입니다. `requirements.txt`에 의존성이 있습니다.

## 구현 범위와 제한

ERPNext의 기존 구성·관리자 암호와 실제 PDF·스프레드시트·조회 결과를 제외했습니다. ERP 메뉴는 별도 구성이 필요합니다. 설치 스크립트는 의존성을 설치하거나 OS 기능 변경을 요청할 수 있으므로 내용을 확인한 뒤 필요한 부분만 실행하세요.

원래의 README·사용 안내에 적힌 과거 검증 기록과 이번 공개용 검증 결과는 구분합니다. 최신 공개본 점검 범위는 [전체 검증 기록](../../VERIFICATION.md)을 확인하세요.
