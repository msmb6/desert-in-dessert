# 로컬 웹 시험 (12/23)
배포하지 않고 이 컴퓨터(리눅스)에서 웹판을 만들어 바로 화면을 봄. 42초면 한 판.
명령은 모두 저장소 맨 위 폴더에서. 결과 그림·기록은 임시 폴더의 `dd`(리눅스는 `/tmp/dd`)에 모임.
1. 준비 (리눅스, 처음 한 번): `bash 3d/tools/local_web/setup.sh` — Godot 4.3, 웹 내보내기 틀, 파이썬 playwright와 크로미움을 받음
2. 빌드: `bash 3d/tools/local_web/build.sh /tmp/dd/web debug` (`debug`를 빼면 배포와 같은 빌드. 디버그 빌드라야 스크립트 오류가 콘솔에 보임)
3. **전체 시험 한 벌**: `python3 3d/tools/local_web/suite.py /tmp/dd/web 21800` (52가지, 약 30분, 통과/실패만 나옴). 몇 가지만: 뒤에 이름 일부 `… 21800 저장 한글`
   - **사파리와 같은 엔진(WebKit)으로도**: 우분투 24.04에서 `apt-get install webkit2gtk-driver xvfb` 한 번 → `DD_BROWSER=webkit JOBS=1 python3 3d/tools/local_web/suite.py /tmp/dd/web 23800 저장 F5 "두 창" 떠났다 진짜로` (크롬용 시험 파일을 그대로 씀, webkit_pg.py). 전체는 50분쯤, 못 하는 7가지는 스스로 건너뜀. 저장·글쇠·화면 크기를 고쳤으면 꼭 돌릴 것
4. 데이터만 빨리: `bash 3d/tools/check/run.sh` (빠진 그림·끊긴 연결·글꼴에 없는 글자)
5. 화면 찍기: `python3 3d/tools/local_web/shots.py /tmp/dd/web 8150 "stage:3;;5;;skip;;3;;ok;;win:merchant;;1;;@이름"`
   - `;;`로 나눔: ddDo 명령 / 숫자=초 기다리기 / `@이름`=스크린샷 / `#x,y`=클릭 / `?`=상태. 다 모아 `dd/o.png`
6. 손으로 하듯 놀아 보기: `python3 3d/tools/local_web/live.py /tmp/dd/web 8200 'trial&reset' 1280 720`을 켜 두고, 다른 창에서 `python3 3d/tools/local_web/lv.py "rub 640 300 120 5" "shot a"` (명령 목록은 live.py 위쪽)
7. 처음부터 갤러리 64장면까지 봇으로: `python3 3d/tools/local_web/galrun.py /tmp/dd/web 8300 9000 8` (약 25분, 8배속)
8. 사람이 하던 자리에서 이어 보기: `python3 3d/tools/local_web/marks.py /tmp/dd/web 8400 1500 8 2-2`가 할 일이 바뀔 때마다 저장을 남김(`dd/marks`) → live.py를 `trial`로 켜고 `lv.py "mark 020.6_1-3"`
- leak.py = 객체 수 증가, loop.py = 회차 반복 때 노드 증가, early.py = 처음 하는 흐름

**다른 컴퓨터에서**: 자리는 `env.sh`가 스스로 찾고, 환경 변수로 바꿀 수 있음 — `GODOT`(4.3 실행 파일), `DD_TMP`(임시 폴더), `WORK`(빌드용 복사본), `EXPORT_TEMPLATES`(내보내기 틀 폴더).
윈도우는 Git Bash에서 같은 명령을 쓰되 setup.sh 대신: Godot 4.3 표준판을 받고, `export PYTHONUTF8=1`(안 하면 한글 때문에 파이썬 시험이 바로 멈춤)과 `export GODOT=/d/godot/Godot_v4.3-stable_win64_console.exe`를 먼저 침. 내보내기 틀은 `$APPDATA/Godot/export_templates/4.3.stable/`에 넣음 (인계 폴더라면 `handoff/godot_web_templates`에 있음). `python3`이 없으면 `python`. **윈도우·맥에서는 아직 확인하지 못함.**
- 그림 카드가 없어 4~5fps. 시간 재기는 집 컴퓨터 브라우저 봇으로
- 웹판은 스크립트 오류를 콘솔에 안 보여 줌 → `Godot --headless --import` 로그의 SCRIPT ERROR와, xvfb 데스크톱 실행으로 확인

## 브라우저마다 다른 점 (12/25 코드로 훑음, 자동 작업 145)
쓰는 기능마다 다른 브라우저에 있는지와 없을 때 어떻게 되는지를 적음. 게임 자체는 WebGL 2가 필요 (크롬 56, 파이어폭스 51, 사파리 15부터).

| 쓰는 것 | 어디에 | 파이어폭스·사파리 | 없으면 |
|---|---|---|---|
| `BroadcastChannel` 두 창 막기 | shell.html | 둘 다 있음 (사파리는 15.4부터) | 두 창 막기만 빠짐 |
| `navigator.clipboard` 저장 코드 복사 | shell.html `ddCopy` | 둘 다 있지만 단추를 누른 순간에만 허락 | '복사하기' 창 → 그것도 막히면 글을 골라 두고 Ctrl+C |
| 휠 한 칸의 크기 | shell.html `ddWheel` | 크롬 100~120, 파이어폭스 48, 사파리 12픽셀 (모질라 버그 1708829) | 간격과 크기로 한 칸을 알아봄 |
| `wheelDeltaY` (표준 아님) | shell.html `ddWheel` | 값의 뜻이 다름 | 없으면 0으로 보고 `deltaY`만 씀 |
| 전체 화면 | 엔진 | 사파리 16.4 전에는 앞에 webkit이 붙음 | 엔진이 두 이름을 다 부름 |
| `localStorage` 나갈 때 저장 | shell.html `ddKeep` | 둘 다 있음 (한 주소에 5MB쯤, 우리는 0.1MB) | IndexedDB 저장만 씀 |
| `:is()`, `inset`, `aspect-ratio` | shell.html CSS | WebGL 2가 되는 버전이면 모두 있음 | |
| `overflow-wrap: anywhere`, `image-rendering: pixelated` | shell.html CSS | 옛 버전엔 없음 | 긴 오류 글이 안 꺾임 / 불러오기 그림이 조금 흐림 |

| 떠난 쪽을 얼려 보관하기 (뒤로 가기 캐시) | shell.html `ddGone` | 사파리는 저장소에 쓰던 쪽도 그대로 얼려서, 그 잠금이 남아 돌아온 게임이 안 켜졌음 (12/28에 찾음) | 떠날 때 저장소 일을 취소하고 localStorage에 적은 것으로 이어감 |
| 7일 동안 안 연 사이트의 저장 지우기 | menu.gd 첫 화면 한 줄 | 사파리와 아이폰의 모든 브라우저만 그럼 (WebKit 추적 방지) | 저장 코드를 보관하라고 알림 |

12/28에 사파리와 같은 엔진(WebKitGTK 2.52)으로 전체 시험을 돌려 봄. 진짜 사파리(맥)와 파이어폭스에서는 아직 확인하지 못함.
