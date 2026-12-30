extends Node
## 게임 전체 상태 (오토로드: GameState) — 3D 버전
##
## ▶ 경제 흐름 (작업장 물건을 눌러서 진행)
##   흡입한 모래 → 모래 통(용량 제한) → [포대자루] 통을 비워 봉투에 담기 → 봉투 5개 = 포대 1개
##     → [상인 수레] 포대째 팔기
##     → [용광로] 포대를 재고로 채워 넣으면 녹아서 유리 → [상인 수레] 유리 팔기 (더 비쌈)
##     → [공방] 유리로 공예품 만들기 → 판매용은 [상인 수레]에서, 선물용은 디저트 모드에서 캐릭터에게
##
## ▶ 건설 (스테이지별 해금)
##   기본 설치: 포대자루, 상인 수레, 작업대
##   건설 부지에서 재료(모래·포대·유리)를 내고 건설: 연구 책상(1스테이지) / 용광로(2) / 공방(3)
##   디저트 모드(2스테이지부터): 캐릭터와 대화·선물 → 호감도 레벨업마다 스킬 포인트
##
## 밸런스 수치는 아래 "밸런스" 구역에 모여 있습니다.

signal money_changed(value: float)
signal upgrades_changed
signal skills_changed
signal skill_point_gained(amount: int)
signal sold(amount: float, kind: String)
signal achievement_reached(id: String)
signal pearls_changed
signal costume_changed(target: String)
signal ult_changed
signal settings_changed
signal saved
signal milestone_reached(key: String, lv: int, title: String, desc: String)

const SETTINGS_PATH := "user://settings.json"
const OFFLINE_MAX_HOURS := 8.0     # 자리 비운 시간은 최대 이만큼만 쳐 줌
const OFFLINE_RATE := 0.5          # 자리 비운 동안은 고양이 효율의 절반
const OFFLINE_CAP_SECS := 300.0    # 12/23: 20분치는 1회차(약 40~60분)의 절반을 공짜로 주는 셈 → 5분치
#   # 자리 비운 보상 상한 = 직접 할 때 평균 수입 × 이 초

const SAVE_PATH_MAIN := "user://save.json"
## 테스트용 샌드박스: 주소에 ?sandbox 를 붙이면 따로 저장(본 세이브는 안 건드림), 2스테이지·자원 넉넉하게 시작
var sandbox := false
var SAVE_PATH := SAVE_PATH_MAIN
const MAX_STAGE := 4             # 스테이지마다 모래산 밑에 제단 하나. 마지막 스테이지 = 피라미드
const BRICK_START_STAGE := 3     # 이 스테이지부터 벽돌 층 등장
const MAX_CATS := 4

# ── 업그레이드 (돈) ─────────────────────────────────────────
# base_cost * growth^레벨 = 다음 레벨 비용
# where: 어느 물건의 창에서 사는지 (workbench 작업대 / sack 포대자루 / merchant 상인 / kiln 용광로 / craft 공방)
# show: "always" / "stage2" (벽돌 등장 후) / "kiln" (용광로 건설 후) / "craft" (공방 건설 후)
## 12/22 난이도: 시뮬(봇 52분에 맞춤) 기준 구매 간격이 평균 30~50초, 장이 바뀌는 순간 3~4개씩 한꺼번에 →
## 조사 목표(1~2분마다 하나, 몰리지 않게)에 맞춰 상승률 +0.4 (값이 더 빨리 오름 → 덜 자주, 한 번 살 때 더 고민)
const UPGRADES := {
	# 12/15: 1장은 삽으로 시작 → 2장에서 청소기를 삼 (흡입구·속도는 청소기를 산 뒤)
	"vacuum":      {"name": "청소기",     "desc": "넓게 빨아들이는 청소기 (Z) — 삽보다 훨씬 빠름", "base_cost": 450.0, "growth": 1.0, "max": 1, "where": "workbench", "show": "never"},
	"radius":      {"name": "흡입구 크기", "desc": "한 번에 빨아들이는 범위 ↑", "base_cost": 450.0, "growth": 2.60, "max": 15, "where": "workbench", "show": "vacuum"},
	"speed":       {"name": "흡입 속도",   "desc": "초당 흡입 횟수 ↑",          "base_cost": 600.0, "growth": 2.80, "max": 15, "where": "workbench", "show": "vacuum"},
	"bin":         {"name": "모래 통 용량", "desc": "통에 담을 수 있는 모래 ↑",  "base_cost": 100.0, "growth": 2.70, "max": 20, "where": "sack", "show": "always"},
	"partner":     {"name": "파트너 훈련", "desc": "고양이 흡입 속도·범위 ↑",    "base_cost": 1000.0, "growth": 2.80, "max": 20, "where": "workbench", "show": "stage:2"},
	"shovel":      {"name": "삽 날 갈기",  "desc": "삽 한 번에 파는 깊이 ↑",      "base_cost": 80.0, "growth": 2.65, "max": 12, "where": "workbench", "show": "shovel"},
	"drill":       {"name": "드릴",       "desc": "벽돌·피라미드 피해 ↑",       "base_cost": 3000.0, "growth": 2.75, "max": 40, "where": "workbench", "show": "stage2"},
	"pour":        {"name": "붓기 속도",   "desc": "통 속 모래를 기계에 붓는 속도 ↑",   "base_cost": 120.0, "growth": 2.25, "max": 15, "where": "sack", "show": "always"},
	"sack":        {"name": "큰 포대",     "desc": "포대 하나에 담기는 모래 ↑ (포대 값도 ↑)",   "base_cost": 400.0, "growth": 2.10, "max": 20, "where": "sack", "show": "never"},   # 12/22: 포대가 커지는 만큼 개수가 줄어 돈은 그대로(건설 재료는 오히려 비싸짐) — 효과 없는 업그레이드라 뺌
	"price":       {"name": "단골 거래",   "desc": "모래 포대 판매 가격 ↑",       "base_cost": 900.0, "growth": 2.85, "max": 30, "where": "merchant", "show": "always"},
	"glass_price": {"name": "유리 감정",   "desc": "유리 판매 가격 ↑",           "base_cost": 500.0, "growth": 1.90, "max": 25, "where": "merchant", "show": "never"},
	"kiln_speed":  {"name": "화력",       "desc": "선물 굽는 시간 ↓",   "base_cost": 300.0, "growth": 1.85, "max": 20, "where": "kiln", "show": "kiln"},
	"craft_speed": {"name": "손재주",     "desc": "공예품 만드는 시간 ↓",        "base_cost": 800.0, "growth": 1.85, "max": 20, "where": "craft", "show": "never"},
	"craft_price": {"name": "공예품 감정", "desc": "판매용 공예품 가격 ↑",         "base_cost": 1200.0, "growth": 1.90, "max": 25, "where": "merchant", "show": "never"},
}
const UPGRADE_ORDER := ["vacuum", "shovel", "radius", "speed", "bin", "partner", "drill", "pour", "sack", "price", "glass_price", "craft_price", "kiln_speed", "craft_speed"]

# ── 건설 ─────────────────────────────────────────────────
# 건설 부지에 짓는 건물. unlock = 해금 스테이지, costs = 몇 번째로 짓는지에 따른 재료
# 재료: sand(모래 통에 든 모래), bundle(포대), glass(유리)
const PADS := 5                                   # 건설 부지 수
const BUILDINGS := {
	"research": {"name": "연구 책상", "desc": "스킬트리를 열 수 있어요. (K키)", "unlock": 1, "max": 1,
		"costs": [{"bundle": 3}]},   # 통 속 모래를 재료로 쓰면 "통을 비우라"는 습관과 부딪혀서 헷갈림 → 포대만
	"kiln": {"name": "용광로", "desc": "포대로 히로인 선물을 구워요.", "unlock": 1, "max": 1,
		"costs": [{"bundle": 6}]},   # 1개로 다 처리 (12/14 — 3개까지는 필요 없음)
	# 히로인은 각자 건물을 지어야 만날 수 있음 (12/15): 네페르 = 제사장의 집(1장), 세크메트 = 사자 제단(2장)
	"priest": {"name": "제사장의 집", "desc": "네페르가 머무는 곳. 디저트 모드(Q)에서 만날 수 있어요.", "unlock": 1, "max": 1,
		"costs": [{"bundle": 5}]},
	"lion": {"name": "사자 제단", "desc": "세크메트가 춤추는 곳. 디저트 모드(Q)에서 만날 수 있어요.", "unlock": 2, "max": 1,
		"costs": [{"bundle": 12}]},
	# 12/23 사용자: 다섯 번째 부지에 지을 게 없었음 → 벽돌이 드릴로만 깨지게 된 3장에서 대원들도 벽돌을 깨게
	"lodge": {"name": "탐험대 숙소", "desc": "고양이들이 곡괭이를 챙겨 벽돌과 돌도 깨요.", "unlock": 3, "max": 1,
		"costs": [{"bundle": 20}]},
	"craft": {"name": "공방", "desc": "유리로 공예품을 만들어요. 판매용은 상인에게, 선물용은 디저트 모드에서.", "unlock": 3, "max": 2,
		"costs": [{"bundle": 8, "glass": 15}, {"bundle": 30, "glass": 120}]},
}
const BUILD_ORDER := ["research", "priest", "kiln", "lion", "lodge"]     # 공방은 없앰 — 용광로에서 바로 선물 (12/14 재화 줄이기)
const MATERIAL_NAMES := {"sand": "통 속 모래", "bundle": "포대", "glass": "유리"}   # 건설엔 모래 통 안의 모래를 씀
const BAGS_PER_BUNDLE := 5        # 봉투 5개 = 포대 1개
const KILN_STOCK := 30            # 용광로에 채워둘 수 있는 포대 재고

# ── 공예품 ────────────────────────────────────────────────
# kind: sale(상인 수레에서 판매) / gift(디저트 모드에서 선물)
# value: 판매가 = 유리 가치 × value,  affection: 선물했을 때 오르는 호감도
const CRAFTS := {
	"bead":    {"name": "유리구슬",     "kind": "sale", "glass": 2, "time": 4.0,  "value": 1.5},
	"bottle":  {"name": "유리병",       "kind": "sale", "glass": 5, "time": 8.0,  "value": 1.8},
	"flower":  {"name": "유리 꽃",      "kind": "gift", "glass": 3, "sacks": 3, "time": 6.0,  "affection": 5},
	"perfume": {"name": "향수병",       "kind": "gift", "glass": 6, "sacks": 6, "time": 10.0, "affection": 12},
	"amulet":  {"name": "푸른 부적",    "kind": "gift", "glass": 12, "sacks": 12, "time": 16.0, "affection": 30},
}
const CRAFT_ORDER := ["bead", "bottle", "flower", "perfume", "amulet"]

# ── 디저트 모드 / 호감도 ─────────────────────────────────────
const DESSERT_UNLOCK_STAGE := 2
const AFFECTION_LEVELS := [0, 10, 30, 60, 100, 160, 240, 340]   # 이 값을 넘을 때마다 레벨업 (+스킬 포인트 1)
const TALK_COOLDOWN := 45.0                                     # 대화로 호감도를 얻는 간격(초)

# ── 스킬트리 (스킬 포인트) ─────────────────────────────────────
# branch: 줄기(열), kind: neutral(기능 해금) / direct(직접 플레이형, 손) / idle(방치형, 시계)
const SKILLS := {
	"compress":  {"short": "통 용량 ×2", "name": "통 압축",     "desc": "모래 통 용량 ×2",                                     "cost": 1, "req": [],           "branch": 0, "kind": "neutral"},
	"press_pack":{"short": "직접 부으면 ×1.3", "name": "꾹꾹 담기",    "desc": "통을 직접 부으면 1.3배로 쳐 줘요 (돈으로도, 포대로도)",                  "cost": 2, "req": ["compress"], "branch": 0, "kind": "direct"},
	"auto_pour": {"short": "가득 차면 저절로 붓기", "name": "자동 배출",    "desc": "통이 가득 차면 작은 판매 기계가 저절로 떠서 부어 줘요",    "cost": 2, "req": ["compress"], "branch": 0, "kind": "idle"},
	"big_kiln":  {"short": "굽는 속도 ×1.6", "name": "큰 용광로",   "desc": "용광로 굽는 속도 ×1.6",                    "cost": 1, "req": [],           "branch": 1, "kind": "neutral"},
	"bellows":   {"short": "풀무 보너스 크고 길게", "name": "풀무",        "desc": "풀무 성공 보너스가 더 크고 길게 (×2.5 / ×4, 45초)", "cost": 2, "req": ["big_kiln"], "branch": 1, "kind": "direct"},
	"auto_feed": {"short": "마지막 선물 다시 굽기", "name": "자동 투입",    "desc": "용광로가 비면 마지막 선물을 알아서 다시 구움",      "cost": 2, "req": ["big_kiln"], "branch": 1, "kind": "idle"},
	# 필살기 가지: 배운 필살기 중 하나를 장착. 직접 흡입하면 게이지가 차고, 가득 차면 R키로 발동
	"ult_storm": {"short": "10초 · 흡입 크게 강화", "name": "모래 폭풍",    "desc": "10초 동안 흡입구 크기 ×2.5, 흡입 속도 ×2",               "cost": 2, "req": [],            "branch": 2, "kind": "ult", "row": 0},
	"ult_cats":  {"short": "15초 · 고양이 흡입 ×3", "name": "고양이 총출동", "desc": "15초 동안 고양이 흡입 속도 ×3, 이동 속도 ×2",           "cost": 2, "req": ["ult_storm"], "branch": 2, "kind": "ult", "row": 1},
	"ult_quake": {"short": "산 전체 겉모래 흡입", "name": "대지진",      "desc": "산 전체를 흔들어 겉의 모래를 한 층씩 한꺼번에 빨아들임",    "cost": 3, "req": ["ult_storm"], "branch": 2, "kind": "ult", "row": 1},
}
const BRANCH_NAMES := ["수집", "가공", "필살기"]
const ULT_DURATION := {"ult_storm": 10.0, "ult_cats": 15.0, "ult_quake": 0.0}
const ULT_CHARGE_TIME := 60.0     # 직접 흡입을 이만큼(초) 하면 게이지가 가득 참

