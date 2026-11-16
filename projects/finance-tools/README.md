# 내 PC 금융 도구 실행 안내

`START.cmd`를 더블클릭하면 실행 메뉴가 열립니다. 폴더 전체를 유지해 주세요.

현재 남은 단계는 **Windows 재부팅 → Docker Desktop 실행 → 5번 ERPNext 시작**입니다. 상세 검증 결과는 `INSTALL-STATUS.md`를 확인하세요.

| 메뉴 | 기능 | 실행 방식 |
|---|---|---|
| 1 | Tabula PDF 표 추출 | 브라우저에서 http://127.0.0.1:8081 접속 |
| 2 | PDF를 CSV와 Excel로 변환 | PDF 파일 경로 입력, `converted`에 새 결과 저장 |
| 3 | xlwings Excel 자동화 예제 | 실제 Excel로 표 작성·수식 계산, `generated`에 저장 |
| 4 | OpenBB 금융 데이터 터미널 | Python 환경의 OpenBB CLI 실행 |
| 5 | ERPNext 시작 | Docker 컨테이너 실행 후 http://127.0.0.1:8080 접속 |
| 6 | ERPNext 중지 | 데이터를 보존하면서 컨테이너만 중지 |
| 7 | 환경 진단 | 설치 버전·Excel 연결·서버 상태 확인 |
| 8 | ERPNext 백업 | DB 및 파일 백업을 `backups` 폴더로 복사 |

## ERPNext 최초 실행

Docker Desktop 설치에 Windows 관리자 권한 승인 및 재부팅이 필요할 수 있습니다. 설치가 끝나지 않았으면 `INSTALL-ERP.cmd`를 관리자 권한으로 실행하세요. 재부팅 후 Docker Desktop을 열고 최초 설정을 마쳐 엔진이 Running 상태가 되면 `START.cmd`에서 5번을 선택합니다. 첫 실행은 이미지 다운로드와 사이트 생성 때문에 오래 걸릴 수 있습니다.

가상화 오류가 표시되면 작업 관리자 → 성능 → CPU에서 가상화 상태를 확인하세요. 비활성화라면 BIOS/UEFI에서 Intel VT-x 또는 AMD SVM을 활성화해야 합니다.

로그인 계정은 `Administrator`, 암호는 `erpnext/credentials.txt`에 있습니다. 초기 회사·국가·통화·회계연도 설정은 브라우저에서 본인 정보로 완료하세요. 생성된 Docker 볼륨에 데이터가 저장됩니다. `docker compose down -v`는 데이터를 삭제하므로 사용하지 마세요.

이 구성은 공식 `frappe_docker/pwd.yml`을 기반으로 한 로컬 평가 환경입니다. 실거래 장부의 유일한 저장소로 사용하기 전에는 운영용 배포와 백업·복구 구성을 별도로 준비해야 합니다. 회계 및 급여 설정은 자동으로 입력하지 않았습니다.

## Tabula와 PDF 변환

Tabula 화면에서 PDF를 업로드하고 마우스로 표 영역을 선택해 CSV로 내보낼 수 있습니다. 2번 메뉴는 문서 전체에서 테두리가 있는 표를 자동 추출합니다. 테두리가 없는 표는 터미널에서 다음처럼 실행하세요.

```powershell
& .\.venv\Scripts\python.exe .\pdf_to_excel.py 'C:\문서\파일.pdf' --mode stream
```

텍스트 선택이 가능한 PDF를 대상으로 합니다. 스캔 이미지 PDF는 OCR이 먼저 필요합니다. 결과의 열 구분·날짜·금액은 원본과 대조하세요.

Tabula 종료는 작업 관리자에서 이 도구의 Java 프로세스를 종료하거나 Windows를 종료하면 됩니다. 프로세스 번호는 `logs/tabula.pid`에 기록됩니다.

## xlwings

3번 메뉴는 별도의 Excel 인스턴스를 열어 샘플 매출·비용·이익 표를 작성하고 수식 계산 결과를 검증합니다. 실행할 때마다 새 파일을 저장합니다. 기존에 열어 둔 Excel 파일은 대상으로 삼지 않습니다. Python에서 Excel을 실행하므로 Excel VBA 보안 설정을 변경하거나 추가 기능을 설치할 필요가 없습니다.

실제 반복 업무에 적용할 때는 `excel_demo.py`의 입력·시트·계산을 본인의 파일 구조에 맞추면 됩니다.

## OpenBB

이미지의 예전 OpenBBTerminal 대신 현재 OpenBB V5 CLI와 CBOE·OECD·SEC 공급자를 설치했습니다. `OPENBB.cmd` 또는 4번 메뉴로 실행합니다. CLI 사용법은 `openbb --help`와 공식 문서를 참고하세요.

API 키 없이 지원되는 CBOE 시세 조회 예제:

```powershell
& .\.venv\Scripts\python.exe .\openbb_quote.py AAPL
```

조회 결과는 `market-data`에 저장합니다. 공급자의 제공 범위·지연·제한에 따라 조회가 실패하거나 실시간 시세가 아닐 수 있습니다. 전체 Bloomberg 데이터 또는 모든 국내 종목을 제공한다는 의미는 아닙니다. 추가 공급자는 이 가상환경에 설치하고, 해당 공급자가 요구하는 API 키를 본인 계정으로 설정해야 합니다.

## 설치 복구와 진단

`setup.ps1`은 Python 패키지와 Tabula를 다시 설치합니다. PowerShell에서 다음을 실행합니다.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

검증 결과와 현재 제한은 `INSTALL-STATUS.md`를 확인하세요. `logs/status.json`은 진단 실행 시 갱신됩니다. 패키지 버전 전체는 `requirements-lock.txt`, 다운로드 해시는 `DOWNLOAD-HASHES.txt`에 기록됩니다.

## 공식 출처

- Tabula: https://github.com/tabulapdf/tabula
- xlwings: https://docs.xlwings.org/en/stable/installation.html
- OpenBB: https://docs.openbb.co/odp/python/installation
- OpenBB CLI: https://docs.openbb.co/odp/cli/installation
- ERPNext Docker: https://github.com/frappe/frappe_docker

ERPNext 구성 다운로드 시점의 이미지 태그: `frappe/erpnext:v16.50.0`. 원본에서 접속 주소를 localhost로 제한하고 기본 암호를 고유 암호로 교체했습니다.
