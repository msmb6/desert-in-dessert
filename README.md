# Desert in Dessert

**사막에서 바늘 찾기** 속담을 바탕으로 한 Godot 4.3 오토 클리커 게임입니다. 같은 게임을 두 가지 버전으로 만들고 있습니다.

| 폴더 | 내용 | 플레이 |
|---|---|---|
| [`2d/`](2d/) | 위에서 내려다보는 2D 모래밭 | https://msmb6.github.io/desert-in-dessert/2d/ |
| [`3d/`](3d/) | 땅속 역삼각형 모래 덩어리를 청소기로 위에서부터 파 내려가는 3D (5스테이지, 고양이 증가) | https://msmb6.github.io/desert-in-dessert/3d/ |

두 폴더는 **각각 독립된 Godot 프로젝트**입니다. Godot에서 원하는 폴더의 `project.godot`을 열면 됩니다.
`main`에 push하면 GitHub Actions가 두 버전을 모두 웹으로 빌드해서 배포합니다.

공통 규칙, 파트너 이미지 교체, 만화 수정 방법은 [`2d/README.md`](2d/README.md)를 보세요. 3D도 같은 위치(`assets/partner/partner.png`, `scripts/comics.gd`)를 씁니다.
3D 전용 파일은 `field_3d.gd`(모래 지형·층·경도·바늘), `vacuum.gd`(청소기 노즐), `partner_3d.gd`(고양이, `partner2~5.png` 지원), `fx_3d.gd`이고, 카메라 설정은 `3d/scripts/main.gd` 맨 위에 있습니다.
3D 조작: 왼쪽 버튼 = 흡입, 휠 = 확대·축소, 오른쪽 버튼 드래그 = 회전.

`tools/make_art.py`는 임시 고양이와 만화 그림을 만드는 스크립트입니다.
