class_name Comics
extends RefCounted
## 만화(컷신) 데이터 — 3D 버전
##
## ▶ 언제 재생되나
##   "intro"    : 게임을 처음 시작할 때 (사막에 쓰러진 주인공을 고양이 '미우'가 깨움)
##   "clear_N"  : N 스테이지에서 바늘 조각을 제단에 올린 직후 (끝나면 다음 스테이지 + 고양이 한 마리 추가)
##                clear_1 에서 미우의 주인인 히로인(네페르)이 나타남
##   "dessert_unlock": 2스테이지 진입 시 (디저트 모드 해금)
##   "pyramid"  : 마지막(4) 스테이지 시작 — 모래산 속 피라미드
##   "ending"   : 피라미드를 다 빨아들여 마지막 제단이 깨어난 뒤
##
## ▶ 컷 하나 = { "image": 그림 경로, "speaker": 말하는 사람(없으면 ""), "text": 대사/나레이션 }
##   그림은 assets/comics/ 에 넣고 경로만 적으면 됩니다. (16:9 권장, 예: 960x540)
##   그림 파일이 없으면 "그림 자리" 표시가 나오니 대사부터 먼저 써도 됩니다.

const DATA := {
	"intro": [
		{"image": "res://assets/comics/stage1_1.png", "speaker": "", "text": "뜨거운 모래바람. 정신을 차려 보니, 나는 사막 한가운데 쓰러져 있었다."},
		{"image": "res://assets/comics/stage1_2.png", "speaker": "", "text": "볼을 콕콕 찌르는 말랑한 감촉. 눈을 뜨자 고양이 한 마리가 나를 내려다보고 있었다. 목걸이에 적힌 이름은 '미우'."},
		{"image": "res://assets/comics/stage1_3.png", "speaker": "미우", "text": "냐앙! (앞발로 거대한 모래산을 가리키더니, 옆에 놓인 낡은 청소기를 툭툭 친다)"},
		{"image": "res://assets/comics/stage1_3.png", "speaker": "", "text": "저 모래산 밑바닥에 뭔가 묻혀 있는 모양이다. 일단… 다 빨아들여 볼까?"},
	],
	"clear_1": [
		{"image": "res://assets/comics/stage4_1.png", "speaker": "", "text": "모래산 밑바닥에서 낡은 돌 제단이 드러났다. 바늘 조각을 올리자, 제단이 금빛으로 깨어났다."},
		{"image": "res://assets/dessert/room.png", "speaker": "", "text": "그 빛을 따라, 한 소녀가 달려왔다."},
		{"image": "res://assets/comics/nefer_meet.png", "speaker": "네페르", "text": "미우! 여기 있었구나…! 우리 아이를 돌봐 주셨군요. 저는 오아시스 신전의 견습 신관, 네페르예요."},
		{"image": "res://assets/comics/nefer_meet.png", "speaker": "네페르", "text": "그건 '태양의 바늘' 조각이에요. 남은 조각도 모래산 밑 제단에 하나씩 잠들어 있어요. …부디 도와주시겠어요?"},
		{"image": "res://assets/comics/stage4_2.png", "speaker": "", "text": "신전 고양이 한 마리가 더 따라나섰다! 다음 모래산 속에는 벽돌이 묻혀 있다고 한다."},
	],
	"dessert_unlock": [
		{"image": "res://assets/comics/nefer_meet.png", "speaker": "네페르", "text": "힘들 땐 언제든 신전에 들러 쉬어 가요. 미우도 기다릴 거예요. (Q키 또는 위쪽 버튼: 디저트 모드)"},
	],
	"clear_2": [
		{"image": "res://assets/comics/stage7_1.png", "speaker": "", "text": "두 번째 제단이 깨어났다. 바늘 조각이 제단 위에 떠올라 금빛으로 빛난다."},
		{"image": "res://assets/comics/nefer_meet.png", "speaker": "네페르", "text": "벌써 두 개나! 고양이들이 당신을 정말 잘 따르네요. 한 아이 더 데려가세요."},
	],
	"clear_3": [
		{"image": "res://assets/comics/stage10_1.png", "speaker": "", "text": "세 번째 제단. 세 조각이 같은 곳을 가리키며 가늘게 떨리기 시작했다."},
		{"image": "res://assets/comics/nefer_meet.png", "speaker": "네페르", "text": "마지막 조각은… 옛 피라미드 속 제단에 봉인되어 있대요. 조심하세요."},
	],
	"pyramid": [
		{"image": "res://assets/comics/stage10_1.png", "speaker": "", "text": "마지막 모래산. 그 속에 거대한 피라미드가 잠들어 있다."},
		{"image": "res://assets/comics/stage10_2.png", "speaker": "미우", "text": "냐앙! (꼭대기부터 통째로 빨아들이자는 눈빛이다)"},
	],
	"ending": [
		{"image": "res://assets/comics/ending_1.png", "speaker": "", "text": "피라미드가 사라진 자리, 마지막 제단이 깨어나며 네 조각이 하나로 모였다. '태양의 바늘'이 다시 빛난다."},
		{"image": "res://assets/comics/nefer_meet.png", "speaker": "네페르", "text": "고마워요. 당신이 쓰러져 있던 그날, 미우가 당신을 찾은 건 우연이 아니었나 봐요."},
		{"image": "res://assets/comics/ending_2.png", "speaker": "", "text": "…그런데 이 모래, 어쩐지 달콤하다? 우리가 판 건 사막(desert)이 아니라 디저트(dessert)였다!"},
		{"image": "res://assets/comics/ending_2.png", "speaker": "네페르", "text": "어머, 들켰네요. 사실 여긴… 설탕 사막이에요."},
	],
}


static func has_comic(id: String) -> bool:
	return DATA.has(id) and (DATA[id] as Array).size() > 0


static func panels(id: String) -> Array:
	return DATA.get(id, [])
