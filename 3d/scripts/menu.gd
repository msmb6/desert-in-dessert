extends CanvasLayer
## 타이틀 화면 / ESC 일시정지 메뉴 / 환경설정
##   타이틀: 게임 시작 · 환경설정 · 나가기 (뒤에서는 모래산이 천천히 돌아감)
##   ESC: 계속하기 · 환경설정 · 타이틀로 · 나가기 (게임 일시정지)

signal start_game
signal reset_requested
signal gallery_requested
signal help_requested

var mode := ""                  # "title" / "pause" / ""
var root := Control.new()
var dim := ColorRect.new()
var title_box := VBoxContainer.new()
var title_art := PanelContainer.new()   # 타이틀 왼쪽의 주인공 그림 (ComfyUI로 뽑은 그림)
const TITLE_ART := "res://assets/art/explorer.png"
# 타이틀 그림을 몇 초마다 바꿔 보여 줌 (주인공 → 네페르 → 세크메트 → 레일라)
const TITLE_ARTS := ["res://assets/art/explorer.png", "res://assets/character/nefer/spin.png", "res://assets/character/sekhmet/grin.png", "res://assets/art/leila_full.png"]
var _art_tr: TextureRect
var _art_i := 0
var _art_swap := 6.0
var pause_box := PanelContainer.new()
var settings_box := PanelContainer.new()
var credits_box := PanelContainer.new()
const CREDITS_TEXT := """[b]Desert in Dessert[/b]
기획·감독: msmb6   ·   개발: Claude (Anthropic)
엔진: Godot Engine 4.3 (MIT)

[b]캐릭터 그림[/b]  ComfyUI로 직접 생성 (Illustrious-XL 계열 + pixel-art-xl LoRA, OpenRAIL-M)
[b]3D 모델·효과음·파티클·이모트·아이콘[/b]  Kenney (www.kenney.nl) — CC0
   Nature Kit, Pirate Kit, Food Kit, Particle Pack, Emotes Pack, Game Icons,
   Impact / Interface / RPG Audio, Music Jingles
[b]UI 스킨·배경 음악[/b]  코드로 직접 그리고 합성한 오리지널 (tools/make_ui.py, make_bgm.py)
[b]글꼴[/b]  Noto Sans KR, 갈무리 Galmuri © Lee Minseo (SIL Open Font License)

자세한 목록은 각 에셋 폴더의 CREDITS.txt 에 있어요."""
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
	UISkin.button(b, "gold", size)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


func _icon_btn(text: String, cb: Callable, icon_name: String, kind := "gold") -> Button:
	var b := _btn(text, cb)
	b.icon = UISkin.icon(icon_name)
	_style_title_btn(b, kind)
	return b


func _style_title_btn(b: Button, kind: String) -> void:
	UISkin.button(b, kind, int(b.get_theme_font_size("font_size")))
	b.add_theme_constant_override("icon_max_width", 32)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER


func _centered(c: Control) -> void:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cc)
	cc.add_child(c)