# ── 업적 ──────────────────────────────────────────────────
# stat: 아래 stats 키, goal: 목표 값
# reward: money = 그 시점 모래 1단위 가격 × 값 (스테이지가 올라도 의미 있게), pearls = 사막 진주, costume = 복장 해금 (옷장에서 진주로 구매)
const ACHIEVEMENTS := [
	{"id": "sand_1",    "name": "모래 한 줌",     "desc": "모래 1,000 모으기",        "stat": "sand",      "goal": 1000,    "reward": {"money": 500, "pearls": 1}},
	{"id": "sand_2",    "name": "모래 한 수레",   "desc": "모래 20,000 모으기",       "stat": "sand",      "goal": 20000,   "reward": {"money": 3000, "pearls": 2}},
	{"id": "sand_3",    "name": "작은 사구",      "desc": "모래 200,000 모으기",      "stat": "sand",      "goal": 200000,  "reward": {"pearls": 3, "costume": "cat_scarf"}},
	{"id": "sand_4",    "name": "사막 청소부",    "desc": "모래 1,000,000 모으기",    "stat": "sand",      "goal": 1000000, "reward": {"pearls": 5, "costume": "hero_modern"}},
	{"id": "needle_1",  "name": "첫 바늘 조각",   "desc": "바늘 조각 1개 찾기",      "stat": "needles",   "goal": 1,       "reward": {"pearls": 2}},
	{"id": "needle_4",  "name": "바늘 네 조각",   "desc": "바늘 조각 4개 찾기",      "stat": "needles",   "goal": 4,       "reward": {"pearls": 4, "costume": "cat_goggles"}},
	{"id": "sack_1",    "name": "포대 장인",      "desc": "포대 20개 만들기",        "stat": "sacks",     "goal": 20,      "reward": {"money": 800, "pearls": 1}},
	{"id": "sack_2",    "name": "포대 산더미",    "desc": "포대 300개 만들기",       "stat": "sacks",     "goal": 300,     "reward": {"pearls": 3}},
	{"id": "build_1",   "name": "첫 건설",        "desc": "건물 1채 짓기",           "stat": "builds",    "goal": 1,       "reward": {"money": 300, "pearls": 1}},
	{"id": "build_5",   "name": "사막 마을",      "desc": "건물 5채 모두 짓기",      "stat": "builds",    "goal": 5,       "reward": {"pearls": 3, "costume": "sek_modern"}},
	{"id": "glass_1",   "name": "첫 굽기",        "desc": "용광로에서 선물 3개 굽기",  "stat": "crafts",    "goal": 3,     "reward": {"pearls": 2}},
	{"id": "craft_1",   "name": "선물 장인",      "desc": "선물 10개 굽기",      "stat": "crafts",    "goal": 10,      "reward": {"pearls": 2}},
	{"id": "glass_2",   "name": "선물 공방",      "desc": "선물 20개 굽기",          "stat": "crafts",    "goal": 20,    "reward": {"pearls": 3, "costume": "hero_sleep"}},
	{"id": "gift_1",    "name": "첫 선물",        "desc": "선물 1번 주기",           "stat": "gifts",     "goal": 1,       "reward": {"pearls": 1}},
	{"id": "gift_2",    "name": "선물 공세",      "desc": "선물 12번 주기",          "stat": "gifts",     "goal": 12,      "reward": {"pearls": 3, "costume": "sek_sleep"}},
	{"id": "love_3",    "name": "가까워진 사이",  "desc": "호감도 Lv.3",             "stat": "affection", "goal": 3,       "reward": {"pearls": 2}},
	{"id": "love_7",    "name": "특별한 사이",    "desc": "호감도 Lv.7",             "stat": "affection", "goal": 7,       "reward": {"pearls": 5, "costume": "hero_swim"}},
	{"id": "brick_1",   "name": "벽돌 부수기",    "desc": "벽돌 300개 부수기",       "stat": "bricks",    "goal": 300,     "reward": {"pearls": 2, "costume": "cat_helmet"}},
	{"id": "ult_1",     "name": "필살!",          "desc": "필살기 1번 쓰기",         "stat": "ults",      "goal": 1,       "reward": {"pearls": 1}},
	{"id": "ult_2",     "name": "필살기 달인",    "desc": "필살기 15번 쓰기",        "stat": "ults",      "goal": 15,      "reward": {"pearls": 3, "costume": "cat_cape"}},
	{"id": "sales_1",   "name": "큰손 상인",      "desc": "누적 판매 100K",          "stat": "sales",     "goal": 100000,  "reward": {"pearls": 3}},
	{"id": "sparkle_1", "name": "반짝이 사냥꾼",  "desc": "반짝이 5개 줍기",         "stat": "sparkles",  "goal": 5,      "reward": {"pearls": 2}},
	{"id": "pet_1",     "name": "골골송",        "desc": "고양이 20번 쓰다듬기",     "stat": "pets",      "goal": 20,      "reward": {"pearls": 2}},
	{"id": "order_1",   "name": "단골 손님",      "desc": "주문 8개 납품하기",       "stat": "orders",    "goal": 8,      "reward": {"pearls": 2, "costume": "sek_swim"}},
	# 숨은 업적 (달성 전엔 ??? 로 보임)
	{"id": "bless_1",   "name": "축복받은 손",    "desc": "히로인의 축복 8번 받기",  "stat": "blessings", "goal": 8,      "reward": {"pearls": 3}, "hidden": true},
	{"id": "both_love", "name": "두 마리 토끼",   "desc": "두 히로인 모두 호감도 Lv.4", "stat": "both_love", "goal": 4,      "reward": {"pearls": 5}, "hidden": true},
	{"id": "pet_2",     "name": "고양이 집사",    "desc": "고양이 50번 쓰다듬기",     "stat": "pets",      "goal": 50,      "reward": {"pearls": 4}, "hidden": true},
	{"id": "loop_2",    "name": "또 왔네?",       "desc": "무한 모드에서 다음 모래산 부르기",           "stat": "loop",      "goal": 2,       "reward": {"pearls": 5}, "hidden": true},
	{"id": "event_all", "name": "추억 수집가",    "desc": "캐릭터 이벤트 12개 보기", "stat": "events", "goal": 12,     "reward": {"pearls": 5, "costume": "sek_festival"}},
	{"id": "chest_1",   "name": "첫 보물",        "desc": "보물상자 1개 열기",       "stat": "chests",    "goal": 1,       "reward": {"pearls": 1}},
	{"id": "chest_2",   "name": "보물 사냥꾼",    "desc": "보물상자 8개 열기",       "stat": "chests",    "goal": 8,       "reward": {"pearls": 3}},
	{"id": "dex_half",  "name": "반쯤 찬 도감",   "desc": "도감 6종 모으기",         "stat": "dex",       "goal": 6,       "reward": {"pearls": 3}},
	{"id": "dex_full",  "name": "사막 박물관",    "desc": "도감 12종 모두 모으기",    "stat": "dex",       "goal": 12,      "reward": {"pearls": 8}},
	{"id": "clear",     "name": "바늘 완성",      "desc": "피라미드를 끝까지 무너뜨리기", "stat": "cleared",   "goal": 1,       "reward": {"pearls": 10, "costume": "hero_festival"}},
]

# ── 보물 도감 (보물상자에서 나옴, 처음부터 해도 유지) ─────────────
# 모은 종류마다 모래 가치 +3% (도감 보너스)
const DEX := [
	{"id": "shard",   "name": "깨진 항아리 조각", "rarity": "common", "desc": "옛 오아시스 마을의 물항아리였을까."},
	{"id": "coin",    "name": "낡은 동전",        "rarity": "common", "desc": "닳아서 누구 얼굴인지 알 수 없다."},
	{"id": "marble",  "name": "유리구슬",         "rarity": "common", "desc": "누군가 모래로 처음 만든 유리일지도."},
	{"id": "shell",   "name": "조개껍데기",       "rarity": "common", "desc": "사막이 옛날엔 바다였다는 증거."},
	{"id": "bell",    "name": "낙타 방울",        "rarity": "common", "desc": "흔들면 아직도 맑게 운다."},
	{"id": "amulet",  "name": "청금석 부적",      "rarity": "rare",   "desc": "네페르가 보면 좋아할 것 같다."},
	{"id": "scroll",  "name": "고대 두루마리",    "rarity": "rare",   "desc": "'바늘은 네 개의 제단에…'라고 적혀 있다."},
	{"id": "bangle",  "name": "은 팔찌",          "rarity": "rare",   "desc": "안쪽에 고양이 그림이 새겨져 있다."},
	{"id": "rose",    "name": "사막장미 결정",    "rarity": "rare",   "desc": "모래가 꽃잎처럼 뭉쳐 굳은 돌."},
	{"id": "mask",    "name": "태양신 가면",      "rarity": "epic",   "desc": "눈 구멍에서 희미한 금빛이 샌다."},
	{"id": "scarab",  "name": "황금 스카라브",    "rarity": "epic",   "desc": "손바닥 위에서 따뜻하다."},
	{"id": "glass",   "name": "별의 모래시계",    "rarity": "epic",   "desc": "모래가 위로 흐른다. …설탕 냄새가 난다?"},
]
const RARITY_NAME := {"common": "보통", "rare": "희귀", "epic": "전설"}
var dex: Dictionary = {}           # 도감 id -> 모은 개수


func roll_chest() -> String:
	var r := randf()
	var epic := 0.04 + 0.015 * stage
	if r < epic:
		return "epic"
	if r < epic + 0.24:
		return "rare"
	return "common"


func dex_count() -> int:
	return dex.size()


func dex_bonus() -> float:
	return 0.03 * dex.size()


## 상자를 열었을 때 보상. 도감 물건 하나(등급에 맞게) + 등급별 돈/포대/진주
func open_chest(rarity: String) -> Dictionary:
	var pool: Array = []
	for d in DEX:
		if d["rarity"] == rarity:
			pool.append(d)
	# 아직 없는 걸 조금 더 잘 나오게
	var missing: Array = pool.filter(func(d): return not dex.has(d["id"]))
	var pick: Dictionary = (missing if not missing.is_empty() and randf() < 0.7 else pool).pick_random()
	var is_new := not dex.has(pick["id"])
	dex[pick["id"]] = int(dex.get(pick["id"], 0)) + 1
	var res := {"item": pick, "new": is_new, "money": 0.0, "sacks": 0, "pearls": 0}
	var base := needle_bonus()
	match rarity:
		"common": res["money"] = base * 0.12
		"rare":
			res["money"] = base * 0.3
			res["sacks"] = 5
		"epic":
			res["money"] = base * 0.6
			res["sacks"] = 10
			res["pearls"] = 1
	if not is_new:
		res["money"] = float(res["money"]) * 1.5   # 중복은 돈으로 더 쳐 줌
	add_money(float(res["money"]))
	sacks += int(res["sacks"])
	pearls += int(res["pearls"])
	if int(res["pearls"]) > 0:
		pearls_changed.emit()
	add_stat("chests", 1)
	set_stat("dex", dex.size())
	save_game()
	return res


# ── 복장 ──────────────────────────────────────────────────
# target: heroine(네페르) / sekhmet(세크메트) / cat(고양이 전체). 업적으로 해금되고, 옷장에서 사막 진주로 구매해서 입힘
# 히로인 복장은 겹치지 않게 카테고리로: 기본 / 수영복 / 현대복 / 잠옷 / 축제 드레스 (2026-12-04 사용자 결정)
#   네페르: assets/character/outfits/<id>.png,  세크메트: assets/character/sekhmet/outfits/<id>.png
#   고양이: assets/partner/outfits/<id>_<번호>.png (없으면 색만)
const COSTUMES := {
	"hero_default":  {"name": "기본 신관복",   "target": "heroine", "price": 0, "tint": Color(1, 1, 1)},
	"hero_swim":     {"name": "수영복",        "target": "heroine", "price": 6, "tint": Color(0.85, 0.95, 1.0)},
	"hero_modern":   {"name": "현대복",        "target": "heroine", "price": 4, "tint": Color(1.0, 0.9, 0.75)},
	"hero_sleep":    {"name": "잠옷",          "target": "heroine", "price": 5, "tint": Color(0.85, 0.85, 1.0)},
	"hero_festival": {"name": "축제 드레스",   "target": "heroine", "price": 8, "tint": Color(1.0, 0.85, 0.7)},
	"sek_default":   {"name": "기본 무희복",   "target": "sekhmet", "price": 0, "tint": Color(1, 1, 1)},
	"sek_swim":      {"name": "수영복",        "target": "sekhmet", "price": 6, "tint": Color(1.0, 0.85, 0.8)},
	"sek_modern":    {"name": "현대복",        "target": "sekhmet", "price": 4, "tint": Color(0.85, 0.85, 0.9)},
	"sek_sleep":     {"name": "잠옷",          "target": "sekhmet", "price": 5, "tint": Color(0.9, 0.9, 1.0)},
	"sek_festival":  {"name": "축제 드레스",   "target": "sekhmet", "price": 8, "tint": Color(1.0, 0.8, 0.8)},
	"cat_default":   {"name": "맨몸",          "target": "cat", "price": 0, "tint": Color(1, 1, 1)},
	"cat_scarf":     {"name": "모래색 스카프", "target": "cat", "price": 3, "tint": Color(1.0, 0.9, 0.7)},
	"cat_goggles":   {"name": "모래 고글",     "target": "cat", "price": 4, "tint": Color(0.85, 0.95, 1.0)},
	"cat_helmet":    {"name": "안전모",        "target": "cat", "price": 4, "tint": Color(1.0, 0.95, 0.55)},
	"cat_cape":      {"name": "필살 망토",     "target": "cat", "price": 6, "tint": Color(1.0, 0.7, 0.7)},
}
const COSTUME_ORDER := ["hero_default", "hero_swim", "hero_modern", "hero_sleep", "hero_festival",
	"sek_default", "sek_swim", "sek_modern", "sek_sleep", "sek_festival",
	"cat_default", "cat_scarf", "cat_goggles", "cat_helmet", "cat_cape"]
# 스킬 포인트 (2026-12-08 재설계: 처음 몇 분에 몰리던 것 → 산마다 4~5점, 총 18점 ≈ 스킬 전체 17점)
#   연구 책상 첫 건설 +1 / 판매 마일스톤 4개(각 산 중간쯤) / 바늘 1~3번째 +2, 마지막 +1 / 호감도 Lv2·4·6 에서만 +1
const SALES_MILESTONES := [8000.0, 70000.0, 350000.0, 1300000.0]   # 누적 판매액 → 스킬 포인트 +1 (시뮬 기준 약 8·26·43·61분)
const AFFECTION_SP_LEVELS := [2, 4, 6]
var research_sp_given := false
const NEEDLE_SKILL_POINTS := 2

func needle_skill_points() -> int:
	if loop > 1:
		return 0   # 12/22: 영구 재화는 주 재화보다 한 자릿수 느리게 — 2회차부터 제단마다 2점씩 쌓여 스킬 포인트가 남아돌았음
	return NEEDLE_SKILL_POINTS if stage < MAX_STAGE else 1


## 다음 스킬 포인트가 어디서 오는지 (스킬트리 머리글용)
func next_sp_hint() -> String:
	if milestones_done < SALES_MILESTONES.size():
		return "다음 포인트: 누적 판매 %s / %s" % [fmt(total_sales), fmt(SALES_MILESTONES[milestones_done])]
	# 더 받을 수 없는 곳은 빼고 알려 줌: 무한 모드의 제단은 포인트를 안 주고, 호감도 포인트는 Lv6까지뿐 (자동 작업 87)
	var from: Array = []
	if loop <= 1 and not game_cleared:
		from.append("제단의 바늘")
	if affection_level < int(AFFECTION_SP_LEVELS.back()) or sek_affection_level < int(AFFECTION_SP_LEVELS.back()):
		from.append("히로인 호감도 Lv2·4·6")
	return "다음 포인트: " + ", ".join(PackedStringArray(from)) if not from.is_empty() else "포인트를 모두 받았어요"
const SAND_PER_GLASS := 10.0

var money: float = 0.0
var total_sales: float = 0.0
var stage: int = 1
var levels: Dictionary = {}
var skills: Array = []
var skill_points: int = 0
var milestones_done: int = 0
var bin: float = 0.0               # 모래 통에 든 양
var sack_fill: float = 0.0         # 지금 채우는 중인 포대(봉투 5개)에 든 모래
var sacks: int = 0                 # 완성된 포대 수
var glass: float = 0.0             # 유리 개수
var pads: Array = []               # 설치 공간별: {"type": ""/"kiln"/"craft", "queue": 대기 포대, "slots": [굽기 진행도], "craft": [만들 공예품 id...], "ct": 진행도}
var crafts: Dictionary = {}        # 공예품 id -> 개수
var affection: float = 0.0          # 네페르 호감도
var affection_level: int = 0
var sek_affection: float = 0.0      # 세크메트 호감도 (디저트 모드 두 번째 히로인)
var sek_affection_level: int = 0
var last_talk: float = -9999.0     # 마지막으로 대화로 호감도를 얻은 시각 (초, 게임 시작 기준 아님: Time 기준)
var seen_comics: Array = []
var gallery: Array = []            # 갤러리: 한 번이라도 본 장면 (처음부터 해도 유지, 12/23)
var events_seen: Array = []        # 본 캐릭터 이벤트 (처음부터 해도 유지, 보상은 처음 한 번만)
var tips_seen: Array = []          # 새 기능 안내 카드를 이미 본 것
var events_announced: Array = []   # '새 이벤트!' 알림을 이미 띄운 이벤트 (새로고침할 때마다 또 뜨지 않게)

