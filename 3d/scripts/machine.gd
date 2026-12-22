class_name SandMachine
extends Control
## 모래 판매 기계 (12/23 사용자 아이디어): 모래 통을 누르면 화면 가운데로 커지며 나타남.
## 통을 기울여 깔때기에 모래를 부음 → 톱니가 돌고 → 유리관을 타고 동전이 굴러 → 돈받이에 짤랑짤랑.
## 값은 상점에서 포대로 파는 것과 똑같음(더 주지 않음). 건물·주문에 쓸 포대가 필요하면 '포대로'로 바꿔 담음.
## 그림: tools/make_machine.py (원본 150x200, S배)

const S := 3.0
const P := "res://assets/ui/machine/%s.png"
const PIPE := [Vector2(52, 141), Vector2(52, 150), Vector2(98, 150), Vector2(98, 166)]   # 관 속 동전 길
const FLOOR_Y := 185.0          # 돈받이 바닥 (동전 가운데)
const SAND := Color(0.86, 0.7, 0.47)
const SAND_D := Color(0.7, 0.53, 0.33)

var economy: Node
var open_ := false
var mode := "money"             # money / sack
var _t := 0.0
var _spin := 0.0
var _coins: Array = []          # {u} 관 속 → {pos, vel} 떨어지는 중 → {rest}
var _pend := 0.0                # 아직 동전이 안 된 돈
var _coin_val := 1.0
var _got := 0.0
var _got_sacks := 0
var _sacks_seen := 0
var _end_t := 0.0
var _boost := false
var _tilt := 0.0
var _hop := 0.0                 # 깔때기에 찬 모래 (0~1)
var _combo := 0
var _done := false             # 한 번에 통 하나 분량까지만 (계속 파서 다시 차도 끝냄)
var _tex := {}
var _tw: Tween
var _from := Vector2.ZERO
var _btn_money := Button.new()
var _btn_sack := Button.new()
var _sum := Label.new()
var _hint := Label.new()


func _ready() -> void:
	size = Vector2(150, 200) * S
	position = Vector2(640, 322) - size * 0.5
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	for n in ["body", "glass", "tray_back", "tray_front", "gear_a", "gear_b", "coin", "jar"]:
		_tex[n] = load(P % n)
	for e in [[_btn_money, "돈으로", "coin", "money", 0.0], [_btn_sack, "포대로", "sack", "sack", 50.0]]:
		var b: Button = e[0]
		b.text = e[1]
		b.icon = UISkin.icon(e[2])
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(size.x + 6, 250 + e[4])
		b.size = Vector2(118, 44)
		b.pressed.connect(_set_mode.bind(e[3]))
		add_child(b)
	_btn_money.tooltip_text = "부은 모래가 바로 돈이 돼요 (상점에서 파는 값과 같아요)"
	_btn_sack.tooltip_text = "건물·주문·용광로에 쓸 포대로 담아요"
	for l in [_sum, _hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(size.x, 30)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UISkin.outline(l, 8)
		add_child(l)
	UISkin.pixel(_sum)
	_sum.add_theme_font_size_override("font_size", 28)
	_sum.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))
	_sum.position = Vector2(0, 566)
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.position = Vector2(0, -26)


func open(from: Vector2) -> void:
	if open_:
		return
	if GameState.bin <= 0.0:
		return
	open_ = true
	visible = true
	_from = from
	_coins.clear()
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
	var est := GameState.bin * GameState.sand_price() * GameState.haggle_bonus()
	_coin_val = maxf(0.01, est / 18.0)
	if _tw:
		_tw.kill()
	scale = Vector2.ONE * 0.12
	position = from - pivot_offset
	modulate.a = 1.0
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "position", Vector2(640, 322) - pivot_offset, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play("click", 0.9, -5.0)


