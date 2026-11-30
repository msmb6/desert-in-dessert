extends Node
## 게임 전체 상태 (오토로드: GameState) — 3D 버전
## 재화, 스테이지, 업그레이드 레벨, 저장/불러오기, 밸런스 수치를 한곳에서 관리합니다.

signal sand_changed(value: float)
signal upgrades_changed

const SAVE_PATH := "user://save.json"
const MAX_STAGE := 5             # 마지막 스테이지 = 피라미드
const ROUNDS := 3                # 스테이지당 라운드 수 (네모 구역이 넓어지는 횟수)
const MAX_CATS := 5
const BRICK_START_STAGE := 2     # 이 스테이지부터 벽돌 등장

# ── 업그레이드 정의 ─────────────────────────────────────────
# base_cost * growth^레벨 = 다음 레벨 비용
const UPGRADES := {
	"radius":  {"name": "흡입구 크기", "desc": "한 번에 빨아들이는 범위 ↑", "base_cost": 15.0, "growth": 1.55, "max": 20},
	"power":   {"name": "흡입력",     "desc": "모래 한 칸당 재화 ↑",       "base_cost": 25.0, "growth": 1.60, "max": 60},
	"speed":   {"name": "흡입 속도",   "desc": "초당 흡입 횟수 ↑",          "base_cost": 40.0, "growth": 1.70, "max": 20},
	"drill":   {"name": "드릴",       "desc": "벽돌·피라미드 피해 ↑",       "base_cost": 60.0, "growth": 1.62, "max": 60},
	"partner": {"name": "파트너 훈련", "desc": "파트너 자동 흡입 속도·범위 ↑", "base_cost": 30.0, "growth": 1.60, "max": 30},
}
const UPGRADE_ORDER := ["radius", "power", "speed", "drill", "partner"]

var sand: float = 0.0
var total_sand: float = 0.0
var stage: int = 1
var round_num: int = 1
var levels: Dictionary = {}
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


# ── 재화 ───────────────────────────────────────────────────
func add_sand(amount: float) -> void:
	sand += amount
	total_sand += amount
	sand_changed.emit(sand)


func level(key: String) -> int:
	return int(levels.get(key, 0))


func upgrade_cost(key: String) -> float:
	var u: Dictionary = UPGRADES[key]
	return floor(u["base_cost"] * pow(u["growth"], level(key)))


func is_maxed(key: String) -> bool:
	return level(key) >= int(UPGRADES[key]["max"])


func can_buy(key: String) -> bool:
	return not is_maxed(key) and sand >= upgrade_cost(key)


func buy(key: String) -> bool:
	if not can_buy(key):
		return false
	sand -= upgrade_cost(key)
	levels[key] = level(key) + 1
	sand_changed.emit(sand)
	upgrades_changed.emit()
	save_game()
	return true


# ── 밸런스 수치 (여기만 고치면 난이도 조절) ─────────────────────
func suction_radius() -> float:
	return 0.9 + 0.17 * level("radius")   # 월드 단위(m)

func suction_interval() -> float:
	return 1.0 / (6.0 + 1.5 * level("speed"))

func stage_value_mult(s: int = stage) -> float:
	return pow(2.4, s - 1)

func sand_per_cell() -> float:
	return (1.0 + 0.6 * level("power")) * stage_value_mult()

func drill_damage() -> float:
	return 1.0 + 1.5 * level("drill")

func brick_hp(s: int = stage) -> float:
	return 4.0 * pow(2.6, s - BRICK_START_STAGE)

func pyramid_block_hp() -> float:
	return brick_hp(MAX_STAGE) * 0.6   # 피라미드 한 층(한 칸)당 체력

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

func needle_bonus() -> float:
	return 150.0 * sand_per_cell()


# ── 저장/불러오기 ───────────────────────────────────────────
func save_game() -> void:
	var data := {
		"sand": sand,
		"total_sand": total_sand,
		"stage": stage,
		"round": round_num,
		"levels": levels,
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
	sand = float(data.get("sand", 0.0))
	total_sand = float(data.get("total_sand", 0.0))
	stage = clampi(int(data.get("stage", 1)), 1, MAX_STAGE)
	round_num = clampi(int(data.get("round", 1)), 1, ROUNDS)
	var lv: Dictionary = data.get("levels", {})
	for k in UPGRADES:
		levels[k] = int(lv.get(k, 0))
	seen_comics = data.get("seen_comics", [])
	game_cleared = bool(data.get("game_cleared", false))


func reset_all() -> void:
	sand = 0.0
	total_sand = 0.0
	stage = 1
	round_num = 1
	for k in UPGRADES:
		levels[k] = 0
	seen_comics = []
	game_cleared = false
	save_game()
	sand_changed.emit(sand)
	upgrades_changed.emit()


# ── 유틸 ───────────────────────────────────────────────────
static func fmt(v: float) -> String:
	var units := ["", "K", "M", "B", "T", "aa", "ab", "ac", "ad"]
	var i := 0
	while absf(v) >= 1000.0 and i < units.size() - 1:
		v /= 1000.0
		i += 1
	if i == 0:
		return str(int(floor(v)))
	return "%.2f%s" % [v, units[i]]