# ── 캐릭터 이벤트 (만화로 재생, 그림은 사용자 ComfyUI 그림) ───────────────
# need: {"affection": 레벨} 또는 {"orders": 납품 수}
const EVENTS := [
	{"id": "ev_nefer_1", "who": "네페르",   "title": "밤의 신전",     "need": {"affection": 1}},
	{"id": "ev_nefer_2", "who": "네페르",   "title": "도시 나들이",   "need": {"affection": 2}},
	{"id": "ev_nefer_3", "who": "네페르",   "title": "모래의 수호자", "need": {"affection": 3}},
	{"id": "ev_nefer_4", "who": "네페르",   "title": "옥좌의 약속",   "need": {"affection": 4}},
	{"id": "ev_nefer_5", "who": "네페르",   "title": "정식 신관이 된 날", "need": {"affection": 5, "after": true}},
	{"id": "ev_sek_1",   "who": "세크메트", "title": "카라반의 무희",   "need": {"affection_sek": 1}},
	{"id": "ev_sek_2",   "who": "세크메트", "title": "금화의 춤",     "need": {"affection_sek": 2}},
	{"id": "ev_sek_3",   "who": "세크메트", "title": "베일 아래",     "need": {"affection_sek": 3}},
	{"id": "ev_sek_4",   "who": "세크메트", "title": "사자의 미소",   "need": {"affection_sek": 4}},
	{"id": "ev_sek_5",   "who": "세크메트", "title": "끝나지 않는 축제", "need": {"affection_sek": 5, "after": true}},
	{"id": "ev_leila_1", "who": "레일라",   "title": "여우의 주판",   "need": {"orders": 2}},
	{"id": "ev_leila_2", "who": "레일라",   "title": "모닥불 장부",   "need": {"orders": 5}},
	{"id": "ev_leila_3", "who": "레일라",   "title": "낡은 지도",     "need": {"orders": 8}},
	{"id": "ev_leila_4", "who": "레일라",   "title": "지도에 없는 오아시스", "need": {"orders": 12}},
	{"id": "ev_leila_5", "who": "레일라",   "title": "설탕 장수", "need": {"orders": 14, "after": true}},
	# 12/23 추가 (extra: 그림이 보상이라 진주는 주지 않음)
	{"id": "ev_nefer_6", "who": "네페르", "title": "신전 지붕의 별", "need": {"affection": 6}, "extra": true},
	{"id": "ev_nefer_7", "who": "네페르", "title": "반쪽 해", "need": {"affection": 7, "after": true}, "extra": true},
	{"id": "ev_nefer_swim", "who": "네페르", "title": "한낮의 물장난", "need": {"costume": "hero_swim"}, "extra": true},
	{"id": "ev_nefer_modern", "who": "네페르", "title": "비 오는 도시", "need": {"costume": "hero_modern"}, "extra": true},
	{"id": "ev_nefer_sleep", "who": "네페르", "title": "무서운 이야기", "need": {"costume": "hero_sleep"}, "extra": true},
	{"id": "ev_nefer_festival", "who": "네페르", "title": "가면과 불꽃", "need": {"costume": "hero_festival"}, "extra": true},
	{"id": "ev_sek_6", "who": "세크메트", "title": "왼발부터", "need": {"affection_sek": 6, "after": true}, "extra": true},
	{"id": "ev_sek_7", "who": "세크메트", "title": "마지막 춤", "need": {"affection_sek": 7, "after": true}, "extra": true},
	{"id": "ev_sek_swim", "who": "세크메트", "title": "수박 내기", "need": {"costume": "sek_swim"}, "extra": true},
	{"id": "ev_sek_modern", "who": "세크메트", "title": "퍼펙트!", "need": {"costume": "sek_modern"}, "extra": true},
	{"id": "ev_sek_sleep", "who": "세크메트", "title": "베개 싸움", "need": {"costume": "sek_sleep"}, "extra": true},
	{"id": "ev_sek_festival", "who": "세크메트", "title": "북소리", "need": {"costume": "sek_festival"}, "extra": true},
	{"id": "ev_all_1", "who": "함께", "title": "모닥불 셋", "need": {"affection": 3, "affection_sek": 3, "orders": 5}, "extra": true},
	{"id": "ev_all_2", "who": "함께", "title": "우정 비용", "need": {"affection": 5, "affection_sek": 5, "orders": 10}, "extra": true},
	{"id": "ev_all_3", "who": "함께", "title": "설탕 사막 소풍", "need": {"affection": 6, "affection_sek": 6, "orders": 14, "after": true}, "extra": true},
	{"id": "ev_cat_1", "who": "고양이", "title": "보물 상자", "need": {"cat": 0, "photos": 1}, "extra": true},
	{"id": "ev_cat_2", "who": "고양이", "title": "사막의 눈", "need": {"cat": 1, "photos": 2}, "extra": true},
	{"id": "ev_cat_3", "who": "고양이", "title": "이름 없는 별", "need": {"cat": 2, "photos": 3}, "extra": true},
	{"id": "ev_cat_4", "who": "고양이", "title": "나는 청소기", "need": {"cat": 3, "photos": 5}, "extra": true},
	{"id": "ev_cat_5", "who": "고양이", "title": "모래산 케이크", "need": {"cat": 4, "photos": 6}, "extra": true},
	{"id": "ev_cats", "who": "고양이", "title": "대장 임명식", "need": {"cats": true}, "extra": true},
]


func event_unlocked(e: Dictionary) -> bool:
	return event_need_text(e) == ""


## 아직 모자란 조건 하나 (다 채웠으면 빈 글자). 조건이 여러 개인 이야기는 모자란 것부터 차례로 보임
func event_need_text(e: Dictionary) -> String:
	var need: Dictionary = e["need"]
	if need.get("after", false) and not (game_cleared or loop > 1):      # 엔딩 뒤 이야기 (12/23)
		return "엔딩을 본 뒤에"
	if affection_level < int(need.get("affection", 0)):
		return "네페르 호감도 Lv.%d" % int(need["affection"])
	if sek_affection_level < int(need.get("affection_sek", 0)):
		return "세크메트 호감도 Lv.%d" % int(need["affection_sek"])
	if stat("orders") < float(need.get("orders", 0)):
		return "주문 납품 %d번  (%d / %d)" % [int(need["orders"]), int(stat("orders")), int(need["orders"])]
	if need.has("costume") and not owned_costumes.has(need["costume"]):
		var cid := String(need["costume"])      # 어디서 얻는지까지 ('수영복 장만하기'만으론 알 수 없었음 — 83)
		if not costume_unlocked(cid):
			return "%s: 업적 '%s'" % [COSTUMES[cid]["name"], costume_source(cid)]
		return "상점의 '옷 가게'에서 %s 사기" % COSTUMES[cid]["name"]
	# 옷을 먼저 얻으면 만나기도 전에 그 사람의 이야기가 열렸음 (갤러리 봇 — 81). 다른 조건을 다 채웠을 때만 보임
	if e["who"] == "네페르" and not heroine_unlocked("nefer"):
		return "제사장의 집을 지으면"
	if e["who"] == "세크메트" and not heroine_unlocked("sekhmet"):
		return "사자 제단을 지으면"
	if need.has("cat") and cat_level(int(need["cat"])) < 3:
		return "%s 쓰다듬어 ♥♥♥" % CAT_NAMES[int(need["cat"])]
	if photo_count() < int(need.get("photos", 0)):
		return "여행 사진 %d장  (%d / %d)" % [int(need["photos"]), photo_count(), int(need["photos"])]
	if need.has("cats"):
		var n := range(5).filter(func(i): return cat_level(i) >= 3).size()
		if n < 5:
			return "모두 쓰다듬어 ♥♥♥  (%d / 5)" % n
	return ""


## 여행 사진첩: 무한 모드에서 산을 하나 끝낼 때마다 한 장 (12/23)
const PHOTOS := ["난파선", "고래의 등", "초록 하늘", "꼭대기의 바람", "젤리 호수", "얼음사탕 샘", "별이 쏟아지는 밤", "모래에 묻힌 도시", "선인장 꽃밭", "하늘 위의 장사", "향신료 시장", "다 같이, 찰칵"]

func photo_count() -> int:
	return gallery.filter(func(g): return String(g).begins_with("ph_")).size()

func next_photo() -> String:
	for i in PHOTOS.size():
		if not gallery.has("ph_%d" % (i + 1)):
			return "ph_%d" % (i + 1)
	return ""


func event_by_id(id: String) -> Dictionary:
	for e in EVENTS:
		if e["id"] == id:
			return e
	return {}


## 볼 수 있는데 아직 안 본 이벤트 수 (who 를 주면 그 캐릭터만. 두 히로인에는 '함께' 이야기도 들어감)
func new_event_count(who := "") -> int:
	var n := 0
	for e in EVENTS:
		if (who == "" or e["who"] == who or (e["who"] == "함께" and who in ["네페르", "세크메트"])) and not events_seen.has(e["id"]) and event_unlocked(e):
			n += 1
	return n


func first_new_event(who: String) -> String:
	for e in EVENTS:
		if e["who"] == who and event_unlocked(e) and not events_seen.has(e["id"]):
			return e["id"]
	return ""


## 이벤트를 다 보면 호출. 처음 본 거면 진주 1개
func finish_event(id: String) -> bool:
	if events_seen.has(id):
		return false
	events_seen.append(id)
	if event_by_id(id).get("extra", false):
		pearls_changed.emit()      # 목록의 ★ 표시만 새로 고침
		save_game()
		return false
	pearls += 1
	pearls_changed.emit()
	add_stat("events", 1)
	save_game()
	return true
var game_cleared: bool = false
## 무한 모드 (12/23 사용자: 엔딩에서 끝내지 말고 그 상태로 계속). true = 피라미드가 사라진 사막에서 쉬는 중 (디저트 모드·건물·고양이 그대로)
## 다음 모래산을 부르면 loop가 오르고 산이 끝없이 이어짐
var resting: bool = false

## 무한 모드에서 몇 번째 산인지 (엔딩 뒤 첫 산 = 1, 아직 엔딩 전이면 0)
func endless_no() -> int:
	return 0 if loop <= 1 else (loop - 2) * MAX_STAGE + stage

func ending_seen() -> bool:
	return game_cleared or loop > 1 or gallery.has("ending")
var loop: int = 1                   # 회차 (클리어 후 '처음부터(강화 유지)'를 고르면 +1, 회차마다 모래 값 +25%)
# 업적 / 진주 / 복장 (처음부터 해도 유지되는 계정 단위 기록)
var stats: Dictionary = {}          # sand, needles, sacks, builds, glass, crafts, gifts, affection, bricks, ults, sales, cleared
var achieved: Array = []            # 달성한 업적 id
var claimed: Array = []             # 보상을 받은 업적 id
var pearls: int = 0                 # 사막 진주 (특수재화)
var owned_costumes: Array = ["hero_default", "sek_default", "cat_default"]
var equipped: Dictionary = {"heroine": "hero_default", "sekhmet": "sek_default", "cat": "cat_default"}
const DEFAULT_COSTUME := {"heroine": "hero_default", "sekhmet": "sek_default", "cat": "cat_default"}
# 예전 복장 id → 새 카테고리 (예전 세이브 옮기기)
const OLD_COSTUMES := {"hero_night": "hero_sleep", "hero_builder": "hero_modern", "hero_glass": "hero_sleep", "hero_pink": "hero_swim", "hero_gold": "hero_festival"}
# 필살기
var equipped_ult: String = ""
var ult_gauge: float = 0.0          # 0~1
var ult_active: String = ""         # 지금 발동 중인 필살기
var ult_left: float = 0.0           # 남은 시간(초)
# 환경설정 (세이브와 따로 저장, 처음부터 해도 유지)
var settings: Dictionary = {"intro": true, "cam_sens": 1.0, "shadows": true, "fullscreen": false, "notation": "unit", "volume": 0.7, "music": 0.5, "sfx": 1.0, "shake": true, "tutorial": true, "fps": 144}
static var notation := "unit"      # 숫자 표기: unit(1.2K) / sci(1.2e3)
# 자리 비운 동안의 보상 (불러올 때 계산, 타이틀에서 게임 시작하면 보여줌)
# 흡입 리듬(콤보): 쉬지 않고 직접 빨면 차오르고, 멈추면 천천히 줄어듦 → 직접 흡입한 모래 ×1~×2
var rhythm: float = 0.0             # 0~1
var _rhythm_idle := 0.0
const RHYTHM_FILL_TIME := 9.0       # 쉬지 않고 이만큼 빨면 가득
const RHYTHM_GRACE := 1.5           # 멈춰도 이 시간 동안은 안 줄어듦
const RHYTHM_DECAY_TIME := 6.0      # 가득 찬 게 다 빠지는 데 걸리는 시간
const RHYTHM_TIERS := [0.0, 0.3, 0.6, 0.95]
const RHYTHM_MULTS := [1.0, 1.25, 1.5, 2.0]
# 모래 광풍(반짝이 보상): 잠깐 동안 직접 흡입한 모래 ×3
var frenzy_left: float = 0.0

# ── 히로인의 축복 (디저트 모드에서 대화하면 잠깐 버프, 호감도 Lv1부터) ──
#   네페르: 모래 값 +  /  세크메트: 흡입·고양이 속도 +
const BLESS_TIME := 150.0
var mach_pref := "money"      # 판매 기계에서 마지막으로 고른 쪽 (다시 켜도 기억 — 자동 작업 117)
var blessing := ""
var blessing_until := 0.0
var blessing_power := 0.0

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func blessing_left() -> float:
	return maxf(0.0, blessing_until - _now()) if blessing != "" else 0.0

func bless(who: String, lv: int) -> void:
	blessing = who
	blessing_power = 0.10 + 0.05 * lv
	blessing_until = _now() + BLESS_TIME
	add_stat("blessings", 1)

# 12/23: 한 판이 1시간이 안 되는 게임이라 '하루 n번 / 내일 또'는 안 맞음 (사용자) → 날짜 대신 산을 파는 만큼 새로 생김
# ── 레일라의 특가: 산마다 한 번, 돈으로 사막 진주 1개 ──
var deal_key := ""      # 마지막으로 산 산 ("회차_장")

func deal_ready() -> bool:
	return deal_key != "%d_%d" % [loop, stage]

func deal_price() -> float:
	return floorf(12000.0 * sand_price())

func buy_deal() -> bool:
	if not deal_ready() or money < deal_price():
		return false
	money -= deal_price()
	deal_key = "%d_%d" % [loop, stage]
	pearls += 1
	money_changed.emit(money)
	pearls_changed.emit()
	save_game()
	return true

## 이야깃거리: 산을 10% 치울 때마다 히로인마다 하나씩 (최대 3개). 대화하면 하나 쓰고 호감도가 오름
const TOPIC_MAX := 3
const TALK_AFFECTION := 2.0
var topics := {"nefer": 2, "sekhmet": 2}

func talks_left(who: String) -> int:
	return int(topics.get(who, 0))

func use_talk(who: String) -> void:
	topics[who] = maxi(0, talks_left(who) - 1)

func add_topics() -> void:
	for k in topics:
		topics[k] = mini(TOPIC_MAX, int(topics[k]) + 1)
	for i in cat_count():
		cat_chat[i] = mini(TOPIC_MAX, int(cat_chat[i]) + 1)


