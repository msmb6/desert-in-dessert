class_name SandMachine
extends Control
## 모래 판매 기계 (12/23 사용자): 모래 통을 누르면 깔때기 → 유리관 → 돈통이 하나로 이어진 세로로 긴 기계가 나타남.
## 깔때기의 모래가 줄어들며 흘러내리고, 아래에서 동전이 짤랑짤랑 떨어져 눕혀진 채 산처럼 쌓임.
## 떨어지는 동안만 중력으로 움직이고, 앉을 자리는 산 모양으로 미리 정해 차곡차곡 (물리 엔진 강체로 하면 많이 쌓였을 때 서로 부딪혀 튀었음)
## 값은 상점에서 포대로 파는 것과 똑같음(더 주지 않음). 건물·주문에 쓸 포대가 필요하면 '포대로'로 바꿔 담음.
## 그림: tools/make_machine.py (도트 1칸 = U픽셀)

signal payout_done(from: Vector2, coins: int)
signal handoff      # 다 부은 기계를 누른 채로 있음 → 그 누름을 그대로 파기로 넘김

const U := 4.0
const P := "res://assets/ui/machine/%s.png"
const ORG := Vector2(384, 48)    # 기계 그림 왼쪽 위
const CX := 640.0
const FUN_T := 76.0             # 깔때기 안쪽 위
const FUN_B := 196.0            # 깔때기 안쪽 아래
const TUBE_B := 316.0           # 유리관 끝 (동전이 나오는 구멍)
const FLOOR_Y := 580.0          # 돈통 바닥
const TANK_HW := 214.0          # 돈통 안쪽 절반 너비
const COIN := Vector2(56, 32)   # 눕힌 동전 그림 크기
const COIN_DELAY := 0.75        # 모래를 붓고 이만큼 지나야 첫 동전 (모래 → 돈 순서가 보이게)
const SAND := Color(0.9, 0.74, 0.48)
const SAND_D := Color(0.72, 0.54, 0.33)
const SAND_L := Color(1.0, 0.88, 0.63)

var economy: Node
var open_ := false
var mode := "money"             # money / sack
var _t := 0.0
var _show := 0.0                # 0 = 화면 밖, 1 = 다 나옴
var _coins: Array = []          # {v, sack, from, to, rot, r0, t, dur, paid, pos, a}
var _sparks: Array = []         # {pos, vel, life, col}
var _pops: Array = []           # {pos, text, life}
var _pend := 0.0                # 아직 동전이 안 된 돈
var _coin_val := 1.0
var _drop_cd := 0.0
var _wait := 0.0                # 첫 동전까지 남은 시간
var _gap := 0.1                 # 동전 사이 간격 (붓는 속도가 빠를수록 짧음)
var _queue: Array = []          # 떨어질 차례를 기다리는 동전 값
var _got := 0.0
var _got_sacks := 0
var _sacks_seen := 0
var _end_t := 0.0
var _boost := false
var _busy := true      # 아직 붓거나 떨어지는 중
var opened_ms := -9999
var auto := false               # 자동 배출: 작은 기계가 왼쪽 아래에 (산을 안 가리게)
var _hit := Control.new()
var _hop := 0.0                 # 깔때기에 찬 모래 (0~1)
var _flow := 0.0                # 관으로 흘러내리는 정도
var _combo := 0
var _clink_ms := 0             # 이 시각 전에는 동전 소리를 또 안 냄
var _shake := 0.0
var _pop := 0.0                 # 합계 글자가 톡 커짐
var _done := false              # 한 번에 통 하나 분량까지만 (계속 파서 다시 차도 끝냄)
var _tex := {}
var _btn_money := Button.new()
var _btn_sack := Button.new()
var _sum := Label.new()


var _dump_t := -9.0
var _bundle := 1        # 포대 그림 하나 = 포대 몇 개
var _sack_acc := 0      # 아직 그림이 안 된 포대
var _sack_cd := 0.0
var _plan := 0.0       # 처음 통 분량을 붓는 데 걸리는 시간
var _run_t := 0.0


var _btns := Control.new()      # '돈으로/포대로' 묶음
var avoid := Rect2()            # 이 자리는 비켜 감 (hud가 넣어 줌: 왼쪽 안내 카드)