func close() -> void:
	if not open_:
		return
	open_ = false
	_boost = false
	if economy:
		economy.machine_pour = false
	# 아직 안 떨어진 동전도 빠짐없이
	var rest := _pend
	for c in _coins:
		if not c.has("rest"):
			rest += float(c["v"])
	_pend = 0.0
	_pay(rest)
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_tw.tween_property(self, "scale", Vector2.ONE * 0.12, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(self, "position", _from - pivot_offset, 0.18)
	_tw.chain().tween_callback(func(): visible = false)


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


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_boost = e.pressed
		accept_event()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if open_:
		_run(delta)
	queue_redraw()


func _run(delta: float) -> void:
	if _boost and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_boost = false
	if GameState.bin <= 0.0 or economy.press_limit_hit():
		_done = true
	var pouring: bool = not _done and scale.x > 0.9
	_tilt = move_toward(_tilt, 1.0 if pouring else 0.0, delta * 5.0)
	economy.machine_pour = pouring
	economy.machine_boost = 1.8 if _boost else 1.0
	_hop = lerpf(_hop, (0.9 if _boost else 0.6) if pouring else 0.0, clampf(delta * (4.0 if pouring else 6.0), 0.0, 1.0))
	_spin += delta * (9.0 if _boost else 5.0) * maxf(_hop, 0.08)
	# 모래 → 돈
	var sand: float = economy.machine_out
	economy.machine_out = 0.0
	_pend += sand * GameState.sand_price() * GameState.haggle_bonus()
	var flowing := _hop > 0.06 or pouring
	while _pend >= _coin_val or (not flowing and _pend > 0.0):
		var v := minf(_pend, _coin_val)
		_pend -= v
		_coins.append({"v": v, "u": -0.05 * float(_in_pipe()), "r": randf() * TAU})
		if _coins.size() > 90:
			break
	if GameState.sacks > _sacks_seen:
		_got_sacks += GameState.sacks - _sacks_seen
	_sacks_seen = GameState.sacks
	for c in _coins:
		if c.has("rest"):
			continue
		if not c.has("pos"):
			c["u"] += delta * 1.9
			if c["u"] >= 1.0:
				c["pos"] = PIPE[3]
				c["vel"] = Vector2(randf_range(-46, 22), randf_range(10, 40))
		else:
			c["vel"] += Vector2(0, 420) * delta
			c["pos"] += c["vel"] * delta
			c["r"] += delta * 9.0
			if c["pos"].x < 29.0 or c["pos"].x > 121.0:
				c["pos"].x = clampf(c["pos"].x, 29.0, 121.0)
				c["vel"].x *= -0.5
			var fl := FLOOR_Y - _pile(c["pos"].x)
			if c["pos"].y >= fl and c["vel"].y > 0.0:
				c["pos"].y = fl
				if not c.has("paid"):
					c["paid"] = true
					_combo += 1
					_pay(float(c["v"]))
					c["v"] = 0.0
					Sfx.play("coins", minf(1.7, 0.95 + 0.035 * _combo), -9.0)
				if c["vel"].y < 60.0:
					c["rest"] = true
				else:
					c["vel"] = Vector2(c["vel"].x * 0.5, -c["vel"].y * 0.36)
	_sum.text = ("+%s" % GameState.fmt(_got)) if mode == "money" or _got > 0.0 else "포대 +%d" % _got_sacks
	_hint.text = "꾹 누르면 더 빨리!" if pouring and not _boost else ""
	var busy := pouring or _pend > 0.0 or _coins.any(func(c): return not c.has("rest"))
	if busy:
		_end_t = 0.0
	else:
		_end_t += delta
		if _end_t > 0.7:
			close()


func _in_pipe() -> int:
	var n := 0
	for c in _coins:
		if not c.has("pos") and c["u"] < 0.05:
			n += 1
	return n


## 그 자리에 쌓인 동전 높이
func _pile(x: float) -> float:
	var n := 0
	for c in _coins:
		if c.has("rest") and absf(c["pos"].x - x) < 7.0:
			n += 1
	return minf(9.0, n * 1.6)


func _along(u: float) -> Vector2:
	var tot := 0.0
	for i in 3:
		tot += PIPE[i].distance_to(PIPE[i + 1])
	var d := clampf(u, 0.0, 1.0) * tot
	for i in 3:
		var l: float = PIPE[i].distance_to(PIPE[i + 1])
		if d <= l:
			return PIPE[i].lerp(PIPE[i + 1], d / l)
		d -= l
	return PIPE[3]


func _put(n: String, at := Vector2.ZERO) -> void:
	draw_texture_rect(_tex[n], Rect2(at * S, _tex[n].get_size() * S), false)


func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(Vector2(x, y) * S, Vector2(w, h) * S), c)