# ── 고양이 친해지기 (12/23) ─────────────────────────────────
# 사용자 예전 요청 '고양이 호감도 + 호감도 아이템'. 받는 게 너무 많다는 지적에 맞춰 보상은 돈이 아니라 이야기와 행동 변화
# 쓰다듬기 ♥+1: 산을 10% 치울 때마다 한 번씩 새로 (최대 3). 간식 ♥+2: 레일라에게 진주로
# ♥1 자기 대사 / ♥2 내가 파는 곳으로 와서 같이 팜 / ♥3 그 고양이의 이야기 (갤러리)
const CAT_NAMES := ["미우", "우유", "초코", "호두", "카라멜"]
const CAT_BOND_NEED := [0, 3, 8, 15]
const SNACK_PEARLS := 3
var cat_bond := [0, 0, 0, 0, 0]
var cat_chat := [1, 1, 1, 1, 1]
var cat_snacks := 0

func cat_level(i: int) -> int:
	var lv := 0
	for k in range(1, CAT_BOND_NEED.size()):
		if int(cat_bond[i]) >= CAT_BOND_NEED[k]:
			lv = k
	return lv

## 쓰다듬기 한 번. 돌려주는 값: 오른 ♥ (0이면 오늘은 더 안 오름), 간식을 줬는지
func pet_cat(i: int) -> Dictionary:
	var before := cat_level(i)
	var gain := 0
	var ate := false
	if before < 3:
		if int(cat_chat[i]) > 0:
			cat_chat[i] = int(cat_chat[i]) - 1
			gain += 1
		if cat_snacks > 0:
			cat_snacks -= 1
			ate = true
			gain += 2
		cat_bond[i] = mini(CAT_BOND_NEED[3], int(cat_bond[i]) + gain)
	if gain > 0:
		save_game()
	return {"gain": gain, "ate": ate, "level": cat_level(i), "up": cat_level(i) > before}

func buy_snack() -> bool:
	if pearls < SNACK_PEARLS:
		return false
	pearls -= SNACK_PEARLS
	cat_snacks += 1
	pearls_changed.emit()
	save_game()
	return true

func cat_progress(i: int) -> String:     # " 4/8" (다 찼으면 빈 글자)
	var lv := cat_level(i)
	return "" if lv >= 3 else "  %d/%d" % [int(cat_bond[i]), CAT_BOND_NEED[lv + 1]]

func cat_hearts(i: int) -> String:
	var lv := cat_level(i)
	return "♥".repeat(lv) + "♡".repeat(3 - lv)


## 회차 보너스: 2회차부터 모래 값 +25%씩
func loop_mult() -> float:
	return (1.0 + 0.25 * float(loop - 1)) * (1.5 if loop_rule() == "gold" else 1.0)


## 회차마다 규칙이 조금씩 바뀜 (프레스티지 변주 — 같은 걸 빠르게 반복만 하면 질림, 12/16)
## 2회차 반짝이 축제 / 3회차 고양이 대행진 / 4회차 황금 모래 / 그 뒤로 돌아가며
const LOOP_RULES := {
	"sparkle": ["반짝이 축제", "다음 산 네 개 동안 반짝이가 두 배로 자주 나타나요"],
	"cats": ["고양이 대행진", "다음 산 네 개 동안 고양이가 1.5배 빨리 파요 (대신 내 흡입은 조금 약하게)"],
	"gold": ["황금 모래", "다음 산 네 개 동안 모래 값 ×1.5 (대신 모래가 1.5배 단단해요)"],
}

func loop_rule() -> String:
	if loop <= 1:
		return ""
	return ["sparkle", "cats", "gold"][(loop - 2) % 3]


func bless_mult(who: String) -> float:
	return 1.0 + blessing_power if blessing == who and blessing_left() > 0.0 else 1.0

func blessing_text() -> String:
	if blessing_left() <= 0.0:
		return ""
	var what := "모래 값" if blessing == "nefer" else "흡입·고양이 속도"
	var nm := "네페르" if blessing == "nefer" else "세크메트"
	return "%s의 축복: %s +%d%% (%d:%02d)" % [nm, what, int(round(blessing_power * 100.0)), int(blessing_left()) / 60, int(blessing_left()) % 60]
const FRENZY_TIME := 20.0
var last_seen: float = 0.0
var pending_offline: Dictionary = {}   # {"secs": 초, "money": 돈}


var sandbox_stage := 2       # ?sandbox&stage=4 처럼 주면 그 스테이지로 시작 (저장도 따로)
var _sandbox_prefix := "user://sandbox_"

var trial := false
var debug := false
var playtest := false          # ?playtest = 시험 플레이 기록 (playtest.gd)
var base_time_scale := 1.0     # 디버그 모드: 게임 속도 배수 (연출 슬로모션이 끝나면 이 값으로 돌아감)
var debug_income := 1.0        # 디버그 모드: 판매 수입 배수 (본 게임은 늘 1)
var _reset_req := false


func _detect_sandbox() -> void:
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		sandbox = typeof(q) == TYPE_STRING and String(q).contains("sandbox")
		playtest = typeof(q) == TYPE_STRING and String(q).contains("playtest")
		_reset_req = typeof(q) == TYPE_STRING and String(q).contains("reset")
		# ?trial = 처음부터 보통 규칙으로 하는 시험 플레이 (본 세이브와 따로, 특혜 없음)
		# ?debug = 디버그 모드 (스테이지 이동·히로인 바로 보기 패널, 따로 저장, 자원 넉넉히)
		if typeof(q) == TYPE_STRING and String(q).contains("debug"):
			debug = true
			sandbox = true
			_sandbox_prefix = "user://debug_"
		elif typeof(q) == TYPE_STRING and String(q).contains("trial"):
			sandbox = true
			trial = true
			_sandbox_prefix = "user://trial_"
		elif sandbox:
			var m := RegEx.create_from_string("stage=(\\d+)").search(String(q))
			if m:
				sandbox_stage = clampi(int(m.get_string(1)), 1, MAX_STAGE)
				_sandbox_prefix = "user://sandbox%d_" % sandbox_stage
	if sandbox:
		SAVE_PATH = _sandbox_prefix + "save.json"
		# ?trial&reset = 시험 플레이 세이브를 지우고 완전히 처음부터
		# (모래산·보물 등 따로 저장된 파일까지 trial_ 로 시작하는 건 모두 지움)
		if trial and _reset_req:
			for f in DirAccess.get_files_at("user://"):
				if f.begins_with("trial_"):
					DirAccess.remove_absolute("user://" + f)


func file_path(p: String) -> String:
	return p.replace("user://", _sandbox_prefix) if sandbox else p


## 시험용: 켤 때 걸린 시간 재기 [이름, 켜진 뒤 ms]
var boot_marks: Array = []

func mark(name: String) -> void:
	boot_marks.append([name, Time.get_ticks_msec()])


func _ready() -> void:
	mark("state")
	process_mode = Node.PROCESS_MODE_ALWAYS      # 일시정지 중에도 미뤄 둔 저장이 나가게
	_detect_sandbox()
	for k in UPGRADES:
		levels[k] = 0
	_init_pads()
	for c in CRAFTS:
		crafts[c] = 0
	load_settings()
	var fresh_sandbox := sandbox and not trial and not FileAccess.file_exists(SAVE_PATH)
	load_game()
	if fresh_sandbox:
		stage = sandbox_stage
		money = 1e6
		sacks = 100
		glass = 500.0
		for c in CRAFTS:
			crafts[c] = 10
		pearls = 30
		skill_points = 10
	if sandbox and not trial:
		# 테스트용: 옷은 전부 가진 상태로 (매번)
		for cid in COSTUMES:
			if not owned_costumes.has(cid):
				owned_costumes.append(cid)
	_calc_offline()
	# 예전 세이브나 이미 넘은 기록도 업적에 반영
	set_stat("sales", total_sales)
	set_stat("affection", maxi(affection_level, sek_affection_level))
	if game_cleared:
		set_stat("cleared", 1)
	var t := Timer.new()
	t.wait_time = 10.0
	t.autostart = true
	t.timeout.connect(save_game)
	add_child(t)
	if OS.has_feature("web"):      # 탭을 숨기거나 닫는 순간에도 바로 저장 (숨은 탭은 화면이 멈춰서 엔진이 저장소에 안 옮김 → 직접 옮기게 함)
		_hide_cb = JavaScriptBridge.create_callback(func(_a):
			_hid_at = Time.get_unix_time_from_system()
			AudioServer.set_bus_mute(0, true)      # 화면이 멈추면 소리를 끌 틈도 없어서, 파다가 다른 탭으로 가면 청소기 소리가 끝없이 나던 것 (자동 작업 113)
			get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED))
		_show_cb = JavaScriptBridge.create_callback(_on_tab_shown)
		_lock_cb = JavaScriptBridge.create_callback(func(_a):     # 게임을 다른 창에서 또 열었음 → 저장하고 소리 끔 (web/shell.html — 자동 작업 99)
			save_now()
			_locked = true
			AudioServer.set_bus_mute(0, true)
			get_tree().paused = true)
		JavaScriptBridge.get_interface("window").ddOnLock = _lock_cb
		if not OS.is_userfs_persistent():      # 브라우저가 저장소를 아예 막음 → 화면에 알림 (자동 작업 100)
			JavaScriptBridge.eval("window.ddSaveState && ddSaveState(true)", true)
		JavaScriptBridge.get_interface("window").ddOnShow = _show_cb
		JavaScriptBridge.get_interface("window").ddOnHide = _hide_cb
		JavaScriptBridge.eval("document.addEventListener('visibilitychange', () => { if (document.hidden) { ddOnHide(); if (window.ddKeep) ddKeep(); if (window.ddSync) ddSync(); } else { ddOnShow(); } }); window.addEventListener('pagehide', () => { ddOnHide(); if (window.ddKeep && ddKeep()) ddGone(); else if (window.ddSync) ddSync(); });", true)


var _hide_cb: JavaScriptObject
var _lock_cb: JavaScriptObject
var _show_cb: JavaScriptObject
var _hid_at := 0.0
var _locked := false      # 다른 창에서 열어서 이 창은 멈춤 (99)
signal came_back       # 다른 탭을 보다 돌아옴 (자리 비운 보상이 계산된 뒤)

## 숨은 탭에선 게임이 멈춤 → 껐다 켰을 때와 똑같이 정산 (같은 10분인데 끄면 받고 탭만 바꾸면 0원이던 것 — 82)
func _on_tab_shown(_a: Array) -> void:
	if not _locked:
		Sfx.apply_volume()      # 숨길 때 끈 소리를 다시
	if _hid_at <= 0.0:
		return
	last_seen = _hid_at
	_hid_at = 0.0
	_calc_offline()
	if not pending_offline.is_empty():
		came_back.emit()


func _notification(what: int) -> void:
	# 웹에선 탭을 닫거나 다른 탭으로 갈 때 포커스 아웃이 옴 → 그때도 저장
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		save_now()


# ── 돈 / 판매 ───────────────────────────────────────────────
func add_money(amount: float) -> void:
	money += amount
	money_changed.emit(money)


## 판매: 돈이 들어오고 누적 판매액 마일스톤을 넘으면 스킬 포인트
func add_sales(amount: float, kind: String) -> void:
	if amount <= 0.0:
		return
	amount *= debug_income
	total_sales += amount
	set_stat("sales", total_sales)
	add_money(amount)
	sold.emit(amount, kind)
	while milestones_done < SALES_MILESTONES.size() and total_sales >= SALES_MILESTONES[milestones_done]:
		milestones_done += 1
		give_skill_points(1)


func _init_pads() -> void:
	pads = []
	for k in PADS:
		pads.append({"type": "", "queue": 0, "slots": [], "craft": [], "ct": 0.0})


func building_count(type: String) -> int:
	var n := 0
	for p in pads:
		if p["type"] == type:
			n += 1
	return n


func has_building(type: String) -> bool:
	return building_count(type) > 0


func kiln_count() -> int:
	return building_count("kiln")


func build_unlocked(type: String) -> bool:
	return goods.has("bp_" + type) or building_count(type) > 0     # 12/23: 레일라 상점에서 설계도를 사야 지을 수 있음


func build_maxed(type: String) -> bool:
	return building_count(type) >= int(BUILDINGS[type]["max"])


## 다음에 지을 때 필요한 재료 {sand, bundle, glass}
func build_cost(type: String) -> Dictionary:
	var costs: Array = BUILDINGS[type]["costs"]
	return costs[mini(building_count(type), costs.size() - 1)]


func material_have(m: String) -> float:
	match m:
		"sand": return bin
		"bundle": return float(sacks)
		"glass": return floorf(glass)
	return 0.0


## 지금 짓거나 납품하려면 모자란 포대 수 (설계도를 샀는데 아직 안 지은 건물 + 할 일 카드의 부탁)
var quest_sacks := 0

func sacks_short() -> int:
	var need := quest_sacks
	for t in BUILD_ORDER:
		if build_unlocked(t) and not build_maxed(t):
			need = maxi(need, int(build_cost(t).get("bundle", 0)))
	return maxi(0, need - sacks)


func can_build(type: String) -> bool:
	if not build_unlocked(type) or build_maxed(type):
		return false
	var cost := build_cost(type)
	for m in cost:
		if material_have(m) < float(cost[m]):
			return false
	return true


func build(pad: int, type: String) -> bool:
	if pads[pad]["type"] != "" or not can_build(type):
		return false
	var cost := build_cost(type)
	for m in cost:
		match m:
			"sand": bin -= float(cost[m])
			"bundle": sacks -= int(cost[m])
			"glass": glass -= float(cost[m])
	pads[pad]["type"] = type
	add_stat("builds", 1)
	if type == "research" and not research_sp_given:
		research_sp_given = true
		give_skill_points(1)      # 스킬트리를 연 순간 하나는 찍어 볼 수 있게
	upgrades_changed.emit()
	skills_changed.emit()
	save_game()
	return true


func dessert_unlocked() -> bool:
	return heroine_unlocked("nefer") or heroine_unlocked("sekhmet")

## 구워 두고 아직 안 준 선물 개수
func gift_count() -> int:
	var n := 0
	for id in CRAFTS:
		if CRAFTS[id]["kind"] == "gift":
			n += int(crafts.get(id, 0))
	return n


## 하트를 더 올릴 수 있는 히로인이 있는지 (만난 사람 중)
func hearts_left() -> bool:
	return ["nefer", "sekhmet"].any(func(w): return heroine_unlocked(w) and aff_level(w) + 1 < AFFECTION_LEVELS.size())


func heroine_unlocked(who: String) -> bool:
	if game_cleared or loop > 1 or debug:     # 디버그는 언제든 (히로인 보기 버튼)
		return true
	return has_building("priest") if who == "nefer" else has_building("lion")

## 청소기를 가졌는지 (1장은 삽만)
func has_vacuum() -> bool:
	return level("vacuum") >= 1


func craft_value(id: String) -> float:
	var c: Dictionary = CRAFTS[id]
	return int(c["glass"]) * glass_price() * float(c.get("value", 1.0)) * (1.0 + 0.2 * level("craft_price"))


func craft_time(id: String) -> float:
	return float(CRAFTS[id]["time"]) * 1.5 / (1.0 + 0.3 * level("kiln_speed"))     # 용광로에서 바로 (화력 업그레이드)


func sale_craft_total() -> float:
	var t := 0.0
	for id in CRAFTS:
		if CRAFTS[id]["kind"] == "sale":
			t += int(crafts.get(id, 0)) * craft_value(id)
	return t


func sell_crafts() -> void:
	var t := sale_craft_total()
	if t <= 0.0:
		return
	for id in CRAFTS:
		if CRAFTS[id]["kind"] == "sale":
			crafts[id] = 0
	add_sales(t, "craft")


