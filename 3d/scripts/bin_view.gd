extends Control
## 화면 왼쪽 아래 모래 통.
## 흡입하면 위에서 모래 알갱이가 떨어지며 차오릅니다.
## 통을 누르고 있으면 바로 비워집니다 (밑의 파이프로 빨려 나가 포대자루의 봉투에 담김). 창은 뜨지 않음.

signal clicked

const JAR := Rect2(28, 18, 94, 150)      # 통 안쪽 영역 (이 Control 기준)
var _frame := UISkin.window("", 0)
const SAND := Color(0.86, 0.7, 0.47)
const SAND_DARK := Color(0.7, 0.53, 0.33)
const PIPE_W := 14.0                     # 파이프 굵기
const PIPE_COLOR := Color(0.45, 0.42, 0.4)
const PIPE_DARK := Color(0.28, 0.26, 0.25)

var economy: Node
var grains: Array = []     # {pos, vel}
var _t := 0.0
var _press := 0.0          # 누르는 동안 살짝 눌리는 연출
var _holding := false
var _font: Font


func _ready() -> void:
	custom_minimum_size = Vector2(150, 205)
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


## 파이프 경로: 통 바닥 가운데 → 아래로 → 오른쪽으로 빠져나감
func _pipe_points() -> PackedVector2Array:
	var cx := JAR.position.x + JAR.size.x * 0.5
	var y0 := JAR.end.y + 6.0
	return PackedVector2Array([Vector2(cx, y0 - 6.0), Vector2(cx, y0 + 12.0), Vector2(cx + 16.0, y0 + 20.0), Vector2(160.0, y0 + 20.0)])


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


## 경로 위의 위치 (0~1)
func _along(pts: PackedVector2Array, u: float) -> Vector2:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var d := u * total
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if d <= seg:
			return pts[i].lerp(pts[i + 1], d / maxf(0.001, seg))
		d -= seg
	return pts[pts.size() - 1]


## 안 변하는 것(파이프·통 뒷면)은 한 번만 그림. 매 프레임 다시 그리면 그래픽 자원을 초당 수천 개씩 만들고 지움 (12/23 검수)
func _draw_back(c: Control) -> void:
	var pts := _pipe_points()
	c.draw_polyline(pts, PIPE_DARK, PIPE_W + 4.0, true)
	c.draw_polyline(pts, PIPE_COLOR, PIPE_W, true)
	c.draw_polyline(pts, PIPE_COLOR.lightened(0.25), 3.0, true)   # 윗쪽 반사광
	c.draw_style_box(_frame, JAR.grow(14))
	c.draw_rect(JAR, Color(0.2, 0.14, 0.1, 0.95))


