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
		{"image": "res://assets/comics/stage1_2.png", "speaker": "", "text": "볼을 콕콕 찌르는 말랑한 감촉. 눈을 뜨자 고양이 귀를 단 탐험가가 나를 내려다보고 있었다. 목걸이에 적힌 이름은 '미우'."},
		{"image": "res://assets/comics/stage1_3.png", "speaker": "미우", "text": "드디어 눈 떴다냥! 저 밑에 뭔가 묻혀 있다냥. (모래산 앞에 서서, 옆에 꽂힌 낡은 삽을 눈짓한다)"},
		{"image": "res://assets/comics/stage1_3.png", "speaker": "", "text": "저 커다란 모래산 밑바닥이라… 달리 갈 곳도 없다. 일단, 파 볼까?"},
	],
	# 12/15: 네페르는 1장에서 '제사장의 집'을 지으면 만남 (예전엔 1장 클리어 만화에서 처음 등장)
	"nefer_meet": [
		{"image": "res://assets/events/op_meet_a.png", "speaker": "", "text": "새로 지은 집에 불이 켜지자, 푸른 베일을 쓴 여인이 찾아왔다."},
		{"image": "res://assets/events/op_meet_a.png", "speaker": "네페르", "text": "미우! 여기 있었구나…! 우리 신전 식구를 돌봐 주셨군요. 저는 오아시스 신전의 견습 신관, 네페르예요."},
		{"image": "res://assets/events/op_meet_b.png", "speaker": "네페르", "text": "이렇게 좋은 집까지… 힘들 땐 언제든 들러 쉬어 가요. (Q키 또는 아래 하트 버튼, 집을 눌러도 돼요)"},
		{"image": "res://assets/events/op_meet_b.png", "speaker": "네페르", "text": "자주 얘기하다 보면… 제가 작은 축복을 걸어 드릴 수도 있어요. 모래가 조금 더 값지게 보이는 축복이요."},
	],
	"clear_1": [
		{"image": "res://assets/comics/stage4_1.png", "speaker": "", "text": "모래산 밑바닥에서 낡은 돌 제단이 드러났다. 바늘 조각을 올리자, 제단이 금빛으로 깨어났다."},
		{"image": "res://assets/events/op_meet_b.png", "speaker": "네페르", "text": "그건 '태양의 바늘' 조각이에요! 남은 조각도 모래산 밑 제단에 하나씩 잠들어 있어요. …계속 도와주시겠어요?"},
		{"image": "res://assets/comics/stage4_2.png", "speaker": "", "text": "신전의 고양이 귀 탐험가가 한 명 더 따라나섰다! 이제부터는 고양이들도 직접 모래를 파겠다고 나선다."},
	],
	"dessert_unlock": [
		{"image": "res://assets/events/op_unlock.png", "speaker": "세크메트", "text": "어머, 이 제단 네가 지었어? 사자 제단엔 내가 빠질 수 없지~ 난 무희 세크메트야."},
		{"image": "res://assets/events/op_unlock.png", "speaker": "세크메트", "text": "가끔 들러. 춤 구경은 공짜야~ (디저트 모드 '세크메트' 탭, 제단을 눌러도 돼)"},
	],
	"clear_2": [
		{"image": "res://assets/comics/stage7_1.png", "speaker": "", "text": "두 번째 제단이 깨어났다. 바늘 조각이 제단 위에 떠올라 금빛으로 빛난다."},
		{"image": "res://assets/events/op_meet_b.png", "speaker": "네페르", "text": "벌써 두 개나! 고양이들이 당신을 정말 잘 따르네요. 한 명 더 데려가세요. 다음 산 속엔 벽돌이 묻혀 있대요."},
	],
	"clear_3": [
		{"image": "res://assets/comics/stage10_0.png", "speaker": "", "text": "세 번째 제단이 깨어났다. 금빛 줄기가 하늘로 솟고, 세 조각이 같은 곳을 가리키며 가늘게 떨리기 시작했다."},
		{"image": "res://assets/events/op_meet_b.png", "speaker": "네페르", "text": "마지막 조각은… 옛 피라미드 속 제단에 봉인되어 있대요. 손재주 좋은 호두도 함께 보낼게요. 조심하세요."},
	],
	"pyramid": [
		{"image": "res://assets/comics/stage10_1.png", "speaker": "", "text": "마지막 모래산. 그 속에 거대한 피라미드가 잠들어 있다."},
		{"image": "res://assets/comics/stage10_2.png", "speaker": "미우", "text": "냐앙! 엄청 크다냥! 꼭대기부터 와르르 무너뜨리자냥! (꼬리를 꼿꼿이 세운다)"},
	],
	# 12/17 도파민(회차마다 서사 보상도 새로): 2회차부터는 짧은 엔딩, 그 회차 규칙에 맞춘 한마디
	"ending_sparkle": [
		{"image": "res://assets/comics/loop_sparkle.png", "speaker": "", "text": "피라미드가 또 한 번 무너졌다. 이번엔 반짝이가 눈보라처럼 흩날린다."},
		{"image": "res://assets/events/op_leila_1.png", "speaker": "레일라", "text": "반짝이가 이렇게 쏟아지다니… 이번 장부는 금가루로 써야겠어요! 다음에도 꼭 저한테 팔아요?"},
		{"image": "res://assets/events/op_meet_b.png", "speaker": "네페르", "text": "몇 번을 파도 와 주시네요. 설탕 사막도 이제 당신 발소리를 알아요."},
	],
	"ending_cats": [
		{"image": "res://assets/comics/end_cats.png", "speaker": "", "text": "고양이들이 줄지어 피라미드 앞에 서자, 마지막 돌들이 스르르 무너져 내렸다."},
		{"image": "res://assets/comics/loop_cats.png", "speaker": "미우", "text": "냐앙~! 봤냥? 이번엔 우리가 다 했다냥! (꼬리를 세우고 줄지어 걷는다)"},
		{"image": "res://assets/events/op_sek_4.png", "speaker": "세크메트", "text": "고양이들 행진, 내 춤보다 인기 많았던 거 알아? …다음엔 나도 같이 걸을래."},
	],
	"ending_gold": [
		{"image": "res://assets/comics/loop_gold.png", "speaker": "", "text": "황금 모래가 걷히자, 금빛 피라미드가 와르르 무너져 내렸다."},
		{"image": "res://assets/events/op_sek_4.png", "speaker": "세크메트", "text": "금빛 모래 위에서 추는 춤이라니, 무희 인생 최고의 무대야! 오늘 밤 축제는 두 배로 길게~"},
		{"image": "res://assets/events/op_end_leila.png", "speaker": "레일라", "text": "황금 모래 시세는… 아, 주판알이 모자라요! 단골손님, 다음 산도 기대할게요."},
	],
	"ending": [
		{"image": "res://assets/comics/ending_1.png", "speaker": "", "text": "피라미드가 사라진 자리, 마지막 제단이 깨어나며 네 조각이 하나로 모였다. '태양의 바늘'이 다시 빛난다."},
		{"image": "res://assets/events/op_meet_b.png", "speaker": "네페르", "text": "고마워요. 당신이 쓰러져 있던 그날, 미우가 당신을 찾은 건 우연이 아니었나 봐요."},
		{"image": "res://assets/comics/ending_2.png", "speaker": "", "text": "…그런데 이 모래, 어쩐지 달콤하다? 우리가 판 건 사막(desert)이 아니라 디저트(dessert)였다!"},
		{"image": "res://assets/comics/ending_2.png", "speaker": "네페르", "text": "어머, 들켰네요. 사실 여긴… 설탕 사막이에요."},
		{"image": "res://assets/events/op_sek_4.png", "speaker": "세크메트", "text": "에이~ 나는 진작 알았지! 모래에서 단내가 났거든. 오늘 밤은 설탕 사막 위에서 축하 공연이야!"},
		{"image": "res://assets/events/op_end_leila.png", "speaker": "레일라", "text": "서, 설탕이라고요?! 그럼 지금까지 사 간 모래 포대… 전부 설탕 시세로 다시 계산해야 하잖아요! 후훗, 이거 대박인데요?"},
		{"image": "res://assets/events/op_end_miu.png", "speaker": "", "text": "그날 이후, 신전 옥좌 옆에는 의자가 하나 더 놓였다. …물론 미우가 먼저 차지했지만."},
	],
	# ── 캐릭터 이벤트 (디저트 모드 '이벤트' / 상인 수레 '레일라의 이야기'에서 재생) ──
	"ev_nefer_1": [
		{"image": "res://assets/events/op_nefer_1.png", "speaker": "", "text": "해가 진 오아시스 신전. 기둥 사이로 달빛이 길게 늘어져 있었다."},
		{"image": "res://assets/events/op_nefer_1.png", "speaker": "네페르", "text": "아, 오셨어요? 밤 기도는 늘 혼자 했는데… 누가 있으니까 덜 무섭네요."},
		{"image": "res://assets/events/cg_nefer_1.png", "speaker": "네페르", "text": "바늘 조각이 하나 돌아올 때마다 감사 기도를 올려야 해요. 오늘은 당신 덕분이니까… 당신 이름도 같이 불렀어요."},
		{"image": "res://assets/events/op_nefer_1.png", "speaker": "미우", "text": "나도 고맙다냥~ (네페르 옆에 찰싹 붙어 선다)"},
		{"image": "res://assets/events/op_nefer_1.png", "speaker": "네페르", "text": "후후, 미우도 같은 마음이네요. 내일도 힘내요. 모래는 아직 산더미니까요!"},
	],
	"ev_nefer_2": [
		{"image": "res://assets/events/op_nefer_2.png", "speaker": "", "text": "쉬는 날. 네페르가 신관복 대신 낯선 옷을 입고 나타났다."},
		{"image": "res://assets/events/op_nefer_2.png", "speaker": "네페르", "text": "짜잔! 오아시스 너머 큰 도시에선 다들 이렇게 입는대요. 어때요, 안 어색해요?"},
		{"image": "res://assets/events/op_nefer_2.png", "speaker": "네페르", "text": "이렇게 큰 도시는 처음이라 다 신기해요. 저 높은 탑들 좀 봐요! …저것도 모래로 만든 걸까요?"},
		{"image": "res://assets/events/cg_nefer_2.png", "speaker": "", "text": "그녀는 노점의 단 과자를 한참 들여다보다가, 결국 두 개를 샀다."},
		{"image": "res://assets/events/cg_nefer_2.png", "speaker": "네페르", "text": "하나는 당신 거예요. …아, 미우 것도 사야겠다. 삐지면 오래 가거든요."},
	],
	"ev_nefer_3": [
		{"image": "res://assets/events/op_nefer_3.png", "speaker": "", "text": "모래폭풍이 몰아치던 날, 작업장 근처에 모래 괴물이 나타났다!"},
		{"image": "res://assets/events/op_nefer_3.png", "speaker": "네페르", "text": "물러서세요! 신전의 수호자 갑옷은 이럴 때 입으라고 있는 거예요!"},
		{"image": "res://assets/events/cg_nefer_3.png", "speaker": "", "text": "황금 갑옷이 번쩍이고, 지팡이 한 번에 모래 괴물이 흩어져 버렸다."},
		{"image": "res://assets/events/cg_nefer_3.png", "speaker": "네페르", "text": "하아… 괜찮아요? 다친 데는요? …사실 실전은 처음이었어요. 다리가 아직 떨려요."},
		{"image": "res://assets/events/cg_nefer_3.png", "speaker": "네페르", "text": "그래도 지켜서 다행이에요. 당신이 모은 모래도, 미우도, 그리고… 당신도요."},
	],
	"ev_nefer_4": [
		{"image": "res://assets/events/op_nefer_4.png", "speaker": "", "text": "신전 가장 깊은 곳. 먼지 쌓인 황금 옥좌에 네페르가 조심스럽게 앉았다."},
		{"image": "res://assets/events/op_nefer_4.png", "speaker": "네페르", "text": "옛날 이 자리에 앉았던 분은 '태양의 바늘'을 지키던 대신관이었대요. 저는… 아직 한참 멀었지만요."},
		{"image": "res://assets/events/cg_nefer_4.png", "speaker": "네페르", "text": "바늘이 다 모이면 저도 정식 신관이 될 수 있을까요? 그러면 이 옥좌 옆에 당신 자리도 만들어 둘게요."},
		{"image": "res://assets/events/cg_nefer_4.png", "speaker": "네페르", "text": "어, 웃지 마요! 진심이라고요… 후후."},
		{"image": "res://assets/events/op_end_miu.png", "speaker": "미우", "text": "냥! 여긴 내 자리다냥! (옥좌 위로 뛰어올라 자리를 차지해 버린다)"},
	],
	"ev_sek_1": [
		{"image": "res://assets/events/op_sek_1.png", "speaker": "", "text": "햇살이 드는 기둥 아래, 푸른 베일을 쓴 세크메트가 허리에 손을 얹고 이쪽을 보고 있었다."},
		{"image": "res://assets/events/op_sek_1.png", "speaker": "세크메트", "text": "음~ 또 왔구나, 모래 퍼 나르는 사람. 이 카라반을 따라다니며 춤춘 지 꽤 됐는데 말이야."},
		{"image": "res://assets/events/op_sek_1.png", "speaker": "세크메트", "text": "너처럼 모래를 열심히 모으는 사람은 처음 봐. 혹시… 모래 밑에 뭐가 있는지 알고 있는 거야?"},
		{"image": "res://assets/events/cg_sek_1.png", "speaker": "세크메트", "text": "후훗, 비밀이면 됐어. 대신 가끔 들러서 내 춤 구경해. 관객이 고양이뿐이라 심심하거든."},
	],
	"ev_sek_2": [
		{"image": "res://assets/events/op_sek_2.png", "speaker": "", "text": "모래바람이 잦아든 저녁, 세크메트가 갑자기 금화 더미 위로 뛰어올랐다."},
		{"image": "res://assets/events/op_sek_2.png", "speaker": "세크메트", "text": "오늘은 기분이 좋으니까 특별 공연! 이건 우리 동네에서 축제 때 추는 춤이야~"},
		{"image": "res://assets/events/cg_sek_2.png", "speaker": "", "text": "그녀가 빙글 돌 때마다 허리띠의 금화가 짤랑이며 노을빛을 튕겨 냈다."},
		{"image": "res://assets/events/cg_sek_2.png", "speaker": "세크메트", "text": "어때, 신났지? 미우도 따라 하네! 앞으로도 잘 부탁해, 내 단골 관객님!"},
	],
	"ev_sek_3": [
		{"image": "res://assets/events/op_sek_3.png", "speaker": "", "text": "저녁 무렵, 춤 연습을 마친 세크메트가 붉은 베일을 두 손에 걸치며 웃었다."},
		{"image": "res://assets/events/op_sek_3.png", "speaker": "세크메트", "text": "있잖아, 나도 원래는 어느 신전의 무희였어. 근데 춤만 추는 건 심심해서 뛰쳐나왔지."},
		{"image": "res://assets/events/cg_sek_3.png", "speaker": "세크메트", "text": "네페르? 아~ 그 성실한 견습 신관. 걔한테는 비밀이야. 잔소리 들을 것 같거든."},
		{"image": "res://assets/events/cg_sek_3.png", "speaker": "세크메트", "text": "(찡긋) 대신 너한테는 특별히 알려 준 거야. 다른 사람한텐 비밀이다?"},
	],
	"ev_sek_4": [
		{"image": "res://assets/events/op_sek_4.png", "speaker": "", "text": "별이 뜬 사막. 모래 언덕 앞에서 세크메트가 두 팔을 활짝 들며 춤을 마무리했다."},
		{"image": "res://assets/events/cg_sek_4.png", "speaker": "세크메트", "text": "이렇게 자주 보러 오는 관객은 처음이야. 이 정도면 친구라고 불러도 되겠지?"},
		{"image": "res://assets/events/cg_sek_4.png", "speaker": "세크메트", "text": "옛날 사람들은 나 같은 사자 귀를 보면 겁부터 냈대. 너는 그냥 '춤 잘 추는 사람'이라고 부르더라. 그게… 좀 좋았어."},
		{"image": "res://assets/events/cg_sek_4.png", "speaker": "세크메트", "text": "앞으로도 보러 와! 네가 바늘을 다 찾을 때까지, 이 카라반은 계속 여기 있을 테니까."},
	],
	# 고양이 ♥♥♥ 이야기 (12/23, ComfyUI)
	"cat_1": [
		{"image": "res://assets/comics/cat_1.png", "speaker": "", "text": "모래밭의 밤. 미우가 모닥불 앞에서 생선을 두 손에 꼭 쥐고 있었다."},
		{"image": "res://assets/comics/cat_1.png", "speaker": "미우", "text": "이거, 신전 연못에서 몰래 잡아 온 거다냥. 네페르 언니한텐 비밀이다냥."},
		{"image": "res://assets/comics/cat_1.png", "speaker": "미우", "text": "그날 모래 속에서 네 손을 봤을 때 있지… 처음엔 큰 생선인 줄 알았다냥."},
		{"image": "res://assets/comics/cat_1b.png", "speaker": "미우", "text": "근데 생선보다 좋은 걸 주웠다냥! …자, 반은 네 거다냥."},
	],
	"cat_2": [
		{"image": "res://assets/comics/cat_2.png", "speaker": "", "text": "천막 그늘 아래. 포대를 베개 삼아 우유가 새근새근 자고 있었다."},
		{"image": "res://assets/comics/cat_2.png", "speaker": "우유", "text": "음냐… 이 포대, 네가 채운 거다냥. 냄새로 안다냥…"},
		{"image": "res://assets/comics/cat_2b.png", "speaker": "", "text": "조용히 돌아서려는데, 꼬리가 살며시 손목에 감겼다."},
		{"image": "res://assets/comics/cat_2b.png", "speaker": "우유", "text": "가지 마라냥. …옆에서 모래 파는 소리 나야 잠이 잘 온다냥."},
	],
	"cat_3": [
		{"image": "res://assets/comics/cat_3.png", "speaker": "", "text": "커다란 달이 뜬 밤. 언덕 꼭대기에 초코가 삽을 꽂아 두고 앉아 있었다."},
		{"image": "res://assets/comics/cat_3.png", "speaker": "초코", "text": "…왔냐. 여기, 네가 자리 만들어 준 거나 다름없다냥. 산이 낮아져서 달이 보이거든."},
		{"image": "res://assets/comics/cat_3.png", "speaker": "초코", "text": "전엔 혼자 보는 게 편했다냥. 말 안 해도 되니까."},
		{"image": "res://assets/comics/cat_3b.png", "speaker": "초코", "text": "지금도 말은 안 해도 된다냥. …그냥, 옆에 있으면 된다냥."},
	],
	"cat_4": [
		{"image": "res://assets/comics/cat_4.png", "speaker": "", "text": "등불 하나 켜진 작업실. 호두가 작업대 앞에서 꼼짝도 하지 않았다."},
		{"image": "res://assets/comics/cat_4b.png", "speaker": "호두", "text": "잠깐만냥. 청소기 부품 소리가 아까랑 다르다냥. …여기, 모래 한 알이다냥."},
		{"image": "res://assets/comics/cat_4b.png", "speaker": "호두", "text": "네가 손잡이를 세게 쥐는 버릇이 있어서 오른쪽이 먼저 닳는다냥. 그래서 덧대 놨다냥."},
		{"image": "res://assets/comics/cat_4b.png", "speaker": "호두", "text": "고맙단 말은 됐다냥. 대신… 고장 나면 꼭 나한테 가져와라냥. 다른 데 말고."},
	],
	"cat_5": [
		{"image": "res://assets/comics/cat_5.png", "speaker": "", "text": "벽돌 화덕 앞에서 카라멜이 갓 구운 케이크를 자랑스럽게 내밀었다."},
		{"image": "res://assets/comics/cat_5.png", "speaker": "카라멜", "text": "짜잔! 사막에서 퍼 온 '그 모래'로 구운 첫 케이크다냥!"},
		{"image": "res://assets/comics/cat_5.png", "speaker": "카라멜", "text": "맛을 보라냥. …어때, 달지? 우리가 판 게 전부 이렇게 될 수 있다냥!"},
		{"image": "res://assets/comics/cat_5b.png", "speaker": "카라멜", "text": "다음 산 모래는 무슨 맛일까냥? 같이 파러 가자냥, 대장!"},
	],
	"ev_leila_1": [
		{"image": "res://assets/events/op_leila_1.png", "speaker": "", "text": "오후의 상인 수레 안. 선반을 정리하던 레일라가 귀를 쫑긋 세웠다."},
		{"image": "res://assets/events/cg_leila_1.png", "speaker": "레일라", "text": "아, 단골손님! 마침 장부 정리 중이었어요. 요즘 모래 시세가 손님 덕분에 들썩들썩해요."},
		{"image": "res://assets/events/cg_leila_1.png", "speaker": "레일라", "text": "다들 '모래를 누가 사?' 하고 웃었는데… 저는 알았죠. 모래는 녹이면 유리, 유리는 빚으면 보물이 되거든요."},
		{"image": "res://assets/events/op_leila_1.png", "speaker": "레일라", "text": "그러니까 앞으로도 잘 부탁해요. 사막여우는 좋은 거래처를 절대 안 놓친답니다. 후훗."},
	],
	"ev_leila_2": [
		{"image": "res://assets/events/op_leila_2.png", "speaker": "", "text": "카라반이 멈춘 밤. 모닥불 옆에서 레일라가 차를 한 잔 건넸다."},
		{"image": "res://assets/events/op_leila_2.png", "speaker": "레일라", "text": "주문 다섯 번, 하나도 안 늦고 딱딱. 이런 손님은 제 장부 역사상 처음이에요."},
		{"image": "res://assets/events/cg_leila_2.png", "speaker": "레일라", "text": "사실 저, 어릴 때부터 지도에 없는 오아시스를 찾고 싶었어요. 그래서 상인이 됐고요. 돈을 모으면 어디든 갈 수 있으니까."},
		{"image": "res://assets/events/cg_leila_2.png", "speaker": "레일라", "text": "…손님이 찾는 그 바늘 끝에 뭐가 있든, 저도 같이 보고 싶네요. 그때까지 수레는 늘 열어 둘게요."},
	],
	"ev_leila_3": [
		{"image": "res://assets/events/op_leila_3.png", "speaker": "", "text": "늦은 밤 천막 안. 레일라가 망토를 살며시 펼쳤다. 안쪽에 누렇게 바랜 지도가 꿰매져 있었다."},
		{"image": "res://assets/events/op_leila_3.png", "speaker": "레일라", "text": "쉿, 이건 아무한테도 안 보여 준 거예요. 할머니의 할머니 때부터 내려온 카라반 지도랍니다."},
		{"image": "res://assets/events/cg_leila_3.png", "speaker": "레일라", "text": "여기 보세요. 모래산 네 개, 그중 하나엔 커다란 삼각형… 손님이 파는 곳이랑 똑같지 않아요?"},
		{"image": "res://assets/events/cg_leila_3.png", "speaker": "레일라", "text": "지도 끝엔 '바늘이 모이면 길이 열린다'라고 적혀 있어요. …저, 손님이랑 같이 그 길 끝을 보고 싶어요."},
	],
	"ev_leila_4": [
		{"image": "res://assets/events/op_leila_4.png", "speaker": "", "text": "새벽. 레일라를 따라 모래 언덕을 넘자, 믿을 수 없는 풍경이 펼쳐졌다."},
		{"image": "res://assets/events/cg_leila_4.png", "speaker": "레일라", "text": "찾았어요…! 지도에 없는 오아시스! 손님이 모래를 그렇게 빨아들인 덕분에 물길이 다시 열렸나 봐요!"},
		{"image": "res://assets/events/cg_leila_4.png", "speaker": "레일라", "text": "상인으로서 말하자면, 이 물 한 모금이면 금화 백 닢이에요. 하지만… 오늘은 공짜로 드릴게요. 우리 둘만의 비밀이니까."},
		{"image": "res://assets/events/op_leila_4.png", "speaker": "레일라", "text": "고마워요, 단골손님. 제 오랜 꿈, 손님 덕분에 이뤘어요. 이제 손님 꿈도 제가 도울 차례예요!"},
	],
	# 엔딩 뒤 이야기 (12/23)
	"ev_nefer_5": [
		{"image": "res://assets/events/cg_nefer_5a.png", "speaker": "", "text": "설탕 바람이 부는 아침. 신전 계단 위에 흰 예복을 입은 네페르가 서 있었다."},
		{"image": "res://assets/events/cg_nefer_5a.png", "speaker": "네페르", "text": "떨려요… 오늘부터 정말로 정식 신관이에요. 이 예복, 옛 대신관님이 입던 거래요."},
		{"image": "res://assets/events/cg_nefer_5a.png", "speaker": "", "text": "그녀가 태양의 바늘을 세워 들자, 사막 전체가 달콤한 금빛으로 물들었다."},
		{"image": "res://assets/events/cg_nefer_5b.png", "speaker": "네페르", "text": "…그리고 이건 정식 신관의 첫 임무예요. 설탕 사막이 안전한지, 먹어서 확인하기! 냠."},
		{"image": "res://assets/events/cg_nefer_5b.png", "speaker": "네페르", "text": "크림 묻었다고요? 모, 몰라요! …당신도 어서 먹어요. 혼자 먹으면 재미없단 말이에요."},
	],
	"ev_sek_5": [
		{"image": "res://assets/events/cg_sek_5a.png", "speaker": "", "text": "설탕 사막에 등불이 걸린 밤. 세크메트가 부채 두 개를 활짝 펼쳤다."},
		{"image": "res://assets/events/cg_sek_5a.png", "speaker": "세크메트", "text": "오늘은 밤새 출 거야! 이 축제, 네가 연 거나 마찬가지니까."},
		{"image": "res://assets/events/cg_sek_5b.png", "speaker": "세크메트", "text": "있잖아… 나 춤은 늘 혼자 췄거든. 근데 오늘은, 같이 출래?"},
		{"image": "res://assets/events/cg_sek_5b.png", "speaker": "세크메트", "text": "발은 밟아도 돼. 대신 손은 놓지 마. 알았지?"},
	],
	"ev_leila_5": [
		{"image": "res://assets/events/cg_leila_5a.png", "speaker": "", "text": "사막이 통째로 설탕이 된 다음 날. 레일라의 수레에 달콤한 냄새가 가득했다."},
		{"image": "res://assets/events/cg_leila_5a.png", "speaker": "레일라", "text": "솜사탕 하나에 포대 두 개! 아, 손님은 공짜예요. 원재료를 대 주신 분이니까요. 후훗."},
		{"image": "res://assets/events/cg_leila_5b.png", "speaker": "", "text": "장사를 일찍 접은 레일라가 아이스크림을 들고 분홍빛 언덕 위에서 손짓했다."},
		{"image": "res://assets/events/cg_leila_5b.png", "speaker": "레일라", "text": "할머니의 지도는 여기서 끝나요. 그러니까 이 앞은… 제가 새로 그릴 차례예요. 손님, 같이 걸어 주실 거죠?"},
	],
	# ── 12/23 추가: 호감도 6·7, 복장, 셋이 함께, 고양이 두 번째 이야기, 여행 사진첩 ──
	"ev_nefer_6": [
		{"image": "res://assets/events/cg_nefer_6a.png", "speaker": "", "text": "잠이 오지 않는 밤. 신전 지붕 위에서 네페르가 숄을 두르고 앉아 옆자리를 톡톡 두드렸다."},
		{"image": "res://assets/events/cg_nefer_6a.png", "speaker": "네페르", "text": "여기 올라오면 안 되는데… 견습 때부터 몰래 올라왔어요. 저기 봐요, 저 별 네 개. 모래산이랑 똑같이 늘어서 있죠?"},
		{"image": "res://assets/events/cg_nefer_6a.png", "speaker": "네페르", "text": "예전엔 별을 보면서 빌었어요. 누가 좀 와 주세요, 하고요. 요즘은… 빌 게 없어서 그냥 봐요."},
		{"image": "res://assets/events/cg_nefer_6b.png", "speaker": "", "text": "말끝이 점점 느려지더니, 네페르의 고개가 꾸벅 기울었다."},
		{"image": "res://assets/events/cg_nefer_6b.png", "speaker": "네페르", "text": "안 자요… 별 세고 있었어요. 하나, 둘… 당신은 몇 번째였더라…"},
	],
	"ev_nefer_7": [
		{"image": "res://assets/events/cg_nefer_7a.png", "speaker": "", "text": "해가 뜨기 직전. 네페르가 백 년 동안 닫혀 있던 신전의 정문을 두 손으로 밀어 열었다."},
		{"image": "res://assets/events/cg_nefer_7a.png", "speaker": "네페르", "text": "이 문은 신전이 가장 귀한 손님을 맞을 때만 여는 거래요. 그래서 오늘 열기로 했어요. 제가 정했어요."},
		{"image": "res://assets/events/cg_nefer_7b.png", "speaker": "네페르", "text": "이거 받아 주세요. 태양의 바늘을 감싸고 있던 금으로 만든 반쪽 해예요. 나머지 반쪽은… 제가 가지고 있을게요."},
		{"image": "res://assets/events/cg_nefer_7c.png", "speaker": "", "text": "아침 해가 설탕 사막을 물들였다. 네페르가 맨발로 언덕을 뛰어 내려가다 돌아서서 손을 내밀었다."},
		{"image": "res://assets/events/cg_nefer_7c.png", "speaker": "네페르", "text": "신관은 신전을 지키는 사람이라고 배웠어요. 근데 지키고 싶은 게 신전 말고도 하나 더 생겼어요."},
		{"image": "res://assets/events/cg_nefer_7d.png", "speaker": "네페르", "text": "좋아해요. …말했다! 저 방금 말한 거 맞죠? 아, 왜 눈물이 나지. 기쁜 건데."},
		{"image": "res://assets/events/cg_nefer_7d.png", "speaker": "", "text": "목걸이 두 개가 부딪히며 작게 짤랑, 하고 울렸다. 둥근 해 하나가 되었다."},
	],
	"ev_sek_6": [
		{"image": "res://assets/events/cg_sek_6a.png", "speaker": "", "text": "노을 진 옥상. 세크메트가 불쑥 손을 내밀었다."},
		{"image": "res://assets/events/cg_sek_6a.png", "speaker": "세크메트", "text": "지난번엔 네 발이 너무 정직하더라. 오늘은 제대로 가르쳐 줄게. 자, 왼발부터!"},
		{"image": "res://assets/events/cg_sek_6a.png", "speaker": "세크메트", "text": "아니, 그건 오른발이고. …그건 내 발이고!"},
		{"image": "res://assets/events/cg_sek_6b.png", "speaker": "", "text": "결국 둘 다 모래 위로 데굴데굴 굴렀다. 구경하던 사자까지 옆에 드러누웠다."},
		{"image": "res://assets/events/cg_sek_6b.png", "speaker": "세크메트", "text": "아하하! 무대에서 이렇게 넘어졌으면 난 쫓겨났을 거야. 근데 있잖아, 지금까지 춘 것 중에 제일 재밌었어."},
	],
	"ev_sek_7": [
		{"image": "res://assets/events/cg_sek_7a.png", "speaker": "", "text": "달빛만 내리는 옛 신전의 무대. 세크메트가 처음 보는 검은 예복을 입고 서 있었다."},
		{"image": "res://assets/events/cg_sek_7a.png", "speaker": "세크메트", "text": "여기, 내가 도망쳐 나온 그 신전이야. 마지막 춤을 안 추고 갔거든. 그게 계속 걸렸어."},
		{"image": "res://assets/events/cg_sek_7b.png", "speaker": "", "text": "음악도 없는 춤이었다. 옷자락이 돌 때마다 금빛이 길게 따라왔다."},
		{"image": "res://assets/events/cg_sek_7c.png", "speaker": "세크메트", "text": "…끝. 이 춤은 원래 신한테 바치는 건데, 오늘은 관객이 한 명이었어. 누군지는 알지?"},
		{"image": "res://assets/events/cg_sek_7c.png", "speaker": "세크메트", "text": "나 어디에도 오래 안 있는 거 알잖아. 근데 네 옆은… 떠날 이유를 못 찾겠더라."},
		{"image": "res://assets/events/cg_sek_7d.png", "speaker": "", "text": "날이 밝았다. 언덕에 기대앉은 세크메트가 해를 보며 웃었다."},
		{"image": "res://assets/events/cg_sek_7d.png", "speaker": "세크메트", "text": "좋아한다고, 바보야. 두 번은 안 말해. …아니다, 내일 또 말해 줄게."},
	],
	"ev_nefer_swim": [
		{"image": "res://assets/events/cg_nefer_swim_a.png", "speaker": "", "text": "한낮의 오아시스. 네페르가 밀짚모자를 푹 눌러쓰고 물가에 앉아 있었다."},
		{"image": "res://assets/events/cg_nefer_swim_a.png", "speaker": "네페르", "text": "너, 너무 보지 마세요! 신전 연못에선 발만 담갔단 말이에요. 이런 옷은 처음이라…"},
		{"image": "res://assets/events/cg_nefer_swim_b.png", "speaker": "", "text": "그러더니 갑자기 두 손 가득 물을 떠서 뿌렸다."},
		{"image": "res://assets/events/cg_nefer_swim_b.png", "speaker": "네페르", "text": "에잇! 빈틈이에요! …후후, 미우가 왜 물을 싫어하는지 모르겠어요. 이렇게 재밌는데!"},
	],
	"ev_nefer_modern": [
		{"image": "res://assets/events/cg_nefer_modern_a.png", "speaker": "", "text": "도시의 작은 찻집. 네페르가 커피 잔을 두 손으로 꼭 쥐었다."},
		{"image": "res://assets/events/cg_nefer_modern_a.png", "speaker": "네페르", "text": "위에 이 하얀 건 뭐예요? 구름? …앗, 달아요! 모래산 맛이 나요!"},
		{"image": "res://assets/events/cg_nefer_modern_b.png", "speaker": "", "text": "밖으로 나오자 비가 내렸다. 네페르는 우산을 쓴 채 한참 하늘을 올려다봤다."},
		{"image": "res://assets/events/cg_nefer_modern_b.png", "speaker": "네페르", "text": "비 소리는 책에서만 읽었어요. 후두둑, 이라고 적혀 있었는데… 진짜 후두둑이네요."},
		{"image": "res://assets/events/cg_nefer_modern_b.png", "speaker": "네페르", "text": "조금만 천천히 걸어요. 우산이 하나뿐이라 다행이에요."},
	],
	"ev_nefer_sleep": [
		{"image": "res://assets/events/cg_nefer_sleep_a.png", "speaker": "", "text": "늦은 밤. 촛불을 잔뜩 켜 둔 방에서 네페르가 베개를 꼭 끌어안고 있었다."},
		{"image": "res://assets/events/cg_nefer_sleep_a.png", "speaker": "네페르", "text": "저기… 미우가 무서운 얘기를 해 줘서요. 모래 속에서 손이 나오는 얘기요."},
		{"image": "res://assets/events/cg_nefer_sleep_a.png", "speaker": "네페르", "text": "네? 그거 당신 얘기라고요? …아. 그럼 하나도 안 무섭네요."},
		{"image": "res://assets/events/cg_nefer_sleep_b.png", "speaker": "", "text": "안심한 네페르는 베개에 뺨을 묻었다. 반쯤 감긴 눈으로, 잠들 때까지 이쪽을 보고 있었다."},
	],
	"ev_nefer_festival": [
		{"image": "res://assets/events/cg_nefer_festival_a.png", "speaker": "", "text": "등불이 가득한 축제날. 네페르가 황금 가면을 손에 들고 살금살금 걸어왔다."},
		{"image": "res://assets/events/cg_nefer_festival_a.png", "speaker": "네페르", "text": "신관은 축제 때 늘 제단 앞에만 서 있어요. 그래서 오늘은 가면 쓰고 몰래 나왔어요. 쉿!"},
		{"image": "res://assets/events/cg_nefer_festival_b.png", "speaker": "", "text": "첫 불꽃이 터졌다. 돌아본 네페르의 눈 속에서 작은 불꽃이 또 한 번 터졌다."},
		{"image": "res://assets/events/cg_nefer_festival_b.png", "speaker": "네페르", "text": "소원 빌었어요? 저는 안 빌었어요. 불꽃 말고 다른 걸 보느라 늦어 버렸거든요."},
	],
	"ev_sek_swim": [
		{"image": "res://assets/events/cg_sek_swim_a.png", "speaker": "", "text": "오아시스 물가. 세크메트가 공을 뒤로 힘껏 젖히며 씩 웃었다."},
		{"image": "res://assets/events/cg_sek_swim_a.png", "speaker": "세크메트", "text": "받아라~! 지는 사람이 수박 사기야!"},
		{"image": "res://assets/events/cg_sek_swim_b.png", "speaker": "", "text": "삼십 대 영. 세크메트가 수박을 크게 베어 물었다."},
		{"image": "res://assets/events/cg_sek_swim_b.png", "speaker": "세크메트", "text": "음~ 남이 사 준 수박이 제일 달아. 자, 가운데는 너 줄게. 열심히 졌으니까."},
	],
	"ev_sek_modern": [
		{"image": "res://assets/events/cg_sek_modern_a.png", "speaker": "", "text": "번쩍이는 오락실. 세크메트가 리듬 게임 버튼을 부술 기세로 두드리고 있었다."},
		{"image": "res://assets/events/cg_sek_modern_a.png", "speaker": "세크메트", "text": "이 기계, 나한테 퍼펙트래! 당연하지, 난 프로라고! 한 판 더!"},
		{"image": "res://assets/events/cg_sek_modern_b.png", "speaker": "", "text": "땀을 닦더니 이번엔 작은 사진 부스로 끌고 들어갔다."},
		{"image": "res://assets/events/cg_sek_modern_b.png", "speaker": "세크메트", "text": "하나, 둘, 찰칵! …너 눈 감았다. 이거 내가 가질래. 평생 놀려야지."},
	],
	"ev_sek_sleep": [
		{"image": "res://assets/events/cg_sek_sleep_a.png", "speaker": "", "text": "잠옷으로 갈아입은 세크메트가 베개를 높이 쳐들었다."},
		{"image": "res://assets/events/cg_sek_sleep_a.png", "speaker": "세크메트", "text": "카라반의 밤에는 규칙이 하나 있어. 먼저 자는 사람은 베개로 맞는다!"},
		{"image": "res://assets/events/cg_sek_sleep_b.png", "speaker": "", "text": "십 분 뒤. 규칙을 만든 사람이 제일 먼저 잠들었다."},
		{"image": "res://assets/events/cg_sek_sleep_b.png", "speaker": "세크메트", "text": "으음… 앙코르는… 한 번만이야…"},
		{"image": "res://assets/events/cg_sek_sleep_b.png", "speaker": "", "text": "베개 대신 담요를 덮어 주자, 꼬리 끝이 한 번 살랑 움직였다."},
	],
	"ev_sek_festival": [
		{"image": "res://assets/events/cg_sek_festival_a.png", "speaker": "", "text": "쿵, 쿵! 축제 한가운데서 세크메트가 커다란 북을 두드리고 있었다."},
		{"image": "res://assets/events/cg_sek_festival_a.png", "speaker": "세크메트", "text": "오늘은 춤 말고 북! 다들 내 소리에 맞춰 춤추는 거야. 어때, 이것도 멋지지?"},
		{"image": "res://assets/events/cg_sek_festival_b.png", "speaker": "", "text": "축제가 끝난 숲길. 작은 불꽃 막대 하나가 그녀의 얼굴을 비췄다."},
		{"image": "res://assets/events/cg_sek_festival_b.png", "speaker": "세크메트", "text": "시끄러운 게 끝나고 나면 늘 좀 쓸쓸했거든. 이번엔 안 그러네. …네가 안 가고 있어서 그런가."},
	],
	"ev_all_1": [
		{"image": "res://assets/events/cg_all_1.png", "speaker": "", "text": "레일라의 수레 옆 모닥불. 오늘은 웬일로 세 사람이 한자리에 모였다."},
		{"image": "res://assets/events/cg_all_1s.png", "speaker": "세크메트", "text": "그래서 내가 그 신전에서 뛰쳐나왔다니까. …앗."},
		{"image": "res://assets/events/cg_all_1n.png", "speaker": "네페르", "text": "아, 그거요? 알고 있었어요. 신전 명부에 \"춤추다 도망감\"이라고 적혀 있거든요."},
		{"image": "res://assets/events/cg_all_1s.png", "speaker": "세크메트", "text": "뭐?! 그럼 지금까지 숨긴 난 뭐가 돼!"},
		{"image": "res://assets/events/cg_all_1l.png", "speaker": "레일라", "text": "후훗, 두 분 싸우는 거 구경하는 값은 안 받을게요. 아, 꼬치값은 받아요."},
		{"image": "res://assets/events/cg_all_1.png", "speaker": "", "text": "모닥불이 꺼질 때까지 아무도 먼저 일어나지 않았다."},
	],
	"ev_all_2": [
		{"image": "res://assets/events/cg_all_2.png", "speaker": "", "text": "야시장이 열린 밤. 셋이 나란히 등불 아래로 걸어왔다."},
		{"image": "res://assets/events/cg_all_2.png", "speaker": "네페르", "text": "오늘은 레일라가 다 사 준대요!"},
		{"image": "res://assets/events/cg_all_2l.png", "speaker": "레일라", "text": "제가요?! 저는 \"싸게 판다\"고 했지 \"산다\"고는…!"},
		{"image": "res://assets/events/cg_all_2.png", "speaker": "세크메트", "text": "이미 늦었어~ 난 부채 샀고 네페르는 등을 샀거든. 장부에 달아 놔!"},
		{"image": "res://assets/events/cg_all_2l.png", "speaker": "레일라", "text": "으으… 좋아요. 우정 비용, 한 줄. …이런 항목은 처음 써 보네요."},
	],
	"ev_all_3": [
		{"image": "res://assets/events/cg_all_3.png", "speaker": "", "text": "설탕 사막 한가운데 돗자리가 펼쳐졌다. 도시락은 필요 없었다. 온 사방이 간식이니까."},
		{"image": "res://assets/events/cg_all_3s.png", "speaker": "세크메트", "text": "이 딸기 좀 봐, 사자도 탐내잖아! 누가 이걸 모래라고 판 거야?"},
		{"image": "res://assets/events/cg_all_3.png", "speaker": "레일라", "text": "…저요. 그것도 아주 비싸게요."},
		{"image": "res://assets/events/cg_all_3n.png", "speaker": "네페르", "text": "처음엔 저 혼자 기도하고, 세크메트 혼자 춤추고, 레일라 혼자 떠돌았잖아요. 전부 당신이 삽을 든 날부터 달라졌어요."},
		{"image": "res://assets/events/cg_all_3.png", "speaker": "", "text": "누가 먼저랄 것도 없이 찻잔 네 개가 부딪혔다. 설탕 바람이 한 번 크게 불었다."},
	],
	"ev_cat_1": [
		{"image": "res://assets/comics/cat_6a.png", "speaker": "", "text": "미우가 주위를 살피더니 낡은 나무 상자를 열어 보였다. 단추, 숟가락, 유리구슬이 가득했다."},
		{"image": "res://assets/comics/cat_6a.png", "speaker": "미우", "text": "내 보물 상자다냥! 산에서 나온 반짝이는 건 다 모았다냥. 아무한테도 안 보여 줬다냥."},
		{"image": "res://assets/comics/cat_6b.png", "speaker": "", "text": "미우가 맨 밑에서 꺼낸 건 녹슨 삽이었다. 처음 만난 날, 모래산 앞에 꽂혀 있던 그 삽."},
		{"image": "res://assets/comics/cat_6b.png", "speaker": "미우", "text": "이게 일등 보물이다냥. 이거 없었으면 네가 안 팠을 거고, 그럼 우리도 없었을 거다냥!"},
	],
	"ev_cat_2": [
		{"image": "res://assets/comics/cat_7a.png", "speaker": "", "text": "하늘에서 하얀 가루가 내려 언덕을 덮었다. 우유가 걸음을 멈추고 하늘을 올려다봤다."},
		{"image": "res://assets/comics/cat_7a.png", "speaker": "우유", "text": "눈이다냥… 사막에도 눈이 온다냥. 안 자고 있길 잘했다냥."},
		{"image": "res://assets/comics/cat_7b.png", "speaker": "", "text": "혀끝에 한 송이가 앉았다. 우유의 눈이 동그래졌다."},
		{"image": "res://assets/comics/cat_7b.png", "speaker": "우유", "text": "…슈가파우더다냥. 이런 눈이면 매일 깨어 있을 수 있다냥. 음, 이틀에 한 번은."},
	],
	"ev_cat_3": [
		{"image": "res://assets/comics/cat_8a.png", "speaker": "", "text": "초코가 어디선가 망원경을 구해 왔다. 며칠째 같은 하늘만 보고 있다."},
		{"image": "res://assets/comics/cat_8a.png", "speaker": "초코", "text": "별자리 지도에 빈 데가 있다냥. 아무도 이름을 안 붙인 자리."},
		{"image": "res://assets/comics/cat_8b.png", "speaker": "초코", "text": "별똥별이 지나간 저 자리. 이으면 귀 두 개에 꼬리 하나다냥. …내가 이름 붙였다냥."},
		{"image": "res://assets/comics/cat_8b.png", "speaker": "", "text": "무슨 이름이냐고 묻자, 초코는 한참 뒤에야 작게 대답했다."},
		{"image": "res://assets/comics/cat_8b.png", "speaker": "초코", "text": "\"대장\". …웃으면 취소한다냥."},
	],
	"ev_cat_4": [
		{"image": "res://assets/comics/cat_9a.png", "speaker": "", "text": "굉음과 함께 무언가가 머리 위로 날아갔다. 청소기였다. 호두가 타고 있었다."},
		{"image": "res://assets/comics/cat_9a.png", "speaker": "호두", "text": "성공이다냥! 흡입구를 뒤로 돌렸더니 난다냥! 계산대로다냥!"},
		{"image": "res://assets/comics/cat_9b.png", "speaker": "", "text": "삼십 초 뒤. 볼에 검댕을 묻힌 호두가 작업실에 멍하니 서 있었다."},
		{"image": "res://assets/comics/cat_9b.png", "speaker": "호두", "text": "…착륙은 계산에 없었다냥. 네 청소기는 안 건드렸으니 걱정 마라냥. 이건 내 거다냥."},
	],
	"ev_cat_5": [
		{"image": "res://assets/comics/cat_10a.png", "speaker": "", "text": "사막 한가운데 집채만 한 케이크가 서 있었다. 카라멜이 꼭대기에서 딸기를 올리는 중이었다."},
		{"image": "res://assets/comics/cat_10a.png", "speaker": "카라멜", "text": "대장! 딸기 하나만 던져 줘냥! …나이스 캐치다냥!"},
		{"image": "res://assets/comics/cat_10b.png", "speaker": "카라멜", "text": "완성이다냥! 이름은 \"모래산 케이크\". 위에서부터 파먹어야 한다냥. 그게 우리 방식이니까!"},
		{"image": "res://assets/comics/cat_10b.png", "speaker": "카라멜", "text": "맨 밑엔 초콜릿 바늘을 숨겨 놨다냥. 찾는 사람이 다음 대장이다냥!"},
	],
	"ev_cats": [
		{"image": "res://assets/comics/cat_all.png", "speaker": "", "text": "다섯 고양이가 모닥불 앞에 나란히 섰다. 오늘은 아무도 삽을 들지 않았다."},
		{"image": "res://assets/comics/cat_all.png", "speaker": "미우", "text": "에헴! 지금부터 대장 임명식을 한다냥! 초코, 상장 읽어라냥!"},
		{"image": "res://assets/comics/cat_all.png", "speaker": "초코", "text": "…\"매일 쓰다듬어 줘서 고맙다냥.\" 끝. 길게 쓰라더니 나한테 시켰다냥."},
		{"image": "res://assets/comics/cat_all.png", "speaker": "호두", "text": "훈장은 청소기 나사로 만들었다냥. 자석이라 어디든 붙는다냥."},
		{"image": "res://assets/comics/cat_all.png", "speaker": "카라멜", "text": "케이크도 있다냥! …우유가 벌써 옆에서 자고 있다냥."},
		{"image": "res://assets/comics/cat_all.png", "speaker": "우유", "text": "음냐… 대장, 내일도 같이 파자냥…"},
	],
	"ph_1": [
		{"image": "res://assets/album/ph_1.png", "speaker": "미우", "text": "사막에 웬 배다냥! 옛날엔 여기가 전부 바다였나 보다냥. …우유 바다였으려나?"},
	],
	"ph_2": [
		{"image": "res://assets/album/ph_2.png", "speaker": "우유", "text": "엄청 큰 생선 뼈다냥… 베고 자기 딱 좋다냥."},
	],
	"ph_3": [
		{"image": "res://assets/album/ph_3.png", "speaker": "초코", "text": "오로라다냥. 말은 필요 없다냥. 그냥 봐라냥."},
	],
	"ph_4": [
		{"image": "res://assets/album/ph_4.png", "speaker": "세크메트", "text": "야호~! 여기 메아리도 있어! 들었어? 나보고 예쁘대!"},
	],
	"ph_5": [
		{"image": "res://assets/album/ph_5.png", "speaker": "네페르", "text": "호수가 통통 튀어요! 돌을 던졌더니 돌이 돌아왔어요…!"},
	],
	"ph_6": [
		{"image": "res://assets/album/ph_6.png", "speaker": "레일라", "text": "이 얼음사탕, 모서리를 조금 떼어 먹었는데 아무도 모르겠죠? 후훗."},
	],
	"ph_7": [
		{"image": "res://assets/album/ph_7.png", "speaker": "카라멜", "text": "소원 열 개 빌었다냥! 아홉 개는 간식이고 하나는 비밀이다냥."},
	],
	"ph_8": [
		{"image": "res://assets/album/ph_8.png", "speaker": "호두", "text": "모래에 묻힌 옛 도시다냥. 부품이 산더미다냥…! 하루만 더 있다 가자냥. 이틀도 좋다냥."},
	],
	"ph_9": [
		{"image": "res://assets/album/ph_9.png", "speaker": "네페르", "text": "백 년에 한 번 핀대요. 우리, 정말 딱 맞춰 왔네요."},
	],
	"ph_10": [
		{"image": "res://assets/album/ph_10.png", "speaker": "레일라", "text": "위에서 보면 손님이 파낸 산이 다 보여요. 이거, 지도 새로 그려야겠는데요?"},
	],
	"ph_11": [
		{"image": "res://assets/album/ph_11.png", "speaker": "세크메트", "text": "이것도 맛있고 저것도 맛있어! 너 돈 얼마 있어? 다 썼다고? 벌써?"},
	],
	"ph_12": [
		{"image": "res://assets/album/ph_12.png", "speaker": "미우", "text": "다들 여기 봐라냥! 하나, 둘, 냥~! …이번 여행 사진첩은 이걸로 꽉 찼다냥!"},
	],
}