## 호감도를 올리고, 레벨 경계를 넘으면 스킬 포인트. 오른 레벨 수를 돌려줌
func aff(who := "nefer") -> float:
	return sek_affection if who == "sekhmet" else affection


func aff_level(who := "nefer") -> int:
	return sek_affection_level if who == "sekhmet" else affection_level


## 옷을 사 줄수록 그 히로인 호감도가 더 잘 오름 (기본 옷 빼고 한 벌마다 +10%)
func wardrobe_bonus(who: String) -> float:
	var target := "heroine" if who == "nefer" else "sekhmet"
	var n := 0
	for cid in owned_costumes:
		if COSTUMES.has(cid) and COSTUMES[cid]["target"] == target and int(COSTUMES[cid]["price"]) > 0:
			n += 1
	return 0.1 * n


func add_affection(amount: float, who := "nefer") -> int:
	amount *= 1.0 + wardrobe_bonus(who)
	var ups := 0
	if who == "sekhmet":
		sek_affection += amount
		while sek_affection_level + 1 < AFFECTION_LEVELS.size() and sek_affection >= AFFECTION_LEVELS[sek_affection_level + 1]:
			sek_affection_level += 1
			ups += 1
			if AFFECTION_SP_LEVELS.has(sek_affection_level):
				give_skill_points(1)
	else:
		affection += amount
		while affection_level + 1 < AFFECTION_LEVELS.size() and affection >= AFFECTION_LEVELS[affection_level + 1]:
			affection_level += 1
			ups += 1
			if AFFECTION_SP_LEVELS.has(affection_level):
				give_skill_points(1)
	set_stat("affection", maxi(affection_level, sek_affection_level))
	set_stat("both_love", mini(affection_level, sek_affection_level))
	save_game()
	return ups


# ── 레일라 자동 판매 계약: 주문 3번 납품하면 해금. 주문에 필요한 만큼은 남기고 나머지 포대를 알아서 팔아 줌 ──
const AUTO_SELL_ORDERS := 3
var auto_sell := false
var _auto_sell_t := 0.0


func auto_sell_unlocked() -> bool:
	return int(stats.get("orders", 0)) >= AUTO_SELL_ORDERS


func sack_reserve() -> int:
	var r := 0
	for o in orders:
		if o.get("kind", "") == "sack" and float(o.get("wait", 0.0)) <= 0.0:
			r = maxi(r, int(o["need"]))
	return r


func tick_auto_sell(delta: float) -> void:
	if not auto_sell or not auto_sell_unlocked():
		return
	_auto_sell_t -= delta
	if _auto_sell_t > 0.0:
		return
	_auto_sell_t = 3.0
	var extra := sacks - sack_reserve()
	if extra > 0:
		sell_sacks(extra)


func sell_sacks(n: int) -> void:
	n = mini(n, sacks)
	if n <= 0:
		return
	sacks -= n
	add_sales(n * sack_value(), "sand")


# ── 주문 게시판 (상인 수레): 정해진 양을 납품하면 보통 판매가의 1.15~1.4배 + 가끔 진주 (12/22: 1.6~2.2배는 같은 포대로 두 배 가까이 벌어서 줄임) ──
const CUSTOMERS := ["오아시스 여관 주인", "뜨개질 할머니", "모래 바다 선장", "떠돌이 학자", "오아시스 빵집 주인", "사막 유목민"]
const ORDER_SLOTS := 3
const ORDER_REFRESH := 150.0      # 비거나 완료된 칸이 새 주문으로 채워지는 시간(초)
var orders: Array = []            # {kind:"sack"/"glass", need:int, mult:float, pearl:bool, wait:float}
var order_cd := 0.0


## 12/23: 용광로를 지었으면 주문 한 칸은 '구운 선물' — 히로인 선물 말고도 용광로를 쓸 이유 (새 재화 없이)
const GIFT_ORDER_SLOT := 2
const GIFT_ORDERS := {1: ["flower", 2, 3], 2: ["flower", 2, 4], 3: ["perfume", 2, 3], 4: ["amulet", 1, 3]}

func _is_gift_order(o: Dictionary) -> bool:
	return CRAFTS.has(o["kind"]) and String(CRAFTS[o["kind"]]["kind"]) == "gift"

func _new_order(slot := 0) -> Dictionary:
	if slot == GIFT_ORDER_SLOT and has_building("kiln"):
		var g: Array = GIFT_ORDERS[clampi(stage, 1, 4)]
		return {"kind": g[0], "need": randi_range(g[1], g[2]), "mult": snappedf(randf_range(1.7, 2.1), 0.1), "pearl": randf() < 0.25, "wait": 0.0, "who": randi() % CUSTOMERS.size()}
	# 주문은 포대만 (유리·공예품은 없앰 — 12/14)
	var base := 3 + stage * 2
	var need: int = base * randi_range(1, 3)
	return {"kind": "sack", "need": need, "mult": snappedf(randf_range(1.15, 1.4), 0.05), "pearl": randf() < 0.12, "wait": 0.0, "who": randi() % CUSTOMERS.size()}


func tick_orders(delta: float) -> void:
	while orders.size() < ORDER_SLOTS:
		orders.append(_new_order(orders.size()))
	for i in orders.size():      # 예전 세이브의 유리·공예품 주문은 포대 주문으로
		if String(orders[i]["kind"]) != "sack" and not _is_gift_order(orders[i]):
			orders[i] = _new_order(i)
	if has_building("kiln") and stage >= 2 and not _is_gift_order(orders[GIFT_ORDER_SLOT]) and float(orders[GIFT_ORDER_SLOT]["wait"]) <= 0.0:
		orders[GIFT_ORDER_SLOT] = _new_order(GIFT_ORDER_SLOT)
	for oi in orders.size():
		var o: Dictionary = orders[oi]
		if float(o["wait"]) > 0.0:
			o["wait"] = maxf(0.0, float(o["wait"]) - delta)
			if float(o["wait"]) <= 0.0:
				var n := _new_order(oi)
				for k in n:
					o[k] = n[k]


func order_value(o: Dictionary) -> float:
	var k: String = o["kind"]
	if _is_gift_order(o):
		return sack_value() * float(CRAFTS[k]["sacks"]) * int(o["need"]) * float(o["mult"])
	var unit := sack_value() if k == "sack" else (glass_price() if k == "glass" else craft_value(k))
	return unit * int(o["need"]) * float(o["mult"])


## 주문 물건을 지금 몇 개 가졌는지 / 이름 / 아이콘
func order_have(o: Dictionary) -> int:
	var k: String = o["kind"]
	if k == "sack":
		return sacks
	if k == "glass":
		return int(floorf(glass))
	return int(crafts.get(k, 0))


func order_name(o: Dictionary) -> String:
	var k: String = o["kind"]
	if k == "sack":
		return "포대"
	if k == "glass":
		return "유리"
	return String(CRAFTS[k]["name"]) if CRAFTS.has(k) else k


func order_icon(o: Dictionary) -> String:
	var k: String = o["kind"]
	return "sack" if k == "sack" else ("glass" if k == "glass" else "dessert")


func can_fill_order(i: int) -> bool:
	if i >= orders.size() or float(orders[i]["wait"]) > 0.0:
		return false
	var o: Dictionary = orders[i]
	return order_have(o) >= int(o["need"])


## 지금 받을 수 있는 주문 중 가장 적은 포대 수 (없으면 0)
func cheapest_order() -> int:
	var best := 0
	for o in orders:
		if float(o["wait"]) <= 0.0 and String(o["kind"]) == "sack" and (best == 0 or int(o["need"]) < best):
			best = int(o["need"])
	return best


func fill_order(i: int) -> bool:
	if not can_fill_order(i):
		return false
	var o: Dictionary = orders[i]
	var value := order_value(o)   # 빼기 전에 계산 (공예품 값은 개수와 무관하지만 순서 고정)
	if o["kind"] == "sack":
		sacks -= int(o["need"])
	elif o["kind"] == "glass":
		glass -= float(o["need"])
	else:
		crafts[o["kind"]] = int(crafts.get(o["kind"], 0)) - int(o["need"])
	add_sales(value, "order")
	if bool(o["pearl"]):
		pearls += 1
		pearls_changed.emit()
	add_stat("orders", 1)
	o["wait"] = ORDER_REFRESH
	save_game()
	return true


func sell_glass() -> void:
	var n := floorf(glass)
	if n <= 0.0:
		return
	glass -= n
	add_sales(n * glass_price(), "glass")


func give_skill_points(n: int) -> void:
	skill_points += n
	skill_point_gained.emit(n)
	skills_changed.emit()


# ── 업그레이드 ─────────────────────────────────────────────
func level(key: String) -> int:
	return int(levels.get(key, 0))


func upgrade_cost(key: String) -> float:
	var u: Dictionary = UPGRADES[key]
	return floor(u["base_cost"] * pow(u["growth"], level(key)))


func is_maxed(key: String) -> bool:
	return level(key) >= level_cap(key)


## 장비 한계: 산(스테이지)마다 올릴 수 있는 최대 레벨 — 제단을 깨우면 풀림 (12/14 브레이크, 12/30 초반 답답함 완화 — 자동 작업 240)
const STAGE_CAP := [5, 10, 15, 99]

func total_upgrade_levels() -> int:
	var s := 0
	for k in UPGRADES:
		if k != "vacuum":
			s += level(k)
	return s

func level_cap(key: String) -> int:
	var m := int(UPGRADES[key]["max"])
	if loop > 1:
		return m
	return mini(m, int(STAGE_CAP[clampi(stage - 1, 0, STAGE_CAP.size() - 1)]))

func at_cap(key: String) -> bool:      # 이 산의 한계에 닿음 (진짜 최대는 아님)
	return level(key) >= level_cap(key) and level(key) < int(UPGRADES[key]["max"])


func can_buy(key: String) -> bool:
	return upgrade_visible(key) and not is_maxed(key) and money >= upgrade_cost(key)   # 안 보이는 것(예: 청소기 없을 때 흡입구)은 못 삼


func upgrade_visible(key: String) -> bool:
	var sh := String(UPGRADES[key]["show"])
	if sh.begins_with("stage:"):
		return stage >= int(sh.substr(6)) or loop > 1
	match sh:
		"never": return false
		"stage2": return (stage >= BRICK_START_STAGE and drill_unlocked) or loop > 1   # 드릴을 받기 전엔 '드릴' 업그레이드도 숨김 (12/18)
		"kiln": return kiln_count() > 0
		"craft": return building_count("craft") > 0
		"shovel": return shovel_unlocked
		"vacuum": return has_vacuum()
	if sh == "always" and first_run():
		# 1장 초반: 첫 판매 뒤 삽·통·붓기를 바로 열어 원하는 것부터 고르게 함 (단골 거래는 연구 책상 이후 — 자동 작업 240)
		if key in ["bin", "pour"]:
			return true
		return stat("q_s1_research") > 0.0
	return true


## 처음 하는 1장(튜토리얼 겸): 기능이 부탁을 따라 하나씩 열림
func first_run() -> bool:
	return stage == 1 and loop <= 1 and not game_cleared and not debug


# ── 레일라 상점의 상품 (12/23 사용자: 설계도를 사면 지을 수 있게, 새 도구도 상점에서) ──
# gate: 1장(튜토리얼)에서는 이 부탁을 끝내야 진열됨 (한꺼번에 다 보이면 뭘 살지 모름)
const GOODS := [
	{"id": "bp_research", "name": "연구 책상 설계도",   "desc": "스킬트리를 열 수 있는 책상",      "cost": 80.0,   "stage": 1, "gate": "q_s1_shovel_lv"},
	{"id": "vacuum",      "name": "청소기",             "desc": "모래를 넓게 빨아들이는 새 도구 (Z)", "cost": 450.0,  "stage": 1, "gate": "q_s1_skill"},
	{"id": "bp_priest",   "name": "제사장의 집 설계도", "desc": "네페르를 만날 수 있는 집",        "cost": 200.0,  "stage": 1, "gate": "q_s1_vacuum"},
	{"id": "bp_kiln",     "name": "용광로 설계도",      "desc": "포대로 히로인 선물을 구움",       "cost": 300.0,  "stage": 1, "gate": "q_s1_talk"},
	{"id": "bp_lion",     "name": "사자 제단 설계도",   "desc": "춤추는 세크메트가 찾아옴",        "cost": 1500.0, "stage": 2, "gate": ""},
	{"id": "drill",       "name": "드릴",               "desc": "벽돌과 돌을 깨는 도구 (C)", "cost": 3000.0, "stage": 3, "gate": ""},
	{"id": "bp_lodge",    "name": "탐험대 숙소 설계도", "desc": "고양이들도 벽돌을 깨게 됨",       "cost": 8000.0, "stage": 3, "gate": ""},
]
var goods: Array = []       # 산 설계도 id

func goods_item(id: String) -> Dictionary:
	for g in GOODS:
		if g["id"] == id:
			return g
	return {}

func goods_owned(id: String) -> bool:
	match id:
		"vacuum": return has_vacuum()
		"drill": return drill_unlocked
	return goods.has(id) or building_count(id.trim_prefix("bp_")) > 0

func goods_visible(id: String) -> bool:
	var g := goods_item(id)
	if g.is_empty() or goods_owned(id):
		return false
	if loop <= 1 and not game_cleared and stage < int(g["stage"]):
		return false
	return not first_run() or String(g["gate"]) == "" or stat(String(g["gate"])) > 0.0

func goods_soon(id: String) -> bool:
	return loop <= 1 and not goods_owned(id) and int(goods_item(id).get("stage", 0)) == stage + 1 and (stage > 1 or has_vacuum())

func can_buy_goods(id: String) -> bool:
	return goods_visible(id) and money >= float(goods_item(id)["cost"])

## 지금 살 수 있는 상품이 있는지 (상점 버튼 표시용)
func goods_ready() -> bool:
	for g in GOODS:
		if can_buy_goods(String(g["id"])):
			return true
	return false

func buy_goods(id: String) -> bool:
	if not can_buy_goods(id):
		return false
	money -= float(goods_item(id)["cost"])
	match id:
		"vacuum": levels["vacuum"] = 1
		"drill": drill_unlocked = true
		_: goods.append(id)
	money_changed.emit(money)
	upgrades_changed.emit()
	save_game()
	return true


## n레벨을 한 번에 살 때 드는 돈 (최대 레벨까지만)
func cost_for(key: String, n: int) -> float:
	var u: Dictionary = UPGRADES[key]
	var t := 0.0
	var lv := level(key)
	for i in mini(n, level_cap(key) - lv):
		t += floorf(u["base_cost"] * pow(u["growth"], lv + i))
	return t


## 지금 돈으로 살 수 있는 레벨 수
func affordable_levels(key: String) -> int:
	var u: Dictionary = UPGRADES[key]
	var m := money
	var n := 0
	var lv := level(key)
	while lv + n < level_cap(key):
		var c := floorf(u["base_cost"] * pow(u["growth"], lv + n))
		if c > m:
			break
		m -= c
		n += 1
	return n


## n = 1, 10 또는 0(살 수 있는 만큼). 산 레벨 수를 돌려줌
func buy_n(key: String, n: int) -> int:
	var want := affordable_levels(key) if n <= 0 else n
	var got := 0
	for i in want:
		if not can_buy(key):
			break
		money -= upgrade_cost(key)
		levels[key] = level(key) + 1
		got += 1
		var ms := milestone_at(key, level(key))
		if not ms.is_empty():
			milestone_reached.emit(key, level(key), ms[0], ms[1])
	if got > 0:
		money_changed.emit(money)
		upgrades_changed.emit()
		save_game()
	return got


