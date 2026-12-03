extends CanvasLayer
## 타이틀 화면 / ESC 일시정지 메뉴 / 환경설정
##   타이틀: 게임 시작 · 환경설정 · 나가기 (뒤에서는 모래산이 천천히 돌아감)
##   ESC: 계속하기 · 환경설정 · 타이틀로 · 나가기 (게임 일시정지)

signal start_game

var mode := ""                  # "title" / "pause" / ""
var root := Control.new()
var dim := ColorRect.new()
var title_box := VBoxContainer.new()
var pause_box := PanelContainer.new()
var settings_box := PanelContainer.new()
var _settings_from := ""        # 환경설정을 어디서 열었는지 (뒤로 가기용)
var _w := {}


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS   # 게임이 멈춰 있어도 메뉴는 동작
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_build_title()
	_build_pause()
	_build_settings()
	visible = false


# ── 공통 모양 ──────────────────────────────────────────────
func _sb(bg: Color, border: Color, bw := 3, radius := 16, margin := 22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


func _lab(text: String, size: int, color := Color(1, 0.95, 0.85)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _btn(text: String, cb: Callable, size := 20, min_w := 280.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(min_w, 52)
	b.add_theme_font_size_override("font_size", size)
	var br := Color(0.4, 0.25, 0.1)
	b.add_theme_stylebox_override("normal", _sb(Color(0.85, 0.6, 0.25), br, 2, 10, 8))
	b.add_theme_stylebox_override("hover", _sb(Color(0.97, 0.72, 0.32), br, 2, 10, 8))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.7, 0.45, 0.18), br, 2, 10, 8))
	b.add_theme_stylebox_override("disabled", _sb(Color(0.3, 0.25, 0.2), br, 2, 10, 8))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, Color(0.15, 0.08, 0.03))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


func _centered(c: Control) -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cc)
	cc.add_child(c)


# ── 타이틀 ────────────────────────────────────────────────
func _build_title() -> void:
	title_box.add_theme_constant_override("separation", 14)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_centered(title_box)
	var t := _lab("Desert in Dessert", 64, Color(1, 0.88, 0.55))
	t.add_theme_constant_override("outline_size", 18)
	t.add_theme_color_override("font_outline_color", Color(0.3, 0.15, 0.05))
	title_box.add_child(t)
	var sub := _lab("사막에서 바늘 찾기", 24, Color(1, 0.95, 0.85))
	sub.add_theme_constant_override("outline_size", 10)
	sub.add_theme_color_override("font_outline_color", Color(0.3, 0.15, 0.05))
	title_box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 30)
	title_box.add_child(gap)
	_w["start"] = _btn("게임 시작", _on_start, 24)
	title_box.add_child(_w["start"])
	title_box.add_child(_btn("환경설정", _open_settings.bind("title")))
	title_box.add_child(_btn("나가기", _quit))
	var hint := _lab("저장은 자동으로 돼요 · 게임 중 ESC: 메뉴", 14, Color(1, 0.95, 0.85, 0.85))
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	title_box.add_child(hint)


