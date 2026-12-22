class_name SandMachine
extends Control
## 모래 판매 기계 (12/23 사용자): 모래 통을 누르면 깔때기 → 유리관 → 돈통이 하나로 이어진 세로로 긴 기계가 나타남.
## 깔때기의 모래가 줄어들며 흘러내리고, 아래에서 동전이 짤랑짤랑 떨어져 눕혀진 채 산처럼 쌓임 (2D 물리 엔진 강체).
## 값은 상점에서 포대로 파는 것과 똑같음(더 주지 않음). 건물·주문에 쓸 포대가 필요하면 '포대로'로 바꿔 담음.
## 그림: tools/make_machine.py (도트 1칸 = U픽셀)

signal payout_done(from: Vector2, coins: int)

const U := 4.0
const P := "res://assets/ui/machine/%s.png"
const ORG := Vector2(384, 48)    # 기계 그림 왼쪽 위
const CX := 640.0
const FUN_T := 76.0             # 깔때기 안쪽 위
const FUN_B := 196.0            # 깔때기 안쪽 아래
const TUBE_B := 316.0           # 유리관 끝 (동전이 나오는 구멍)
const FLOOR_Y := 580.0          # 돈통 바닥
const TANK_HW := 214.0          # 돈통 안쪽 절반 너비
const COIN := Vector2(52, 18)   # 눕힌 동전 그림 크기
const MAX_BODIES := 170
const COIN_DELAY := 0.75        # 모래를 붓고 이만큼 지나야 첫 동전 (모래 → 돈 순서가 보이게)
const SAND := Color(0.9, 0.74, 0.48)
const SAND_D := Color(0.72, 0.54, 0.33)
const SAND_L := Color(1.0, 0.88, 0.63)

var economy: Node
var open_ := false
var mode := "money"             # money / sack
var _t := 0.0
var _show := 0.0                # 0 = 화면 밖, 1 = 다 나옴
var _coins: Array = []          # {v, rid, sack, vy, age, paid, xf}
var _space := RID()
var _shape_coin := RID()
var _shape_sack := RID()
var _walls: Array = []          # 물리 바닥·벽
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
var _hop := 0.0                 # 깔때기에 찬 모래 (0~1)
var _flow := 0.0                # 관으로 흘러내리는 정도
var _combo := 0
var _shake := 0.0
var _pop := 0.0                 # 합계 글자가 톡 커짐
var _done := false              # 한 번에 통 하나 분량까지만 (계속 파서 다시 차도 끝냄)
var _tex := {}
var _btn_money := Button.new()
var _btn_sack := Button.new()
var _sum := Label.new()


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	for n in ["back", "front", "coin_flat"]:
		_tex[n] = load(P % n)
	var hit := Control.new()          # 기계를 누르고 있으면 더 빨리
	hit.position = Vector2(400, 48)
	hit.size = Vector2(480, 592)
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_boost = e.pressed)
	add_child(hit)
	for e in [[_btn_money, "돈으로", "coin", "money", 0.0], [_btn_sack, "포대로", "sack", "sack", 50.0]]:
		var b: Button = e[0]
		b.text = e[1]
		b.icon = UISkin.icon(e[2])
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(CX + 256, 528 + e[4])
		b.size = Vector2(118, 44)
		b.pressed.connect(_set_mode.bind(e[3]))
		add_child(b)
	_btn_money.tooltip_text = "부은 모래가 바로 돈이 돼요 (상점에서 파는 값과 같아요)"
	_btn_sack.tooltip_text = "건물·주문·용광로에 쓸 포대로 담아요"
	_sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sum.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UISkin.outline(_sum, 10)
	add_child(_sum)
	UISkin.pixel(_sum)
	_sum.size = Vector2(400, 48)
	_sum.position = Vector2(CX - 200, 588)
	_sum.pivot_offset = Vector2(200, 24)
	_sum.add_theme_font_size_override("font_size", 34)
	_sum.add_theme_color_override("font_color", Color(1.0, 0.9, 0.42))
	_make_physics()