## 업그레이드 효과를 "현재 → 다음" 글자로 (최대면 현재만)
func upgrade_preview(key: String) -> String:
	var cur := _effect_value(key)
	if is_maxed(key):
		return cur + (" (한계 — 제단에서 풀림)" if at_cap(key) else " (최대)")
	levels[key] = level(key) + 1
	var nxt := _effect_value(key)
	levels[key] = level(key) - 1
	# "포대 값 187 → 포대 값 218" → "포대 값 187 → 218" (12/21: 줄이 길어 상인 창에서 넘침)
	var cut := nxt.rfind(" ")
	while cut > 0 and not cur.begins_with(nxt.substr(0, cut + 1)):
		cut = nxt.rfind(" ", cut - 1)
	if cut > 0:
		nxt = nxt.substr(cut + 1)
	for unit in ["회", "줌", "m"]:      # 단위는 뒤에 한 번만: "한 삽에 10 → 12줌" (글씨를 키우면 오른쪽 칸에서 잘리던 것 — 자동 작업 122)
		if cur.ends_with(unit) and nxt.ends_with(unit):
			cur = cur.trim_suffix(unit)
	# 레벨 단계가 다음 레벨이면 강조, 아니면 다음 목표를 짧게 (사고 싶은 이유가 숫자 말고도 보이게)
	var ms := milestone_next(key)
	if not ms.is_empty():
		if int(ms[0]) == level(key) + 1:
			return "★ 다음: %s!" % ms[1]
		if int(ms[0]) - level(key) <= 2:
			return "%s → %s  ★Lv%d" % [cur, nxt, int(ms[0])]
	return "%s → %s" % [cur, nxt]


func _effect_value(key: String) -> String:
	match key:
		"radius": return "%.2fm" % suction_radius()
		"speed": return "초당 %.1f회" % (1.0 / suction_interval())
		"bin": return fmt(bin_capacity())
		"partner": return "초당 %.1f회" % (1.0 / partner_interval())
		"drill": return "피해 " + fmt(drill_damage())
		"pour": return "초당 " + fmt(pour_rate())
		"sack": return "한 포대 " + fmt(sack_size())     # 12/21: 둘 다 '포대 n'이라 개수인지 값인지 헷갈림
		"price": return "포대 값 " + fmt(sack_value())
		"glass_price": return "유리 " + fmt(glass_price())
		"kiln_speed": return "굽기 ×%.1f" % (1.0 + 0.3 * level("kiln_speed"))
		"craft_speed": return "×%.1f" % (1.0 + 0.3 * level("craft_speed"))
		"craft_price": return "×%.1f" % (1.0 + 0.2 * level("craft_price"))
		"shovel": return "한 삽에 %d줌" % shovel_hits()
	return ""


## 이 건물이 있는 부지 번호 (없으면 -1)
func first_pad(type: String) -> int:
	for i in pads.size():
		if pads[i]["type"] == type:
			return i
	return -1


func first_empty_pad() -> int:
	for i in pads.size():
		if pads[i]["type"] == "":
			return i
	return -1


func empty_pad_count() -> int:
	var n := 0
	for p in pads:
		if p["type"] == "":
			n += 1
	return n


## 이 물건(작업대·포대자루 등)에서 지금 살 수 있는 업그레이드가 있는지 (작업장 '!' 표시용)
func any_affordable(where: String) -> bool:
	for key in UPGRADES:
		if UPGRADES[key]["where"] == where and upgrade_visible(key) and can_buy(key):
			return true
	return false


func buy(key: String) -> bool:
	if not can_buy(key):
		return false
	money -= upgrade_cost(key)
	levels[key] = level(key) + 1
	money_changed.emit(money)
	upgrades_changed.emit()
	save_game()
	return true


# ── 스킬 ──────────────────────────────────────────────────
func has_skill(id: String) -> bool:
	return skills.has(id)


func skill_unlocked(id: String) -> bool:   # 선행 스킬을 다 찍었는지
	if not skill_stage_ok(id):
		return false
	for r in SKILLS[id]["req"]:
		if not has_skill(r):
			return false
	return true


## 가공(용광로) 갈래는 용광로를 지은 뒤부터 (그 전에 찍으면 아무 효과 없는 포인트 낭비 — 용광로가 1장으로 당겨지면서 첫 스킬로 고를 수 있게 돼 있었음, 자동 작업 172)
func skill_stage_ok(id: String) -> bool:
	if loop > 1:
		return true
	match int(SKILLS[id]["branch"]):
		1: return has_building("kiln")
		2: return stage >= ULT_STAGE      # 필살기는 3장부터 (장마다 새 기능 — 12/15 한 장씩 앞당김)
	return true

const ULT_STAGE := 2


func can_buy_skill(id: String) -> bool:
	return not has_skill(id) and skill_unlocked(id) and skill_points >= int(SKILLS[id]["cost"])


## 지금 포인트로 배울 수 있는 스킬이 있는지 (없는데도 '스킬 배우기'와 느낌표가 떠 있던 것 — 자동 작업 74)
func any_skill_buyable() -> bool:
	return SKILLS.keys().any(func(id): return can_buy_skill(id))


func all_skills_learned() -> bool:
	return SKILLS.keys().all(func(id): return has_skill(id))


func buy_skill(id: String) -> bool:
	if not can_buy_skill(id):
		return false
	skill_points -= int(SKILLS[id]["cost"])
	skills.append(id)
	if SKILLS[id]["kind"] == "ult" and equipped_ult == "":
		equipped_ult = id
		ult_changed.emit()
	skills_changed.emit()
	upgrades_changed.emit()
	save_game()
	return true


# ── 밸런스 (여기만 고치면 난이도 조절) ──────────────────────────
# ── 도구 · 레벨 단계 (업그레이드가 숫자만이 아니라 하는 방식이 바뀌게) ──
## 삽: 클릭할 때마다 좁고 깊게 팜 (제단까지 길 내기·벽돌 깨기에 좋고, 모래 수입은 청소기보다 적음)
var shovel_unlocked := true     # 12/15: 삽으로 시작
var drill_unlocked := false            # 벽돌 층에 처음 닿으면 얻음 (2스테이지)
const SHOVEL_UNLOCK_PROGRESS := 0.12     # 1스테이지 모래산을 이만큼 치우면 미우가 삽을 가져옴
func shovel_hits() -> int:
	return 10 + 2 * level("shovel")
func shovel_cooldown() -> float:
	return 0.42

## 레벨 단계: 이 레벨에 닿는 순간 모양·방식이 바뀜
const MILESTONES := {
	"radius": {4: ["쌍둥이 노즐", "빨아들이는 곳이 두 군데로"], 8: ["세 갈래 노즐", "세 군데에서 한꺼번에"]},
	"speed": {4: ["터보 모터", "8번마다 크게 휘몰아 빨아들임"], 8: ["터보 모터 II", "5번마다 크게 휘몰아 빨아들임"]},
	"partner": {4: ["고양이 수레", "고양이가 모은 모래가 두 배"], 8: ["고양이 굴착대", "고양이가 벽돌을 세 배 세게 깸"]},
	"pour": {4: ["큰 깔때기", "판매 기계가 붓는 속도 ×1.3"], 8: ["컨베이어", "자동 배출이 통이 반만 차도 시작"]},
	"shovel": {3: ["넓은 삽날", "삽이 옆 칸까지 같이 팜"], 6: ["황금 삽", "삽으로 판 모래 값 1.5배"]},
}
func milestone_next(key: String) -> Array:      # [레벨, 이름, 설명] 또는 []
	if not MILESTONES.has(key):
		return []
	var lv := level(key)
	for at in MILESTONES[key]:
		if lv < int(at):
			return [int(at)] + MILESTONES[key][at]
	return []
func milestone_at(key: String, lv: int) -> Array:
	if MILESTONES.has(key) and MILESTONES[key].has(lv):
		return MILESTONES[key][lv]
	return []
func nozzle_count() -> int:
	return 1 + (1 if level("radius") >= 4 else 0) + (1 if level("radius") >= 8 else 0)
func turbo_every() -> int:                      # n번마다 큰 흡입 (0 = 없음)
	return 5 if level("speed") >= 8 else (8 if level("speed") >= 4 else 0)
func partner_value() -> float:
	return 2.0 if level("partner") >= 4 else 1.0
func shovel_wide() -> bool:
	return level("shovel") >= 3


func suction_radius() -> float:
	return (1.0 + 0.06 * level("radius")) * (2.5 if ult_active == "ult_storm" else 1.0)   # 월드 단위(m)

func suction_interval() -> float:
	return 1.0 / (4.5 * (1.0 + 0.12 * level("speed"))) / (2.0 if ult_active == "ult_storm" else 1.0) / bless_mult("sekhmet")

func stage_value_mult(s: int = stage) -> float:
	return pow(2.0, s - 1)

func bin_capacity() -> float:
	# 처음엔 작게(포대 2개 분량) 시작해서 업그레이드로 커짐 (12/15)
	return floor(500.0 * pow(1.45, level("bin")) * (2.0 if has_skill("compress") else 1.0))

func pour_rate() -> float:           # 통이 비었을 때 초당 붓는 양. 가득 찰수록 무거워서 느려짐
	return 220.0 * (1.0 + 0.8 * level("pour"))   # 150은 2스테이지쯤 흡입보다 한참 느려 통이 늘 가득(고양이도 쉼)
	# 12/16 봇: 3~4장 흡입(속도 Lv8·쌍둥이 노즐 ≈ 초당 670)이 붓기 Lv7(자동 ≈ 300~500)의 1.5~2배라 통이 늘 가득 → 레벨당 0.35 → 0.5

func sand_price() -> float:          # 모래 1 단위 가격
	return 0.1 * stage_value_mult() * (1.0 + 0.25 * level("price")) * (1.0 + dex_bonus()) * bless_mult("nefer") * loop_mult()

func drill_damage() -> float:
	return 1.0 + 1.5 * level("drill")

func brick_hp(s: int = stage) -> float:
	return 8.0 * pow(2.6, s - BRICK_START_STAGE)     # 12/23: 4는 드릴 Lv0도 한 방이라 드릴 강화가 의미 없었음 → Lv0 네 방, Lv1 두 방, Lv2 한 방

func pyramid_block_hp() -> float:
	return brick_hp(MAX_STAGE) * 1.8   # 12/22 봇: 1.2면 끝판이 6분 → 드릴 Lv4~5 세 방, Lv6부터 두 방 (업그레이드가 느껴지게).  예전 메모: 0.6이면 드릴 Lv5 한 방 → 끝판 피라미드가 4분이면 끝남(12/16 봇, 3장 14분과 비교) → 두 방

func partner_interval() -> float:
	return 1.0 / (1.5 * (1.0 + 0.45 * level("partner"))) / (3.0 if ult_active == "ult_cats" else 1.0) / bless_mult("sekhmet") / (1.5 if loop_rule() == "cats" else 1.0)

func partner_radius() -> float:
	return 0.65 + 0.04 * level("partner")

func partner_speed() -> float:
	return (2.2 + 0.2 * level("partner")) * (2.0 if ult_active == "ult_cats" else 1.0)

func partner_damage() -> float:
	if level("partner") >= 8:
		return drill_damage() * 1.5
	return drill_damage() * 0.5 if has_building("lodge") else 0.0     # 12/23: 벽돌은 드릴 몫, 고양이는 숙소(곡괭이)를 지어야

func cat_count() -> int:
	if loop > 1 or resting:
		return MAX_CATS + 1     # 12/23: 2회차에 미우만 남고 친구들이 사라지던 것. 다섯 번째(카라멜)는 엔딩 뒤 합류
	return clampi(stage, 1, MAX_CATS)   # 스테이지를 깰 때마다 한 마리씩 늘어남

## 2회차부터 다섯이 다 있어도 다 합친 힘은 예전 그대로 (받는 게 더 많아지지 않게)
func cat_share() -> float:
	return float(clampi(stage, 1, MAX_CATS)) / float(cat_count())

func bag_size() -> float:            # 봉투 하나에 담기는 모래
	return floor(50.0 * (1.0 + 0.5 * level("sack")))

func sack_size() -> float:           # 포대 하나 = 봉투 5개 분량의 모래
	return bag_size() * BAGS_PER_BUNDLE

func sack_value() -> float:          # 모래 포대 하나 판매가
	return sack_size() * sand_price() * haggle_bonus()


# ── 레일라와 흥정 (상인 수레의 타이밍 미니게임): 잘 맞추면 잠깐 포대 값 ↑ ──
const HAGGLE_TIME := 120.0        # 오른 값이 유지되는 시간
const HAGGLE_COOLDOWN := 180.0    # 다시 흥정할 수 있을 때까지
var haggle_mult := 1.0
var haggle_until := 0.0
var haggle_ready_at := 0.0

func haggle_left() -> float:
	return maxf(0.0, haggle_until - _now())

func haggle_bonus() -> float:
	return 1.0     # 흥정은 없앰 (12/14 — 재화·할 일이 너무 많음). 바늘 미니게임은 용광로 풀무로

func haggle_wait() -> float:       # 다음 흥정까지 남은 초 (0이면 지금 가능)
	return maxf(0.0, haggle_ready_at - _now())

## grade: 0 실패 / 1 좋음 / 2 완벽
func do_haggle(grade: int) -> float:
	haggle_mult = [1.0, 1.15, 1.3][clampi(grade, 0, 2)]
	haggle_until = _now() + (HAGGLE_TIME if grade > 0 else 0.0)
	haggle_ready_at = _now() + (HAGGLE_COOLDOWN if grade > 0 else 30.0)    # 실패하면 금방 다시
	add_stat("haggles", 1)
	return haggle_mult

func kiln_slots() -> int:            # 용광로 하나가 동시에 녹이는 포대 수
	return 5 if has_skill("big_kiln") else 3     # 용광로가 1개뿐이라 한 번에 여럿 (예전 3개 몫)

func kiln_time() -> float:           # 포대 하나가 유리가 되는 시간(초)
	return 8.0 / (1.0 + 0.3 * level("kiln_speed"))

func glass_per_sack() -> float:
	return sack_size() / SAND_PER_GLASS

func glass_price() -> float:         # 유리 하나 판매가 (같은 양의 모래보다 1.7배)
	return SAND_PER_GLASS * sand_price() * 1.7 * (1.0 + 0.2 * level("glass_price"))

## 12/22 보상 재설계: 보상을 '포대 n개 값'으로 주면 큰 포대 업그레이드로 포대가 커질수록 보상도 같이 커져서
## 공짜로 받는 돈이 직접 판 돈의 1.2배(1장)~3.9배(4장)까지 됐음 → 이 산 모래 전체 값의 몇 %로 (산 하나 = 판매 100%)
var stage_sand_total := 60000.0     # 지금 산의 모래 양 (main이 산을 만들 때 넣음)

func stage_value() -> float:          # 이 산 모래를 전부 팔면 받을 돈 (지금 값 기준)
	# 한 층을 파는 데 '경도'만큼 흡입하고 흡입할 때마다 모래가 들어오므로, 산 하나의 모래 = 층 수 × 평균 경도
	# (평균 경도 ≈ 2 × 1.8^(장-1) × 회차 보정 + 깊이 보정 0.5)
	var avg_h := 2.0 * pow(1.8, stage - 1) * (1.5 if loop_rule() == "gold" else 1.0) + 0.5
	return sand_price() * maxf(stage_sand_total, 40000.0) * avg_h

func needle_bonus() -> float:          # 제단 보상 = 이 산 값의 6% (예전 포대 30개 값 = 1장 18% · 3장 39%)
	return stage_value() * 0.06