func _spr(n: String, center: Vector2, rot: float) -> void:
	draw_set_transform(center * S, rot, Vector2.ONE)
	var sz: Vector2 = _tex[n].get_size() * S
	draw_texture_rect(_tex[n], Rect2(-sz * 0.5, sz), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	draw_style_box(_back(), Rect2(Vector2(-14, -34), size + Vector2(28, 48)))
	# 깔때기 안쪽 + 찬 모래
	draw_colored_polygon(PackedVector2Array([Vector2(36, 43) * S, Vector2(114, 43) * S, Vector2(83, 75) * S, Vector2(66, 75) * S]), Color(0.16, 0.1, 0.07))
	if _hop > 0.02:
		var top := 74.0 - 27.0 * _hop
		var hw := 9.0 + (74.0 - top) * 0.98
		draw_colored_polygon(PackedVector2Array([Vector2(75 - hw, top) * S, Vector2(75, top - 3.0) * S, Vector2(75 + hw, top) * S, Vector2(83, 74) * S, Vector2(67, 74) * S]), SAND)
		for k in 10:
			var yy := top + 2.0 + fmod(k * 7.3 + _t * 14.0, maxf(1.0, 72.0 - top))
			_px(75.0 + sin(k * 2.4) * hw * 0.6 * (74.0 - yy) / maxf(1.0, 74.0 - top), yy, 1.5, 1.5, SAND_D)
	# 창 속: 톱니 + 떨어지는 모래가 금빛으로
	draw_circle(Vector2(75, 111) * S, 19.0 * S, Color(0.13, 0.09, 0.08))
	if _hop > 0.05:
		for k in 16:
			var f := fmod(_t * 1.7 + k * 0.0625, 1.0)
			_px(74.0 + sin(k * 1.9 + f * 5.0) * (3.0 + 9.0 * f), 94.0 + 33.0 * f, 2.0, 2.0, SAND.lerp(Color(1.0, 0.85, 0.3), f))
	_spr("gear_a", Vector2(69, 107), _spin)
	_spr("gear_b", Vector2(85, 119), -_spin * 1.5)
	_put("tray_back")
	for c in _coins:
		if c.has("pos"):
			_spr("coin", c["pos"], 0.0 if c.has("rest") else sin(c["r"]) * 0.6)
		elif c["u"] > 0.0:
			_spr("coin", _along(c["u"]), c["u"] * 14.0)
	if mode == "sack" and _got_sacks > 0:
		for k in mini(_got_sacks, 7):
			draw_texture_rect(UISkin.icon("sack"), Rect2(Vector2(26 + k * 14, 169) * S, Vector2(16, 16) * S), false)
	_put("body")
	_put("glass")
	_put("tray_front")
	# 통: 기울여 붓기
	var rot := lerpf(0.0, 1.15, _tilt) + sin(_t * 22.0) * 0.03 * _tilt
	var jp := Vector2(38, 18) + Vector2(sin(_t * 3.0) * 0.6, 0)
	if _tilt > 0.6:
		var mouth := jp + Vector2(18, 0).rotated(rot)
		for k in 26:
			var f := fmod(_t * 2.6 + k / 26.0, 1.0)
			var w := 5.0 if _boost else 3.0
			_px(mouth.x + f * 16.0 + sin(k * 3.1) * w, mouth.y + (52.0 - mouth.y) * f * f, 2.2, 2.6, SAND if k % 3 else SAND_D)
	_spr("jar", jp, rot)


var _sb: StyleBoxFlat
func _back() -> StyleBoxFlat:
	if _sb == null:
		_sb = StyleBoxFlat.new()
		_sb.bg_color = Color(0.2, 0.11, 0.07, 0.86)
		_sb.border_color = Color(0.93, 0.7, 0.28)
		_sb.set_border_width_all(4)
		_sb.set_corner_radius_all(16)
		_sb.shadow_color = Color(0, 0, 0, 0.45)
		_sb.shadow_size = 14
	return _sb