# ── 물리: 동전마다 강체 하나 (노드 없이 PhysicsServer2D로 가볍게) ──
func _make_physics() -> void:
	var ps := PhysicsServer2D
	_space = ps.space_create()
	ps.space_set_active(_space, true)
	ps.area_set_param(_space, PhysicsServer2D.AREA_PARAM_GRAVITY, 1500.0)
	ps.area_set_param(_space, PhysicsServer2D.AREA_PARAM_GRAVITY_VECTOR, Vector2.DOWN)
	_shape_coin = ps.convex_polygon_shape_create()       # 납작한 동전 옆모습 (끝이 둥긂)
	ps.shape_set_data(_shape_coin, PackedVector2Array([Vector2(-24, -2), Vector2(-19, -5.5), Vector2(19, -5.5), Vector2(24, -2), Vector2(24, 2), Vector2(19, 5.5), Vector2(-19, 5.5), Vector2(-24, 2)]))
	_shape_sack = ps.convex_polygon_shape_create()
	ps.shape_set_data(_shape_sack, PackedVector2Array([Vector2(-14, -20), Vector2(14, -20), Vector2(22, 4), Vector2(18, 20), Vector2(-18, 20), Vector2(-22, 4)]))
	for w in [[Vector2(0, -1), Vector2(CX, FLOOR_Y)], [Vector2(1, 0), Vector2(CX - TANK_HW, FLOOR_Y)], [Vector2(-1, 0), Vector2(CX + TANK_HW, FLOOR_Y)]]:
		var sh := ps.world_boundary_shape_create()
		ps.shape_set_data(sh, [w[0], 0.0])
		var b := ps.body_create()
		ps.body_set_mode(b, PhysicsServer2D.BODY_MODE_STATIC)
		ps.body_set_space(b, _space)
		ps.body_add_shape(b, sh)
		ps.body_set_state(b, PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, w[1]))
		ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_FRICTION, 1.0)
		_walls.append([b, sh])


func _exit_tree() -> void:
	_clear_coins()
	for w in _walls:
		PhysicsServer2D.free_rid(w[0])
		PhysicsServer2D.free_rid(w[1])
	_walls.clear()
	for rid in [_shape_coin, _shape_sack, _space]:
		if (rid as RID).is_valid():
			PhysicsServer2D.free_rid(rid)


func _clear_coins() -> void:
	for c in _coins:
		PhysicsServer2D.free_rid(c["rid"])
	_coins.clear()


func _spawn(v: float, sack := false) -> void:
	if _coins.size() >= MAX_BODIES:      # 너무 많으면 맨 처음(맨 밑) 것 대신 새로 떨어지는 값만 합침
		_pay(v)
		return
	var ps := PhysicsServer2D
	var b := ps.body_create()
	ps.body_set_mode(b, PhysicsServer2D.BODY_MODE_RIGID)
	ps.body_set_space(b, _space)
	ps.body_add_shape(b, _shape_sack if sack else _shape_coin)
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_MASS, 3.0 if sack else 1.0)
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_FRICTION, 0.95)          # 잘 안 미끄러져야 산처럼 높이 쌓임
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_BOUNCE, 0.12)
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_ANGULAR_DAMP, 5.0)      # 빨리 눕게
	ps.body_set_param(b, PhysicsServer2D.BODY_PARAM_LINEAR_DAMP, 0.2)
	var xf := Transform2D(randf_range(-0.35, 0.35), Vector2(CX + randf_range(-12, 12), TUBE_B + 4.0))
	ps.body_set_state(b, PhysicsServer2D.BODY_STATE_TRANSFORM, xf)
	ps.body_set_state(b, PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, Vector2(randf_range(-70, 70), randf_range(120, 220)))
	ps.body_set_state(b, PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY, randf_range(-4.0, 4.0))
	_coins.append({"v": v, "rid": b, "sack": sack, "vy": 0.0, "age": 0.0, "paid": false, "xf": xf})


