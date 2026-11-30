extends CanvasLayer
## 화면 UI: 상단 정보바, 오른쪽 업그레이드 패널, 팝업

signal reset_requested

var stage_label := Label.new()
var sand_label := Label.new()
var rate_label := Label.new()
var progress := ProgressBar.new()
var progress_label := Label.new()
var rows := {}   # key -> {lv, desc, btn}

var popup_root := Control.new()
var popup_title := Label.new()
var popup_body := Label.new()
var popup_buttons := HBoxContainer.new()


func _ready() -> void:
	layer = 5
	_build_top_bar()
	_build_upgrade_panel()
	_build_popup()
	GameState.sand_changed.connect(func(_v): refresh())
	GameState.upgrades_changed.connect(refresh)
	refresh()


static func sb(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 10, margin := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


func _label(l: Label, size: int, color := Color(1, 0.96, 0.88)) -> Label:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


# ── 상단 바 ────────────────────────────────────────────────
func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(20, 10)
	bar.size = Vector2(960, 60)
	bar.add_theme_stylebox_override("panel", sb(Color(0.12, 0.08, 0.06, 0.9), Color(0.55, 0.4, 0.25), 2, 12, 8))
	add_child(bar)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	bar.add_child(h)
	h.add_child(_label(stage_label, 22, Color(1, 0.8, 0.45)))
	h.add_child(_label(sand_label, 24))
	h.add_child(_label(rate_label, 16, Color(0.85, 0.85, 0.75)))
	rate_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	h.add_child(pv)
	pv.add_child(_label(progress_label, 14, Color(0.9, 0.85, 0.7)))
	progress.custom_minimum_size = Vector2(260, 16)
	progress.show_percentage = false
	progress.max_value = 1.0
	progress.add_theme_stylebox_override("background", sb(Color(0.25, 0.18, 0.12), Color(0, 0, 0, 0), 0, 6, 0))
	progress.add_theme_stylebox_override("fill", sb(Color(0.95, 0.75, 0.35), Color(0, 0, 0, 0), 0, 6, 0))
	pv.add_child(progress)


# ── 업그레이드 패널 ─────────────────────────────────────────
func _build_upgrade_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(995, 10)
	panel.size = Vector2(270, 700)
	panel.add_theme_stylebox_override("panel", sb(Color(0.12, 0.08, 0.06, 0.92), Color(0.55, 0.4, 0.25), 2, 12, 12))
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := _label(Label.new(), 24, Color(1, 0.8, 0.45))
	title.text = "업그레이드"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	for key in GameState.UPGRADE_ORDER:
		var u: Dictionary = GameState.UPGRADES[key]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", sb(Color(0.22, 0.15, 0.1), Color(0.4, 0.28, 0.18), 1, 8, 8))
		v.add_child(row)
		var h := HBoxContainer.new()
		row.add_child(h)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		h.add_child(tv)
		var lv := _label(Label.new(), 17)
		tv.add_child(lv)
		var desc := _label(Label.new(), 12, Color(0.8, 0.75, 0.65))
		desc.text = u["desc"]
		tv.add_child(desc)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(88, 48)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 15)
		btn.add_theme_stylebox_override("normal", sb(Color(0.85, 0.6, 0.25), Color(0.4, 0.25, 0.1), 2, 8, 4))
		btn.add_theme_stylebox_override("hover", sb(Color(0.95, 0.7, 0.32), Color(0.4, 0.25, 0.1), 2, 8, 4))
		btn.add_theme_stylebox_override("pressed", sb(Color(0.75, 0.5, 0.2), Color(0.4, 0.25, 0.1), 2, 8, 4))
		btn.add_theme_stylebox_override("disabled", sb(Color(0.3, 0.25, 0.2), Color(0.2, 0.15, 0.1), 2, 8, 4))
		btn.add_theme_color_override("font_color", Color(0.15, 0.08, 0.03))
		btn.add_theme_color_override("font_hover_color", Color(0.15, 0.08, 0.03))
		btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.5))
		btn.pressed.connect(func(): GameState.buy(key))
		h.add_child(btn)
		rows[key] = {"lv": lv, "btn": btn}

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var help := _label(Label.new(), 13, Color(0.8, 0.75, 0.65))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.text = "청소기 노즐이 마우스를 따라와요.\n누르고 있으면 모래를 빨아들여요.\n진한 모래는 경도가 높아 여러 번 빨아야 하지만 그만큼 더 많이 나와요.\n숨은 바늘 조각을 찾으면 다음 스테이지!"
	v.add_child(help)

	var reset := Button.new()
	reset.text = "처음부터 다시"
	reset.focus_mode = Control.FOCUS_NONE
	reset.add_theme_font_size_override("font_size", 14)
	reset.pressed.connect(func(): reset_requested.emit())
	v.add_child(reset)


