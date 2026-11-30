extends Node
## 게임 전체 상태 (오토로드: GameState) — 3D 버전
##
## ▶ 경제 흐름
##   흡입한 모래 → 모래 통(용량 제한) → 비우기 → 판매(돈)  /  유리 가마가 있으면 → 유리 → 더 비싸게 판매
##   돈 = 숫자 업그레이드(레벨),  스킬 포인트 = 기능 해금(스킬트리)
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
# show: "always" / "stage2" (벽돌 등장 후) / "kiln" (유리 가마 해금 후)
const UPGRADES := {
	"radius":      {"name": "흡입구 크기", "desc": "한 번에 빨아들이는 범위 ↑", "base_cost": 15.0, "growth": 1.50, "max": 20, "show": "always"},
	"speed":       {"name": "흡입 속도",   "desc": "초당 흡입 횟수 ↑",          "base_cost": 30.0, "growth": 1.60, "max": 20, "show": "always"},
	"bin":         {"name": "모래 통 용량", "desc": "통에 담을 수 있는 모래 ↑",  "base_cost": 20.0, "growth": 1.55, "max": 30, "show": "always"},
	"pour":        {"name": "붓기 속도",   "desc": "통을 비우는 속도 ↑",         "base_cost": 25.0, "growth": 1.50, "max": 20, "show": "always"},
	"price":       {"name": "모래 가격",   "desc": "모래 판매 가격 ↑",           "base_cost": 40.0, "growth": 1.65, "max": 50, "show": "always"},
	"partner":     {"name": "파트너 훈련", "desc": "고양이 흡입 속도·범위 ↑",    "base_cost": 50.0, "growth": 1.60, "max": 30, "show": "always"},
	"drill":       {"name": "드릴",       "desc": "벽돌·피라미드 피해 ↑",       "base_cost": 60.0, "growth": 1.62, "max": 60, "show": "stage2"},
	"kiln_speed":  {"name": "가마 속도",   "desc": "유리가 되는 시간 ↓",         "base_cost": 80.0, "growth": 1.60, "max": 30, "show": "kiln"},
	"kiln_amount": {"name": "가마 용량",   "desc": "한 번에 굽는 모래 양 ↑",     "base_cost": 100.0, "growth": 1.60, "max": 30, "show": "kiln"},
	"glass_price": {"name": "유리 가격",   "desc": "유리 판매 가격 ↑",           "base_cost": 150.0, "growth": 1.70, "max": 40, "show": "kiln"},
}
const UPGRADE_ORDER := ["radius", "speed", "bin", "pour", "price", "partner", "drill", "kiln_speed", "kiln_amount", "glass_price"]

# ── 스킬트리 (스킬 포인트) ─────────────────────────────────────
# branch: 줄기(열), kind: neutral(기능 해금) / direct(직접 플레이형, 손) / idle(방치형, 시계)
# row: 줄기 안에서 위→아래 순서
const SKILLS := {
	"compress":   {"name": "통 압축",        "desc": "모래 통 용량 ×2",                                       "cost": 1, "req": [],           "branch": 0, "kind": "neutral", "row": 0},
	"pour_bonus": {"name": "손맛 비우기",     "desc": "직접 비운 모래는 판매가 ×1.3",                           "cost": 2, "req": ["compress"], "branch": 0, "kind": "direct",  "row": 1},
	"auto_pour":  {"name": "자동 배출",       "desc": "통이 가득 차면 알아서 천천히 비움 (속도 절반)",               "cost": 2, "req": ["compress"], "branch": 0, "kind": "idle",    "row": 1},
	"kiln":       {"name": "유리 가마",       "desc": "비운 모래를 가마에 넣어 유리로 구움 (모래보다 비싸게 팔림)", "cost": 1, "req": [],           "branch": 1, "kind": "neutral", "row": 0},
	"bellows":    {"name": "풀무",           "desc": "F키/풀무 버튼으로 온도 조절. 적정 온도면 굽는 속도 ×2",     "cost": 2, "req": ["kiln"],     "branch": 1, "kind": "direct",  "row": 1},
	"kiln_slot":  {"name": "가마 칸 추가",    "desc": "가마가 동시에 2칸을 구움",                                "cost": 2, "req": ["kiln"],     "branch": 1, "kind": "idle",    "row": 1},
}
const BRANCH_NAMES := ["수집", "가공"]
const SALES_MILESTONES := [100.0, 1000.0, 10000.0, 100000.0, 1000000.0]   # 누적 판매액 → 스킬 포인트 +1
const NEEDLE_SKILL_POINTS := 2

var money: float = 0.0
var total_sales: float = 0.0
var stage: int = 1
var levels: Dictionary = {}
var skills: Array = []
var skill_points: int = 0
var milestones_done: int = 0
var bin: float = 0.0               # 모래 통에 든 양
var kiln_buffer: float = 0.0       # 가마에 넣으려고 대기 중인 모래
var seen_comics: Array = []
var game_cleared: bool = false


func _ready() -> void:
	for k in UPGRADES:
		levels[k] = 0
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
		"kiln": return has_skill("kiln")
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

func kiln_slots() -> int:
	return 2 if has_skill("kiln_slot") else 1

func kiln_batch() -> float:          # 한 칸이 한 번에 굽는 모래 양
	return floor(50.0 * (1.0 + 0.5 * level("kiln_amount")))

func kiln_time() -> float:           # 한 번 굽는 데 걸리는 시간(초)
	return 6.0 / (1.0 + 0.3 * level("kiln_speed"))

func kiln_buffer_cap() -> float:     # 가마 앞에 쌓아둘 수 있는 모래. 넘치면 그냥 모래로 판매
	return kiln_batch() * kiln_slots() * 3.0

func glass_value(sand_amount: float) -> float:
	return sand_amount * sand_price() * 1.7 * (1.0 + 0.2 * level("glass_price"))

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
		"kiln_buffer": kiln_buffer,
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
	if not data.has("money"):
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
	kiln_buffer = float(data.get("kiln_buffer", 0.0))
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
	kiln_buffer = 0.0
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