func open(_from := Vector2.ZERO) -> void:
	if open_ or GameState.bin <= 0.0:
		return
	open_ = true
	visible = true
	_clear_coins()
	_sparks.clear()
	_pops.clear()
	_queue.clear()
	_pend = 0.0
	_got = 0.0
	_got_sacks = 0
	_sacks_seen = GameState.sacks
	_end_t = 0.0
	_combo = 0
	_done = false
	_hop = 0.0
	_flow = 0.0
	# 설계도를 산 건물·부탁에 포대가 모자라면 '포대로'로 시작 (왜 못 짓는지 헤매지 않게)
	_set_mode("sack" if GameState.sacks_short() > 0 else "money")
	# 통이 클수록 붓는 시간이 길고 동전도 많이, 붓기 속도가 빠를수록 동전도 빨리 (12/23 사용자)
	var fill := GameState.bin / maxf(1.0, GameState.bin_capacity())
	var n := clampf(roundf((64.0 + 14.0 * GameState.level("bin")) * fill), 16.0, 165.0)
	_coin_val = maxf(0.01, GameState.bin * GameState.sand_price() * GameState.haggle_bonus() * (1.3 if GameState.has_skill("press_pack") else 1.0) / n)
	var dur := GameState.bin / maxf(1.0, GameState.pour_rate() * 0.72)      # 붓는 데 걸리는 시간 (가득 찰수록 느린 것 평균)
	_gap = clampf(dur / n, 0.012, 0.11)
	_wait = COIN_DELAY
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
		payout_done.emit(Vector2(CX, FLOOR_Y - 60.0), 14)


func _pay(v: float) -> void:
	if v > 0.0:
		_got += v
		GameState.add_sales(v, "machine")


func _set_mode(m: String) -> void:
	mode = m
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
		return
	modulate.a = clampf(_show * 1.6, 0.0, 1.0)
	if open_:
		_run(delta)
	_fx(delta)
	queue_redraw()


func _run(delta: float) -> void:
	if _boost and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_boost = false
	if GameState.bin <= 0.0 or economy.press_limit_hit():
		_done = true
	var pouring: bool = not _done and _show >= 1.0
	economy.machine_pour = pouring
	economy.machine_boost = 1.8 if _boost else 1.0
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
		for k in mini(GameState.sacks - _sacks_seen, 6):
			_spawn(0.0, true)
		_got_sacks += GameState.sacks - _sacks_seen
		_pop = 1.0
	_sacks_seen = GameState.sacks
	_move_coins(delta)
	_sum.text = ("+%s" % GameState.fmt(_got)) if _got > 0.0 else ("포대 +%d" % _got_sacks if mode == "sack" else "")
	var busy := pouring or _pend > 0.0 or _queue.size() > 0 or _coins.any(func(c): return not c["paid"])
	_end_t = 0.0 if busy else _end_t + delta
	if _end_t > 1.3:
		close()


## 물리 엔진이 움직인 동전 위치를 읽고, 처음 부딪히는 순간 짤랑 + 돈
func _move_coins(delta: float) -> void:
	var ps := PhysicsServer2D
	for c in _coins:
		var xf: Transform2D = ps.body_get_state(c["rid"], PhysicsServer2D.BODY_STATE_TRANSFORM)
		var v: Vector2 = ps.body_get_state(c["rid"], PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY)
		c["xf"] = xf
		c["age"] = float(c["age"]) + delta
		if not c["paid"] and (v.y < float(c["vy"]) - 90.0 or float(c["age"]) > 1.2):
			c["paid"] = true
			_land(xf.origin, c)
		c["vy"] = v.y