# ── 타이틀 ────────────────────────────────────────────────
func _build_title() -> void:
	if ResourceLoader.exists(TITLE_ART):
		title_art.add_theme_stylebox_override("panel", UISkin.window("", 14))
		title_art.position = Vector2(40, 120)
		title_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tr := TextureRect.new()
		tr.texture = load(TITLE_ART)
		tr.custom_minimum_size = Vector2(270, 394)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		title_art.add_child(tr)
		_art_tr = tr
		root.add_child(title_art)
		title_art.pivot_offset = Vector2(165, 470)
	title_box.add_theme_constant_override("separation", 14)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_centered(title_box)
	var t := _lab("Desert in Dessert", 70, Color(1, 0.86, 0.48))
	t.add_theme_constant_override("outline_size", 22)
	t.add_theme_color_override("font_outline_color", Color(0.28, 0.12, 0.04))
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	t.add_theme_constant_override("shadow_offset_y", 6)
	t.add_theme_constant_override("shadow_outline_size", 22)
	title_box.add_child(t)
	var sub := _lab("사막에서 바늘 찾기", 24, Color(1, 0.95, 0.85))
	sub.add_theme_constant_override("outline_size", 10)
	sub.add_theme_color_override("font_outline_color", Color(0.3, 0.15, 0.05))
	title_box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 30)
	title_box.add_child(gap)
	_w["start"] = _btn("게임 시작", _on_start, 24)
	_w["start"].icon = UISkin.icon("play")
	_style_title_btn(_w["start"], "green")
	title_box.add_child(_w["start"])
	for c in [_w["start"]]:
		(c as Control).custom_minimum_size = Vector2(340, 56)
	for e in [["갤러리", func(): gallery_requested.emit(), "heart", "pink"], ["환경설정", _open_settings.bind("title"), "settings", "gold"], [_quit_name(), _quit, "exit", "red"]]:
		var tb := _icon_btn(e[0], e[1], e[2], e[3])
		tb.custom_minimum_size = Vector2(340, 52)
		title_box.add_child(tb)
	for c in title_box.get_children():
		if c is Button:
			(c as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hint := _lab("저장은 자동으로 돼요 · 게임 중 ESC: 메뉴", 14, Color(1, 0.95, 0.85))
	# 사파리(아이폰·아이패드는 모든 브라우저)는 사이트를 7일 동안 안 쓰면 저장을 통째로 지움 → 그런 브라우저에서만 미리 알려 줌 (자동 작업 218)
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("navigator.vendor==='Apple Computer, Inc.'", true)):
		hint.text += "\n사파리는 7일 동안 안 열면 저장을 지워요 → 환경설정의 '내보내기'로 저장 코드를 보관하세요"
	# 휴대폰·태블릿으로 게임 주소를 바로 열면 소개 페이지의 '컴퓨터와 마우스로 하는 게임' 안내를 못 봄 → 첫 화면에서도 말함. ESC도 없으니 그 말은 뺌 (자동 작업 222)
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("matchMedia('(hover: none) and (pointer: coarse)').matches", true)):
		hint.text = hint.text.replace(" · 게임 중 ESC: 메뉴", " · 컴퓨터와 마우스로 하는 게임이에요")
	var strip := PanelContainer.new()      # 뒤에 건물 부지가 지나가면 글씨가 묻히던 것 → 어두운 띠 위에 (12/26)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.10, 0.06, 0.72)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 3
	sb.content_margin_bottom = 4
	strip.add_theme_stylebox_override("panel", sb)
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	strip.add_child(hint)
	title_box.add_child(strip)


