extends Node
## 게임 전체 상태 (오토로드: GameState) — 3D 버전
##
## ▶ 경제 흐름 (작업장 물건을 눌러서 진행)
##   흡입한 모래 → 모래 통(용량 제한) → [포대] 통을 비워 봉투에 담기 → 봉투 5개 = 묶음 1개
##     → [상인 수레] 묶음째 팔기
##     → [유리 용해로] 묶음을 재고로 채워 넣으면 도가니에서 녹아 유리 → [상인 수레] 유리 팔기 (더 비쌈)
##     → [공방] 유리로 공예품 만들기 → 판매용은 [상인 수레]에서, 선물용은 디저트 모드에서 캐릭터에게
##
## ▶ 건설 (스테이지별 해금)
##   기본 설치: 포대, 상인 수레, 작업대
##   건설 부지에서 재료(모래·묶음·유리)를 내고 건설: 연구 책상(1스테이지) / 유리 용해로(2) / 공방(3)
##   디저트 모드(2스테이지부터): 캐릭터와 대화·선물 → 호감도 레벨업마다 스킬 포인트
##
## 밸런스 수치는 아래 "밸런스" 구역에 모여 있습니다.

signal money_changed(value: float)
signal upgrades_changed
signal skills_changed
signal skill_point_gained(amount: int)
signal sold(amount: float, kind: String)

const SAVE_PATH := "user://save.json"
const MAX_STAGE := 5             # 마지막 스테이지 = 피라미드
const BRICK_START_STAGE := 2     # 이 스테이지부터 벽돌 층 등장
const MAX_CATS := 5

# ── 업그레이드 (돈) ─────────────────────────────────────────
# base_cost * growth^레벨 = 다음 레벨 비용
# where: 어느 물건의 창에서 사는지 (workbench 작업대 / sack 포대 / merchant 상인 / kiln 유리 용해로 / craft 공방)
# show: "always" / "stage2" (벽돌 등장 후) / "kiln" (용해로 건설 후) / "craft" (공방 건설 후)
const UPGRADES := {
	"radius":      {"name": "흡입구 크기", "desc": "한 번에 빨아들이는 범위 ↑", "base_cost": 15.0, "growth": 1.50, "max": 20, "where": "workbench", "show": "always"},
	"speed":       {"name": "흡입 속도",   "desc": "초당 흡입 횟수 ↑",          "base_cost": 30.0, "growth": 1.60, "max": 20, "where": "workbench", "show": "always"},
	"bin":         {"name": "모래 통 용량", "desc": "통에 담을 수 있는 모래 ↑",  "base_cost": 20.0, "growth": 1.55, "max": 30, "where": "sack", "show": "always"},
	"partner":     {"name": "파트너 훈련", "desc": "고양이 흡입 속도·범위 ↑",    "base_cost": 50.0, "growth": 1.60, "max": 30, "where": "workbench", "show": "always"},
	"drill":       {"name": "드릴",       "desc": "벽돌·피라미드 피해 ↑",       "base_cost": 60.0, "growth": 1.62, "max": 60, "where": "workbench", "show": "stage2"},
	"pour":        {"name": "붓기 속도",   "desc": "통을 봉투에 비우는 속도 ↑",   "base_cost": 25.0, "growth": 1.50, "max": 20, "where": "sack", "show": "always"},
	"sack":        {"name": "큰 봉투",     "desc": "봉투(묶음)에 담기는 모래 ↑",   "base_cost": 35.0, "growth": 1.55, "max": 30, "where": "sack", "show": "always"},
	"price":       {"name": "흥정",       "desc": "모래 묶음 판매 가격 ↑",       "base_cost": 40.0, "growth": 1.65, "max": 50, "where": "merchant", "show": "always"},
	"glass_price": {"name": "유리 감정",   "desc": "유리 판매 가격 ↑",           "base_cost": 150.0, "growth": 1.70, "max": 40, "where": "merchant", "show": "kiln"},
	"kiln_speed":  {"name": "화력",       "desc": "도가니에서 유리가 녹는 시간 ↓",   "base_cost": 80.0, "growth": 1.60, "max": 30, "where": "kiln", "show": "kiln"},
	"craft_speed": {"name": "손재주",     "desc": "공예품 만드는 시간 ↓",        "base_cost": 200.0, "growth": 1.60, "max": 30, "where": "craft", "show": "craft"},
	"craft_price": {"name": "공예품 감정", "desc": "판매용 공예품 가격 ↑",         "base_cost": 300.0, "growth": 1.70, "max": 40, "where": "merchant", "show": "craft"},
}
const UPGRADE_ORDER := ["radius", "speed", "bin", "partner", "drill", "pour", "sack", "price", "glass_price", "craft_price", "kiln_speed", "craft_speed"]

