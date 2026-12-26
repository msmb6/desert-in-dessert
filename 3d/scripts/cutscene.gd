class_name Cutscene
extends CanvasLayer
## 만화 컷신 플레이어. 화면을 클릭(또는 Space/Enter)하면 다음 컷으로 넘어갑니다.

signal finished(id: String)

## 말하는 사람마다 이름 색 (밝은 말풍선 위에서 읽히는 진한 색)
const WHO_COLOR := {"네페르": Color(0.1, 0.42, 0.62), "세크메트": Color(0.78, 0.18, 0.24), "레일라": Color(0.62, 0.36, 0.02),
	"미우": Color(0.85, 0.42, 0.12), "우유": Color(0.36, 0.46, 0.52), "초코": Color(0.45, 0.26, 0.16), "호두": Color(0.5, 0.4, 0.1), "카라멜": Color(0.72, 0.34, 0.3)}
const PANEL_SIZE := Vector2(800, 450)

var _id := ""
var _panels: Array = []
var _index := 0
var _busy := false
var _tween: Tween

var root := Control.new()
var frame := PanelContainer.new()
var image := TextureRect.new()
var placeholder := Label.new()
var speaker := Label.new()
var text := Label.new()
var counter := Label.new()
var hint := Label.new()
var skip := Button.new()
var _t := 0.0


func _ready() -> void:
	layer = 20
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(_on_gui_input)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE   # 배경이 클릭을 가로채지 않도록 (클릭 = 다음 컷)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	# 만화 칸 (흰 테두리 + 검은 외곽선)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1)
	sb.border_color = Color(0.08, 0.05, 0.04)
	sb.set_border_width_all(5)
	sb.set_content_margin_all(8)
	frame.add_theme_stylebox_override("panel", sb)
	vbox.add_child(frame)

	var holder := Control.new()
	holder.custom_minimum_size = PANEL_SIZE
	frame.add_child(holder)

	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.clip_contents = true
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # 도트 그림이 뭉개지지 않게
	holder.add_child(image)

	placeholder.set_anchors_preset(Control.PRESET_FULL_RECT)
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	placeholder.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	placeholder.add_theme_font_size_override("font_size", 22)
	holder.add_child(placeholder)

	# 대사 상자
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UISkin.window("light", 18))
	box.custom_minimum_size = Vector2(PANEL_SIZE.x + 16, 134)   # 이름 + 두 줄 높이로 고정: 대사 길이에 따라 그림이 위아래로 움찔거리지 않게 (12/23)
	vbox.add_child(box)

	var tv := VBoxContainer.new()
	box.add_child(tv)
	speaker.add_theme_color_override("font_color", Color(0.85, 0.42, 0.12))
	speaker.add_theme_font_size_override("font_size", 20)
	tv.add_child(speaker)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(PANEL_SIZE.x - 16, 0)
	text.add_theme_color_override("font_color", Color(0.12, 0.08, 0.06))
	text.add_theme_font_size_override("font_size", 22)
	tv.add_child(text)

	var bottom := HBoxContainer.new()
	vbox.add_child(bottom)
	counter.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(counter)
	hint.text = "클릭하여 계속 ▶"
	hint.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	bottom.add_child(hint)

	skip.text = "건너뛰기 ▶▶"
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -190
	skip.offset_right = -20
	skip.offset_top = 20
	skip.offset_bottom = 64
	skip.focus_mode = Control.FOCUS_NONE
	UISkin.button(skip, "gold", 16)
	skip.icon = UISkin.icon("play")
	skip.add_theme_constant_override("icon_max_width", 22)
	skip.text = "건너뛰기"
	skip.pressed.connect(_finish)
	root.add_child(skip)

	_ignore_mouse(center)


func _ignore_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse(c)


var _guard := -1

func play(id: String) -> void:
	_id = id
	_panels = Comics.panels(id)
	_index = 0
	if _panels.is_empty():
		finished.emit(id)
		return
	visible = true
	_guard = GameState.click_guard()
	_show_panel(true)


func _show_panel(first: bool) -> void:
	var p: Dictionary = _panels[_index]
	var path: String = p.get("image", "")
	if path != "" and ResourceLoader.exists(path):
		image.texture = Comics.fit(path, 16.0 / 9.0)
		placeholder.text = ""
	else:
		image.texture = null
		placeholder.text = "[ 그림 자리 ]\n%s" % path
	var who: String = p.get("speaker", "")
	speaker.text = who
	speaker.add_theme_color_override("font_color", WHO_COLOR.get(who, Color(0.85, 0.42, 0.12)))
	speaker.visible = who != ""
	text.text = p.get("text", "")
	counter.text = "%d / %d" % [_index + 1, _panels.size()]
	hint.text = "클릭하여 계속 ▶" if _index < _panels.size() - 1 else "클릭하여 닫기 ▶"

	# 컷 전환 연출: 살짝 아래에서 올라오며 나타남
	_busy = true
	frame.modulate.a = 0.0
	text.visible_ratio = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	var tw := _tween
	tw.tween_property(frame, "modulate:a", 1.0, 0.25 if first else 0.18)
	tw.tween_property(text, "visible_ratio", 1.0, clampf(text.text.length() * 0.02, 0.2, 1.2))
	tw.chain().tween_callback(func(): _busy = false)


func _on_gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if GameState.click_ignored(_guard):      # 산을 연타하던 손이면 멎을 때까지 안 넘김 (클리어 만화 세 컷이 2초 만에 지나갔음 — 자동 작업 177)
			return
		_guard = -1
		_advance()


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT]:
			_advance()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE:
			_finish()
			get_viewport().set_input_as_handled()


func _advance() -> void:
	if _busy:
		# 글자 출력 중이면 먼저 전부 보여주기
		if _tween:
			_tween.kill()
		text.visible_ratio = 1.0
		frame.modulate.a = 1.0
		_busy = false
		return
	_index += 1
	if _index >= _panels.size():
		_finish()
	else:
		_show_panel(false)


func _finish() -> void:
	if not visible:
		return
	visible = false
	finished.emit(_id)


var _blip_t := 0.0

func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("cutscene", _pt0)


func _process_body(delta: float) -> void:
	if visible:
		_t += delta
		hint.modulate.a = 0.55 + 0.45 * sin(_t * 4.0)
		if text.visible_ratio < 1.0 and speaker.visible:
			_blip_t -= delta
			if _blip_t <= 0.0:
				_blip_t = 0.07
				var pitch: float = {"네페르": 0.9, "세크메트": 1.15, "레일라": 1.3, "미우": 1.6, "우유": 1.4, "초코": 1.2, "호두": 1.3, "카라멜": 1.7}.get(speaker.text, 1.0)
				Sfx.play("blip", pitch + randf_range(-0.05, 0.05), -15.0)
