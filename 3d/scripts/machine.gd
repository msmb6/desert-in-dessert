class_name SandMachine
extends Control
## 모래 판매 기계 (12/23 사용자 아이디어): 모래 통을 누르면 위에서 깔때기, 아래에서 돈받이가 나타남.
## 위: 통을 기울여 모래가 쏴아 쏟아짐 / 아래: 주둥이에서 동전이 짤랑짤랑 떨어져 쌓임. 가운데는 비워서 모래산이 그대로 보임.
## 값은 상점에서 포대로 파는 것과 똑같음(더 주지 않음). 건물·주문에 쓸 포대가 필요하면 '포대로'로 바꿔 담음.
## 그림: tools/make_machine.py (도트 1칸 = U픽셀)

signal payout_done(from: Vector2, coins: int)

const U := 4.0
const P := "res://assets/ui/machine/%s.png"
const CX := 640.0
const RIM_Y := 172.0            # 깔때기 테 위쪽
const SPOUT_Y := 378.0          # 주둥이 위쪽
const TRAY_Y := 522.0           # 돈받이 위쪽
const FLOOR_Y := 574.0
const TRAY_HW := 196.0          # 돈받이 안쪽 절반 너비
const GRAV := 1500.0
const COIN_DELAY := 0.75        # 모래를 붓고 이만큼 지나야 첫 동전 (모래 → 돈 순서가 보이게)
const SAND := Color(0.9, 0.74, 0.48)
const SAND_D := Color(0.72, 0.54, 0.33)
const SAND_L := Color(1.0, 0.88, 0.63)

