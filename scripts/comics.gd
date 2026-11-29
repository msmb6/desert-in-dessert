class_name Comics
extends RefCounted
## 만화(컷신) 데이터
##
## ▶ 키 이름 규칙
##   "stage_N" : N 스테이지에 처음 들어갈 때 재생 (stage_1 = 오프닝)
##   "ending"  : 피라미드를 부순 뒤 재생
##
## ▶ 컷 하나 = { "image": 그림 경로, "speaker": 말하는 사람(없으면 ""), "text": 대사/나레이션 }
##   - 그림은 assets/comics/ 에 넣고 경로만 적으면 됩니다. (권장 크기 16:9, 예: 960x540)
##   - 그림 파일이 없으면 "그림 자리" 표시가 나오니 대사부터 먼저 써도 됩니다.
##   - 컷을 추가/삭제하려면 배열에 항목을 넣거나 빼세요.
##   - 새 스테이지에 만화를 넣고 싶으면 "stage_5": [ ... ] 처럼 키만 추가하면 자동으로 재생됩니다.

const DATA := {
	"stage_1": [
		{"image": "res://assets/comics/stage1_1.png", "speaker": "", "text": "끝없이 펼쳐진 사막. 이곳 어딘가에 전설의 '태양의 바늘'이 잠들어 있다고 한다."},
		{"image": "res://assets/comics/stage1_2.png", "speaker": "", "text": "아주 먼 옛날, 바늘은 산산조각 나 모래 속 곳곳으로 흩어져 버렸다."},
		{"image": "res://assets/comics/stage1_3.png", "speaker": "냥이", "text": "사막에서 바늘 찾기라니… 말도 안 되는 소리지만, 다 빨아들이면 되잖아? 가자냥!"},
	],
	"stage_4": [
		{"image": "res://assets/comics/stage4_1.png", "speaker": "냥이", "text": "어라? 모래 속에서 벽돌이 나왔다냥."},
		{"image": "res://assets/comics/stage4_2.png", "speaker": "", "text": "벽돌은 계속 두드려 부숴야 아래의 모래를 빨아들일 수 있다. 드릴을 강화하자!"},
	],
	"stage_7": [
		{"image": "res://assets/comics/stage7_1.png", "speaker": "냥이", "text": "모래폭풍이다…! 그래도 바늘 조각이 점점 가까워지는 느낌이 든다냥."},
	],
	"stage_10": [
		{"image": "res://assets/comics/stage10_1.png", "speaker": "", "text": "마침내 모습을 드러낸 거대한 피라미드."},
		{"image": "res://assets/comics/stage10_2.png", "speaker": "냥이", "text": "마지막 조각은 저 안에 있다냥. 통째로 부숴버리자!"},
	],
	"ending": [
		{"image": "res://assets/comics/ending_1.png", "speaker": "", "text": "피라미드가 무너지고, 마지막 조각이 빛을 내며 '태양의 바늘'이 다시 하나가 되었다."},
		{"image": "res://assets/comics/ending_2.png", "speaker": "냥이", "text": "…그런데 이 모래, 달콤하다냥? 우리가 판 게 사막(desert)이 아니라 디저트(dessert)였다냥!"},
	],
}


static func has_comic(id: String) -> bool:
	return DATA.has(id) and (DATA[id] as Array).size() > 0


static func panels(id: String) -> Array:
	return DATA.get(id, [])