func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	GameState.unpaid = unpaid
	for n in ["back", "front", "coin_flat", "sack_big"]:
		_tex[n] = load(P % n)
	var hit := _hit          # 기계를 누르고 있으면 더 빨리
	hit.position = Vector2(400, 48)
	hit.size = Vector2(480, 592)
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and not _busy:      # 다 부은 뒤 1.3초 동안은 산을 눌러도 기계가 받아서, 누른 채로 있어도 안 파였음 → 바로 닫고 파기로 (자동 작업 169)
				close()
				handoff.emit()
			else:
				_boost = e.pressed)
	add_child(hit)
	_btns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_btns)
	for e in [[_btn_money, "돈으로", "coin", "money", 0.0], [_btn_sack, "포대로", "sack", "sack", 50.0]]:
		var b: Button = e[0]
		b.text = e[1]
		b.icon = UISkin.icon(e[2])
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(0, e[4])
		b.size = Vector2(118, 44)
		b.pressed.connect(pick.bind(e[3]))
		_btns.add_child(b)
	_btn_money.tooltip_text = "부은 모래가 바로 돈이 돼요 (상점에서 파는 값과 같아요)"
	_btn_sack.tooltip_text = "건물·주문·용광로에 쓸 포대로 담아요"
	_sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sum.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UISkin.outline(_sum, 10)
	add_child(_sum)
	UISkin.pixel(_sum)
	_sum.size = Vector2(400, 44)
	_sum.position = Vector2(CX - 200, 578)
	_sum.pivot_offset = Vector2(200, 22)
	_sum.add_theme_font_size_override("font_size", 34)
	_sum.add_theme_color_override("font_color", Color(1.0, 0.9, 0.42))


# ── 쌓기: 진짜 물리 (12/23 사용자: "랜덤으로 하고 물리엔진을 넣으면?") ──
# 기계 전용 2D 물리 공간. 떨어지고 부딪히고 굴러서 매번 다르게 쌓임.
# 멈춘 건 그 자리에 굳힘 → 떨리지 않고, 위에 얹혀 산 모양이 유지됨
const GRAV := 1300.0
const STILL := 0.45              # 이만큼(초) 거의 안 움직이면 굳힘
var _space := RID()
var _shape_coin := RID()
var _shape_sack := RID()
var _walls: Array = []

func _make_space() -> void:
	var ps := PhysicsServer2D
	_space = ps.space_create()
	ps.area_set_param(_space, PhysicsServer2D.AREA_PARAM_GRAVITY, GRAV)
	ps.area_set_param(_space, PhysicsServer2D.AREA_PARAM_GRAVITY_VECTOR, Vector2.DOWN)
	_shape_coin = ps.convex_polygon_shape_create()
	ps.shape_set_data(_shape_coin, PackedVector2Array([Vector2(-26, -3), Vector2(-20, -7), Vector2(20, -7), Vector2(26, -3), Vector2(26, 3), Vector2(20, 7), Vector2(-20, 7), Vector2(-26, 3)]))
	_shape_sack = ps.convex_polygon_shape_create()
	ps.shape_set_data(_shape_sack, PackedVector2Array([Vector2(-14, -20), Vector2(14, -20), Vector2(32, -4), Vector2(36, 16), Vector2(28, 28), Vector2(-28, 28), Vector2(-36, 16), Vector2(-32, -4)]))
	for w in [[Vector2(CX, FLOOR_Y + 60.0), Vector2(400, 60)], [Vector2(CX - TANK_HW - 60.0, FLOOR_Y - 200.0), Vector2(60, 400)], [Vector2(CX + TANK_HW + 60.0, FLOOR_Y - 200.0), Vector2(60, 400)]]:
		var sh := ps.rectangle_shape_create()
		ps.shape_set_data(sh, w[1])
		var b := ps.body_create()
		ps.body_set_mode(b, PhysicsServer2D.BODY_MODE_STATIC)
		ps.body_add_shape(b, sh)
		ps.body_set_space(b, _space)
		ps.body_set_state(b, PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, w[0]))
		ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_FRICTION, 1.0)
		_walls.append(b)
		_walls.append(sh)


func _exit_tree() -> void:
	_clear_coins()
	for r in _walls + [_shape_coin, _shape_sack, _space]:
		if (r as RID).is_valid():
			PhysicsServer2D.free_rid(r)