# ── 건설 ─────────────────────────────────────────────────
# 건설 부지에 짓는 건물. unlock = 해금 스테이지, costs = 몇 번째로 짓는지에 따른 재료
# 재료: sand(모래 통에 든 모래), bundle(묶음), glass(유리)
const PADS := 5                                   # 건설 부지 수
const BUILDINGS := {
	"research": {"name": "연구 책상", "desc": "스킬트리를 열 수 있어요. (K키)", "unlock": 1, "max": 1,
		"costs": [{"sand": 300, "bundle": 2}]},
	"kiln": {"name": "유리 용해로", "desc": "모래 묶음을 도가니에 녹여 유리를 만들어요. 모래(규사)는 그냥으론 잘 안 녹아서 높은 열이 필요해요.", "unlock": 2, "max": 3,
		"costs": [{"sand": 400, "bundle": 4}, {"sand": 1500, "bundle": 12}, {"bundle": 40, "glass": 60}]},
	"craft": {"name": "공방", "desc": "유리로 공예품을 만들어요. 판매용은 상인에게, 선물용은 디저트 모드에서.", "unlock": 3, "max": 2,
		"costs": [{"bundle": 8, "glass": 15}, {"bundle": 30, "glass": 120}]},
}
const BUILD_ORDER := ["research", "kiln", "craft"]
const MATERIAL_NAMES := {"sand": "모래", "bundle": "묶음", "glass": "유리"}
const BAGS_PER_BUNDLE := 5        # 봉투 5개 = 묶음 1개
const KILN_STOCK := 10            # 용해로에 채워둘 수 있는 묶음 재고

# ── 공예품 ────────────────────────────────────────────────
# kind: sale(상인 수레에서 판매) / gift(디저트 모드에서 선물)
# value: 판매가 = 유리 가치 × value,  affection: 선물했을 때 오르는 호감도
const CRAFTS := {
	"bead":    {"name": "유리구슬",     "kind": "sale", "glass": 2, "time": 4.0,  "value": 1.5},
	"bottle":  {"name": "유리병",       "kind": "sale", "glass": 5, "time": 8.0,  "value": 1.8},
	"flower":  {"name": "유리 꽃",      "kind": "gift", "glass": 3, "time": 6.0,  "affection": 5},
	"perfume": {"name": "향수병",       "kind": "gift", "glass": 6, "time": 10.0, "affection": 12},
	"amulet":  {"name": "푸른 부적",    "kind": "gift", "glass": 12, "time": 16.0, "affection": 30},
}
const CRAFT_ORDER := ["bead", "bottle", "flower", "perfume", "amulet"]

# ── 디저트 모드 / 호감도 ─────────────────────────────────────
const DESSERT_UNLOCK_STAGE := 2
const AFFECTION_LEVELS := [0, 10, 30, 60, 100, 160, 240, 340]   # 이 값을 넘을 때마다 레벨업 (+스킬 포인트 1)
const TALK_COOLDOWN := 45.0                                     # 대화로 호감도를 얻는 간격(초)

# ── 스킬트리 (스킬 포인트) ─────────────────────────────────────
# branch: 줄기(열), kind: neutral(기능 해금) / direct(직접 플레이형, 손) / idle(방치형, 시계)
const SKILLS := {
	"compress":  {"name": "통 압축",     "desc": "모래 통 용량 ×2",                                     "cost": 1, "req": [],           "branch": 0, "kind": "neutral"},
	"press_pack":{"name": "꾹꾹 담기",    "desc": "직접 비울 때 봉투에 1.3배로 눌러 담김",                  "cost": 2, "req": ["compress"], "branch": 0, "kind": "direct"},
	"auto_pour": {"name": "자동 배출",    "desc": "통이 가득 차면 알아서 봉투에 천천히 비움 (속도 절반)",    "cost": 2, "req": ["compress"], "branch": 0, "kind": "idle"},
	"big_kiln":  {"name": "도가니 추가",  "desc": "용해로 하나가 묶음 2개를 동시에 녹임",                    "cost": 1, "req": [],           "branch": 1, "kind": "neutral"},
	"bellows":   {"name": "풀무",        "desc": "용해로 창의 풀무(F키)로 온도 조절. 적정 온도면 녹는 속도 ×2", "cost": 2, "req": ["big_kiln"], "branch": 1, "kind": "direct"},
	"auto_feed": {"name": "자동 투입",    "desc": "용해로 재고가 비면 포대에서 알아서 묶음을 채움",      "cost": 2, "req": ["big_kiln"], "branch": 1, "kind": "idle"},
}
const BRANCH_NAMES := ["수집", "가공"]
const SALES_MILESTONES := [100.0, 1000.0, 10000.0, 100000.0, 1000000.0]   # 누적 판매액 → 스킬 포인트 +1
const NEEDLE_SKILL_POINTS := 2
const SAND_PER_GLASS := 10.0