func _land(p: Vector2, c: Dictionary) -> void:
	_combo += 1
	_pop = 1.0
	if c["sack"]:
		Sfx.play("soft", randf_range(0.9, 1.1), -6.0)
		return
	_pay(float(c["v"]))
	c["v"] = 0.0
	Sfx.play("clink", minf(1.35, 0.82 + 0.006 * _combo) * randf_range(0.94, 1.06), -11.0 + randf_range(-2.0, 1.0))
	if _combo % 6 == 0:
		Sfx.play("coins", randf_range(0.95, 1.1), -12.0)
	for k in 3:
		_sparks.append({"pos": p, "vel": Vector2(randf_range(-150, 150), randf_range(-260, -90)), "life": randf_range(0.25, 0.45), "col": Color(1.0, 0.95, 0.6) if k % 2 else Color(1.0, 0.75, 0.2)})
	if _combo % 9 == 0:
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
	var off := Vector2(0, -660.0 * (1.0 - ease_s)) + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)) * _shake
	draw_set_transform(off, 0.0, Vector2.ONE)
	_img("back", ORG)
	# ── 깔때기 속 모래: 가운데가 움푹 꺼지며 줄어듦
	if _hop > 0.01:
		var top := lerpf(FUN_B - 4.0, FUN_T + 4.0, sqrt(_hop))
		var hw := lerpf(34.0, 158.0, (FUN_B - top) / (FUN_B - FUN_T))
		var dip := 12.0 * _flow
		draw_colored_polygon(PackedVector2Array([Vector2(CX - hw, top), Vector2(CX - hw * 0.45, top - 6.0 + dip * 0.6), Vector2(CX, top - 8.0 + dip * 2.0), Vector2(CX + hw * 0.45, top - 6.0 + dip * 0.6), Vector2(CX + hw, top), Vector2(CX + 32, FUN_B), Vector2(CX - 32, FUN_B)]), SAND)
		for k in 44:       # 가운데로 흘러내리는 알갱이
			var f := fmod(_t * (0.9 if _flow > 0.1 else 0.0) + k * 0.0228, 1.0)
			var yy := lerpf(top + 6.0, FUN_B - 4.0, f)
			var ww := lerpf(hw, 26.0, f) * 0.86
			draw_rect(Rect2(CX - 2.0 + sin(k * 2.4) * ww, yy, 5, 5), SAND_D if k % 2 else SAND_L)
	# ── 유리관: 위는 모래, 내려오면서 동전으로 바뀜
	if _flow > 0.02:
		var tw := 30.0 * _flow
		draw_rect(Rect2(CX - tw, FUN_B - 6.0, tw * 2.0, 62.0), SAND)
		for k in 40:
			var f := fmod(_t * 3.2 + k * 0.025, 1.0)
			draw_rect(Rect2(CX - 2.0 + sin(k * 7.7) * tw * 0.9, lerpf(FUN_B - 6.0, 268.0, f), 5, 8), [SAND_D, SAND_L][k % 2])
		for k in 7:
			var f := fmod(_t * 2.2 + k / 7.0, 1.0)
			draw_set_transform(off + Vector2(CX + sin(k * 5.1) * 9.0, lerpf(236.0, 300.0, f)), sin(_t * 9.0 + k) * 0.5, Vector2.ONE)
			draw_texture_rect(_tex["coin_flat"], Rect2(-COIN * 0.4, COIN * 0.8), false, Color(1, 1, 1, _flow))
		draw_set_transform(off, 0.0, Vector2.ONE)
	# ── 돈통 속 동전 (물리)
	for c in _coins:
		var xf: Transform2D = c["xf"]
		draw_set_transform(off + xf.origin, xf.get_rotation(), Vector2.ONE)
		if c["sack"]:
			draw_texture_rect(UISkin.icon("sack"), Rect2(-26, -27, 52, 52), false)
		else:
			draw_texture_rect(_tex["coin_flat"], Rect2(-COIN * 0.5, COIN), false)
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