func _draw() -> void:
	var r: float = economy.fill_ratio() if economy else 0.0
	var full: bool = economy != null and economy.is_full()
	var pouring: bool = economy != null and economy.pouring
	var pts := _pipe_points()
	# 모래
	var h := JAR.size.y * r
	var cx := JAR.position.x + JAR.size.x * 0.5
	if h > 0.5:
		var sr := Rect2(JAR.position.x, JAR.end.y - h, JAR.size.x, h)
		draw_rect(sr, SAND)
		for k in 14:   # 알갱이 무늬
			var px := sr.position.x + fmod(k * 37.3, sr.size.x)
			var py := sr.position.y + fmod(k * 23.7 + 5.0, maxf(1.0, sr.size.y))
			draw_rect(Rect2(px, py, 3, 3), SAND_DARK)
		# 윗면: 평소엔 살짝 물결, 비우는 중엔 가운데가 깔때기처럼 꺼짐 (밑으로 빨려 나감)
		var surf := PackedVector2Array()
		var dip := minf(h, 14.0) if pouring else 0.0
		for k in 17:
			var x := sr.position.x + sr.size.x * k / 16.0
			var d := absf(x - cx) / (sr.size.x * 0.5)
			var y := sr.position.y + sin(k * 0.65 + _t * 2.0) * 1.5 + dip * maxf(0.0, 1.0 - d * 1.6)
			surf.append(Vector2(x, y))
		if dip > 0.0:
			# 꺼진 부분은 통 배경색으로 덮어서 움푹하게
			for k in 16:
				draw_rect(Rect2(surf[k].x, sr.position.y - 2.0, surf[k + 1].x - surf[k].x, maxf(0.0, (surf[k].y + surf[k + 1].y) * 0.5 - sr.position.y + 2.0)), Color(0.25, 0.2, 0.17))
		for k in 16:
			draw_line(surf[k], surf[k + 1], SAND.lightened(0.2), 2.0)
		if pouring:
			# 통 안에서 바닥 구멍으로 빨려 내려가는 줄기
			for k in 8:
				var tt := fmod(_t * 2.5 + k * 0.125, 1.0)
				var y := lerpf(sr.position.y + dip, JAR.end.y, tt)
				var x := cx + sin(tt * 9.0 + k) * 6.0 * (1.0 - tt)
				draw_rect(Rect2(x - 2, y, 4, 4), SAND_DARK.lightened(0.1))
	for g in grains:
		draw_rect(Rect2(g["pos"], Vector2(3, 3)), SAND.lightened(0.1))
	# 바닥 구멍
	draw_rect(Rect2(cx - PIPE_W * 0.5, JAR.end.y - 2.0, PIPE_W, 4.0), PIPE_DARK)
	# 파이프 속을 지나가는 모래
	if pouring:
		for k in 14:
			var u := fmod(_t * 1.6 + k / 14.0, 1.0)
			var p := _along(pts, u)
			draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5, 5)), SAND)
		# 파이프 끝에서 뿜어져 나감
		var end := pts[pts.size() - 1]
		for k in 6:
			var tt := fmod(_t * 3.0 + k / 6.0, 1.0)
			draw_rect(Rect2(end + Vector2(tt * 18.0, (tt * tt) * 10.0 - 2.0 + sin(k * 2.0) * 3.0), Vector2(3, 3)), SAND.lightened(0.1))
	# 통 테두리 (가득 차면 빨갛게 깜빡, 누르고 있으면 밝게)
	var edge := Color(0.95, 0.85, 0.7)
	if _holding:
		edge = Color(1, 0.95, 0.6)
	elif full:
		edge = Color(1, 0.3, 0.2).lerp(edge, 0.5 + 0.5 * sin(_t * 8.0))
	if _holding or full:
		draw_rect(JAR.grow(3), edge, false, 3.0)
	# 통 위 눈금 (25%마다)
	for k in range(1, 4):
		var gy := JAR.end.y - JAR.size.y * k / 4.0
		draw_line(Vector2(JAR.end.x - 10, gy), Vector2(JAR.end.x - 2, gy), Color(1, 0.9, 0.7, 0.45), 2.0)
	# 글자
	var cap := GameState.bin_capacity()
	var txt := "%s / %s" % [GameState.fmt(GameState.bin), GameState.fmt(cap)]
	var ty := JAR.end.y + 46.0
	var hover := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	if hover:    # 숫자는 마우스를 올렸을 때만 (통 그림으로 얼마나 찼는지 보임 — 12/14 UI 줄이기)
		draw_string_outline(_font, Vector2(0, ty), txt, HORIZONTAL_ALIGNMENT_CENTER, 150, 15, 5, Color(0, 0, 0, 0.8))
		draw_string(_font, Vector2(0, ty), txt, HORIZONTAL_ALIGNMENT_CENTER, 150, 15, Color(1, 0.95, 0.85))
	var mid := JAR.position.y + JAR.size.y * 0.45
	if full and not pouring:
		_center_text("가득! 누르기", mid, 15, Color(1, 0.75, 0.5))
	elif r > 0.0 and r < 1.0 and hover and not pouring:
		_center_text("눌러서 팔기", JAR.position.y + 14, 12, Color(1, 0.95, 0.85))


func _center_text(t: String, y: float, fs: int, col: Color) -> void:
	draw_string_outline(_font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, 150, fs, 5, Color(0, 0, 0, 0.9))
	draw_string(_font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, 150, fs, col)