# ── 흡입 리듬 / 광풍 ────────────────────────────────────────
func tick_rhythm(delta: float, sucking: bool) -> void:
	if sucking:
		rhythm = minf(1.0, rhythm + delta / RHYTHM_FILL_TIME)
		_rhythm_idle = 0.0
	else:
		_rhythm_idle += delta
		if _rhythm_idle > RHYTHM_GRACE:
			rhythm = maxf(0.0, rhythm - delta / RHYTHM_DECAY_TIME)
	frenzy_left = maxf(0.0, frenzy_left - delta)


func rhythm_tier() -> int:
	var t := 0
	for i in RHYTHM_TIERS.size():
		if rhythm >= float(RHYTHM_TIERS[i]):
			t = i
	return t


## 직접 흡입한 모래 한 알갱이의 값 배율
func player_sand_mult() -> float:
	return float(RHYTHM_MULTS[rhythm_tier()]) * (3.0 if frenzy_left > 0.0 else 1.0) * (0.8 if loop_rule() == "cats" else 1.0)


# ── 업적 ──────────────────────────────────────────────────
func stat(key: String) -> float:
	return float(stats.get(key, 0.0))


func add_stat(key: String, n: float) -> void:
	stats[key] = stat(key) + n
	_check_achievements(key)


func set_stat(key: String, v: float) -> void:   # 최고 기록만 남김
	if v > stat(key):
		stats[key] = v
		_check_achievements(key)


func _check_achievements(key: String) -> void:
	for a in ACHIEVEMENTS:
		if a["stat"] == key and not achieved.has(a["id"]) and stat(key) >= float(a["goal"]):
			achieved.append(a["id"])
			achievement_reached.emit(a["id"])


func achievement(id: String) -> Dictionary:
	for a in ACHIEVEMENTS:
		if a["id"] == id:
			return a
	return {}


func unclaimed_count() -> int:
	return achieved.size() - claimed.size()


func reward_text(r: Dictionary) -> String:
	var parts: Array = []
	if r.has("money"):
		parts.append("돈 %s" % fmt(float(r["money"]) * sand_price()))
	if r.has("pearls"):
		parts.append("진주 %d" % int(r["pearls"]))
	if r.has("costume"):
		parts.append("복장 '%s' 해금" % costume_label(r["costume"]))
	return ", ".join(PackedStringArray(parts))


func claim(id: String) -> bool:
	if not achieved.has(id) or claimed.has(id):
		return false
	claimed.append(id)
	var r: Dictionary = achievement(id)["reward"]
	if r.has("money"):
		add_money(float(r["money"]) * sand_price())
	if r.has("pearls"):
		pearls += int(r["pearls"])
	pearls_changed.emit()
	save_game()
	return true


# ── 복장 ──────────────────────────────────────────────────
## 복장이 해금됐는지 (기본 복장 or 그 복장을 주는 업적 보상을 받았는지)
func costume_unlocked(id: String) -> bool:
	if int(COSTUMES[id]["price"]) == 0:
		return true
	for a in ACHIEVEMENTS:
		if a["reward"].get("costume", "") == id:
			return claimed.has(a["id"])
	return false


## "세크메트 수영복"처럼 누구 옷인지 붙인 이름
func costume_label(id: String) -> String:
	var c: Dictionary = COSTUMES[id]
	var who: String = {"heroine": "네페르", "sekhmet": "세크메트", "cat": "고양이"}.get(c["target"], "")
	return "%s %s" % [who, c["name"]]


func costume_source(id: String) -> String:   # 어느 업적에서 해금되는지
	for a in ACHIEVEMENTS:
		if a["reward"].get("costume", "") == id:
			return a["name"]
	return ""


func buy_costume(id: String) -> bool:
	if owned_costumes.has(id) or not costume_unlocked(id) or pearls < int(COSTUMES[id]["price"]):
		return false
	pearls -= int(COSTUMES[id]["price"])
	owned_costumes.append(id)
	pearls_changed.emit()
	wear_costume(id)
	return true


func wear_costume(id: String) -> void:
	if not owned_costumes.has(id):
		return
	var target: String = COSTUMES[id]["target"]
	equipped[target] = id
	costume_changed.emit(target)
	save_game()


func costume_tint(target: String) -> Color:
	return COSTUMES.get(equipped.get(target, ""), {"tint": Color(1, 1, 1)})["tint"]


## 복장 그림이 있으면 그 경로, 없으면 ""
func costume_image(target: String) -> String:
	var id: String = equipped.get(target, "")
	var fmt_path: String = {"heroine": "res://assets/character/outfits/%s.png", "sekhmet": "res://assets/character/sekhmet/outfits/%s.png"}.get(target, "res://assets/partner/outfits/%s.png")
	var path: String = fmt_path % id
	return path if ResourceLoader.exists(path) else ""


# ── 시험용 프레임 시간 (스크립트별 _process 합, 마이크로초) ──
var prof := {}
var prof_frames := 0

func prof_add(k: String, t0: int) -> void:
	prof[k] = float(prof.get(k, 0.0)) + float(Time.get_ticks_usec() - t0)


# ── 필살기 ─────────────────────────────────────────────────
func equip_ult(id: String) -> void:
	if has_skill(id) and SKILLS[id]["kind"] == "ult":
		equipped_ult = id
		ult_changed.emit()
		save_game()


func ult_ready() -> bool:
	return equipped_ult != "" and ult_active == "" and ult_gauge >= 1.0


## 직접 흡입하는 동안 호출 (고양이는 게이지를 못 채움)
func charge_ult(seconds: float) -> void:
	if equipped_ult == "" or ult_active != "" or ult_gauge >= 1.0:
		return
	ult_gauge = minf(1.0, ult_gauge + seconds / ULT_CHARGE_TIME)
	if ult_gauge >= 1.0:
		ult_changed.emit()


## 발동. 시간형이면 ult_active가 켜지고, 즉발형(대지진)은 main이 처리
func use_ult() -> String:
	if not ult_ready():
		return ""
	ult_gauge = 0.0
	var id := equipped_ult
	if float(ULT_DURATION[id]) > 0.0:
		ult_active = id
		ult_left = float(ULT_DURATION[id])
	add_stat("ults", 1)
	ult_changed.emit()
	return id


func tick_ult(delta: float) -> void:
	if ult_active == "":
		return
	ult_left -= delta
	if ult_left <= 0.0:
		ult_active = ""
		ult_left = 0.0
		ult_changed.emit()


# ── 환경설정 ───────────────────────────────────────────────
func set_setting(key: String, v) -> void:
	settings[key] = v
	apply_fps()
	notation = String(settings.get("notation", "unit"))
	save_settings()
	settings_changed.emit()


## 초당 그리는 횟수 한계 (0 = 제한 없음). 360Hz 모니터에서 초당 360번 그리며 그래픽카드만 뜨거워지던 것 (12/23 검수)
func apply_fps() -> void:
	Engine.max_fps = maxi(0, int(settings.get("fps", 144)))


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))


func load_settings() -> void:
	# 컴퓨터나 휴대폰에서 '동작 줄이기'를 켜 둔 사람은 처음 값이 흔들림·깜빡임 끔. 저장된 값이 있으면 아래에서 그걸로 바뀜 (자동 작업 195)
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("!!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches)", true)):
		settings["shake"] = false
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if typeof(d) == TYPE_DICTIONARY:
				for k in d:
					settings[k] = d[k]
	apply_fps()
	notation = String(settings.get("notation", "unit"))


# ── 자리 비운 동안 (오프라인 보상) ─────────────────────────────
## 고양이들이 1초에 모으는 모래의 대략적인 양 (지형 낭비·경도를 감안한 어림값)
func cat_sand_rate() -> float:
	var cells := PI * pow((partner_radius() + 0.14) / 0.4, 2.0)
	return cat_count() * cat_share() * cells / partner_interval() * 0.35


func _calc_offline() -> void:
	pending_offline = {}
	if last_seen <= 0.0:
		return
	var secs := minf(Time.get_unix_time_from_system() - last_seen, OFFLINE_MAX_HOURS * 3600.0)
	if secs < 60.0 or (stage < 2 and loop <= 1):    # 1장은 고양이가 일하지 않음
		return
	var money_gain := cat_sand_rate() * secs * OFFLINE_RATE * sand_price()
	# 12/18: 8시간 비우면 업그레이드 값의 70배(6.5M)가 들어와 4장 한계 없는 업그레이드가 한꺼번에 뚫림
	# (게임 전체가 80분 남짓) → 직접 할 때 수입의 5분어치(OFFLINE_CAP_SECS)까지만. 기록이 없는 옛 세이브는 어림값의 1/4
	var act := stat("active_rate")
	money_gain = minf(money_gain, act * OFFLINE_CAP_SECS) if act > 0.0 else money_gain * 0.25
	if money_gain <= 0.0:
		return
	pending_offline = {"secs": secs, "money": money_gain}


## 타이틀에서 시작할 때 main이 호출. 받은 돈을 돌려줌 (없으면 0)
func take_offline() -> Dictionary:
	var d := pending_offline
	pending_offline = {}
	if d.is_empty():
		return d
	add_money(float(d["money"]))
	add_stat("offline_money", float(d["money"]))
	tick_orders(float(d["secs"]))     # 자리 비운 동안 빈 주문 칸도 새 주문으로 (돌아와도 '새 주문까지 2분'이 그대로이던 것)
	# 자리 비운 동안 고양이들이 모래 통도 포대에 담아 둠
	if bin > 0.0:
		sack_fill += bin
		bin = 0.0
		var sz := sack_size()
		while sack_fill >= sz:
			sack_fill -= sz
			sacks += 1
			add_stat("sacks", 1)
	save_game()
	return d


# ── 저장 내보내기 / 불러오기 (웹에서 기기를 옮길 때) ─────────────────
## 저장 코드 = "DD2." + 확인용 6글자 + "." + 압축한 {저장, 파던 산, 보물상자}. 예전 코드(저장만 담긴 base64)도 그대로 받음 (자동 작업 114)
const CODE_MARK := "DD2."
const FIELD_FILE := "user://field.save"
const CHEST_FILE := "user://treasure.save"
var field_hold := false      # 옮겨 온 산을 다시 시작하기 전에 지금 산으로 덮어쓰지 않게 (다음 산이 만들어질 때 풀림)

func export_save() -> String:
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)      # 파던 산·보물상자도 지금 모습으로 저장
	save_now()
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	if text == "":
		return ""
	var chest := file_path(CHEST_FILE)
	var d := {"save": text, "field": _pack_field(), "chest": FileAccess.get_file_as_string(chest) if FileAccess.file_exists(chest) else ""}
	var b := Marshalls.raw_to_base64(JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))
	return CODE_MARK + b.md5_text().left(6) + "." + b


