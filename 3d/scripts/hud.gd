extends CanvasLayer
## 화면 UI: 상단 정보바, 오른쪽 업그레이드 패널, 모래 통·가마, 스킬트리 화면, 팝업, 안내 문구

signal reset_requested

const BinView := preload("res://scripts/bin_view.gd")
const KilnView := preload("res://scripts/kiln_view.gd")

var economy: Node:
	set(v):
		economy = v
		bin_view.economy = v
		kiln_view.economy = v

var stage_label := Label.new()
var money_label := Label.new()
var rate_label := Label.new()
var skill_btn := Button.new()
var progress := ProgressBar.new()
var progress_label := Label.new()
var rows := {}      # key -> {row, lv, desc, btn}

var bin_view = BinView.new()
var kiln_view = KilnView.new()

var popup_root := Control.new()
var popup_title := Label.new()
var popup_body := Label.new()
var popup_buttons := HBoxContainer.new()

var tree_root := Control.new()
var tree_points := Label.new()
var tree_nodes := {}   # id -> {panel, btn, name}

var _sale_acc := 0.0
var _sale_cd := 0.0


func _ready() -> void:
	layer = 5
	_build_top_bar()
	_build_upgrade_panel()
	_build_bin_and_kiln()
	_build_skill_tree()
	_build_popup()
	GameState.money_changed.connect(func(_v): refresh())
	GameState.upgrades_changed.connect(refresh)
	GameState.skills_changed.connect(refresh)
	GameState.sold.connect(_on_sold)
	GameState.skill_point_gained.connect(_on_skill_point)
	refresh()


static func sb(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 10, margin := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


func _label(l: Label, font_size: int, color := Color(1, 0.96, 0.88)) -> Label:
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _style_button(btn: Button, font_size := 15) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", sb(Color(0.85, 0.6, 0.25), Color(0.4, 0.25, 0.1), 2, 8, 4))
	btn.add_theme_stylebox_override("hover", sb(Color(0.95, 0.7, 0.32), Color(0.4, 0.25, 0.1), 2, 8, 4))
	btn.add_theme_stylebox_override("pressed", sb(Color(0.75, 0.5, 0.2), Color(0.4, 0.25, 0.1), 2, 8, 4))
	btn.add_theme_stylebox_override("disabled", sb(Color(0.3, 0.25, 0.2), Color(0.2, 0.15, 0.1), 2, 8, 4))
	btn.add_theme_color_override("font_color", Color(0.15, 0.08, 0.03))
	btn.add_theme_color_override("font_hover_color", Color(0.15, 0.08, 0.03))
	btn.add_theme_color_override("font_pressed_color", Color(0.15, 0.08, 0.03))
	btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.5))


