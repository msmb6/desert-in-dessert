extends Control
## 화면 왼쪽 아래 모래 통.
## 흡입하면 위에서 모래 알갱이가 떨어지며 차오릅니다.
## 통을 누르고 있으면 바로 비워집니다 (판매 기계에 부음). 창은 뜨지 않음.

signal clicked

const JAR := Rect2(28, 18, 94, 150)      # 통 안쪽 영역 (이 Control 기준)
const U := 2.0                           # 그림 1칸 = 2px (tools/make_bin.py)
const BACK := preload("res://assets/ui/bin/back.png")
const FRONT := preload("res://assets/ui/bin/front.png")
const SAND_TEX := preload("res://assets/ui/bin/sand.png")
const SAND := Color(0.86, 0.7, 0.47)

var economy: Node
var grains: Array = []     # {pos, vel}
var _t := 0.0
var _press := 0.0          # 누르는 동안 살짝 눌리는 연출
var _holding := false
var _font: Font
var _strip := UISkin.strip()


func _ready() -> void:
	custom_minimum_size = Vector2(150, 205)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = custom_minimum_size
	pivot_offset = Vector2(75, 168)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "눌러서 판매 기계에 모래 붓기"
	_font = get_theme_default_font()
	var back := Control.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.show_behind_parent = true
	back.draw.connect(_draw_back.bind(back))
	add_child(back)


func add_grains(n: int) -> void:
	for k in mini(n, 12):
		if grains.size() > 120:
			return
		grains.append({"pos": Vector2(JAR.position.x + randf() * JAR.size.x, JAR.position.y - 14 - randf() * 10),
			"vel": Vector2(randf_range(-10, 10), randf_range(40, 90))})


var _draining := false   # 한 번 누르면 다 빌 때까지 계속 비움 (다시 누르면 멈춤)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			clicked.emit()      # 판매 기계가 화면 가운데로 (12/23)
		accept_event()   # 통 위 클릭은 모래를 빨아들이지 않음


func _set_holding(on: bool) -> void:
	_holding = on
	if economy:
		economy.bin_pour = on or _draining


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("bin_view", _pt0)


func _process_body(delta: float) -> void:
	_t += delta
	# 통 밖에서 버튼을 떼도 멈추게
	if _holding and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_set_holding(false)
	# 한 번 눌러 비우기는 통 하나 분량까지만 — 그만큼 비웠으면(계속 파서 통이 다시 차도) 비우기를 끝냄 (12/15)
	if _draining and (GameState.bin <= 0.0 or (economy and economy.press_limit_hit())):
		_draining = false
		_set_holding(_holding)
	if economy:
		economy.bin_pour = _holding or _draining
	_press = lerpf(_press, 1.0 if _holding else 0.0, clampf(delta * 12.0, 0.0, 1.0))
	scale = Vector2.ONE * (1.0 - _press * 0.03)
	rotation = 0.0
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


## 안 변하는 것(통 뒷면)은 한 번만 그림. 매 프레임 다시 그리면 그래픽 자원을 초당 수천 개씩 만들고 지움 (12/23 검수)
func _draw_back(c: Control) -> void:
	c.draw_texture_rect(BACK, Rect2(Vector2.ZERO, BACK.get_size() * U), false)


func _draw() -> void:
	var r: float = economy.fill_ratio() if economy else 0.0
	var full: bool = economy != null and economy.is_full()
	var pouring: bool = economy != null and economy.pouring
	# 모래: 가운데가 봉긋한 더미, 비우는 중엔 가운데가 꺼짐
	var h := JAR.size.y * r
	if h > 0.5:
		var bump := minf(h * 0.5, 7.0) * minf(1.0, (1.0 - r) * 8.0)      # 꽉 차면 평평하게
		if pouring:
			bump = -minf(h * 0.6, 14.0)
		var cols := int(JAR.size.x / U)
		for k in cols:
			var d := (k + 0.5) / cols * 2.0 - 1.0
			var y := snappedf(JAR.end.y - h - bump * (1.0 - d * d) + bump * 0.5 + sin(k * 0.55 + _t * 1.4) * 0.8, U)
			y = clampf(y, JAR.position.y, JAR.end.y)
			var x := JAR.position.x + k * U
			var hh := JAR.end.y - y
			if hh > 0.0:
				draw_texture_rect_region(SAND_TEX, Rect2(x, y, U, hh), Rect2(k, (y - JAR.position.y) / U, 1, hh / U))
				draw_rect(Rect2(x, y, U, minf(U, hh)), SAND.lightened(0.45))
				draw_rect(Rect2(x, y + U, U, minf(U, maxf(0.0, hh - U))), SAND.lightened(0.2))
	for g in grains:
		draw_rect(Rect2((g["pos"] as Vector2).snapped(Vector2(U, U)), Vector2(4, 4)), SAND.lightened(0.15))
	# 가득 차면 빨갛게 깜빡, 누르고 있으면 밝게
	if _holding:
		draw_rect(JAR.grow(2), Color(1, 0.95, 0.6), false, 4.0)
	elif full:
		draw_rect(JAR, Color(1, 0.25, 0.12, 0.2 + (0.18 * sin(_t * 7.0) if GameState.settings.get("shake", true) else 0.0)))
	draw_texture_rect(FRONT, Rect2(Vector2.ZERO, FRONT.get_size() * U), false)      # 테·받침은 맨 위에
	# 글자
	var cap := GameState.bin_capacity()
	var txt := "%s / %s" % [GameState.fmt(GameState.bin), GameState.fmt(cap)]
	var ty := JAR.position.y - 26.0
	var hover := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	if hover:    # 숫자는 마우스를 올렸을 때만 (통 그림으로 얼마나 찼는지 보임 — 12/14 UI 줄이기)
		draw_string_outline(_font, Vector2(0, ty), txt, HORIZONTAL_ALIGNMENT_CENTER, 150, 15, 5, Color(0, 0, 0, 0.8))
		draw_string(_font, Vector2(0, ty), txt, HORIZONTAL_ALIGNMENT_CENTER, 150, 15, Color(1, 0.95, 0.85))
	var mid := JAR.position.y + JAR.size.y * 0.45
	if full and not pouring:
		_center_text("가득! 누르기", mid, 15, Color(1, 0.75, 0.5))
	elif r > 0.0 and r < 1.0 and hover and not pouring:
		_center_text("눌러서 팔기", JAR.position.y + 15, 14, Color(1, 0.95, 0.85))


func _center_text(t: String, y: float, fs: int, col: Color) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 10.0
	draw_style_box(_strip, Rect2(75.0 - w * 0.5, y - fs - 1.0, w, fs + 8.0))      # 모래 위의 주황 글씨가 안 읽혀서 어두운 띠 (자동 작업 162)
	draw_string(_font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, 150, fs, col)