# ── 일시정지 ───────────────────────────────────────────────
func _build_pause() -> void:
	pause_box.add_theme_stylebox_override("panel", UISkin.window("", 28))
	_centered(pause_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pause_box.add_child(v)
	v.add_child(_lab("일시정지", 34, Color(1, 0.8, 0.45)))
	v.add_child(_icon_btn("계속하기  (ESC)", close_menu, "play", "green"))
	v.add_child(_icon_btn("도움말  (F1)", _on_help, "info", "blue"))
	_w["p_gallery"] = _icon_btn("갤러리", func(): gallery_requested.emit(), "heart", "pink")
	v.add_child(_w["p_gallery"])
	v.add_child(_icon_btn("환경설정", _open_settings.bind("pause"), "settings"))
	if GameState.playtest:
		_w["pt_btn"] = _icon_btn("시험 기록 복사", _copy_playtest, "info", "blue")
		v.add_child(_w["pt_btn"])
	v.add_child(_icon_btn("타이틀로", _to_title, "home"))
	v.add_child(_icon_btn("처음부터 다시 하기", _ask_reset, "trash", "red"))
	v.add_child(_icon_btn(_quit_name(), _quit, "exit", "red"))


# ── 환경설정 ───────────────────────────────────────────────
func _row(box: Control, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size = Vector2(0, 40)
	box.add_child(h)
	var l := _lab(text, 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


func _slider_row(box: Control, text: String, key: String, lo: float, hi: float, step: float, cb: Callable) -> void:
	var h := _row(box, text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(170, 30)
	s.focus_mode = Control.FOCUS_NONE
	UISkin.slider(s)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(cb)
	h.add_child(s)
	_w[key] = s
	var l := _lab("", 16)
	l.custom_minimum_size = Vector2(58, 0)
	h.add_child(l)
	_w[key + "_l"] = l


func _pick_row(box: Control, text: String, key: String, cb: Callable) -> void:
	var h := _row(box, text)
	var b := _btn("", cb, 16, 150)
	b.custom_minimum_size = Vector2(150, 38)
	h.add_child(b)
	_w[key] = b


func _build_settings() -> void:
	settings_box.add_theme_stylebox_override("panel", UISkin.window("", 22))
	settings_box.custom_minimum_size = Vector2(880, 0)
	_centered(settings_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	settings_box.add_child(v)
	v.add_child(_lab("환경설정", 32, Color(1, 0.8, 0.45)))
	# 두 칸으로 (한 줄로 늘어놓으니 창이 화면 위아래를 꽉 채웠음 — 자동 작업 17)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	v.add_child(cols)
	var L := VBoxContainer.new()
	var R := VBoxContainer.new()
	for c in [L, R]:
		c.add_theme_constant_override("separation", 6)
		c.custom_minimum_size = Vector2(410, 0)
		cols.add_child(c)
	_w["intro"] = _toggle_row(L, "스테이지 시작 연출 (산 한 바퀴)", "intro")
	_w["shadows"] = _toggle_row(L, "그림자 (끄면 가벼워짐)", "shadows")
	_w["fullscreen"] = _toggle_row(L, "전체 화면", "fullscreen")
	_w["shake"] = _toggle_row(L, "화면 흔들림·깜빡임", "shake")
	_w["tutorial"] = _toggle_row(L, "처음 하는 사람용 단계 안내", "tutorial")
	_slider_row(R, "전체 음량", "vol", 0.0, 1.0, 0.05, _on_volume)
	_slider_row(R, "배경 음악", "mus", 0.0, 1.0, 0.05, _on_music)
	_slider_row(R, "효과음", "sfx", 0.0, 1.0, 0.05, _on_sfx)
	_slider_row(R, "카메라 회전 감도", "sens", 0.3, 2.5, 0.1, _on_sens)
	_pick_row(R, "숫자 표기", "notation", _cycle_notation)
	_pick_row(R, "초당 화면 수 (낮추면 가벼워짐)", "fps", _cycle_fps)
	# 저장 옮기기
	var sep := HSeparator.new()
	v.add_child(sep)
	var sv := _lab("저장 옮기기  (다른 기기·브라우저로 옮길 때)", 16, Color(1, 0.9, 0.7))
	sv.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(sv)
	var code := LineEdit.new()
	code.placeholder_text = "여기에 저장 코드가 나와요 / 붙여 넣으세요"
	code.custom_minimum_size = Vector2(0, 36)
	code.add_theme_stylebox_override("normal", UISkin.card("dim", 8))
	code.add_theme_stylebox_override("focus", UISkin.card("gold", 8))
	code.add_theme_color_override("font_color", UISkin.TEXT_CREAM)
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_w["code"] = code
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	v.add_child(ch)
	ch.add_child(code)
	for e in [["내보내기 (복사)", _export], ["불러오기", _import]]:
		var eb := _btn(e[0], e[1], 16, 160)
		eb.custom_minimum_size = Vector2(160, 42)
		ch.add_child(eb)
	_w["code_msg"] = _lab("", 14, Color(0.8, 0.95, 1))
	v.add_child(_w["code_msg"])
	var cr := _btn("만든 사람 · 에셋 출처", _open_credits, 16)
	cr.custom_minimum_size = Vector2(250, 44)
	var bh := HBoxContainer.new()      # 두 단추를 한 줄에 (창이 화면 위아래로 넘치던 것 — 12/23 검수)
	bh.add_theme_constant_override("separation", 10)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(bh)
	bh.add_child(cr)
	var back := _btn("뒤로  (ESC)", _close_settings, 18)
	back.custom_minimum_size = Vector2(250, 44)
	bh.add_child(back)


func _toggle_row(parent: Control, text: String, key: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 18)
	UISkin.toggle(c)
	c.custom_minimum_size = Vector2(0, 40)
	c.toggled.connect(func(on): GameState.set_setting(key, on))
	parent.add_child(c)
	return c


func _refresh() -> void:
	var s := GameState.settings
	(_w["vol"] as HSlider).set_value_no_signal(float(s.get("volume", 0.7)))
	(_w["vol_l"] as Label).text = "  %d%%" % int(roundf(float(s.get("volume", 0.7)) * 100.0))
	(_w["mus"] as HSlider).set_value_no_signal(float(s.get("music", 0.5)))
	(_w["mus_l"] as Label).text = "  %d%%" % int(roundf(float(s.get("music", 0.5)) * 100.0))
	(_w["sfx"] as HSlider).set_value_no_signal(float(s.get("sfx", 1.0)))
	(_w["sfx_l"] as Label).text = "  %d%%" % int(roundf(float(s.get("sfx", 1.0)) * 100.0))
	for key in ["intro", "shadows", "fullscreen", "shake", "tutorial"]:
		(_w[key] as CheckButton).set_pressed_no_signal(bool(s.get(key, key in ["shake", "tutorial"])))
	var fps := int(s.get("fps", 144))
	(_w["fps"] as Button).text = "제한 없음" if fps <= 0 else "최대 %d" % fps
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


## 효과음만 따로 (전체 음량에 곱해짐)
func _on_sfx(x: float) -> void:
	GameState.set_setting("sfx", x)
	Sfx.play("coin")
	_refresh()


func _on_sens(x: float) -> void:
	GameState.set_setting("cam_sens", x)
	_refresh()


func _cycle_fps() -> void:
	var steps := [60, 144, 0]
	GameState.set_setting("fps", steps[(steps.find(int(GameState.settings.get("fps", 144))) + 1) % 3])
	_refresh()


func _cycle_notation() -> void:
	GameState.set_setting("notation", "unit" if GameState.settings.get("notation", "unit") == "sci" else "sci")
	_refresh()


func _export() -> void:
	var c := GameState.export_save()
	(_w["code"] as LineEdit).text = c
	(_w["code"] as LineEdit).release_focus()      # 칸이 글쇠를 계속 붙잡고 있으면 '복사하기' 창에서 Ctrl+C가 안 됨
	_copy(c, func(ok: bool) -> void:
		(_w["code_msg"] as Label).text = "저장 코드를 복사했어요. 다른 곳에서 붙여 넣고 '불러오기'를 누르세요." if ok else "브라우저가 막아서 아직 복사되지 않았어요. 화면에 뜬 '복사하기'를 눌러 주세요.")


var _copy_cb: JavaScriptObject

## 글을 복사하고 정말 됐는지 done(true/false)로 알려 줌. 예전엔 브라우저가 막아도 '복사했어요'가 떴음 (자동 작업 118)
func _copy(text: String, done: Callable) -> void:
	if OS.has_feature("web"):
		_copy_cb = JavaScriptBridge.create_callback(func(a: Array) -> void: done.call(bool(a[0])))
		JavaScriptBridge.get_interface("window").ddCopy(text, _copy_cb)      # web/shell.html
	else:
		DisplayServer.clipboard_set(text)
		done.call(true)


## ?playtest 기록을 글로 복사
func _copy_playtest() -> void:
	var pt = get_parent().get_node_or_null("Playtest")
	if pt:
		_copy(pt.report(), func(ok: bool) -> void:
			(_w["pt_btn"] as Button).text = "복사했어요! 채팅에 붙여 넣기" if ok else "복사가 막혔어요")


func _import() -> void:
	var code: String = (_w["code"] as LineEdit).text
	if code.strip_edges() == "":
		(_w["code_msg"] as Label).text = "저장 코드를 먼저 붙여 넣으세요."
		return
	if not GameState.import_save(code):
		(_w["code_msg"] as Label).text = "저장 코드가 아니거나 끝이 잘렸어요. 지금 진행은 그대로예요."
		return
	# 새 저장으로 다시 시작
	GameState.reset_all()
	GameState.load_game()
	GameState._skip_save = false
	GameState.save_now()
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
	credits_box.visible = false
	_refresh()


func _ask_reset() -> void:
	close_menu()
	reset_requested.emit()


func open_pause() -> void:
	mode = "pause"
	visible = true
	dim.color = Color(0, 0, 0, 0.55)
	title_box.visible = false
	pause_box.visible = true
	settings_box.visible = false
	var fresh := GameState.new_event_count("고양이")
	_w["p_gallery"].text = "갤러리" + ("  ★%d" % fresh if fresh > 0 else "")
	get_tree().paused = true
	for n in get_tree().get_nodes_in_group("hide_on_pause"):     # 튜토리얼 화살표가 메뉴 위로 비치지 않게
		if (n as CanvasItem).visible:
			(n as CanvasItem).visible = false
			_hid.append(n)


func _on_help() -> void:
	close_menu()
	help_requested.emit()


var _hid: Array = []      # 일시정지하면서 숨긴 것

func close_menu() -> void:
	mode = ""
	visible = false
	get_tree().paused = false
	for n in _hid:      # 도구 단추(Z·X·C)는 스스로 다시 나오지 않아서, 메뉴를 한 번 열면 도구를 바꿀 때까지 사라져 있었음 (자동 작업 198)
		if is_instance_valid(n):
			(n as CanvasItem).visible = true
	_hid.clear()


func is_open() -> bool:
	return visible


func _build_credits() -> void:
	credits_box.add_theme_stylebox_override("panel", UISkin.window("", 26))
	credits_box.custom_minimum_size = Vector2(720, 0)
	credits_box.visible = false
	_centered(credits_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	credits_box.add_child(v)
	var t := _lab("만든 사람 · 에셋 출처", 26, Color(1, 0.82, 0.45))
	v.add_child(t)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.text = CREDITS_TEXT
	rt.custom_minimum_size = Vector2(680, 0)
	rt.add_theme_color_override("default_color", Color(1, 0.95, 0.85))
	rt.add_theme_font_size_override("normal_font_size", 15)
	rt.add_theme_font_size_override("bold_font_size", 16)
	rt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	v.add_child(rt)
	var b := _btn("닫기", _close_credits, 18)
	b.custom_minimum_size = Vector2(0, 46)
	v.add_child(b)


func _open_credits() -> void:
	if credits_box.get_child_count() == 0:
		_build_credits()
	settings_box.visible = false
	credits_box.visible = true


func _close_credits() -> void:
	credits_box.visible = false
	settings_box.visible = true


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


## 웹에선 창을 닫을 수 없어 게임 소개 페이지로 감 → 하는 일 그대로 적음
func _quit_name() -> String:
	return "소개 페이지로" if OS.has_feature("web") else "나가기"


func _quit() -> void:
	GameState.save_now()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = '../';")   # 웹: 버전 선택 화면으로
	else:
		get_tree().quit()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE):
		return
	if credits_box.visible and visible:
		_close_credits()
	elif settings_box.visible and visible:
		_close_settings()
	elif mode == "pause":
		close_menu()
	elif mode == "" and not visible:
		open_pause()
	else:
		return
	get_viewport().set_input_as_handled()


var _art_t := 0.0

func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("menu", _pt0)


var _saw_full := false
var _full_cd := 0.0

## 브라우저에서 ESC로 전체 화면을 나오면 스위치도 끔 — 켜진 채로 남아 음량만 만져도 다시 커지던 것 (자동 작업 75)
func _watch_fullscreen(delta: float) -> void:
	_full_cd -= delta
	if _full_cd > 0.0:
		return
	_full_cd = 0.4
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if _saw_full and not full and bool(GameState.settings.get("fullscreen", false)):
		GameState.settings["fullscreen"] = false
		GameState.save_settings()
		_refresh()
	_saw_full = full


func _process_body(delta: float) -> void:
	_watch_fullscreen(delta / maxf(0.01, Engine.time_scale))
	title_art.visible = visible and title_box.visible and title_art.get_child_count() > 0
	if title_art.visible:
		_art_t += delta
		title_art.rotation = deg_to_rad(-3.0 + sin(_art_t * 0.8) * 1.2)
		title_art.position.y = 120.0 + sin(_art_t * 1.3) * 5.0
		_art_swap -= delta
		if _art_swap <= 0.0 and _art_tr:
			_art_swap = 6.0
			for _k in TITLE_ARTS.size():
				_art_i = (_art_i + 1) % TITLE_ARTS.size()
				if ResourceLoader.exists(TITLE_ARTS[_art_i]):
					break
			var tw := create_tween()
			tw.tween_property(_art_tr, "modulate:a", 0.0, 0.25)
			tw.tween_callback(func(): _art_tr.texture = load(TITLE_ARTS[_art_i]))
			tw.tween_property(_art_tr, "modulate:a", 1.0, 0.25)