# ── 상단 바 ────────────────────────────────────────────────
func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(20, 10)
	bar.size = Vector2(960, 60)
	bar.add_theme_stylebox_override("panel", sb(Color(0.12, 0.08, 0.06, 0.9), Color(0.55, 0.4, 0.25), 2, 12, 8))
	add_child(bar)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	bar.add_child(h)
	h.add_child(_label(stage_label, 20, Color(1, 0.8, 0.45)))
	h.add_child(_label(money_label, 24))
	h.add_child(_label(rate_label, 15, Color(0.85, 0.85, 0.75)))
	rate_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_style_button(skill_btn, 15)
	skill_btn.custom_minimum_size = Vector2(130, 40)
	skill_btn.tooltip_text = "스킬트리 (K)"
	skill_btn.pressed.connect(toggle_tree)
	h.add_child(skill_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	h.add_child(pv)
	pv.add_child(_label(progress_label, 14, Color(0.9, 0.85, 0.7)))
	progress.custom_minimum_size = Vector2(220, 16)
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
	panel.custom_minimum_size = Vector2(270, 700)
	panel.add_theme_stylebox_override("panel", sb(Color(0.12, 0.08, 0.06, 0.92), Color(0.55, 0.4, 0.25), 2, 12, 10))
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := _label(Label.new(), 22, Color(1, 0.8, 0.45))
	title.text = "업그레이드"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for key in GameState.UPGRADE_ORDER:
		var u: Dictionary = GameState.UPGRADES[key]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", sb(Color(0.22, 0.15, 0.1), Color(0.4, 0.28, 0.18), 1, 8, 7))
		list.add_child(row)
		var h := HBoxContainer.new()
		row.add_child(h)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		h.add_child(tv)
		var lv := _label(Label.new(), 16)
		tv.add_child(lv)
		var desc := _label(Label.new(), 12, Color(0.8, 0.75, 0.65))
		desc.text = u["desc"]
		tv.add_child(desc)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(80, 44)
		_style_button(btn)
		btn.pressed.connect(func(): GameState.buy(key))
		h.add_child(btn)
		row.visible = false
		rows[key] = {"row": row, "lv": lv, "btn": btn}

	var help := _label(Label.new(), 12, Color(0.8, 0.75, 0.65))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.text = "왼쪽 버튼: 흡입 · 휠: 확대/축소 · 오른쪽 드래그: 회전\n모래 통이 차면 통을 누르거나 E키로 비워서 팔아요.\n스킬트리: K키"
	v.add_child(help)

	var reset := Button.new()
	reset.text = "처음부터 다시"
	reset.focus_mode = Control.FOCUS_NONE
	reset.add_theme_font_size_override("font_size", 13)
	reset.pressed.connect(func(): reset_requested.emit())
	v.add_child(reset)


func _build_bin_and_kiln() -> void:
	bin_view.position = Vector2(24, 490)
	add_child(bin_view)
	kiln_view.position = Vector2(184, 560)
	add_child(kiln_view)


func refresh() -> void:
	stage_label.text = "스테이지 %d / %d" % [GameState.stage, GameState.MAX_STAGE]
	money_label.text = "돈 %s" % GameState.fmt(GameState.money)
	skill_btn.text = "스킬  ● %d" % GameState.skill_points if GameState.skill_points > 0 else "스킬트리"
	for key in rows:
		var r: Dictionary = rows[key]
		var u: Dictionary = GameState.UPGRADES[key]
		# 점진 공개: 해금 조건을 만족하고, 이미 샀거나 비용의 50%가 모였으면 보임 (한 번 보이면 계속)
		var row: Control = r["row"]
		if not GameState.upgrade_visible(key):
			row.visible = false
		elif GameState.level(key) > 0 or GameState.money >= GameState.upgrade_cost(key) * 0.5 or key in ["radius", "bin"]:
			row.visible = true
		(r["lv"] as Label).text = "%s  Lv.%d" % [u["name"], GameState.level(key)]
		var btn: Button = r["btn"]
		if GameState.is_maxed(key):
			btn.text = "MAX"
			btn.disabled = true
		else:
			btn.text = GameState.fmt(GameState.upgrade_cost(key))
			btn.disabled = not GameState.can_buy(key)
	_refresh_tree()


func _process(delta: float) -> void:
	_sale_cd -= delta
	if _sale_acc > 0.0 and _sale_cd <= 0.0:
		_sale_cd = 0.5
		_float_money("+" + GameState.fmt(_sale_acc))
		_sale_acc = 0.0


func _on_sold(amount: float, _kind: String) -> void:
	_sale_acc += amount


func _float_money(text: String) -> void:
	var l := _label(Label.new(), 20, Color(0.7, 1, 0.55))
	l.text = text
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.position = Vector2(60, 470)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", 430.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func _on_skill_point(n: int) -> void:
	show_banner("스킬 포인트 +%d  (K키로 스킬트리)" % n)
	var tw := skill_btn.create_tween()
	skill_btn.pivot_offset = skill_btn.size * 0.5
	tw.tween_property(skill_btn, "scale", Vector2(1.25, 1.25), 0.12)
	tw.tween_property(skill_btn, "scale", Vector2.ONE, 0.2)


func set_rate(per_sec: float) -> void:
	rate_label.text = "초당 +%s" % GameState.fmt(per_sec)


func set_progress(ratio: float, label: String) -> void:
	progress.value = ratio
	progress_label.text = "%s  %d%%" % [label, int(ratio * 100.0)]


## 화면 가운데 위쪽에 잠깐 떴다 사라지는 안내 문구
func show_banner(text: String) -> void:
	var l := _label(Label.new(), 30, Color(1, 0.9, 0.55))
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
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


# ── 스킬트리 화면 ───────────────────────────────────────────
func _build_skill_tree() -> void:
	tree_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree_root.mouse_filter = Control.MOUSE_FILTER_STOP
	tree_root.visible = false
	add_child(tree_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree_root.add_child(center)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", sb(Color(0.14, 0.1, 0.07, 0.97), Color(0.75, 0.55, 0.3), 3, 16, 20))
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	var title := _label(Label.new(), 28, Color(1, 0.8, 0.45))
	title.text = "스킬트리"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_label(tree_points, 20, Color(0.7, 1, 0.6)))
	var close := Button.new()
	close.text = "닫기 (K)"
	_style_button(close, 15)
	close.custom_minimum_size = Vector2(100, 36)
	close.pressed.connect(toggle_tree)
	head.add_child(close)

	var info := _label(Label.new(), 13, Color(0.8, 0.75, 0.65))
	info.text = "스킬 포인트: 판매 누적 마일스톤(100, 1K, 10K…)마다 1점, 바늘 조각 2점.   손 = 직접 플레이형 / 시계 = 방치형"
	v.add_child(info)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	v.add_child(cols)
	for b in GameState.BRANCH_NAMES.size():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		cols.add_child(col)
		var bt := _label(Label.new(), 22, Color(1, 0.9, 0.7))
		bt.text = GameState.BRANCH_NAMES[b]
		bt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(bt)
		# row 0: 기능 해금(가운데), row 1: 직접형(왼쪽) / 방치형(오른쪽)
		var r0 := HBoxContainer.new()
		r0.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(r0)
		var link := _label(Label.new(), 18, Color(0.7, 0.6, 0.45))
		link.text = "/                    \\"
		link.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(link)
		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 10)
		col.add_child(r1)
		for kind in ["neutral", "direct", "idle"]:
			for id in GameState.SKILLS:
				var sk: Dictionary = GameState.SKILLS[id]
				if int(sk["branch"]) == b and sk["kind"] == kind:
					var node := _make_skill_node(id)
					(r0 if kind == "neutral" else r1).add_child(node)