var economy: Node
var open_ := false
var mode := "money"             # money / sack
var _t := 0.0
var _show := 0.0                # 0 = 화면 밖, 1 = 다 나옴
var _coins: Array = []          # {v, pos, vel, spin, paid, rest}
var _sparks: Array = []         # {pos, vel, life, col}
var _dust: Array = []           # {pos, vel, life}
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
var _tilt := 0.0
var _hop := 0.0                 # 깔때기에 찬 모래 (0~1)
var _combo := 0
var _shake := 0.0
var _pop := 0.0                 # 합계 글자가 톡 커짐
var _done := false              # 한 번에 통 하나 분량까지만 (계속 파서 다시 차도 끝냄)
var _tex := {}
var _btn_money := Button.new()
var _btn_sack := Button.new()
var _sum := Label.new()
var _hint := Label.new()


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	for n in ["top", "spout", "tray_back", "tray_front", "coin", "jar"]:
		_tex[n] = load(P % n)
	for r in [Rect2(420, 0, 440, 320), Rect2(400, 360, 480, 270)]:     # 이 두 곳을 꾹 누르면 더 빨리
		var hit := Control.new()
		hit.position = r.position
		hit.size = r.size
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
		b.position = Vector2(CX + 244, 528 + e[4])
		b.size = Vector2(118, 44)
		b.pressed.connect(_set_mode.bind(e[3]))
		add_child(b)
	_btn_money.tooltip_text = "부은 모래가 바로 돈이 돼요 (상점에서 파는 값과 같아요)"
	_btn_sack.tooltip_text = "건물·주문·용광로에 쓸 포대로 담아요"
	for l in [_sum, _hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UISkin.outline(l, 10)
		add_child(l)
	UISkin.pixel(_sum)
	_sum.size = Vector2(400, 48)
	_sum.position = Vector2(CX - 200, 574)
	_sum.pivot_offset = Vector2(200, 24)
	_sum.add_theme_font_size_override("font_size", 34)
	_sum.add_theme_color_override("font_color", Color(1.0, 0.9, 0.42))
	_hint.size = Vector2(300, 26)
	_hint.position = Vector2(CX - 150, 334)
	_hint.add_theme_font_size_override("font_size", 16)


func open(_from := Vector2.ZERO) -> void:
	if open_ or GameState.bin <= 0.0:
		return
	open_ = true
	visible = true
	_coins.clear()
	_sparks.clear()
	_dust.clear()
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
	_tilt = 0.0
	# 설계도를 산 건물·부탁에 포대가 모자라면 '포대로'로 시작 (왜 못 짓는지 헤매지 않게)
	_set_mode("sack" if GameState.sacks_short() > 0 else "money")
	# 통이 클수록 붓는 시간이 길고 동전도 많이, 붓기 속도가 빠를수록 동전도 빨리 (12/23 사용자)
	var fill := GameState.bin / maxf(1.0, GameState.bin_capacity())
	var n := clampf(roundf((22.0 + 8.0 * GameState.level("bin")) * fill), 6.0, 110.0)
	_coin_val = maxf(0.01, GameState.bin * GameState.sand_price() * GameState.haggle_bonus() * (1.3 if GameState.has_skill("press_pack") else 1.0) / n)
	var dur := GameState.bin / maxf(1.0, GameState.pour_rate() * 0.72)      # 붓는 데 걸리는 시간 (가득 찰수록 느린 것 평균)
	_gap = clampf(dur / n, 0.018, 0.16)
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
		payout_done.emit(Vector2(CX, FLOOR_Y - 10.0), 14)
		_coins.clear()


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
	_tilt = move_toward(_tilt, 1.0 if pouring else 0.0, delta * 6.0)
	economy.machine_pour = pouring
	economy.machine_boost = 1.8 if _boost else 1.0
	Sfx.pour_on = pouring and _tilt > 0.5
	Sfx.pour_pitch = 1.18 if _boost else 1.0
	_hop = lerpf(_hop, (1.0 if _boost else 0.7) if pouring else 0.0, clampf(delta * (5.0 if pouring else 4.0), 0.0, 1.0))
	if pouring and _tilt > 0.8:
		# 모래가 부딪히는 곳에서 먼지가 피어오름
		for k in (3 if _boost else 2):
			_dust.append({"pos": Vector2(CX + randf_range(-46, 46), _sand_top() + randf_range(-4, 4)), "vel": Vector2(randf_range(-70, 70), randf_range(-90, -20)), "life": randf_range(0.25, 0.5)})
		_shake = maxf(_shake, 0.5 if _boost else 0.25)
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
		_coins.append({"v": float(_queue.pop_front()), "pos": Vector2(CX + randf_range(-20, 20), SPOUT_Y + 88.0),
			"vel": Vector2(randf_range(-190, 190), randf_range(40, 160)), "spin": randf() * TAU, "paid": false, "rest": false})
	_drop_cd = maxf(_drop_cd, 0.0)
	if GameState.sacks > _sacks_seen:
		_got_sacks += GameState.sacks - _sacks_seen
		_pop = 1.0
	_sacks_seen = GameState.sacks
	_move_coins(delta)
	_sum.text = ("+%s" % GameState.fmt(_got)) if _got > 0.0 else ("포대 +%d" % _got_sacks if mode == "sack" else "")
	_hint.text = "꾹 누르면 더 빨리!" if pouring and not _boost and _t > 0.0 else ""
	var busy := pouring or _pend > 0.0 or _queue.size() > 0 or _coins.any(func(c): return not c["paid"])
	_end_t = 0.0 if busy else _end_t + delta
	if _end_t > 0.75:
		close()


func _move_coins(delta: float) -> void:
	for c in _coins:
		if c["rest"]:
			continue
		var p: Vector2 = c["pos"]
		var v: Vector2 = c["vel"]
		v.y += GRAV * delta
		p += v * delta
		c["spin"] = float(c["spin"]) + delta * 14.0
		if absf(p.x - CX) > TRAY_HW:
			p.x = CX + clampf(p.x - CX, -TRAY_HW, TRAY_HW)
			v.x *= -0.5
		var fl := FLOOR_Y - _pile(p.x)
		if p.y >= fl and v.y > 0.0:
			p.y = fl
			if not c["paid"]:
				c["paid"] = true
				_combo += 1
				_pay(float(c["v"]))
				c["v"] = 0.0
				_pop = 1.0
				_shake = maxf(_shake, 0.6)
				Sfx.play("clink", minf(1.35, 0.82 + 0.008 * _combo) * randf_range(0.94, 1.06), -11.0 + randf_range(-2.0, 1.0))
				if _combo % 6 == 0:
					Sfx.play("coins", randf_range(0.95, 1.1), -12.0)
				for k in 5:
					_sparks.append({"pos": p, "vel": Vector2(randf_range(-170, 170), randf_range(-330, -120)), "life": randf_range(0.3, 0.55), "col": Color(1.0, 0.95, 0.6) if k % 2 else Color(1.0, 0.75, 0.2)})
				if _combo % 5 == 0:
					_pops.append({"pos": p + Vector2(0, -30), "text": "짤랑!", "life": 0.6})
			if v.y < 240.0:
				c["rest"] = true
				c["spin"] = 0.0
			else:
				v = Vector2(v.x * 0.55, -v.y * 0.38)
		c["pos"] = p
		c["vel"] = v


func _fx(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 4.0)
	_pop = maxf(0.0, _pop - delta * 6.0)
	_sum.scale = Vector2.ONE * (1.0 + 0.22 * _pop)
	for arr in [_sparks, _dust, _pops]:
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


## 그 자리에 쌓인 동전 높이 (px)
func _pile(x: float) -> float:
	var n := 0
	for c in _coins:
		if c["rest"] and absf((c["pos"] as Vector2).x - x) < 24.0:
			n += 1
	return minf(44.0, n * 8.0)


## 깔때기 속 모래 윗면 높이
func _sand_top() -> float:
	return RIM_Y + 150.0 - 118.0 * _hop


func _img(n: String, at: Vector2, a := 1.0) -> void:
	draw_texture_rect(_tex[n], Rect2(at, _tex[n].get_size() * U), false, Color(1, 1, 1, a))


func _draw() -> void:
	var ease_s := 1.0 - pow(1.0 - _show, 3.0)
	var jit := Vector2(randf_range(-2, 2), randf_range(-2, 2)) * _shake
	# ── 위: 깔때기 + 쏟아지는 모래
	var ty := -300.0 * (1.0 - ease_s)
	draw_set_transform(Vector2(0, ty) + jit, 0.0, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(CX - 156, RIM_Y + 34), Vector2(CX + 156, RIM_Y + 34), Vector2(CX + 38, RIM_Y + 158), Vector2(CX - 38, RIM_Y + 158)]), Color(0.17, 0.1, 0.07, 0.92))
	if _hop > 0.02:
		var top := _sand_top()
		var hw := 38.0 + (RIM_Y + 158.0 - top) * 0.93
		draw_colored_polygon(PackedVector2Array([Vector2(CX - hw, top + 8.0), Vector2(CX - hw * 0.4, top - 6.0), Vector2(CX, top - 14.0), Vector2(CX + hw * 0.4, top - 6.0), Vector2(CX + hw, top + 8.0), Vector2(CX + 36, RIM_Y + 158), Vector2(CX - 36, RIM_Y + 158)]), SAND)
		for k in 34:       # 가운데로 흘러내리는 알갱이
			var f := fmod(_t * 0.9 + k * 0.0294, 1.0)
			var yy := lerpf(top, RIM_Y + 152.0, f)
			var ww := lerpf(hw, 30.0, f) * 0.85
			draw_rect(Rect2(CX + sin(k * 2.4) * ww, yy, 5, 5), SAND_D if k % 2 else SAND_L)
	if _tilt > 0.5:
		_draw_stream()
	_img("top", Vector2(CX - 204, RIM_Y - 12))
	var rot := lerpf(0.0, 1.05, _tilt) + sin(_t * 26.0) * 0.035 * _tilt
	var jp := Vector2(CX - 104, 52) + Vector2(0, sin(_t * 9.0) * 3.0 * _tilt)
	draw_set_transform(jp + Vector2(0, ty) + jit, rot, Vector2.ONE)
	var js: Vector2 = _tex["jar"].get_size() * 3.0
	draw_texture_rect(_tex["jar"], Rect2(-js * 0.5, js), false)
	draw_set_transform(Vector2(0, ty), 0.0, Vector2.ONE)
	for d in _dust:
		var a := clampf(float(d["life"]) * 2.2, 0.0, 0.75)
		var r := 5.0 + 14.0 * (0.5 - float(d["life"]))
		draw_circle(d["pos"], r, Color(SAND_L.r, SAND_L.g, SAND_L.b, a * 0.6))
	# ── 아래: 주둥이 + 쏟아지는 동전 + 돈받이
	var by := 380.0 * (1.0 - ease_s)
	draw_set_transform(Vector2(0, by), 0.0, Vector2.ONE)
	if _combo > 0 and open_:      # 쌓일수록 돈받이가 환해짐
		draw_circle(Vector2(CX, FLOOR_Y - 10.0), 210.0, Color(1.0, 0.8, 0.25, minf(0.16, _combo * 0.008)))
	_img("spout", Vector2(CX - 60, SPOUT_Y) + jit * 0.6)
	_img("tray_back", Vector2(CX - 300, TRAY_Y - 174 * U))
	for c in _coins:
		if c["rest"]:
			_coin(c)
	for c in _coins:
		if not c["rest"]:
			_coin(c)
	if mode == "sack":
		for k in mini(_got_sacks, 7):
			draw_texture_rect(UISkin.icon("sack"), Rect2(CX - 188 + k * 52, FLOOR_Y - 46, 56, 56), false)
	_img("tray_front", Vector2(CX - 300, TRAY_Y - 174 * U) + Vector2(0, absf(jit.y)))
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