func _body(sack: bool, at: Vector2) -> RID:
	var ps := PhysicsServer2D
	var b := ps.body_create()
	ps.body_set_mode(b, PhysicsServer2D.BODY_MODE_RIGID)
	ps.body_add_shape(b, _shape_sack if sack else _shape_coin)
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_FRICTION, 0.5 if sack else 0.42)
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_BOUNCE, 0.05 if sack else 0.18)
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_LINEAR_DAMP, 0.4)
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_ANGULAR_DAMP, 5.0)
	ps.body_set_max_contacts_reported(b, 1)
	ps.body_set_continuous_collision_detection_mode(b, PhysicsServer2D.CCD_MODE_CAST_RAY)
	ps.body_set_space(b, _space)
	ps.body_set_state(b, PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(randf_range(-0.5, 0.5), at))
	ps.body_set_state(b, PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2(randf_range(-110.0, 110.0), randf_range(120.0, 260.0)))
	ps.body_set_state(b, PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, randf_range(-5.0, 5.0))
	return b


func _free_body(c: Dictionary) -> void:
	if (c["body"] as RID).is_valid():
		PhysicsServer2D.free_rid(c["body"])
		c["body"] = RID()


func _clear_coins() -> void:
	for c in _coins:
		_free_body(c)
	_coins.clear()


func _spawn(v: float, sack := false, count := 1) -> void:
	# 가득 차면 바닥으로 쏟아 내고 새로 쌓음 — 멈춘 것처럼 보이지 않게 (12/23 사용자)
	if _coins.filter(func(c): return bool(c["sack"]) == sack and not c.has("out")).size() >= (13 if sack else 92):
		if _t - _dump_t < 1.2:
			_pay(v)
			_pop = 1.0
			return
		_dump()
	var from := Vector2(CX + randf_range(-14, 14), TUBE_B - 14.0)
	_coins.append({"v": v, "sack": sack, "n": count, "body": _body(sack, from), "pos": from, "a": 0.0, "age": 0.0, "still": 0.0,
		"fy": randf_range(0.86, 1.1), "paid": false, "set": false})


## 바닥이 열려 지금 쌓인 것이 아래로 빠짐
func _dump() -> void:
	_dump_t = _t
	for c in _coins:
		if not c.has("out"):
			_pay(float(c["v"]))
			c["v"] = 0.0
			c["out"] = 0.0
			_free_body(c)
	_shake = 1.0
	Sfx.play("coins", 0.8, -9.0)


## 포대 한 자루 그림이 포대 몇 개를 뜻하는지: 통의 모래를 다 부으면 12자루쯤 쌓이게
func _plan_sacks() -> void:
	var total := GameState.bin * (1.3 if GameState.has_skill("press_pack") and not auto else 1.0) / maxf(1.0, GameState.sack_size())
	_bundle = maxi(1, ceili(total / 12.0))


## 산을 가리는 큰 기계가 떠 있는지 (작은 자동 기계는 아님)
func covering() -> bool:
	return open_ and not auto


