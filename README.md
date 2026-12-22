# Desert in Dessert

**사막에서 바늘 찾기** 속담을 바탕으로 한 Godot 4.3 오토 클리커 게임입니다.

- 플레이: https://msmb6.github.io/desert-in-dessert/3d/
- 프로젝트: [`3d/`](3d/) 폴더의 `project.godot`을 Godot 4.3으로 열면 됩니다.
- `main`에 push하면 GitHub Actions가 웹으로 빌드해서 배포합니다.

## 게임
쓰러진 주인공을 고양이 귀 탐험가 미우가 깨우고, 낡은 삽으로 시작해 청소기·드릴과 고양이 친구들로 거대한 모래산을 파서 산 밑 제단에 바늘 조각을 올립니다. 4스테이지(3장은 벽돌 층, 마지막은 피라미드). 깨고 나면 규칙이 바뀌는 다음 회차.

조작: 왼쪽 버튼 = 파기·흡입 · Z/X/C = 청소기·삽·드릴 · Space = 손 떼도 계속 · WASD = 카메라 · 휠 = 확대·축소 · 오른쪽 드래그 = 회전 · 모래 통 누르기 = 비우기 · 1~4 / K / J / Q = 아래쪽 메뉴 · R = 필살기 · V = 도구 따라가기 · F1 = 도움말 · ESC = 메뉴

## 그림·글 바꾸기
- 고양이: `3d/assets/partner/partner.png` (2~5번째는 `partner2.png`~, 12/23부터 고양이 귀 SD 캐릭터), 복장 그림은 `3d/assets/partner/outfits/<id>.png`
- 디저트 캐릭터: `3d/assets/character/heroine.png`, 대사 `3d/scripts/heroine.gd`, 복장 `3d/assets/character/outfits/<id>.png`
- 만화: `3d/scripts/comics.gd`의 DATA, 그림은 `3d/assets/comics/`
- 효과음: 코드로 합성 중. `3d/assets/sfx/<이름>.wav`를 넣으면 그 파일을 씀 (`pickup`, `brick`, `cash`, `chime`, `altar`, `rumble`, `pop`, `suction`)

## 주요 파일 (`3d/scripts/`)
`main.gd`(흐름·카메라), `field_3d.gd`(모래산·흘러내림·바늘), `game_state.gd`(경제·업적·밸런스 수치), `hud.gd`(화면 UI), `menu.gd`(타이틀·ESC·환경설정), `sfx.gd`(효과음), `altar_3d.gd`(제단), `workshop.gd`(작업장·건설 부지)

`tools/make_art.py`는 임시 고양이와 만화 그림을 만드는 스크립트입니다.