## 통 주둥이 → 깔때기로 떨어지는 굵은 모래 줄기 (겉은 흩어지는 알갱이, 속은 꽉 찬 줄기)
func _draw_stream() -> void:
	var from := Vector2(CX - 66, 104)
	var to := Vector2(CX, _sand_top() - 8.0)
	var w := (30.0 if _boost else 20.0) * (_tilt - 0.4) * 1.6
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 9:
		var f := k / 8.0
		var p := Vector2(lerpf(from.x, to.x, sqrt(f)), lerpf(from.y, to.y, f * f))
		var ww := w * (0.6 + 0.5 * f) + sin(_t * 30.0 + k * 1.7) * 2.0
		left.append(p + Vector2(-ww * 0.5, ww * 0.12))
		right.append(p + Vector2(ww * 0.5, -ww * 0.12))
	for k in 8:
		draw_colored_polygon(PackedVector2Array([left[k], right[k], right[k + 1], left[k + 1]]), SAND if k % 2 else SAND.lightened(0.06))
	for k in 60:
		var f := fmod(_t * 2.8 + k * 0.01667 * 7.0, 1.0)
		var off := sin(k * 12.9) * w * (0.55 + 0.7 * f)
		var p := Vector2(lerpf(from.x, to.x, sqrt(f)) + off, lerpf(from.y, to.y, f * f) + cos(k * 4.1) * 5.0)
		draw_rect(Rect2(p, Vector2(5, 7)), [SAND_L, SAND_D, SAND][k % 3])


## 빙글빙글 도는 동전: 옆으로 돌 때 얇아 보이게
func _coin(c: Dictionary) -> void:
	var sz := 44.0
	var w := sz if c["rest"] else maxf(8.0, sz * absf(cos(float(c["spin"]))))
	var p: Vector2 = c["pos"]
	draw_texture_rect(_tex["coin"], Rect2(p - Vector2(w * 0.5, sz * 0.5), Vector2(w, sz)), false)