func open(is_auto := false) -> void:
	if open_ or GameState.bin <= 0.0:
		return
	auto = is_auto
	scale = Vector2.ONE * (0.44 if auto else 1.0)
	position = Vector2(62, 350) if auto else Vector2.ZERO      # 자동이면 모래 통 바로 오른쪽
	_hit.visible = not auto
	# 저절로 뜨는 작은 기계에도 '돈으로/포대로'를 보임 — 숨겨져 있어서 '자동 배출'을 배우면 모래가 전부 돈이 되고
	# 선물·주문에 쓸 포대가 왜 안 생기는지 알 수 없었음 (갤러리 봇: 주문이 100분 동안 멈춤 — 79)
	_btns.scale = Vector2.ONE * (2.0 if auto else 1.0)      # 기계가 0.44배라 글자가 읽히게 (단추 자체 크기는 누름 효과가 되돌림)
	_btns.position = Vector2(400, -58) if auto else Vector2(CX + 256, 528)
	_btn_sack.position = Vector2(124, 0) if auto else Vector2(0, 50)
	if economy:
		economy.machine_auto = auto
	open_ = true
	opened_ms = Time.get_ticks_msec()
	visible = true
	if not _space.is_valid():
		_make_space()
	PhysicsServer2D.space_set_active(_space, true)
	_clear_coins()
	_sparks.clear()
	_pops.clear()
	_queue.clear()
	_pend = 0.0
	_got = 0.0
	_got_sacks = 0
	_sacks_seen = GameState.sacks
	_sack_acc = 0
	_end_t = 0.0
	_busy = true
	_combo = 0
	_done = false
	_hop = 0.0
	_flow = 0.0
	# 설계도를 산 건물·부탁에 포대가 모자라면 '포대로'로 시작 (왜 못 짓는지 헤매지 않게)
	_set_mode("sack" if GameState.sacks_short() > 0 else GameState.mach_pref)
	# 통이 클수록 붓는 시간이 길고 동전도 많이, 붓기 속도가 빠를수록 동전도 빨리 (12/23 사용자)
	var fill := GameState.bin / maxf(1.0, GameState.bin_capacity())
	var n := clampf(roundf((40.0 + 5.0 * GameState.level("bin")) * fill), 14.0, 78.0)     # 78개면 산 꼭대기가 구멍 바로 밑
	_coin_val = maxf(0.01, GameState.bin * GameState.sand_price() * GameState.haggle_bonus() * (1.3 if GameState.has_skill("press_pack") and not auto else 1.0) / n)
	var dur := GameState.bin / maxf(1.0, GameState.pour_rate() * 0.72 * float(economy.machine_speed()))      # 붓는 데 걸리는 시간 (가득 찰수록 느린 것 평균)
	_gap = clampf(dur / n, 0.02, 0.13)
	_plan = dur
	economy.machine_empty = false
	_run_t = 0.0
	_wait = COIN_DELAY
	if not auto:
		Sfx.play("click", 0.9, -5.0)


func close() -> void:
	if not open_:
		return
	open_ = false
	_boost = false
	Sfx.pour_on = false
	if economy:
		economy.machine_pour = false
	# 아직 안 떨어진 동전도 빠짐없이
	var rest := _pend
	for v in _queue:
		rest += float(v)
	for c in _coins:
		rest += float(c["v"])
		c["v"] = 0.0
	_pend = 0.0
	_queue.clear()
	_pay(rest)
	if _got > 0.0:
		payout_done.emit(position + Vector2(CX, FLOOR_Y - 60.0) * scale.x, 6 if auto else 14)


## 아직 돈 칸에 안 들어간 돈: 관 속과 떨어지는 중인 동전 (저장할 때 함께 적음 — 자동 작업 115)
func unpaid() -> float:
	if not open_:
		return 0.0
	var v := _pend
	for q in _queue:
		v += float(q)
	for c in _coins:
		v += float(c["v"])
	if economy:
		v += float(economy.machine_out) * GameState.sand_price() * GameState.haggle_bonus()
	return v


func _pay(v: float) -> void:
	if v > 0.0:
		_got += v
		GameState.add_sales(v, "machine")


## '돈으로/포대로' 단추를 누름 (다음에 떠도 기억)
func pick(m: String) -> void:
	GameState.mach_pref = m
	GameState.save_game()
	_set_mode(m)


func _set_mode(m: String) -> void:
	mode = m
	if m == "sack":
		_plan_sacks()
	if economy:
		economy.machine_sack = m == "sack"
	UISkin.button(_btn_money, "green" if m == "money" else "gold", 16)
	UISkin.button(_btn_sack, "green" if m == "sack" else "gold", 16)
	for b in [_btn_money, _btn_sack]:
		b.add_theme_constant_override("icon_max_width", 22)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_show = move_toward(_show, 1.0 if open_ else 0.0, delta * 5.0)
	if not open_ and _show <= 0.0:
		visible = false
		_clear_coins()
		PhysicsServer2D.space_set_active(_space, false)
		return
	modulate.a = clampf(_show * 1.6, 0.0, 1.0)
	if open_:
		_run(delta)
	if auto:      # 작은 기계의 '돈으로/포대로'가 왼쪽 안내 카드의 단추를 덮으면 카드 오른쪽으로 비킴 (자동 작업 180)
		var x := 400.0
		if avoid.size.x > 0.0 and Rect2(position + Vector2(x, -58) * scale, Vector2(242, 44) * _btns.scale * scale).intersects(avoid):
			x = (avoid.end.x + 8.0 - position.x) / scale.x
		_btns.position.x = x
	_fx(delta)
	queue_redraw()


