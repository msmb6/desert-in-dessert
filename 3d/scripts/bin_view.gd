extends Control
## 화면 왼쪽 아래 모래 통.
## 흡입하면 위에서 모래 알갱이가 떨어지며 차오르고, 누르고 있으면(또는 E키) 기울여서 비웁니다.

const JAR := Rect2(28, 18, 94, 150)      # 통 안쪽 영역 (이 Control 기준)
const SAND := Color(0.86, 0.7, 0.47)
const SAND_DARK := Color(0.7, 0.53, 0.33)

var economy: Node
var grains: Array = []     # {pos, vel}
var _t := 0.0
var _tilt := 0.0
var _font: Font


func _ready() -> void:
	custom_minimum_size = Vector2(150, 205)
	size = custom_minimum_size
	pivot_offset = Vector2(75, 168)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "누르고 있으면 통을 비워요 (E키)"
	_font = get_theme_default_font()


func add_grains(n: int) -> void:
	for k in mini(n, 12):
		if grains.size() > 120:
			return
		grains.append({"pos": Vector2(JAR.position.x + randf() * JAR.size.x, JAR.position.y - 14 - randf() * 10),
			"vel": Vector2(randf_range(-10, 10), randf_range(40, 90))})


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if economy:
			economy.manual_pour = (e as InputEventMouseButton).pressed
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and economy and not Input.is_key_pressed(KEY_E):
		economy.manual_pour = false


func _process(delta: float) -> void:
	_t += delta
	var pouring: bool = economy != null and economy.pouring
	_tilt = lerpf(_tilt, -0.6 if pouring else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	rotation = _tilt
	var fill_y := _fill_y()
	for k in range(grains.size() - 1, -1, -1):
		var g: Dictionary = grains[k]
		g["vel"] = g["vel"] + Vector2(0, 500.0 * delta)
		g["pos"] = g["pos"] + g["vel"] * delta
		if g["pos"].y >= fill_y:
			grains.remove_at(k)
	queue_redraw()


func _fill_y() -> float:
	var r: float = economy.fill_ratio() if economy else 0.0
	return JAR.end.y - JAR.size.y * r


func _draw() -> void:
	var r: float = economy.fill_ratio() if economy else 0.0
	var full: bool = economy != null and economy.is_full()
	# 통 뒷면
	draw_rect(JAR.grow(6), Color(0.15, 0.1, 0.07, 0.85))
	draw_rect(JAR, Color(0.25, 0.2, 0.17, 0.9))
	# 모래
	var h := JAR.size.y * r
	if h > 0.5:
		var sr := Rect2(JAR.position.x, JAR.end.y - h, JAR.size.x, h)
		draw_rect(sr, SAND)
		for k in 14:   # 알갱이 무늬
			var px := sr.position.x + fmod(k * 37.3, sr.size.x)
			var py := sr.position.y + fmod(k * 23.7 + 5.0, maxf(1.0, sr.size.y))
			draw_rect(Rect2(px, py, 3, 3), SAND_DARK)
		# 윗면을 살짝 물결치게
		var wave := PackedVector2Array()
		for k in 9:
			var x := sr.position.x + sr.size.x * k / 8.0
			wave.append(Vector2(x, sr.position.y + sin(k * 1.3 + _t * 2.0) * 1.5))
		draw_polyline(wave, SAND.lightened(0.2), 2.0)
	for g in grains:
		draw_rect(Rect2(g["pos"], Vector2(3, 3)), SAND.lightened(0.1))
	# 붓는 중: 통 입구에서 흘러내림
	if economy and economy.pouring:
		for k in 10:
			var tt := fmod(_t * 3.0 + k * 0.1, 1.0)
			draw_rect(Rect2(Vector2(JAR.position.x - 6 - tt * 30, JAR.position.y - 4 + tt * tt * 120), Vector2(4, 4)), SAND)
	# 통 테두리 (가득 차면 빨갛게 깜빡)
	var edge := Color(0.95, 0.85, 0.7)
	if full:
		edge = Color(1, 0.3, 0.2).lerp(edge, 0.5 + 0.5 * sin(_t * 8.0))
	draw_rect(JAR.grow(6), edge, false, 4.0)
	draw_line(Vector2(JAR.position.x - 10, JAR.position.y - 6), Vector2(JAR.end.x + 10, JAR.position.y - 6), edge, 4.0)
	# 글자
	var cap := GameState.bin_capacity()
	var txt := "%s / %s" % [GameState.fmt(GameState.bin), GameState.fmt(cap)]
	draw_string_outline(_font, Vector2(0, JAR.end.y + 26), txt, HORIZONTAL_ALIGNMENT_CENTER, 150, 15, 5, Color(0, 0, 0, 0.8))
	draw_string(_font, Vector2(0, JAR.end.y + 26), txt, HORIZONTAL_ALIGNMENT_CENTER, 150, 15, Color(1, 0.95, 0.85))
	if full:
		var warn := "가득 참! 누르거나 E키"
		draw_string_outline(_font, Vector2(0, JAR.position.y + JAR.size.y * 0.45), warn, HORIZONTAL_ALIGNMENT_CENTER, 150, 14, 5, Color(0, 0, 0, 0.9))
		draw_string(_font, Vector2(0, JAR.position.y + JAR.size.y * 0.45), warn, HORIZONTAL_ALIGNMENT_CENTER, 150, 14, Color(1, 0.75, 0.5))
	elif economy and economy.auto_pouring:
		draw_string(_font, Vector2(0, JAR.position.y + 14), "자동 배출 중", HORIZONTAL_ALIGNMENT_CENTER, 150, 13, Color(0.8, 0.95, 1))