func import_save(code: String) -> bool:
	# 메신저로 옮기면 줄바꿈·빈칸이 섞이기도 함
	var clean := code.replace(" ", "").replace("\n", "").replace("\r", "").replace("\t", "")
	var part := {}
	var text := ""
	if clean.begins_with(CODE_MARK):
		var bits := clean.trim_prefix(CODE_MARK).split(".")
		if bits.size() != 2 or bits[1].md5_text().left(6) != bits[0]:      # 끝이 잘렸거나 글자가 바뀜
			return false
		var j = JSON.parse_string(Marshalls.base64_to_raw(bits[1]).decompress_dynamic(4000000, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
		if typeof(j) != TYPE_DICTIONARY:
			return false
		part = j
		text = String(part.get("save", ""))
	else:
		if clean.length() % 4 != 0 or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(clean) == null:
			return false
		text = Marshalls.base64_to_utf8(clean)
	if not _good_save(text):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f = null
	if not part.is_empty():
		field_hold = true
		_put_file(FIELD_FILE, _unpack_field(part.get("field", {})))
		_put_file(CHEST_FILE, String(part.get("chest", "")))
	_skip_save = true   # 다시 불러오기 전에 지금 상태로 덮어쓰지 않게
	return true


func _put_file(path: String, text: String) -> void:
	path = file_path(path)
	if text != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(text)
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## 산 저장(약 8만 글자)을 코드에 담을 만큼 줄임: 높이·돌은 한 칸에 한 글자씩, 맨 위 층이 얼마나 파였는지는 뺌
func _pack_field() -> Dictionary:
	var path := file_path(FIELD_FILE)
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(d) != TYPE_DICTIONARY or int(d.get("stage", -1)) != stage or bool(d.get("needle_done", false)):
		return {}
	for k in ["top", "solid"]:
		var a := Marshalls.base64_to_raw(String(d[k])).to_int32_array()
		var b := PackedByteArray()
		b.resize(a.size())
		for i in a.size():
			if a[i] < 0 or a[i] > 255:
				return {}
			b[i] = a[i]
		d[k] = Marshalls.raw_to_base64(b)
	d.erase("cur")
	return d


func _unpack_field(d: Variant) -> String:
	if typeof(d) != TYPE_DICTIONARY or not d.has("top") or not d.has("solid"):
		return ""
	for k in ["top", "solid"]:
		var b := Marshalls.base64_to_raw(String(d[k]))
		var a := PackedInt32Array()
		a.resize(b.size())
		for i in b.size():
			a[i] = b[i]
		d[k] = Marshalls.raw_to_base64(a.to_byte_array())
	return JSON.stringify(d)


var _skip_save := false


static func fmt_time(secs: float) -> String:
	var s := int(secs)
	if s >= 3600:
		return "%d시간 %d분" % [s / 3600, (s % 3600) / 60]
	if s >= 60:
		return "%d분 %d초" % [s / 60, s % 60]
	return "%d초" % s


# ── 저장/불러오기 ───────────────────────────────────────────
const SAVE_GAP := 1.0              # 파일은 이 간격(초)보다 자주 쓰지 않음
var save_writes := 0               # 시험용: 실제로 파일을 쓴 횟수
var sparkle_cd := 90.0             # 다음 반짝이까지 (초). 저장 안 하면 새로고침할 때마다 90초 뒤에 하나씩 나와서, 되풀이하면 두 배 넘게 받았음 (자동 작업 128)
var _save_dirty := false
var _save_wait := 0.0
var unpaid := Callable()           # 판매 기계(machine.gd)가 넣어 줌: 아직 돈 칸에 안 들어간 돈
var _backup_at := -999.0

## 저장 예약: 물건을 연달아 사면 파일을 그때마다 통째로 다시 쓰던 것 → 1초에 한 번으로 묶음 (웹에선 쓰기가 겹치면 실패하기도 함)
func save_game() -> void:
	_save_dirty = true


## 왼쪽 단추를 누른 때 (마지막, 그 앞) — 산을 연타하던 손이 갑자기 뜬 창·만화를 읽기도 전에 넘기는 것을 막는 데 씀 (자동 작업 177)
const CLICK_CALM := 500      # 이보다 짧은 간격으로 누르면 연타·더블 클릭 (윈도우의 더블 클릭 기준과 같음)
var _clicks := [-99999, -99999]

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_clicks = [Time.get_ticks_msec(), _clicks[0]]


## 화면을 덮는 것이 뜰 때 부름: 방금까지 누르고 있던 손이면 뜬 때를, 아니면 -1을 돌려줌
func click_guard() -> int:
	return Time.get_ticks_msec() if Time.get_ticks_msec() - int(_clicks[0]) < CLICK_CALM else -1


## 이 누름을 아직 연타로 보고 넘길지 (since = click_guard()의 값). 한 번 멎었다 누르면 받고, 4초가 지나면 그냥 받음
func click_ignored(since: int) -> bool:
	var now := Time.get_ticks_msec()
	return since >= 0 and now - since < 4000 and int(_clicks[0]) - int(_clicks[1]) < CLICK_CALM and now - int(_clicks[0]) < CLICK_CALM      # 마지막 조건: 엔터로 누른 것은 받음


func _process(delta: float) -> void:
	_save_wait -= delta / maxf(0.01, Engine.time_scale)
	if _save_dirty and _save_wait <= 0.0:
		save_now()


## 지금 바로 저장 (탭을 숨기거나 닫을 때, 저장을 옮길 때)
func save_now() -> void:
	_save_dirty = false
	_save_wait = SAVE_GAP
	if _skip_save:
		return
	var owe: float = unpaid.call() if unpaid.is_valid() else 0.0      # 판매 기계에서 떨어지는 중인 동전 (붓다가 닫으면 사라지던 것 — 자동 작업 115)
	var data := {
		"money": money + owe,
		"total_sales": total_sales + owe,
		"stage": stage,
		"levels": levels,
		"skills": skills,
		"skill_points": skill_points,
		"milestones_done": milestones_done,
		"bin": bin,
		"sack_fill": sack_fill,
		"sacks": sacks,
		"glass": glass,
		"pads": pads,
		"crafts": crafts,
		"affection": affection,
		"affection_level": affection_level,
		"sek_affection": sek_affection,
		"sek_affection_level": sek_affection_level,
		"seen_comics": seen_comics,
		"events_seen": events_seen, "gallery": gallery,
		"events_announced": events_announced,
		"tips_seen": tips_seen,
		"orders": orders,
		"game_cleared": game_cleared, "resting": resting,
		"loop": loop,
		"research_sp_given": research_sp_given, "shovel_unlocked": shovel_unlocked, "drill_unlocked": drill_unlocked,
		"stats": stats,
		"achieved": achieved,
		"claimed": claimed,
		"pearls": pearls,
		"deal_key": deal_key, "goods": goods, "auto_sell": auto_sell,
		"topics": topics, "cat_bond": cat_bond, "cat_chat": cat_chat, "cat_snacks": cat_snacks,
		"owned_costumes": owned_costumes,
		"equipped": equipped,
		"equipped_ult": equipped_ult,
		"ult_gauge": ult_gauge,
		"last_seen": Time.get_unix_time_from_system(),
		"dex": dex,
		"bless": [blessing, blessing_power, blessing_left()],
		"mach_pref": mach_pref,
		"sparkle_cd": sparkle_cd,
	}
	_keep_backup()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()
		save_writes += 1
	saved.emit()


## 1분에 한 번, 멀쩡한 직전 저장을 옆에 남겨 둠 (저장 파일이 깨졌을 때 되살리기용)
func _keep_backup() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _backup_at < 60.0 or not FileAccess.file_exists(SAVE_PATH):
		return
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	if not _good_save(text):
		return
	_backup_at = now
	var f := FileAccess.open(SAVE_PATH + ".bak", FileAccess.WRITE)
	if f:
		f.store_string(text)


## 저장 글이 온전한지 (끝이 잘렸거나 다른 글이면 false)
static func _good_save(text: String) -> bool:
	if not text.strip_edges().begins_with("{") or not text.strip_edges().ends_with("}"):
		return false
	var j := JSON.new()
	if j.parse(text) != OK or typeof(j.data) != TYPE_DICTIONARY or not j.data.has("sacks") or not j.data.has("stage"):
		return false
	# 값의 종류가 다르면 읽다가 멈춰 진행이 반쯤 섞임 → 미리 거름
	for k in SAVE_TYPES:
		for key in SAVE_TYPES[k]:
			if j.data.has(key) and typeof(j.data[key]) != k:
				return false
	return true


const SAVE_TYPES := {
	TYPE_FLOAT: ["money", "total_sales", "stage", "sacks", "bin", "sack_fill", "skill_points", "milestones_done", "affection",
		"affection_level", "sek_affection", "sek_affection_level", "loop", "pearls", "cat_snacks", "ult_gauge", "last_seen"],
	TYPE_DICTIONARY: ["levels", "crafts", "stats", "equipped", "dex"],
	TYPE_ARRAY: ["skills", "pads", "seen_comics", "events_seen", "gallery", "events_announced", "tips_seen", "orders", "achieved",
		"claimed", "goods", "owned_costumes", "cat_bond", "cat_chat"],
}

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH) and not FileAccess.file_exists(SAVE_PATH + ".bak"):
		return
	var text := FileAccess.get_file_as_string(SAVE_PATH) if FileAccess.file_exists(SAVE_PATH) else ""
	if not _good_save(text) and FileAccess.file_exists(SAVE_PATH + ".bak"):
		var old := FileAccess.get_file_as_string(SAVE_PATH + ".bak")
		if _good_save(old):
			text = old      # 깨진 저장 대신 직전 저장으로
			print("[save] 저장 파일이 깨져서 직전 저장으로 이어감")
	if text == "":
		return
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return
	if not data.has("sacks"):
		return   # 경제 개편 전 세이브는 새로 시작
	money = float(data.get("money", 0.0))
	total_sales = float(data.get("total_sales", 0.0))
	stage = clampi(int(data.get("stage", 1)), 1, MAX_STAGE)
	var lv: Dictionary = data.get("levels", {})
	for k in UPGRADES:
		levels[k] = clampi(int(lv.get(k, 0)), 0, int(UPGRADES[k]["max"]))   # 밸런스 바뀌어 최대 레벨이 줄었을 때
	if not lv.has("vacuum") and (int(data.get("stage", 1)) >= 2 or int(data.get("loop", 1)) > 1 or int(lv.get("radius", 0)) > 0):
		levels["vacuum"] = 1     # 예전 세이브(청소기로 하던 사람)는 청소기를 가진 걸로
	skills = data.get("skills", [])
	skill_points = int(data.get("skill_points", 0))
	milestones_done = int(data.get("milestones_done", 0))
	bin = float(data.get("bin", 0.0))
	sack_fill = float(data.get("sack_fill", 0.0))
	sacks = int(data.get("sacks", 0))
	glass = float(data.get("glass", 0.0))
	if glass > 0.0:      # 유리는 없앰 (12/14) — 남은 유리는 돈으로 바꿔 줌
		money += floorf(glass) * glass_price()
		glass = 0.0
	var ps: Array = data.get("pads", data.get("kilns", []))
	for k in mini(ps.size(), PADS):
		var d: Dictionary = ps[k]
		var type: String = d.get("type", "kiln" if d.get("owned", false) else "")   # 예전 세이브: owned → 가마솥
		pads[k] = {"type": type, "queue": int(d.get("queue", 0)), "slots": d.get("slots", []),
			"craft": d.get("craft", []), "ct": float(d.get("ct", 0.0)), "last": String(d.get("last", ""))}
	var cr: Dictionary = data.get("crafts", {})
	for c in CRAFTS:
		crafts[c] = int(cr.get(c, 0))
		if CRAFTS[c]["kind"] == "sale" and crafts[c] > 0:     # 판매용 공예품은 없앰 — 돈으로
			money += crafts[c] * craft_value(c)
			crafts[c] = 0
	affection = float(data.get("affection", 0.0))
	affection_level = int(data.get("affection_level", 0))
	sek_affection = float(data.get("sek_affection", 0.0))
	sek_affection_level = int(data.get("sek_affection_level", 0))
	seen_comics = data.get("seen_comics", [])
	events_seen = data.get("events_seen", [])
	gallery = data.get("gallery", [])
	for gid in seen_comics + events_seen:      # 갤러리가 생기기 전 세이브
		if Comics.has_comic(String(gid)) and not gallery.has(gid):
			gallery.append(gid)
	events_announced = data.get("events_announced", [])
	tips_seen = data.get("tips_seen", [])
	orders = data.get("orders", [])
	game_cleared = bool(data.get("game_cleared", false))
	resting = bool(data.get("resting", false))
	loop = int(data.get("loop", 1))
	research_sp_given = bool(data.get("research_sp_given", has_building("research")))
	shovel_unlocked = true     # 12/15: 삽으로 시작
	drill_unlocked = bool(data.get("drill_unlocked", stage >= 3 or loop > 1))
	stats = data.get("stats", {})
	for s in range(stage + 1, MAX_STAGE + 1):     # 예전에 '처음부터'를 누른 세이브에 남은 표시 (아직 안 간 산인데 보상을 받은 것으로 됨)
		stats.erase("needle_paid_%d_%d" % [s, loop])
	achieved = data.get("achieved", [])
	claimed = data.get("claimed", [])
	pearls = int(data.get("pearls", 0))
	deal_key = String(data.get("deal_key", ""))
	goods = data.get("goods", [])
	if not data.has("goods") and drill_unlocked:
		stats["drill_card"] = 1
	if not data.has("goods") and stage >= 2:      # 예전 세이브: 이미 열려 있던 건물은 설계도를 가진 걸로
		for g in GOODS:
			if String(g["id"]).begins_with("bp_") and stage >= int(g["stage"]):
				goods.append(g["id"])
	var tn = data.get("topics", {})
	for k in topics:
		topics[k] = clampi(int(tn.get(k, 2)), 0, TOPIC_MAX) if typeof(tn) == TYPE_DICTIONARY else 2
	var cb = data.get("cat_bond", [])
	var cc = data.get("cat_chat", [])
	for i in 5:
		cat_bond[i] = int(cb[i]) if typeof(cb) == TYPE_ARRAY and cb.size() > i else 0
		cat_chat[i] = int(cc[i]) if typeof(cc) == TYPE_ARRAY and cc.size() > i else 1
	cat_snacks = int(data.get("cat_snacks", 0))
	auto_sell = bool(data.get("auto_sell", false))
	var loaded_owned: Array = data.get("owned_costumes", [])
	owned_costumes = ["hero_default", "sek_default", "cat_default"]
	for c in loaded_owned:
		var nc: String = OLD_COSTUMES.get(c, c)
		if COSTUMES.has(nc) and not owned_costumes.has(nc):
			owned_costumes.append(nc)
	var eq: Dictionary = data.get("equipped", {})
	for t in DEFAULT_COSTUME:
		var c: String = OLD_COSTUMES.get(eq.get(t, ""), eq.get(t, ""))
		equipped[t] = c if COSTUMES.has(c) and owned_costumes.has(c) else DEFAULT_COSTUME[t]
	equipped_ult = String(data.get("equipped_ult", ""))
	if equipped_ult != "" and not skills.has(equipped_ult):
		equipped_ult = ""
	ult_gauge = clampf(float(data.get("ult_gauge", 0.0)), 0.0, 1.0)
	last_seen = float(data.get("last_seen", 0.0))
	dex = data.get("dex", {})
	var bl = data.get("bless", [])      # 축복을 받은 채 새로고침하면 남은 시간이 사라지던 것 (자동 작업 116)
	if typeof(bl) == TYPE_ARRAY and bl.size() == 3 and String(bl[0]) in ["nefer", "sekhmet"]:
		blessing = String(bl[0])
		blessing_power = clampf(float(bl[1]), 0.0, 1.0)
		blessing_until = _now() + clampf(float(bl[2]), 0.0, BLESS_TIME)
	mach_pref = "sack" if String(data.get("mach_pref", "")) == "sack" else "money"
	var cd := clampf(float(data.get("sparkle_cd", 90.0)), 0.0, 300.0)      # 자리 비운 동안도 셈. 오래 비웠으면 예전처럼 90초 안에
	sparkle_cd = maxf(minf(cd, 90.0), cd - maxf(0.0, Time.get_unix_time_from_system() - last_seen))


## '처음부터' 뒤로 이번 판에서 센 양 (모래·포대)
func run_stat(k: String) -> float:
	return stat(k) - stat("q_from_" + k)


var _said := {}      # 묶음마다 최근에 한 말

## 여러 말 가운데 하나를 고르되, 같은 묶음에서 최근에 한 말(keep마디)은 뺌 — 방금 한 말을 또 하던 것 (자동 작업 135·136)
func fresh_pick(arr: Array, who: String, keep := 5) -> Variant:
	var past: Array = _said.get(who, [])
	var left := arr.filter(func(e): return not past.has(e))
	var e = (left if not left.is_empty() else arr).pick_random()
	past.append(e)
	while past.size() > mini(keep, arr.size() - 1):
		past.pop_front()
	_said[who] = past
	return e


func reset_all() -> void:
	money = 0.0
	total_sales = 0.0
	stage = 1
	for k in UPGRADES:
		levels[k] = 0
	skills = []
	skill_points = 0
	milestones_done = 0
	research_sp_given = false
	shovel_unlocked = true
	drill_unlocked = false
	haggle_until = 0.0
	haggle_ready_at = 0.0
	blessing = ""
	mach_pref = "money"
	sparkle_cd = 90.0
	unpaid = Callable()      # 지난 판의 기계에 남은 동전이 새 판에 더해지지 않게
	bin = 0.0
	sack_fill = 0.0
	sacks = 0
	glass = 0.0
	_init_pads()
	for c in CRAFTS:
		crafts[c] = 0
	affection = 0.0
	affection_level = 0
	sek_affection = 0.0
	sek_affection_level = 0
	topics = {"nefer": 2, "sekhmet": 2}
	cat_bond = [0, 0, 0, 0, 0]
	cat_chat = [1, 1, 1, 1, 1]
	cat_snacks = 0
	deal_key = ""
	goods = []
	seen_comics = []
	game_cleared = false
	resting = false
	loop = 1
	equipped_ult = ""
	ult_gauge = 0.0
	ult_active = ""
	ult_left = 0.0
	# 업적·진주·복장은 처음부터 해도 유지
	# 단, 미우의 부탁 진행(q_*)과 부탁이 세는 횟수는 판마다 새로 — 남아 있으면 처음부터 해도 부탁이 다 끝난 걸로 쳐서 제단 문이 바로 열림 (12/16)
	for k in stats.keys():
		# needle_paid_*: '이 산의 보상은 받았음' 표시 — 남아 있으면 새로고침할 때 1단계를 건너뛰고, 다시 깬 산의 보상도 0이 됨 (자동 작업 68)
		if String(k).begins_with("q_") or String(k).begins_with("needle_paid_") \
				or k in ["talks", "crafts", "bricks", "ults", "vacuum_card", "drill_card", "stage_start", "stage_start_for"]:
			stats.erase(k)
	# 업적용 누적 숫자는 그대로 두고, 이번 판에서 센 양을 알 수 있게 시작값을 적어 둠 (첫 안내가 '포대 팔기'부터 시작하던 것)
	for k in ["sand", "sacks"]:
		stats["q_from_" + k] = stat(k)
	stats["loop_start"] = stat("playtime")     # 엔딩의 '걸린 시간'이 지난 판까지 더해지지 않게
	events_announced = []
	save_game()
	money_changed.emit(money)
	upgrades_changed.emit()
	skills_changed.emit()
	ult_changed.emit()


# ── 유틸 ───────────────────────────────────────────────────
## 개수용: 세 자리마다 쉼표 (12,400)
static func comma(v: float) -> String:
	var s := str(int(floor(absf(v))))
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ",")
		i -= 3
	return ("-" if v < 0.0 else "") + s


static func fmt(v: float) -> String:
	var units := ["", "K", "M", "B", "T", "aa", "ab", "ac", "ad"]
	var i := 0
	while absf(v) >= 1000.0 and i < units.size() - 1:
		v /= 1000.0
		i += 1
	if i > 0 and absf(v) >= 999.995 and i < units.size() - 1:      # 반올림하면 '1000.00K'가 되는 값은 다음 단위로 (1.00M)
		v /= 1000.0
		i += 1
	if i == 0:
		if absf(v) < 10.0 and v != floor(v):
			return "%.1f" % v
		return str(int(floor(v)))
	if notation == "sci":
		var e := i * 3
		while absf(v) >= 10.0:
			v /= 10.0
			e += 1
		if absf(v) >= 9.995:
			v /= 10.0
			e += 1
		return "%.2fe%d" % [v, e]
	return "%.2f%s" % [v, units[i]]