func _run(delta: float) -> void:
	if _boost and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_boost = false
	if GameState.bin <= 0.0 or economy.machine_empty:      # 붓는 동안 새로 들어온 모래까지 다 붓고 끝남
		_done = true
	var pouring: bool = not _done and _show >= 1.0
	economy.machine_pour = pouring
	if pouring:
		_run_t += delta * (1.8 if _boost else 1.0)
	# 고양이·청소기가 계속 채워도 꼭 비워지게, 처음 통 분량을 넘기면 점점 빨라짐
	var rush := minf(60.0, pow(1.7, maxf(0.0, _run_t - _plan)))
	economy.machine_boost = (1.8 if _boost else 1.0) * rush
	Sfx.pour_on = pouring
	Sfx.pour_pitch = 1.18 if _boost else 1.0
	_flow = move_toward(_flow, 1.0 if pouring else 0.0, delta * 5.0)
	# 깔때기: 이번에 부을 모래가 남은 만큼 차 있다가 줄어듦
	var left := 0.0 if _done else GameState.bin / maxf(1.0, GameState.bin_capacity())
	_hop = lerpf(_hop, left, clampf(delta * 9.0, 0.0, 1.0))
	if pouring:
		_shake = maxf(_shake, 0.45 if _boost else 0.2)
	# 모래 → 돈 (동전 하나 값이 모일 때마다 한 닢)
	_pend += float(economy.machine_out) * GameState.sand_price() * GameState.haggle_bonus()
	economy.machine_out = 0.0
	while _pend >= _coin_val:
		_pend -= _coin_val
		_queue.append(_coin_val)
	if _done and _pend > 0.0:
		_queue.append(_pend)
		_pend = 0.0
	# 주둥이에서 하나씩 (많이 밀리면 와르르)
	_drop_cd -= delta
	if _wait > 0.0:
		_wait -= delta * economy.machine_boost
		_drop_cd = 0.0
	while _wait <= 0.0 and _drop_cd <= 0.0 and _queue.size() > 0:
		_drop_cd += _gap / float(economy.machine_boost) * (0.75 if _done else 1.0)
		_spawn(float(_queue.pop_front()))
	_drop_cd = maxf(_drop_cd, 0.0)
	if GameState.sacks > _sacks_seen:
		_sack_acc += GameState.sacks - _sacks_seen
		_got_sacks += GameState.sacks - _sacks_seen
		_pop = 1.0
	_sacks_seen = GameState.sacks
	_sack_cd -= delta
	if _sack_cd <= 0.0 and (_sack_acc >= _bundle or (_done and _sack_acc > 0)):
		var k := mini(_sack_acc, _bundle * maxi(1, _sack_acc / (_bundle * 4)))      # 많이 밀렸으면 한 자루에 더 담음
		_sack_acc -= k
		_sack_cd = 0.12
		_spawn(0.0, true, k)
	_move_coins(delta)
	# 지금 고른 쪽 숫자를 보여 줌 (중간에 바꿔도 동전·포대 진행을 놓치지 않게 — 자동 작업 230)
	if mode == "sack":
		if _got_sacks > 0 and _got > 0.0:
			_sum.text = "포대 +%d · +%s" % [_got_sacks, GameState.fmt(_got)]
		elif _got_sacks > 0:
			_sum.text = "포대 +%d" % _got_sacks
		elif _got > 0.0:
			_sum.text = ("+%s · 포대 모으는 중" % GameState.fmt(_got)) if GameState.sack_fill > 0.0 else ("+%s" % GameState.fmt(_got))
		else:
			var pct := int(round(clampf(GameState.sack_fill / maxf(1.0, GameState.sack_size()), 0.0, 0.99) * 100.0))
			_sum.text = ("포대 %d%%" % pct) if pct > 0 else "포대 +0"
	else:
		if _got > 0.0 and _got_sacks > 0:
			_sum.text = "+%s · 포대 +%d" % [GameState.fmt(_got), _got_sacks]
		else:
			_sum.text = ("+%s" % GameState.fmt(_got)) if _got > 0.0 else ""
	_busy = pouring or _pend > 0.0 or _queue.size() > 0 or _sack_acc > 0 or _coins.any(func(c): return not c["set"] and not c.has("out"))
	_end_t = 0.0 if _busy else _end_t + delta
	if _end_t > 1.3:
		var held := _boost
		close()
		if held:      # 빨리 부으려고 누르고 있던 손 그대로 이어서 파기
			handoff.emit()