func _make_skill_node(id: String) -> Control:
	var sk: Dictionary = GameState.SKILLS[id]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(220, 150)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	var icon := ""
	match String(sk["kind"]):
		"direct": icon = "[손] "
		"idle": icon = "[시계] "
	var name_l := _label(Label.new(), 17, Color(1, 0.95, 0.85))
	name_l.text = icon + String(sk["name"])
	v.add_child(name_l)
	var desc := _label(Label.new(), 13, Color(0.85, 0.8, 0.7))
	desc.text = sk["desc"]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(200, 0)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(desc)
	var btn := Button.new()
	_style_button(btn, 14)
	btn.custom_minimum_size = Vector2(0, 34)
	btn.pressed.connect(func(): GameState.buy_skill(id))
	v.add_child(btn)
	tree_nodes[id] = {"panel": panel, "btn": btn, "name": name_l}
	return panel


func _refresh_tree() -> void:
	tree_points.text = "남은 포인트 %d" % GameState.skill_points
	for id in tree_nodes:
		var n: Dictionary = tree_nodes[id]
		var sk: Dictionary = GameState.SKILLS[id]
		var btn: Button = n["btn"]
		var panel: PanelContainer = n["panel"]
		if GameState.has_skill(id):
			btn.text = "획득함"
			btn.disabled = true
			panel.add_theme_stylebox_override("panel", sb(Color(0.25, 0.32, 0.16), Color(0.6, 0.85, 0.4), 2, 10, 10))
		elif GameState.skill_unlocked(id):
			btn.text = "배우기 (%d점)" % int(sk["cost"])
			btn.disabled = not GameState.can_buy_skill(id)
			panel.add_theme_stylebox_override("panel", sb(Color(0.24, 0.17, 0.11), Color(0.85, 0.65, 0.35), 2, 10, 10))
		else:
			btn.text = "잠김 (앞 스킬 필요)"
			btn.disabled = true
			panel.add_theme_stylebox_override("panel", sb(Color(0.16, 0.13, 0.11), Color(0.35, 0.3, 0.25), 1, 10, 10))


func toggle_tree() -> void:
	if popup_open():
		return
	tree_root.visible = not tree_root.visible
	_refresh_tree()


func tree_open() -> bool:
	return tree_root.visible


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_K:
		toggle_tree()
		get_viewport().set_input_as_handled()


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
	tree_root.visible = false
	popup_title.text = title
	popup_body.text = body
	for c in popup_buttons.get_children():
		c.queue_free()
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(160, 48)
		_style_button(btn, 18)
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