func refresh() -> void:
	stage_label.text = "스테이지 %d / %d  ·  라운드 %d / %d" % [GameState.stage, GameState.MAX_STAGE, GameState.round_num, GameState.ROUNDS]
	sand_label.text = "모래 %s" % GameState.fmt(GameState.sand)
	for key in rows:
		var r: Dictionary = rows[key]
		var u: Dictionary = GameState.UPGRADES[key]
		(r["lv"] as Label).text = "%s  Lv.%d" % [u["name"], GameState.level(key)]
		var btn: Button = r["btn"]
		if GameState.is_maxed(key):
			btn.text = "MAX"
			btn.disabled = true
		else:
			btn.text = GameState.fmt(GameState.upgrade_cost(key))
			btn.disabled = not GameState.can_buy(key)


func set_rate(per_sec: float) -> void:
	rate_label.text = "초당 +%s" % GameState.fmt(per_sec)


func set_progress(ratio: float, label: String) -> void:
	progress.value = ratio
	progress_label.text = "%s  %d%%" % [label, int(ratio * 100.0)]


## 화면 가운데 위쪽에 잠깐 떴다 사라지는 안내 문구
func show_banner(text: String) -> void:
	var l := _label(Label.new(), 34, Color(1, 0.9, 0.55))
	l.text = text
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.05))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(20, 120)
	l.size = Vector2(960, 60)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


# ── 팝업 ──────────────────────────────────────────────────
func _build_popup() -> void:
	popup_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_root.mouse_filter = Control.MOUSE_FILTER_STOP
	popup_root.visible = false
	add_child(popup_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_root.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(440, 0)
	box.add_theme_stylebox_override("panel", sb(Color(0.98, 0.93, 0.8), Color(0.3, 0.18, 0.1), 4, 16, 24))
	center.add_child(box)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	_label(popup_title, 30, Color(0.75, 0.35, 0.1))
	popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(popup_title)
	_label(popup_body, 18, Color(0.2, 0.12, 0.08))
	popup_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(popup_body)
	popup_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	popup_buttons.add_theme_constant_override("separation", 12)
	v.add_child(popup_buttons)


## buttons = [["버튼 글자", Callable], ...]
func show_popup(title: String, body: String, buttons: Array) -> void:
	popup_title.text = title
	popup_body.text = body
	for c in popup_buttons.get_children():
		c.queue_free()
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(160, 48)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 18)
		btn.add_theme_stylebox_override("normal", sb(Color(0.85, 0.6, 0.25), Color(0.4, 0.25, 0.1), 2, 10, 8))
		btn.add_theme_stylebox_override("hover", sb(Color(0.95, 0.7, 0.32), Color(0.4, 0.25, 0.1), 2, 10, 8))
		btn.add_theme_stylebox_override("pressed", sb(Color(0.75, 0.5, 0.2), Color(0.4, 0.25, 0.1), 2, 10, 8))
		btn.add_theme_color_override("font_color", Color(0.15, 0.08, 0.03))
		btn.add_theme_color_override("font_hover_color", Color(0.15, 0.08, 0.03))
		btn.pressed.connect(_on_popup_button.bind(b[1]))
		popup_buttons.add_child(btn)
	popup_root.visible = true


func _on_popup_button(cb: Callable) -> void:
	hide_popup()
	cb.call()


func hide_popup() -> void:
	popup_root.visible = false


func popup_open() -> bool:
	return popup_root.visible
