extends Node
## 시험 플레이 기록 (주소에 ?playtest) — 12/23 학습(playtest-sound-1223.md). 보통 주소에선 아예 안 만들어짐
## 처음 하는 사람이 어디서 막히는지: 할 일 카드가 바뀐 시각, 첫 판매, 산 것·지은 것, 90초 진행 없음, 창을 보고 그냥 닫음, 1분마다 많이 난 소리.
## 서버가 없어서 user:// 에 쌓고, 일시정지 메뉴의 '시험 기록 복사'로 꺼냄.

const STUCK_SECS := 90.0     # 이만큼 아무 진행이 없으면 '막힘' (구매 간격 목표 1~2분, balance-1222)

var hud = null
var events: Array = []       # [초, 종류, 내용]
var t := 0.0                 # 실제로 켜 둔 시간(초)
var empties := 0             # 창을 보고 그냥 닫은 횟수
var _path := ""
var _card := ""
var _snap := {}              # 지난번에 본 상태
var _progress_t := 0.0
var _stuck := false
var _win := ""
var _win_t := 0.0
var _acted := false
var _poll := 0.0
var _save_t := 0.0
var _snd_t := 0.0
var _snd0 := {}
var _snd_total := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_path = GameState.file_path("user://playtest_log.json")
	if FileAccess.file_exists(_path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(_path))
		if typeof(d) == TYPE_DICTIONARY:
			events = d.get("events", [])
			t = float(d.get("t", 0.0))
			empties = int(d.get("empties", 0))
			_snd_total = d.get("sounds", {})
	_progress_t = t
	_snap = _state()
	_add("시작", "스테이지 %d" % GameState.stage)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:      # 탭을 숨기거나 닫을 때
		save_log()


func _add(kind: String, text: String) -> void:
	events.append([snappedf(t, 0.1), kind, text])
	if events.size() > 3000:
		events = events.slice(-2500)


func _state() -> Dictionary:
	return {"lv": GameState.levels.duplicate(), "skills": GameState.skills.size(), "goods": GameState.goods.size(), "sold": GameState.total_sales > 0.0,
		"pads": ",".join(GameState.pads.map(func(p): return String(p["type"]))), "stage": [GameState.stage, GameState.loop], "clear": GameState.ending_seen(),
		"gifts": GameState.stat("gifts"), "ev": GameState.events_seen.size()}


func _did(kind: String, text: String) -> void:
	if _stuck:
		_add("풀림", "%d초 만에 (%s)" % [int(t - _progress_t), text])
	_stuck = false
	_progress_t = t
	_acted = true
	_add(kind, text)


func _process(delta: float) -> void:
	var d := delta / maxf(0.01, Engine.time_scale)
	t += d
	_poll -= d
	if _poll > 0.0:
		return
	_poll = 0.5
	var s := _state()
	for k in s["lv"]:
		if s["lv"][k] > _snap["lv"].get(k, 0): _did("업그레이드", "%s Lv%d" % [GameState.UPGRADES[k]["name"], s["lv"][k]])
	if s["skills"] > _snap["skills"]: _did("스킬", String(GameState.SKILLS.get(GameState.skills[-1], {}).get("name", "")))
	if s["goods"] > _snap["goods"]: _did("상점", String(GameState.goods_item(GameState.goods[-1]).get("name", "")))
	if s["sold"] and not _snap["sold"]: _did("첫 판매", "")
	if s["pads"] != _snap["pads"]: _did("건설", s["pads"])
	if s["stage"] != _snap["stage"]: _did("산", "스테이지 %d · %d회차" % s["stage"])
	if s["clear"] and not _snap["clear"]: _did("엔딩", "")
	if s["gifts"] > _snap["gifts"]: _did("선물", "%d번째" % s["gifts"])
	if s["ev"] > _snap["ev"]: _did("이야기", String(GameState.events_seen[-1]))
	_snap = s
	if hud:
		# 숫자만 바뀐 건 같은 할 일로 봄
		var card := RegEx.create_from_string("[0-9.,KMB%/]+").sub(hud.guide_text.text, "#", true)
		if card != _card:
			_card = card
			_did("할 일", hud.guide_text.text)
		var w: String = "스킬트리" if hud.tree_open() else (String(hud.window_kind) if hud.window.visible else "")
		if w != _win:
			if _win != "" and not _acted and t - _win_t > 1.5:
				empties += 1
				_add("그냥 닫음", "%s 창을 %d초 봄" % [_win, int(t - _win_t)])
			_win = w
			_win_t = t
			_acted = false
	if not _stuck and t - _progress_t > STUCK_SECS:
		_stuck = true
		_add("막힘", "%d초째 진행 없음 · 할 일: %s" % [int(STUCK_SECS), hud.guide_text.text if hud else ""])
	_snd_t += 0.5
	if _snd_t >= 60.0:
		_snd_t = 0.0
		var top: Array = []
		for k in Sfx.counts:
			var n := int(Sfx.counts[k]) - int(_snd0.get(k, 0))
			if n > 0:
				top.append([n, k])
				_snd_total[k] = int(_snd_total.get(k, 0)) + n
		_snd0 = Sfx.counts.duplicate()
		_add("소리", _top(top, 5))
	_save_t += 0.5
	if _save_t >= 20.0:
		_save_t = 0.0
		save_log()


func _top(list: Array, n: int) -> String:
	list.sort()
	list.reverse()
	return "  ".join(list.slice(0, n).map(func(e): return "%s %d" % [e[1], e[0]]))


func save_log() -> void:
	var f := FileAccess.open(_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"t": t, "events": events, "sounds": _snd_total, "empties": empties}))


## 사람이 읽기 쉬운 글 (복사해서 Claude에게 붙여 넣기)
func report() -> String:
	save_log()
	var out := ["[desert-in-dessert 시험 기록] 켜 둔 시간 %d분 · 막힘 %d번 · 창 보고 그냥 닫음 %d번" % [int(t / 60.0), events.filter(func(e): return e[1] == "막힘").size(), empties]]
	out.append("많이 난 소리: " + _top(_snd_total.keys().map(func(k): return [int(_snd_total[k]), k]), 8))
	for e in events:
		out.append("%02d:%02d  %s  %s" % [int(e[0]) / 60, int(e[0]) % 60, e[1], e[2]])
	return "\n".join(out)