static func has_comic(id: String) -> bool:
	return DATA.has(id) and (DATA[id] as Array).size() > 0


## 장면을 대표하는 그림: 이벤트·고양이 이야기는 핵심 순간(나중에 넣은 가로 그림), 나머지는 첫 컷
static func key_image(id: String) -> String:
	var p: Array = DATA.get(id, [])
	if p.is_empty():
		return ""
	if (id.begins_with("ev_") and not id.begins_with("ev_cat")) or id.begins_with("cat_"):
		for q in p:
			var im := String(q["image"])
			if im.contains("/cg_") or im.ends_with("b.png"):
				return im
	return String(p[0]["image"])


## 자를 때 위쪽(0)·아래쪽(1) 중 어디를 남길지 따로 정한 그림: 밤하늘 아래 작게 선 그림, 중요한 물건이 맨 아래 있는 그림
const KEEP := {"cat_all": 0.85, "cat_8a": 0.85, "ph_3": 0.85, "ph_7": 0.85, "ph_8": 0.85, "cg_all_1": 0.85, "cg_all_3": 0.85,
	"cg_all_2": 0.65, "cg_nefer_7b": 0.65, "cg_sek_festival_b": 1.0}

## 그림을 칸 비율(가로/세로)에 맞춰 자름. 인물 그림은 위쪽을 더 남김 — 가운데만 자르면 귀와 머리가 잘림 (12/23)
static func fit(path: String, ratio: float) -> Texture2D:
	var t: Texture2D = load(path)
	var sz := t.get_size()
	var h := sz.x / ratio
	if h >= sz.y:
		return t
	var person := path.contains("/op_") or path.contains("/cg_") or path.contains("/cat_") or path.contains("/ph_")
	var keep := 0.08 if person else 0.5
	for k in KEEP:
		if path.ends_with("/%s.png" % k):
			keep = KEEP[k]
	var at := AtlasTexture.new()
	at.atlas = t
	at.region = Rect2(0, roundf((sz.y - h) * keep), sz.x, roundf(h))
	return at