func _move_coins(delta: float) -> void:
	for i in range(_coins.size() - 1, -1, -1):
		var c: Dictionary = _coins[i]
		if c.has("out"):
			c["out"] = float(c["out"]) + delta
			c["pos"] = (c["pos"] as Vector2) + Vector2(0, 520.0 * delta * (0.3 + float(c["out"]) * 4.0))
			if (c["pos"] as Vector2).y > FLOOR_Y + 24.0:      # 아래 나무판 뒤로 사라짐
				_coins.remove_at(i)
			continue
		if c["set"]:
			continue
		var st := PhysicsServer2D.body_get_direct_state(c["body"])
		if st == null:
			continue
		var tf := st.transform
		c["pos"] = tf.origin
		c["a"] = tf.get_rotation()
		c["age"] = float(c["age"]) + delta
		# 화면이 느릴 때 아주 드물게(7800개 중 1개) 바닥을 뚫음 → 값은 주고 치움 (자동 작업 30)
		if absf(tf.origin.x - CX) > TANK_HW + 6.0 or tf.origin.y > FLOOR_Y + 6.0:
			_pay(float(c["v"]))
			_free_body(c)
			_coins.remove_at(i)
			continue
		if not c["paid"] and (st.get_contact_count() > 0 or float(c["age"]) > 1.5):
			c["paid"] = true
			_land(c["pos"], c)
		# 모로 서거나 뒤집힌 채 멈추지 않게 살살 눕힘 (동전은 앞뒤가 같으니 반 바퀴 단위)
		if c["paid"]:
			var ang := wrapf(float(c["a"]), -PI, PI) if c["sack"] else wrapf(float(c["a"]), -PI * 0.5, PI * 0.5)
			if absf(ang) > 0.3:
				st.angular_velocity -= ang * (30.0 if c["sack"] else 16.0) * delta
		# 거의 멈췄으면 굳힘 (오래 비비적거리는 것도)
		var slow := st.linear_velocity.length() < 26.0 and absf(st.angular_velocity) < 0.9
		c["still"] = float(c["still"]) + delta if slow and c["paid"] else 0.0
		if float(c["still"]) > STILL or float(c["age"]) > 4.0:
			c["set"] = true
			PhysicsServer2D.body_set_mode(c["body"], PhysicsServer2D.BODY_MODE_STATIC)


func _land(p: Vector2, c: Dictionary) -> void:
	_combo += 1
	_pop = 1.0
	if c["sack"]:
		Sfx.play("soft", randf_range(0.9, 1.1), -6.0)
		return
	_pay(float(c["v"]))
	c["v"] = 0.0
	# 한꺼번에 우르르 떨어질 땐 한 닢씩 다 울리지 않고 묶어서 (12/23 소리 학습: 자주 나는 소리는 개수를 제한 — 자동 작업 26)
	var now := Time.get_ticks_msec()
	if now >= _clink_ms:
		_clink_ms = now + randi_range(110, 210) if _combo > 4 else now + 40
		Sfx.play("clink", minf(1.35, 0.82 + 0.006 * _combo) * randf_range(0.94, 1.06), (-17.0 if auto else -11.0) + randf_range(-2.0, 1.0))
	if _combo % 6 == 0:
		Sfx.play("coins", randf_range(0.95, 1.1), -12.0)
	for k in 2:
		_sparks.append({"pos": p, "vel": Vector2(randf_range(-150, 150), randf_range(-260, -90)), "life": randf_range(0.25, 0.45), "col": Color(1.0, 0.95, 0.6) if k % 2 else Color(1.0, 0.75, 0.2)})
	if _combo % 12 == 0:
		_pops.append({"pos": p + Vector2(0, -24), "text": "짤랑!", "life": 0.6})