var money: float = 0.0
var total_sales: float = 0.0
var stage: int = 1
var levels: Dictionary = {}
var skills: Array = []
var skill_points: int = 0
var milestones_done: int = 0
var bin: float = 0.0               # 모래 통에 든 양
var sack_fill: float = 0.0         # 지금 채우는 중인 묶음(봉투 5개)에 든 모래
var sacks: int = 0                 # 완성된 묶음 수
var glass: float = 0.0             # 유리 개수
var pads: Array = []               # 설치 공간별: {"type": ""/"kiln"/"craft", "queue": 대기 포대, "slots": [굽기 진행도], "craft": [만들 공예품 id...], "ct": 진행도}
var crafts: Dictionary = {}        # 공예품 id -> 개수
var affection: float = 0.0
var affection_level: int = 0
var last_talk: float = -9999.0     # 마지막으로 대화로 호감도를 얻은 시각 (초, 게임 시작 기준 아님: Time 기준)
var seen_comics: Array = []
var game_cleared: bool = false


func _ready() -> void:
	for k in UPGRADES:
		levels[k] = 0
	_init_pads()
	for c in CRAFTS:
		crafts[c] = 0
	load_game()
	var t := Timer.new()
	t.wait_time = 10.0
	t.autostart = true
	t.timeout.connect(save_game)
	add_child(t)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


# ── 돈 / 판매 ───────────────────────────────────────────────
func add_money(amount: float) -> void:
	money += amount
	money_changed.emit(money)


## 판매: 돈이 들어오고 누적 판매액 마일스톤을 넘으면 스킬 포인트
func add_sales(amount: float, kind: String) -> void:
	if amount <= 0.0:
		return
	total_sales += amount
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
	return stage >= int(BUILDINGS[type]["unlock"]) or game_cleared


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
	upgrades_changed.emit()
	skills_changed.emit()
	save_game()
	return true


func dessert_unlocked() -> bool:
	return stage >= DESSERT_UNLOCK_STAGE or game_cleared


func craft_value(id: String) -> float:
	var c: Dictionary = CRAFTS[id]
	return int(c["glass"]) * glass_price() * float(c.get("value", 1.0)) * (1.0 + 0.2 * level("craft_price"))


func craft_time(id: String) -> float:
	return float(CRAFTS[id]["time"]) / (1.0 + 0.3 * level("craft_speed"))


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
func add_affection(amount: float) -> int:
	affection += amount
	var ups := 0
	while affection_level + 1 < AFFECTION_LEVELS.size() and affection >= AFFECTION_LEVELS[affection_level + 1]:
		affection_level += 1
		ups += 1
		give_skill_points(1)
	save_game()
	return ups


func sell_sacks(n: int) -> void:
	n = mini(n, sacks)
	if n <= 0:
		return
	sacks -= n
	add_sales(n * sack_value(), "sand")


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
	return level(key) >= int(UPGRADES[key]["max"])


func can_buy(key: String) -> bool:
	return not is_maxed(key) and money >= upgrade_cost(key)


func upgrade_visible(key: String) -> bool:
	match String(UPGRADES[key]["show"]):
		"stage2": return stage >= BRICK_START_STAGE
		"kiln": return kiln_count() > 0
		"craft": return building_count("craft") > 0
	return true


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
	for r in SKILLS[id]["req"]:
		if not has_skill(r):
			return false
	return true


func can_buy_skill(id: String) -> bool:
	return not has_skill(id) and skill_unlocked(id) and skill_points >= int(SKILLS[id]["cost"])


func buy_skill(id: String) -> bool:
	if not can_buy_skill(id):
		return false
	skill_points -= int(SKILLS[id]["cost"])
	skills.append(id)
	skills_changed.emit()
	upgrades_changed.emit()
	save_game()
	return true


# ── 밸런스 (여기만 고치면 난이도 조절) ──────────────────────────
func suction_radius() -> float:
	return 0.9 + 0.17 * level("radius")   # 월드 단위(m)

func suction_interval() -> float:
	return 1.0 / (6.0 + 1.5 * level("speed"))

func stage_value_mult(s: int = stage) -> float:
	return pow(2.4, s - 1)

func bin_capacity() -> float:
	return floor(500.0 * pow(1.4, level("bin")) * (2.0 if has_skill("compress") else 1.0))

func pour_rate() -> float:           # 통이 비었을 때 초당 붓는 양. 가득 찰수록 무거워서 느려짐
	return 150.0 * (1.0 + 0.35 * level("pour"))

func sand_price() -> float:          # 모래 1 단위 가격
	return 0.1 * stage_value_mult() * (1.0 + 0.25 * level("price"))