static func panels(id: String) -> Array:
	var out: Array = []
	for p in DATA.get(id, []):
		var q: Dictionary = (p as Dictionary).duplicate()
		q["text"] = now(String(q["text"]))
		out.append(q)
	return out


## 엔딩을 본 뒤(무한 모드)에도 '바늘을 다 찾으면…'이라고 말하지 않게, 그때는 이 대사로 바꿔 말함 (12/23 검수)
const AFTER := {
	"바늘이 다 모이면 저도 정식 신관이 될 수 있을까요? 그러면 이 옥좌 옆에 당신 자리도 만들어 둘게요.": "바늘이 다 모인 덕분에 저도 곧 정식 신관이 된대요. 그래서… 이 옥좌 옆에 당신 의자도 하나 놓았어요.",
	"너처럼 모래를 열심히 모으는 사람은 처음 봐. 혹시… 모래 밑에 뭐가 있는지 알고 있는 거야?": "너처럼 모래를 열심히 모으는 사람은 처음 봐. 바늘도 다 찾았으면서, 아직도 파는 거야?",
	"후훗, 비밀이면 됐어. 대신 가끔 들러서 내 춤 구경해. 관객이 고양이뿐이라 심심하거든.": "후훗, 그냥 좋아서 판다고? 마음에 들었어. 가끔 들러서 내 춤도 구경해. 관객이 고양이뿐이라 심심하거든.",
	"앞으로도 보러 와! 네가 바늘을 다 찾을 때까지, 이 카라반은 계속 여기 있을 테니까.": "앞으로도 보러 와! 바늘은 다 찾았지만, 이 카라반은 계속 여기 있을 테니까.",
	"…손님이 찾는 그 바늘 끝에 뭐가 있든, 저도 같이 보고 싶네요. 그때까지 수레는 늘 열어 둘게요.": "…바늘 끝에 설탕 사막이 있을 줄은 몰랐지만요. 다음엔 또 뭐가 나올지, 저도 같이 보고 싶네요. 수레는 늘 열어 둘게요.",
	"지도 끝엔 '바늘이 모이면 길이 열린다'라고 적혀 있어요. …저, 손님이랑 같이 그 길 끝을 보고 싶어요.": "지도 끝엔 '바늘이 모이면 길이 열린다'라고 적혀 있어요. 바늘은 이미 모였으니… 우리, 그 길 끝을 같이 보러 가요.",
	"오늘은 바늘 조각, 좀 찾았어요?": "오늘은 어느 모래산에 다녀왔어요?",
	"신전에서는 태양의 바늘을 아주 오래 기다려 왔대요.": "태양의 바늘이 돌아온 뒤로 신전이 밤에도 환해요. 다 당신 덕분이에요.",
	"사막의 모래는 밤이 되면 조금 달콤한 냄새가 나요. 기분 탓일까요?": "이제 모래에서 단내가 나도 모른 척 안 해도 되네요. 후후.",
	"바늘을 다 찾으면… 당신은 떠나는 거예요?": "바늘을 다 찾았는데도 안 떠나 줘서… 고마워요.",
	"태양의 바늘이 다 모여도, 이 신전 문은 언제나 당신에게 열려 있어요.": "태양의 바늘은 다 모였지만, 이 신전 문은 언제나 당신에게 열려 있어요.",
	"있잖아요… 바늘 끝에 뭐가 있든, 저는 당신 옆에 있을래요.": "있잖아요… 다음 모래산에 뭐가 있든, 저는 당신 옆에 있을래요.",
	"바늘을 다 찾으면… 너도 다른 사막으로 떠날 거야?": "바늘도 다 찾았는데 안 떠났네? …다행이다. 아냐, 아무 말도 안 했어.",
	"바늘을 다 찾으면 축제를 열자. 내가 밤새 춤춰 줄게. 너 하나만 보면서.": "바늘 찾은 축제, 아직 안 끝났어. 내가 밤새 춤춰 줄게. 너 하나만 보면서.",
}


static func now(t: String) -> String:
	return String(AFTER.get(t, t)) if (GameState.game_cleared or GameState.loop > 1) else t