func _fx(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 4.0)
	_pop = maxf(0.0, _pop - delta * 6.0)
	_sum.scale = Vector2.ONE * (1.0 + 0.22 * _pop)
	for arr in [_sparks, _pops]:
		for i in range(arr.size() - 1, -1, -1):
			var s: Dictionary = arr[i]
			s["life"] = float(s["life"]) - delta
			if float(s["life"]) <= 0.0:
				arr.remove_at(i)
			elif s.has("vel"):
				var v: Vector2 = s["vel"]
				if is_same(arr, _sparks):
					v.y += 900.0 * delta
				s["vel"] = v
				s["pos"] = (s["pos"] as Vector2) + v * delta


func _img(n: String, at: Vector2) -> void:
	draw_texture_rect(_tex[n], Rect2(at, _tex[n].get_size() * U), false)


func _draw() -> void:
	var ease_s := 1.0 - pow(1.0 - _show, 3.0)
	var off := Vector2(0, -660.0 * (1.0 - ease_s))
	draw_set_transform(off, 0.0, Vector2.ONE)
	_img("back", ORG)
	# ── 깔때기 속 모래: 가운데가 움푹 꺼지며 줄어듦
	if _hop > 0.02:
		var top := lerpf(FUN_B - 4.0, FUN_T + 4.0, sqrt(_hop))
		var hw := lerpf(34.0, 158.0, (FUN_B - top) / (FUN_B - FUN_T))
		var dip := minf(12.0 * _flow, (FUN_B - top) * 0.3)      # 바닥 가까이에선 모양이 꼬여 그리기 오류가 났음
		draw_colored_polygon(PackedVector2Array([Vector2(CX - hw, top), Vector2(CX - hw * 0.45, top - 6.0 + dip * 0.6), Vector2(CX, top - 8.0 + dip * 2.0), Vector2(CX + hw * 0.45, top - 6.0 + dip * 0.6), Vector2(CX + hw, top), Vector2(CX + 32, FUN_B), Vector2(CX - 32, FUN_B)]), SAND)
		for k in 44:       # 가운데로 흘러내리는 알갱이
			var f := fmod(_t * (0.9 if _flow > 0.1 else 0.0) + k * 0.0228, 1.0)
			var yy := lerpf(top + 6.0, FUN_B - 4.0, f)
			var ww := lerpf(hw, 26.0, f) * 0.86
			draw_rect(Rect2(CX - 2.0 + sin(k * 2.4) * ww, yy, 5, 5), SAND_D if k % 2 else SAND_L)
	# ── 돈통 속 동전 (물리)
	for landed in [true, false]:
		for c in _coins:
			if bool(c["set"]) != landed:
				continue
			draw_set_transform(off + (c["pos"] as Vector2), float(c["a"]), Vector2.ONE)
			if c["sack"]:
				draw_texture_rect(_tex["sack_big"], Rect2(-44, -42, 88, 84), false)
				if int(c["n"]) > 1:      # 한 자루에 포대 몇 개가 들었는지
					var tx := "×%d" % int(c["n"])
					var tw := UISkin.PIXEL_FONT.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
					draw_string_outline(UISkin.PIXEL_FONT, Vector2(-tw * 0.5, 20), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(0.2, 0.08, 0.02))
					draw_string(UISkin.PIXEL_FONT, Vector2(-tw * 0.5, 20), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.93, 0.55))
			else:
				var cs := Vector2(COIN.x, COIN.y * float(c["fy"]))      # 조금씩 다른 각도로 누운 느낌
				draw_texture_rect(_tex["coin_flat"], Rect2(-cs * 0.5, cs), false)
	draw_set_transform(off, 0.0, Vector2.ONE)
	_img("front", ORG)
	for s in _sparks:
		var k := clampf(float(s["life"]) * 3.0, 0.0, 1.0)
		var sz := 4.0 + 6.0 * k
		draw_rect(Rect2((s["pos"] as Vector2) - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), Color(s["col"], k))
	for q in _pops:
		var up := (0.6 - float(q["life"])) * 60.0
		var f := UISkin.PIXEL_FONT
		draw_string_outline(f, (q["pos"] as Vector2) + Vector2(-24, -up), q["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(0.2, 0.08, 0.02))
		draw_string(f, (q["pos"] as Vector2) + Vector2(-24, -up), q["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.93, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