func drill_damage() -> float:
	return 1.0 + 1.5 * level("drill")

func brick_hp(s: int = stage) -> float:
	return 4.0 * pow(2.6, s - BRICK_START_STAGE)

func pyramid_block_hp() -> float:
	return brick_hp(MAX_STAGE) * 0.6

func partner_interval() -> float:
	return 1.0 / (1.5 + 0.8 * level("partner"))

func partner_radius() -> float:
	return 0.65 + 0.06 * level("partner")

func partner_speed() -> float:
	return 2.2 + 0.2 * level("partner")

func partner_damage() -> float:
	return drill_damage() * 0.5

func cat_count() -> int:
	return clampi(stage, 1, MAX_CATS)   # 스테이지를 깰 때마다 한 마리씩 늘어남

func bag_size() -> float:            # 봉투 하나에 담기는 모래
	return floor(50.0 * (1.0 + 0.5 * level("sack")))

func sack_size() -> float:           # 묶음 하나 = 봉투 5개 분량의 모래
	return bag_size() * BAGS_PER_BUNDLE

func sack_value() -> float:          # 모래 묶음 하나 판매가
	return sack_size() * sand_price()

func kiln_slots() -> int:            # 용해로 하나가 동시에 녹이는 묶음 수 (도가니 수)
	return 2 if has_skill("big_kiln") else 1

func kiln_time() -> float:           # 묶음 하나가 유리가 되는 시간(초)
	return 8.0 / (1.0 + 0.3 * level("kiln_speed"))

func glass_per_sack() -> float:
	return sack_size() / SAND_PER_GLASS

func glass_price() -> float:         # 유리 하나 판매가 (같은 양의 모래보다 1.7배)
	return SAND_PER_GLASS * sand_price() * 1.7 * (1.0 + 0.2 * level("glass_price"))

func needle_bonus() -> float:
	return 400.0 * sand_price()


# ── 저장/불러오기 ───────────────────────────────────────────
func save_game() -> void:
	var data := {
		"money": money,
		"total_sales": total_sales,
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
		"seen_comics": seen_comics,
		"game_cleared": game_cleared,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	if not data.has("sacks"):
		return   # 경제 개편 전 세이브는 새로 시작
	money = float(data.get("money", 0.0))
	total_sales = float(data.get("total_sales", 0.0))
	stage = clampi(int(data.get("stage", 1)), 1, MAX_STAGE)
	var lv: Dictionary = data.get("levels", {})
	for k in UPGRADES:
		levels[k] = int(lv.get(k, 0))
	skills = data.get("skills", [])
	skill_points = int(data.get("skill_points", 0))
	milestones_done = int(data.get("milestones_done", 0))
	bin = float(data.get("bin", 0.0))
	sack_fill = float(data.get("sack_fill", 0.0))
	sacks = int(data.get("sacks", 0))
	glass = float(data.get("glass", 0.0))
	var ps: Array = data.get("pads", data.get("kilns", []))
	for k in mini(ps.size(), PADS):
		var d: Dictionary = ps[k]
		var type: String = d.get("type", "kiln" if d.get("owned", false) else "")   # 예전 세이브: owned → 가마솥
		pads[k] = {"type": type, "queue": int(d.get("queue", 0)), "slots": d.get("slots", []),
			"craft": d.get("craft", []), "ct": float(d.get("ct", 0.0))}
	var cr: Dictionary = data.get("crafts", {})
	for c in CRAFTS:
		crafts[c] = int(cr.get(c, 0))
	affection = float(data.get("affection", 0.0))
	affection_level = int(data.get("affection_level", 0))
	seen_comics = data.get("seen_comics", [])
	game_cleared = bool(data.get("game_cleared", false))


func reset_all() -> void:
	money = 0.0
	total_sales = 0.0
	stage = 1
	for k in UPGRADES:
		levels[k] = 0
	skills = []
	skill_points = 0
	milestones_done = 0
	bin = 0.0
	sack_fill = 0.0
	sacks = 0
	glass = 0.0
	_init_pads()
	for c in CRAFTS:
		crafts[c] = 0
	affection = 0.0
	affection_level = 0
	seen_comics = []
	game_cleared = false
	save_game()
	money_changed.emit(money)
	upgrades_changed.emit()
	skills_changed.emit()


# ── 유틸 ───────────────────────────────────────────────────
static func fmt(v: float) -> String:
	var units := ["", "K", "M", "B", "T", "aa", "ab", "ac", "ad"]
	var i := 0
	while absf(v) >= 1000.0 and i < units.size() - 1:
		v /= 1000.0
		i += 1
	if i == 0:
		if absf(v) < 10.0 and v != floor(v):
			return "%.1f" % v
		return str(int(floor(v)))
	return "%.2f%s" % [v, units[i]]