# ── 일시정지 ───────────────────────────────────────────────
func _build_pause() -> void:
	pause_box.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.1, 0.07, 0.97), Color(0.8, 0.58, 0.3)))
	_centered(pause_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pause_box.add_child(v)
	v.add_child(_lab("일시정지", 34, Color(1, 0.8, 0.45)))
	v.add_child(_btn("계속하기  (ESC)", close_menu))
	v.add_child(_btn("환경설정", _open_settings.bind("pause")))
	v.add_child(_btn("타이틀로", _to_title))
	v.add_child(_btn("나가기", _quit))


# ── 환경설정 ───────────────────────────────────────────────
func _build_settings() -> void:
	settings_box.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.1, 0.07, 0.97), Color(0.8, 0.58, 0.3)))
	settings_box.custom_minimum_size = Vector2(560, 0)
	_centered(settings_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	settings_box.add_child(v)
	v.add_child(_lab("환경설정", 32, Color(1, 0.8, 0.45)))
	_w["intro"] = _toggle_row(v, "스테이지 시작 연출 (산 한 바퀴)", "intro")
	_w["shadows"] = _toggle_row(v, "그림자 (끄면 가벼워짐)", "shadows")
	_w["fullscreen"] = _toggle_row(v, "전체 화면", "fullscreen")
	_w["shake"] = _toggle_row(v, "화면 흔들림", "shake")
	# 음량
	var vh := HBoxContainer.new()
	v.add_child(vh)
	var vl := _lab("전체 음량", 18)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vh.add_child(vl)
	var vs := HSlider.new()
	vs.min_value = 0.0
	vs.max_value = 1.0
	vs.step = 0.05
	vs.custom_minimum_size = Vector2(170, 30)
	vs.focus_mode = Control.FOCUS_NONE
	vs.value_changed.connect(_on_volume)
	vh.add_child(vs)
	_w["vol"] = vs
	_w["vol_l"] = _lab("", 16)
	vh.add_child(_w["vol_l"])
	var mh := HBoxContainer.new()
	v.add_child(mh)
	var ml := _lab("배경 음악", 18)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mh.add_child(ml)
	var ms := HSlider.new()
	ms.min_value = 0.0
	ms.max_value = 1.0
	ms.step = 0.05
	ms.custom_minimum_size = Vector2(170, 30)
	ms.focus_mode = Control.FOCUS_NONE
	ms.value_changed.connect(_on_music)
	mh.add_child(ms)
	_w["mus"] = ms
	_w["mus_l"] = _lab("", 16)
	mh.add_child(_w["mus_l"])
	# 숫자 표기
	var nh := HBoxContainer.new()
	v.add_child(nh)
	var nl := _lab("숫자 표기", 18)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nh.add_child(nl)
	_w["notation"] = _btn("", _cycle_notation, 16, 170)
	nh.add_child(_w["notation"])
	# 카메라 회전 감도
	var sh := HBoxContainer.new()
	v.add_child(sh)
	var sl := _lab("카메라 회전 감도", 18)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(sl)
	var slider := HSlider.new()
	slider.min_value = 0.3
	slider.max_value = 2.5
	slider.step = 0.1
	slider.custom_minimum_size = Vector2(170, 30)
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(_on_sens)
	sh.add_child(slider)
	_w["sens"] = slider
	_w["sens_l"] = _lab("", 16)
	sh.add_child(_w["sens_l"])
	# 저장 옮기기
	var sep := HSeparator.new()
	v.add_child(sep)
	var sv := _lab("저장 옮기기  (다른 기기·브라우저로 옮길 때)", 16, Color(1, 0.9, 0.7))
	sv.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(sv)
	var code := LineEdit.new()
	code.placeholder_text = "여기에 저장 코드가 나와요 / 붙여 넣으세요"
	code.custom_minimum_size = Vector2(0, 38)
	v.add_child(code)
	_w["code"] = code
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	v.add_child(ch)
	ch.add_child(_btn("내보내기 (복사)", _export, 16, 250))
	ch.add_child(_btn("불러오기", _import, 16, 250))
	_w["code_msg"] = _lab("", 14, Color(0.8, 0.95, 1))
	v.add_child(_w["code_msg"])
	v.add_child(_btn("뒤로  (ESC)", _close_settings))


func _toggle_row(parent: Control, text: String, key: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 18)
	c.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	c.add_theme_color_override("font_hover_color", Color(1, 0.85, 0.5))
	c.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.85))
	c.toggled.connect(func(on): GameState.set_setting(key, on))
	parent.add_child(c)
	return c


