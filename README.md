# Desert in Dessert

**사막에서 바늘 찾기** 속담을 바탕으로 한 Godot 4.3 오토 클리커 게임입니다.

- 플레이: https://msmb6.github.io/desert-in-dessert/3d/
- 프로젝트: [`3d/`](3d/) 폴더의 `project.godot`을 Godot 4.3으로 열면 됩니다.
- `main`에 push하면 GitHub Actions가 웹으로 빌드해서 배포합니다.

## 게임
쓰러진 주인공을 고양이 귀 탐험가 미우가 깨우고, 낡은 삽으로 시작해 청소기·드릴과 고양이 친구들로 거대한 모래산을 파서 산 밑 제단에 바늘 조각을 올립니다. 산은 4개(3장부터 벽돌 층, 마지막은 피라미드). 엔딩 뒤에는 산 네 개마다 규칙이 바뀌는 무한 모드와 여행 사진 12장이 있습니다.

흐름: 파기 → 모래 통 → 판매 기계(돈 / 포대) → 업그레이드·설계도 → 포대로 건설 → 용광로에서 선물 굽기 → 디저트 모드에서 히로인에게 선물 → 하트가 오르면 새 이야기

조작: 왼쪽 버튼 = 파기·흡입 · Z/X/C = 청소기·삽·드릴 · Space = 손 떼도 계속 · WASD·방향키 = 카메라 · 휠(터치패드는 두 손가락) = 확대·축소 · 오른쪽 드래그 = 회전 · 고양이 누르기 = 쓰다듬기 · 모래 통 누르기 = 판매 기계 · 3 / 4 = 상점·건설 · K = 스킬 · J = 업적·도감·갤러리·옷장·통계 · Q = 디저트 · R = 필살기 · U = 맨 위 업그레이드 · V = 도구 따라가기 · F1 = 도움말 · ESC = 창 닫기·메뉴

새로고침(F5)·전체 화면(F11) 같은 브라우저 글쇠는 그대로 됩니다.

저장: 몇 초마다, 그리고 창을 닫거나 다른 탭으로 갈 때 저절로 저장됩니다. 다른 컴퓨터로 옮길 때는 ESC → 환경설정 → 저장 옮기기에서 코드를 복사해 붙여 넣으면 파던 산까지 옮겨집니다(며칠 전 버전의 저장과 코드도 그대로 읽음). 두 창에서 함께 열면 먼저 연 창이 멈춥니다. 1분마다 바로 앞 저장(`.bak`)도 남겨서, 저장 파일이 깨지면 그걸로 이어집니다.

주소 뒤에 붙이는 것: `?trial` 따로 저장하는 시험 플레이(`?trial&reset` 처음부터) · `?debug` 디버그 패널 · `?playtest` 막힌 곳·시각을 기록해 일시정지 메뉴에서 복사

## 그림·글 바꾸기
- 고양이: `3d/assets/partner/partner.png` (2~5번째는 `partner2.png`~, 12/23부터 고양이 귀 SD 캐릭터), 복장 그림은 `3d/assets/partner/outfits/<id>.png`
- 디저트 캐릭터: `3d/assets/character/heroine.png`, 대사 `3d/scripts/heroine.gd`, 복장 `3d/assets/character/outfits/<id>.png`
- 만화: `3d/scripts/comics.gd`의 DATA, 그림은 `3d/assets/comics/`
- 효과음: 일부는 코드로 합성, 나머지는 `3d/assets/sfx/*.ogg`. `3d/assets/sfx/<이름>.wav`를 넣으면 합성 소리 대신 그 파일을 씀 (`pickup`, `brick`, `cash`, `chime`, `altar`, `rumble`, `pop`, `suction`, `dig`, `clink`, `drill`)
- 불러오기 화면 그림: `3d/web/loading/`에 넣고 `3d/web/shell.html` 목록에 한 줄

## 주요 파일 (`3d/scripts/`)
- 흐름: `main.gd`(흐름·카메라·입력), `game_state.gd`(경제·저장·업적·이벤트·밸런스 수치), `economy.gd`(통·포대·용광로·주문), `partner_3d.gd`(고양이)
- 모래: `field_3d.gd`(모래산·흘러내림·제단), `treasure.gd`(보물상자), `altar_3d.gd`, `workshop.gd`(작업장·건설 부지), `fx_3d.gd`(효과)
- 화면: `hud.gd`, `machine.gd`(판매 기계와 동전 물리), `bin_view.gd`(모래 통), `menu.gd`(타이틀·일시정지·환경설정), `ui_skin.gd`
- 이야기: `comics.gd`(만화 대본), `cutscene.gd`(재생), `gallery.gd`, `dessert.gd`(디저트 모드), `heroine.gd` 등
- 소리: `sfx.gd`, 배경 음악은 `tools/make_bgm.py`로 만듦
- 웹 첫 화면(불러오기): `3d/web/shell.html`, 소개 페이지: `web/index.html`

## 시험
- `bash 3d/tools/check/run.sh` 데이터 검사(빠진 그림·끊긴 연결·글꼴에 없는 글자·말 되풀이)
- `python3 3d/tools/local_web/suite.py <빌드 폴더> <포트> [이름 일부]` 전체 시험 한 벌. 시험 파일마다 `# 전체 시험: 이름` 줄이 있으면 저절로 들어감. 빌드 방법과 브라우저마다 다른 점은 `3d/tools/local_web/README.md`
- `tools/bot.js` 브라우저에서 처음부터 엔딩까지, `tools/bot_gallery.js`까지 붙이면 갤러리 64장면을 다 열 때까지 자동 플레이

## 기록
- `TODO.md` 남은 일과 완료 기준, 맨 아래 '확인 필요'는 사용자가 정할 것. 끝난 일은 `TODO_done.md`
- `CHANGELOG_auto.md` 항목마다 바꾼 것·확인한 방법·되돌리는 명령, `REVERT.md` 하나만 되돌릴 수 있는 항목 표
- `UNUSED.md` 안 쓰는 것으로 보이는 파일(지우지 않음)
