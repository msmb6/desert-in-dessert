class_name Comics
extends RefCounted
## 만화(컷신) 데이터 — 3D 버전
##
## ▶ 언제 재생되나
##   "intro"    : 게임을 처음 시작할 때
##   "clear_N"  : N 스테이지에서 바늘을 찾은 직후 (끝나면 다음 스테이지 + 고양이 한 마리 추가)
##   "dessert_unlock": 2스테이지 진입 시 (디저트 모드 해금)
##   "pyramid"  : 마지막 스테이지 마지막 라운드에서 피라미드가 솟아오를 때
##   "ending"   : 피라미드를 다 빨아들인 뒤
##
## ▶ 컷 하나 = { "image": 그림 경로, "speaker": 말하는 사람(없으면 ""), "text": 대사/나레이션 }
##   그림은 assets/comics/ 에 넣고 경로만 적으면 됩니다. (16:9 권장, 예: 960x540)
##   그림 파일이 없으면 "그림 자리" 표시가 나오니 대사부터 먼저 써도 됩니다.

const DATA := {
	"intro": [
		{"image": "res://assets/comics/stage1_1.png", "speaker": "", "text": "끝없이 펼쳐진 사막. 이곳 어딘가에 전설의 '태양의 바늘'이 잠들어 있다고 한다."},
		{"image": "res://assets/comics/stage1_2.png", "speaker": "", "text": "아주 먼 옛날, 바늘은 다섯 조각으로 부서져 모래 속 깊이 흩어져 버렸다."},
		{"image": "res://assets/comics/stage1_3.png", "speaker": "냥이", "text": "사막에서 바늘 찾기라니… 그래도 청소기가 있으니까 다 빨아들이면 되잖아? 가자냥!"},
	],
	"clear_1": [
		{"image": "res://assets/comics/stage1_3.png", "speaker": "냥이", "text": "첫 번째 조각을 찾았다냥! …어? 저기서 누가 이쪽을 보고 있다냥."},
		{"image": "res://assets/comics/stage4_1.png", "speaker": "", "text": "새 고양이 친구가 합류했다! 다음 사막에는 모래 속에 벽돌이 묻혀 있다고 한다."},
	],
	"clear_2": [
		{"image": "res://assets/comics/stage4_2.png", "speaker": "냥이", "text": "벽돌도 문제없었다냥. 두 번째 조각 획득!"},
		{"image": "res://assets/comics/stage7_1.png", "speaker": "", "text": "모래폭풍 너머에서 또 한 마리의 고양이가 나타났다. 이제 셋이서 함께다!"},
	],
	"clear_3": [
		{"image": "res://assets/comics/stage7_1.png", "speaker": "냥이", "text": "세 번째 조각! 폭풍이 지나가니 친구가 또 늘었다냥."},
	],
	"clear_4": [
		{"image": "res://assets/comics/stage10_1.png", "speaker": "", "text": "네 번째 조각이 가리키는 곳… 마지막 사막에 무언가 거대한 것이 잠들어 있다."},
		{"image": "res://assets/comics/stage10_2.png", "speaker": "냥이", "text": "다섯 마리가 모였다냥. 마지막 조각을 찾으러 가자!"},
	],
	"dessert_unlock": [
		{"image": "res://assets/dessert/room.png", "speaker": "", "text": "바늘 조각을 따라가다 도착한 오아시스 신전. 시원한 그늘 아래서 누군가 기다리고 있었다."},
		{"image": "res://assets/dessert/room.png", "speaker": "네페르", "text": "어서 오세요, 모래 모으는 분. 힘들 땐 언제든 여기 들러서 쉬어 가요. (Q키 또는 위쪽 버튼: 디저트 모드)"},
	],
	"pyramid": [
		{"image": "res://assets/comics/stage10_1.png", "speaker": "", "text": "땅이 흔들리더니, 파낸 자리에서 거대한 피라미드가 솟아올랐다!"},
		{"image": "res://assets/comics/stage10_2.png", "speaker": "냥이", "text": "꼭대기부터 통째로 빨아들이자냥!"},
	],
	"ending": [
		{"image": "res://assets/comics/ending_1.png", "speaker": "", "text": "피라미드가 사라진 자리에서 마지막 조각이 빛나며, '태양의 바늘'이 다시 하나가 되었다."},
		{"image": "res://assets/comics/ending_2.png", "speaker": "냥이", "text": "…그런데 이 모래, 달콤하다냥? 우리가 판 게 사막(desert)이 아니라 디저트(dessert)였다냥!"},
	],
}


static func has_comic(id: String) -> bool:
	return DATA.has(id) and (DATA[id] as Array).size() > 0


static func panels(id: String) -> Array:
	return DATA.get(id, [])