func _refresh() -> void:
	var s := GameState.settings
	(_w["vol"] as HSlider).set_value_no_signal(float(s.get("volume", 0.7)))
	(_w["vol_l"] as Label).text = "  %d%%" % int(float(s.get("volume", 0.7)) * 100.0)
	(_w["mus"] as HSlider).set_value_no_signal(float(s.get("music", 0.5)))
	(_w["mus_l"] as Label).text = "  %d%%" % int(float(s.get("music", 0.5)) * 100.0)
	for key in ["intro", "shadows", "fullscreen", "shake"]:
		(_w[key] as CheckButton).set_pressed_no_signal(bool(s.get(key, key == "shake")))
	(_w["notation"] as Button).text = "1.23e4 (과학)" if s.get("notation", "unit") == "sci" else "12.3K (단위)"
	(_w["sens"] as HSlider).set_value_no_signal(float(s.get("cam_sens", 1.0)))
	(_w["sens_l"] as Label).text = "  ×%.1f" % float(s.get("cam_sens", 1.0))
	(_w["start"] as Button).text = "게임 시작 (이어하기)" if GameState.stat("playtime") > 5.0 else "게임 시작"


func _on_volume(x: float) -> void:
	GameState.set_setting("volume", x)
	Sfx.play("pop")
	_refresh()


func _on_music(x: float) -> void:
	GameState.set_setting("music", x)
	_refresh()


func _on_sens(x: float) -> void:
	GameState.set_setting("cam_sens", x)
	_refresh()


func _cycle_notation() -> void:
	GameState.set_setting("notation", "unit" if GameState.settings.get("notation", "unit") == "sci" else "sci")
	_refresh()


func _export() -> void:
	var c := GameState.export_save()
	(_w["code"] as LineEdit).text = c
	DisplayServer.clipboard_set(c)
	(_w["code_msg"] as Label).text = "저장 코드를 복사했어요. 다른 곳에서 붙여 넣고 '불러오기'를 누르세요."


func _import() -> void:
	var code: String = (_w["code"] as LineEdit).text
	if code.strip_edges() == "":
		(_w["code_msg"] as Label).text = "저장 코드를 먼저 붙여 넣으세요."
		return
	if not GameState.import_save(code):
		(_w["code_msg"] as Label).text = "올바른 저장 코드가 아니에요."
		return
	# 새 저장으로 다시 시작
	GameState.reset_all()
	GameState.load_game()
	GameState._skip_save = false
	GameState.save_game()
	get_tree().paused = false
	get_tree().reload_current_scene()


# ── 열고 닫기 ──────────────────────────────────────────────
func show_title() -> void:
	mode = "title"
	visible = true
	dim.color = Color(0.1, 0.05, 0.02, 0.25)
	title_box.visible = true
	pause_box.visible = false
	settings_box.visible = false
	_refresh()


func open_pause() -> void:
	mode = "pause"
	visible = true
	dim.color = Color(0, 0, 0, 0.55)
	title_box.visible = false
	pause_box.visible = true
	settings_box.visible = false
	get_tree().paused = true


func close_menu() -> void:
	mode = ""
	visible = false
	get_tree().paused = false


func is_open() -> bool:
	return visible


func _open_settings(from: String) -> void:
	_settings_from = from
	title_box.visible = false
	pause_box.visible = false
	settings_box.visible = true
	(_w["code_msg"] as Label).text = ""
	_refresh()


func _close_settings() -> void:
	settings_box.visible = false
	if _settings_from == "title":
		title_box.visible = true
		_refresh()
	else:
		pause_box.visible = true


func _on_start() -> void:
	mode = ""
	visible = false
	start_game.emit()


func _to_title() -> void:
	GameState.save_game()
	get_tree().paused = false
	get_tree().reload_current_scene()   # 다시 불러오면 타이틀부터


func _quit() -> void:
	GameState.save_game()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '../';")   # 웹: 버전 선택 화면으로
	else:
		get_tree().quit()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE):
		return
	if settings_box.visible and visible:
		_close_settings()
	elif mode == "pause":
		close_menu()
	elif mode == "" and not visible:
		open_pause()
	else:
		return
	get_viewport().set_input_as_handled()
