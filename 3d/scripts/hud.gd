extends CanvasLayer
## 화면 UI
##   항상 보이는 것: 상단 정보바, 모래 통, 조작 안내
##   물건을 눌렀을 때 뜨는 창: 작업대 / 상인 수레 / 포대자루 / 건설 부지(건설하기) / 용광로 / 공방
##   연구 책상을 누르면 스킬트리
##   그 밖: 스킬트리(K), 팝업, 안내 문구

signal reset_requested
signal dessert_requested
signal ult_requested

const BinView := preload("res://scripts/bin_view.gd")

var economy: Node:
	set(v):
		economy = v
		bin_view.economy = v

var stage_label := Label.new()
var money_label := Label.new()
var rate_label := Label.new()
var stock_label := Label.new()
var skill_btn := Button.new()
var ach_btn := Button.new()
var dessert_btn := Button.new()
var progress := ProgressBar.new()
var progress_label := Label.new()
var bin_view = BinView.new()

# 상호작용 창
var window := PanelContainer.new()
var window_title := Label.new()
var window_body := VBoxContainer.new()
var window_kind := ""
var window_index := 0
var _w := {}          # 지금 열린 창의 갱신할 컨트롤들
var _w_rows := {}     # 업그레이드 키 -> {lv, btn}
var buy_mode := 1     # 업그레이드 한 번에 사는 양: 1 / 10 / 0(살 수 있는 만큼)

var popup_root := Control.new()
var popup_title := Label.new()
var popup_body := Label.new()
var popup_buttons := HBoxContainer.new()

var tree_root := Control.new()
var tree_points := Label.new()
var tree_nodes := {}

# 업적 / 옷장 화면
var ach_root := Control.new()
var ach_tab := "ach"            # "ach" 업적 / "wardrobe" 옷장
var ach_list := VBoxContainer.new()
var ach_pearls := Label.new()
var ach_tab_btns := {}

# 필살기 게이지
var ult_panel := PanelContainer.new()
var ult_name := Label.new()
var ult_bar := ProgressBar.new()
var ult_btn := Button.new()

# 다음 목표 / 흡입 리듬 / 굴러 올라가는 돈
var goal_label := Label.new()
var rhythm_box := VBoxContainer.new()
var rhythm_label := Label.new()
var rhythm_bar := ProgressBar.new()
var _shown_money := 0.0
var _money_pop := 0.0

var _sale_acc := 0.0
var dessert_open := false   # 디저트 모드 화면이 떠 있는 동안 K 등 무시
var _sale_cd := 0.0


func _ready() -> void:
	layer = 5
	_build_top_bar()
	_build_bottom()
	_build_window()
	_build_skill_tree()
	_build_achievements()
	_build_ult_gauge()
	_build_goal_and_rhythm()
	_build_popup()
	GameState.money_changed.connect(func(_v): refresh())
	GameState.upgrades_changed.connect(refresh)
	GameState.skills_changed.connect(refresh)
	GameState.sold.connect(_on_sold)
	GameState.skill_point_gained.connect(_on_skill_point)
	GameState.achievement_reached.connect(_on_achievement)
	GameState.pearls_changed.connect(_on_pearls_changed)
	GameState.costume_changed.connect(_on_costume_changed)
	GameState.ult_changed.connect(refresh)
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
	btn.add_theme_stylebox_override("normal", sb(Color(0.85, 0.6, 0.25), Color(0.4, 0.25, 0.1), 2, 8, 6))
	btn.add_theme_stylebox_override("hover", sb(Color(0.95, 0.7, 0.32), Color(0.4, 0.25, 0.1), 2, 8, 6))
	btn.add_theme_stylebox_override("pressed", sb(Color(0.7, 0.45, 0.18), Color(0.4, 0.25, 0.1), 2, 8, 6))
	btn.add_theme_stylebox_override("disabled", sb(Color(0.3, 0.25, 0.2), Color(0.2, 0.15, 0.1), 2, 8, 6))
	btn.add_theme_color_override("font_color", Color(0.15, 0.08, 0.03))
	btn.add_theme_color_override("font_hover_color", Color(0.15, 0.08, 0.03))
	btn.add_theme_color_override("font_pressed_color", Color(0.15, 0.08, 0.03))
	btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.5))


func _button(text: String, cb: Callable, font_size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	_style_button(b, font_size)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


# ── 상단 바 / 하단 ──────────────────────────────────────────
func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(16, 10)
	bar.size = Vector2(1248, 58)
	bar.add_theme_stylebox_override("panel", sb(Color(0.12, 0.08, 0.06, 0.88), Color(0.55, 0.4, 0.25), 2, 12, 8))
	add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	bar.add_child(h)
	h.add_child(_label(stage_label, 20, Color(1, 0.8, 0.45)))
	h.add_child(_label(money_label, 24))
	h.add_child(_label(rate_label, 15, Color(0.85, 0.85, 0.75)))
	rate_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_label(stock_label, 17, Color(0.95, 0.88, 0.7)))
	stock_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_button(skill_btn, 15)
	skill_btn.custom_minimum_size = Vector2(130, 40)
	skill_btn.tooltip_text = "스킬트리 (K)"
	skill_btn.pressed.connect(toggle_tree)
	h.add_child(skill_btn)
	_style_button(ach_btn, 15)
	ach_btn.custom_minimum_size = Vector2(110, 40)
	ach_btn.tooltip_text = "업적 · 옷장 (J)"
	ach_btn.pressed.connect(toggle_achievements)
	h.add_child(ach_btn)
	_style_button(dessert_btn, 15)
	dessert_btn.text = "디저트 모드 (Q)"
	dessert_btn.custom_minimum_size = Vector2(150, 40)
	dessert_btn.add_theme_stylebox_override("normal", sb(Color(0.95, 0.65, 0.75), Color(0.45, 0.2, 0.3), 2, 8, 6))
	dessert_btn.add_theme_stylebox_override("hover", sb(Color(1.0, 0.75, 0.83), Color(0.45, 0.2, 0.3), 2, 8, 6))
	dessert_btn.pressed.connect(func(): dessert_requested.emit())
	h.add_child(dessert_btn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	h.add_child(pv)
	pv.add_child(_label(progress_label, 14, Color(0.9, 0.85, 0.7)))
	progress.custom_minimum_size = Vector2(240, 16)
	progress.show_percentage = false
	progress.max_value = 1.0
	progress.add_theme_stylebox_override("background", sb(Color(0.25, 0.18, 0.12), Color(0, 0, 0, 0), 0, 6, 0))
	progress.add_theme_stylebox_override("fill", sb(Color(0.95, 0.75, 0.35), Color(0, 0, 0, 0), 0, 6, 0))
	pv.add_child(progress)
	var reset := Button.new()
	reset.text = "처음부터"
	reset.focus_mode = Control.FOCUS_NONE
	reset.add_theme_font_size_override("font_size", 12)
	reset.pressed.connect(func(): reset_requested.emit())
	h.add_child(reset)


func _build_bottom() -> void:
	bin_view.position = Vector2(24, 490)
	add_child(bin_view)
	var help := _label(Label.new(), 13, Color(1, 0.95, 0.85))
	help.text = "왼쪽 버튼: 흡입   WASD: 카메라   휠: 확대·축소   오른쪽 드래그: 회전   모래 통 누르기: 비우기   K: 스킬트리   J: 업적   R: 필살기   ESC: 메뉴"
	help.add_theme_constant_override("outline_size", 6)
	help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	help.position = Vector2(190, 692)
	add_child(help)


func refresh() -> void:
	stage_label.text = "스테이지 %d / %d" % [GameState.stage, GameState.MAX_STAGE]
	skill_btn.text = "스킬  ● %d" % GameState.skill_points if GameState.skill_points > 0 else "스킬트리"
	skill_btn.visible = GameState.has_building("research")   # 연구 책상을 지어야 보임
	dessert_btn.visible = GameState.dessert_unlocked()
	var n := GameState.unclaimed_count()
	ach_btn.text = "업적  ● %d" % n if n > 0 else "업적"
	_refresh_tree()
	_refresh_ult()


func _process(delta: float) -> void:
	_update_money_counter(delta)
	_update_rhythm()
	_sale_cd -= delta
	if _sale_acc > 0.0 and _sale_cd <= 0.0:
		_sale_cd = 0.5
		_float_money("+" + GameState.fmt(_sale_acc))
		_sale_acc = 0.0
	var stock := "포대 %d" % GameState.sacks
	if GameState.kiln_count() > 0 or GameState.glass > 0.0:
		stock += "   유리 %s" % GameState.fmt(floorf(GameState.glass))
	var gifts := 0
	for id in GameState.CRAFTS:
		if GameState.CRAFTS[id]["kind"] == "gift":
			gifts += int(GameState.crafts[id])
	if gifts > 0:
		stock += "   선물 %d" % gifts
	if GameState.pearls > 0:
		stock += "   진주 %d" % GameState.pearls
	stock_label.text = stock
	_refresh_ult()
	if window.visible:
		_refresh_window()


func _on_sold(amount: float, _kind: String) -> void:
	_sale_acc += amount


func _float_money(text: String) -> void:
	var l := _label(Label.new(), 22, Color(0.7, 1, 0.55))
	l.text = text
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.position = Vector2(170, 64)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", 100.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func _on_skill_point(n: int) -> void:
	show_banner("스킬 포인트 +%d  (K키로 스킬트리)" % n)
	skill_btn.pivot_offset = skill_btn.size * 0.5
	var tw := skill_btn.create_tween()
	tw.tween_property(skill_btn, "scale", Vector2(1.25, 1.25), 0.12)
	tw.tween_property(skill_btn, "scale", Vector2.ONE, 0.2)


func set_rate(per_sec: float) -> void:
	rate_label.text = "초당 +%s" % GameState.fmt(per_sec)


func set_progress(ratio: float, label: String) -> void:
	progress.value = ratio
	progress_label.text = "%s  %d%%" % [label, int(ratio * 100.0)]


func show_banner(text: String) -> void:
	var l := _label(Label.new(), 30, Color(1, 0.9, 0.55))
	l.text = text
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.05))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 120)
	l.size = Vector2(1280, 60)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


# ── 상호작용 창 ─────────────────────────────────────────────
func _build_window() -> void:
	window.position = Vector2(16, 80)
	window.custom_minimum_size = Vector2(400, 0)
	window.add_theme_stylebox_override("panel", sb(Color(0.14, 0.1, 0.07, 0.96), Color(0.8, 0.58, 0.3), 3, 14, 16))
	window.visible = false
	add_child(window)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	window.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	_label(window_title, 24, Color(1, 0.8, 0.45))
	window_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(window_title)
	var x := _button("닫기", close_window, 14)
	x.custom_minimum_size = Vector2(70, 34)
	head.add_child(x)
	window_body.add_theme_constant_override("separation", 8)
	v.add_child(window_body)


func window_open() -> bool:
	return window.visible


## 물건을 눌렀을 때 호출. 같은 물건을 다시 누르면 닫힘
func open_window(kind: String, index: int) -> void:
	if popup_open():
		return
	if kind == "pad" and GameState.pads[index]["type"] != "":
		kind = GameState.pads[index]["type"]
	if kind == "research":
		toggle_tree()
		return
	if window.visible and window_kind == kind and window_index == index:
		close_window()
		return
	tree_root.visible = false
	ach_root.visible = false
	window_kind = kind
	window_index = index
	_stop_holds()
	for c in window_body.get_children():
		window_body.remove_child(c)   # 바로 빼야 창 크기가 새 내용에 맞게 줄어듦
		c.queue_free()
	_w = {}
	_w_rows = {}
	match kind:
		"workbench": _build_workbench()
		"merchant": _build_merchant()
		"sacks": _build_sacks()
		"pad": _build_pad()
		"kiln": _build_kiln()
		"craft": _build_craft()
	window.visible = true
	window.reset_size.call_deferred()   # 내용에 맞게 다시 계산
	_refresh_window()


func close_window() -> void:
	_stop_holds()
	window.visible = false
	window_kind = ""


func _stop_holds() -> void:
	if economy:
		economy.manual_pour = false
		economy.bellows_held = false


func _text(font_size := 15, color := Color(1, 0.95, 0.85)) -> Label:
	var l := _label(Label.new(), font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(368, 0)
	window_body.add_child(l)
	return l


func _sep() -> void:
	var s := HSeparator.new()
	s.add_theme_constant_override("separation", 6)
	window_body.add_child(s)


func _upgrade_rows(where: String) -> void:
	var any := false
	for key in GameState.UPGRADE_ORDER:
		var u: Dictionary = GameState.UPGRADES[key]
		if u["where"] != where:
			continue
		if not any:
			_sep()
			var hh := HBoxContainer.new()
			window_body.add_child(hh)
			var _l1 := _label(Label.new(), 16, Color(1, 0.8, 0.45))
			_l1.text = "업그레이드"
			_l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hh.add_child(_l1)
			var mb := _button("", _cycle_buy_mode, 13)
			mb.custom_minimum_size = Vector2(110, 30)
			mb.tooltip_text = "한 번에 살 양 바꾸기"
			hh.add_child(mb)
			_w["buy_mode"] = mb
			any = true
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", sb(Color(0.22, 0.15, 0.1), Color(0.4, 0.28, 0.18), 1, 8, 7))
		window_body.add_child(row)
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
		btn.custom_minimum_size = Vector2(90, 42)
		_style_button(btn)
		btn.pressed.connect(_on_buy.bind(key))
		h.add_child(btn)
		_w_rows[key] = {"row": row, "lv": lv, "btn": btn}


func _on_buy(key: String) -> void:
	var got := GameState.buy_n(key, buy_mode)
	if got > 0:
		Sfx.play("pop", 1.0 + 0.04 * minf(GameState.level(key), 20.0), -2.0)
		Sfx.play("cash", 1.3, -10.0)


func _cycle_buy_mode() -> void:
	buy_mode = 10 if buy_mode == 1 else (0 if buy_mode == 10 else 1)
	_refresh_window()


func _build_workbench() -> void:
	window_title.text = "작업대"
	var _l2 := _text(14, Color(0.85, 0.8, 0.7))
	_l2.text = "청소기와 모래 통, 고양이를 손보는 곳이에요."
	_upgrade_rows("workbench")


func _build_merchant() -> void:
	window_title.text = "상인 수레"
	_w["sack_info"] = _text(16)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	window_body.add_child(h)
	var b1 := _button("포대 1개 팔기", func(): GameState.sell_sacks(1))
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b1)
	var b2 := _button("포대 모두 팔기", func(): GameState.sell_sacks(GameState.sacks))
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b2)
	_w["sell1"] = b1
	_w["sellall"] = b2
	_w["glass_info"] = _text(16)
	var bg := _button("유리 모두 팔기", func(): GameState.sell_glass())
	window_body.add_child(bg)
	_w["sellglass"] = bg
	_w["craft_info"] = _text(16)
	var bc := _button("판매용 공예품 모두 팔기", func(): GameState.sell_crafts())
	window_body.add_child(bc)
	_w["sellcraft"] = bc
	var _l3 := _text(13, Color(0.8, 0.75, 0.65))
	_l3.text = "포대를 용광로에서 녹여 유리로 만들면 같은 모래라도 더 비싸게 팔 수 있어요. (용광로는 2스테이지부터 건설)"
	_upgrade_rows("merchant")


func _build_sacks() -> void:
	window_title.text = "포대자루"
	_w["info"] = _text(16)
	var hold := _button("누르고 있으면 통 비우기  (E)", Callable(), 17)
	hold.custom_minimum_size = Vector2(0, 54)
	hold.button_down.connect(func(): economy.manual_pour = true)
	hold.button_up.connect(func(): economy.manual_pour = false)
	window_body.add_child(hold)
	_w["sack_bar"] = _bar()
	var _l4 := _text(13, Color(0.8, 0.75, 0.65))
	_l4.text = "모래 통을 비우면 봉투에 담기고, 봉투 5개가 차면 포대 1개로 묶여요. 포대는 상인 수레에서 팔거나 용광로에 넣어요. 통이 무거울수록 천천히 쏟아져요."
	_upgrade_rows("sack")


func _build_pad() -> void:
	window_title.text = "건설 부지 %d" % (window_index + 1)
	var l := _text(15)
	l.text = "재료를 내고 건물을 지을 수 있어요. 모래는 모래 통에 든 모래를 써요."
	for type in GameState.BUILD_ORDER:
		var b: Dictionary = GameState.BUILDINGS[type]
		_sep()
		var name_l := _text(18, Color(1, 0.85, 0.55))
		name_l.text = b["name"]
		var d := _text(13, Color(0.85, 0.8, 0.7))
		d.text = b["desc"]
		var need := _text(14)
		_w["need_" + type] = need
		var btn := _button("", _on_build.bind(type), 16)
		btn.custom_minimum_size = Vector2(0, 44)
		window_body.add_child(btn)
		_w["build_" + type] = btn


func _on_build(type: String) -> void:
	if GameState.build(window_index, type):
		show_banner("%s 건설 완료!" % GameState.BUILDINGS[type]["name"])
		Sfx.play("altar", 1.3, -6.0)
		var i := window_index
		window.visible = false
		if type != "research":
			open_window("pad", i)


func _build_craft() -> void:
	window_title.text = "공방"
	_w["info"] = _text(15)
	_w["bar"] = _bar()
	_w["recipes"] = {}
	for kind in ["sale", "gift"]:
		_sep()
		var head := _text(16, Color(1, 0.8, 0.45) if kind == "sale" else Color(1, 0.65, 0.8))
		head.text = "판매용 (상인 수레에서 판매)" if kind == "sale" else "선물용 (디저트 모드에서 선물)"
		for id in GameState.CRAFT_ORDER:
			var c: Dictionary = GameState.CRAFTS[id]
			if c["kind"] != kind:
				continue
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", sb(Color(0.22, 0.15, 0.1), Color(0.4, 0.28, 0.18), 1, 8, 6))
			window_body.add_child(row)
			var h := HBoxContainer.new()
			row.add_child(h)
			var tv := VBoxContainer.new()
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.add_theme_constant_override("separation", 0)
			h.add_child(tv)
			var nl := _label(Label.new(), 16)
			tv.add_child(nl)
			var dl := _label(Label.new(), 12, Color(0.8, 0.75, 0.65))
			tv.add_child(dl)
			var btn := Button.new()
			btn.text = "만들기"
			btn.custom_minimum_size = Vector2(80, 40)
			_style_button(btn)
			btn.pressed.connect(func(): economy.order_craft(window_index, id))
			h.add_child(btn)
			_w["recipes"][id] = {"name": nl, "desc": dl, "btn": btn}
	_upgrade_rows("craft")


func _build_kiln() -> void:
	window_title.text = "용광로"
	_w["info"] = _text(15)
	_w["bars"] = [_bar(), _bar()]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	window_body.add_child(h)
	_w["stock_bar"] = _bar()
	var b1 := _button("포대 1개 넣기", func(): economy.feed_kiln(window_index, 1))
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b1)
	var b2 := _button("재고 가득 채우기", func(): economy.feed_kiln(window_index, GameState.KILN_STOCK))
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b2)
	_w["feed1"] = b1
	_w["feedall"] = b2
	if GameState.has_skill("bellows"):
		_sep()
		_w["temp_label"] = _text(14)
		_w["temp_bar"] = _bar()
		var hb := _button("누르고 있으면 풀무질  (F)", Callable(), 16)
		hb.custom_minimum_size = Vector2(0, 48)
		hb.button_down.connect(func(): economy.bellows_held = true)
		hb.button_up.connect(func(): economy.bellows_held = false)
		window_body.add_child(hb)
	var _l6 := _text(13, Color(0.8, 0.75, 0.65))
	_l6.text = "포대를 재고로 채워 두면 하나씩 녹아 유리가 돼요. 유리는 상인 수레에서 팔아요."
	_upgrade_rows("kiln")


func _bar() -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(0, 18)
	p.max_value = 1.0
	p.show_percentage = false
	p.add_theme_stylebox_override("background", sb(Color(0.28, 0.2, 0.15), Color(0, 0, 0, 0), 0, 5, 0))
	p.add_theme_stylebox_override("fill", sb(Color(1.0, 0.6, 0.25), Color(0, 0, 0, 0), 0, 5, 0))
	window_body.add_child(p)
	return p


func _refresh_window() -> void:
	match window_kind:
		"merchant":
			(_w["sack_info"] as Label).text = "모래 포대 %d개   (개당 %s)" % [GameState.sacks, GameState.fmt(GameState.sack_value())]
			(_w["sell1"] as Button).disabled = GameState.sacks <= 0
			(_w["sellall"] as Button).disabled = GameState.sacks <= 0
			var has_glass_line := GameState.kiln_count() > 0 or GameState.glass > 0.0
			(_w["glass_info"] as Label).visible = has_glass_line
			(_w["sellglass"] as Button).visible = has_glass_line
			(_w["glass_info"] as Label).text = "유리 %s개   (개당 %s)" % [GameState.fmt(floorf(GameState.glass)), GameState.fmt(GameState.glass_price())]
			(_w["sellglass"] as Button).disabled = GameState.glass < 1.0
			var has_craft := GameState.building_count("craft") > 0
			(_w["craft_info"] as Label).visible = has_craft
			(_w["sellcraft"] as Button).visible = has_craft
			var parts: Array = []
			for id in GameState.CRAFT_ORDER:
				if GameState.CRAFTS[id]["kind"] == "sale" and int(GameState.crafts[id]) > 0:
					parts.append("%s %d" % [GameState.CRAFTS[id]["name"], int(GameState.crafts[id])])
			(_w["craft_info"] as Label).text = "공예품: %s   (합계 %s)" % [", ".join(PackedStringArray(parts)) if parts.size() > 0 else "없음", GameState.fmt(GameState.sale_craft_total())]
			(_w["sellcraft"] as Button).disabled = GameState.sale_craft_total() <= 0.0
		"sacks":
			var bags := int(GameState.sack_fill / maxf(1.0, GameState.bag_size()))
			var bag_fill := fmod(GameState.sack_fill, GameState.bag_size())
			(_w["info"] as Label).text = "모래 통  %s / %s\n봉투  %d / %d개  (지금 봉투 %s / %s)\n완성된 포대  %d개" % [
				GameState.fmt(GameState.bin), GameState.fmt(GameState.bin_capacity()), bags, GameState.BAGS_PER_BUNDLE,
				GameState.fmt(bag_fill), GameState.fmt(GameState.bag_size()), GameState.sacks]
			(_w["sack_bar"] as ProgressBar).value = GameState.sack_fill / maxf(1.0, GameState.sack_size())
		"pad":
			for type in GameState.BUILD_ORDER:
				var b: Button = _w["build_" + type]
				var need: Label = _w["need_" + type]
				if not GameState.build_unlocked(type):
					need.text = "%d스테이지에 해금" % int(GameState.BUILDINGS[type]["unlock"])
					b.text = "잠김"
					b.disabled = true
				elif GameState.build_maxed(type):
					need.text = "이미 최대 개수만큼 지었어요"
					b.text = "건설 완료"
					b.disabled = true
				else:
					var cost := GameState.build_cost(type)
					var parts: Array = []
					for m in cost:
						parts.append("%s %s / %s" % [GameState.MATERIAL_NAMES[m], GameState.fmt(GameState.material_have(m)), GameState.fmt(float(cost[m]))])
					need.text = "필요 재료:  " + "   ".join(PackedStringArray(parts))
					b.text = "건설하기"
					b.disabled = not GameState.can_build(type)
		"craft":
			var k2: Dictionary = GameState.pads[window_index]
			var q: Array = k2["craft"]
			var now: String = "쉬는 중" if q.is_empty() else "%s 만드는 중 (대기 %d개)" % [GameState.CRAFTS[q[0]]["name"], q.size() - 1]
			(_w["info"] as Label).text = "유리 %s개\n%s" % [GameState.fmt(floorf(GameState.glass)), now]
			(_w["bar"] as ProgressBar).value = float(k2["ct"]) if not q.is_empty() else 0.0
			var recipes: Dictionary = _w["recipes"]
			for id in recipes:
				var c: Dictionary = GameState.CRAFTS[id]
				var r: Dictionary = recipes[id]
				(r["name"] as Label).text = "%s   (보유 %d)" % [c["name"], int(GameState.crafts[id])]
				var effect: String = "판매가 %s" % GameState.fmt(GameState.craft_value(id)) if c["kind"] == "sale" else "호감도 +%d" % int(c["affection"])
				(r["desc"] as Label).text = "유리 %d개 · %.0f초 · %s" % [int(c["glass"]), GameState.craft_time(id), effect]
				(r["btn"] as Button).disabled = GameState.glass < int(c["glass"]) or q.size() >= 10
		"kiln":
			var k: Dictionary = GameState.pads[window_index]
			var slots: Array = k["slots"]
			var stock: int = economy.kiln_stock(window_index)
			(_w["info"] as Label).text = "재고  %d / %d 포대   (포대자루에 포대 %d개)\n포대 1개 → 유리 %s개  (%s초)" % [
				stock, GameState.KILN_STOCK, GameState.sacks, GameState.fmt(GameState.glass_per_sack()), "%.1f" % GameState.kiln_time()]
			(_w["stock_bar"] as ProgressBar).value = float(stock) / float(GameState.KILN_STOCK)
			var bars: Array = _w["bars"]
			for i in bars.size():
				var bar: ProgressBar = bars[i]
				bar.visible = i < GameState.kiln_slots()
				bar.value = float(slots[i]) if i < slots.size() else 0.0
			(_w["feed1"] as Button).disabled = GameState.sacks <= 0 or stock >= GameState.KILN_STOCK
			(_w["feedall"] as Button).disabled = GameState.sacks <= 0 or stock >= GameState.KILN_STOCK
			if _w.has("temp_bar"):
				(_w["temp_bar"] as ProgressBar).value = economy.temp
				var t: String = "온도: 초록 구간(55~82%)이면 굽는 속도 ×2"
				if economy.overheat > 0.0:
					t = "너무 뜨거워요! 잠깐 식는 중"
				elif economy.temp_in_zone():
					t = "적정 온도! 굽는 속도 ×2"
				(_w["temp_label"] as Label).text = t
	for key in _w_rows:
		var r: Dictionary = _w_rows[key]
		(r["row"] as Control).visible = GameState.upgrade_visible(key)
		(r["lv"] as Label).text = "%s  Lv.%d" % [GameState.UPGRADES[key]["name"], GameState.level(key)]
		var btn: Button = r["btn"]
		if GameState.is_maxed(key):
			btn.text = "MAX"
			btn.disabled = true
		elif buy_mode == 1:
			btn.text = GameState.fmt(GameState.upgrade_cost(key))
			btn.disabled = not GameState.can_buy(key)
		elif buy_mode == 10:
			var left := int(GameState.UPGRADES[key]["max"]) - GameState.level(key)
			var n := mini(10, left)
			var c := GameState.cost_for(key, n)
			btn.text = "×%d  %s" % [n, GameState.fmt(c)]
			btn.disabled = GameState.money < c
		else:
			var n := GameState.affordable_levels(key)
			if n > 0:
				btn.text = "×%d  %s" % [n, GameState.fmt(GameState.cost_for(key, n))]
			else:
				btn.text = GameState.fmt(GameState.upgrade_cost(key))
			btn.disabled = n <= 0
	if _w.has("buy_mode"):
		(_w["buy_mode"] as Button).text = "살 양: " + ("×1" if buy_mode == 1 else ("×10" if buy_mode == 10 else "최대"))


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
	var close := _button("닫기 (K)", toggle_tree)
	close.custom_minimum_size = Vector2(100, 36)
	head.add_child(close)
	var info := _label(Label.new(), 13, Color(0.8, 0.75, 0.65))
	info.text = "스킬 포인트: 판매 누적 마일스톤(100, 1K, 10K…)마다 1점, 바늘 조각 2점, 호감도 레벨업 1점.   손 = 직접 플레이형 / 시계 = 방치형\n필살기: 배운 것 중 하나를 장착. 직접 흡입하면 게이지가 차고, 가득 차면 R키로 발동"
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
		for id in GameState.SKILLS:
			var sk: Dictionary = GameState.SKILLS[id]
			if int(sk["branch"]) == b:
				var row := int(sk.get("row", 0 if sk["kind"] == "neutral" else 1))
				(r0 if row == 0 else r1).add_child(_make_skill_node(id))


func _make_skill_node(id: String) -> Control:
	var sk: Dictionary = GameState.SKILLS[id]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(185, 150)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	var icon := ""
	match String(sk["kind"]):
		"direct": icon = "[손] "
		"idle": icon = "[시계] "
		"ult": icon = "[필살] "
	var name_l := _label(Label.new(), 17, Color(1, 0.95, 0.85))
	name_l.text = icon + String(sk["name"])
	v.add_child(name_l)
	var desc := _label(Label.new(), 13, Color(0.85, 0.8, 0.7))
	desc.text = sk["desc"]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(165, 0)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(desc)
	var btn := Button.new()
	_style_button(btn, 14)
	btn.custom_minimum_size = Vector2(0, 34)
	btn.pressed.connect(func():
		if GameState.has_skill(id):
			GameState.equip_ult(id)   # 필살기는 배운 뒤 눌러서 장착
		else:
			GameState.buy_skill(id))
	v.add_child(btn)
	tree_nodes[id] = {"panel": panel, "btn": btn}
	return panel


func _refresh_tree() -> void:
	tree_points.text = "남은 포인트 %d" % GameState.skill_points
	for id in tree_nodes:
		var n: Dictionary = tree_nodes[id]
		var sk: Dictionary = GameState.SKILLS[id]
		var btn: Button = n["btn"]
		var panel: PanelContainer = n["panel"]
		if GameState.has_skill(id) and sk["kind"] == "ult":
			btn.text = "장착 중" if GameState.equipped_ult == id else "장착하기"
			btn.disabled = GameState.equipped_ult == id
			panel.add_theme_stylebox_override("panel", sb(Color(0.3, 0.16, 0.2) if GameState.equipped_ult == id else Color(0.25, 0.32, 0.16), Color(1.0, 0.55, 0.6) if GameState.equipped_ult == id else Color(0.6, 0.85, 0.4), 2, 10, 10))
		elif GameState.has_skill(id):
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
	if not GameState.has_building("research") and not tree_root.visible:
		show_banner("연구 책상을 먼저 지어야 해요 (건설 부지)")
		return
	close_window()
	ach_root.visible = false
	tree_root.visible = not tree_root.visible
	_refresh_tree()


func tree_open() -> bool:   # 화면을 덮는 창(스킬트리·업적)이 떠 있는지
	return tree_root.visible or ach_root.visible


func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return   # 타이틀 화면 중
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_Q and GameState.dessert_unlocked() and not popup_open():
			dessert_requested.emit()
			get_viewport().set_input_as_handled()
		elif dessert_open:
			return
		elif e.keycode == KEY_K:
			toggle_tree()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_J:
			toggle_achievements()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_R:
			ult_requested.emit()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE and (window.visible or tree_root.visible or ach_root.visible or popup_open()):
			if popup_open():
				get_viewport().set_input_as_handled()   # 팝업은 버튼으로만 닫음 (ESC 메뉴도 안 뜸)
				return
			close_window()
			tree_root.visible = false
			ach_root.visible = false
			get_viewport().set_input_as_handled()


# ── 업적 / 옷장 화면 ────────────────────────────────────────
func _build_achievements() -> void:
	ach_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ach_root.mouse_filter = Control.MOUSE_FILTER_STOP
	ach_root.visible = false
	add_child(ach_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ach_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ach_root.add_child(center)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", sb(Color(0.14, 0.1, 0.07, 0.97), Color(0.75, 0.55, 0.3), 3, 16, 20))
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	for t in [["ach", "업적"], ["wardrobe", "옷장"], ["stats", "통계"]]:
		var tb := _button(t[1], _set_ach_tab.bind(t[0]), 18)
		tb.custom_minimum_size = Vector2(110, 40)
		head.add_child(tb)
		ach_tab_btns[t[0]] = tb
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(_label(ach_pearls, 20, Color(0.75, 0.95, 1.0)))
	var close := _button("닫기 (J)", toggle_achievements)
	close.custom_minimum_size = Vector2(100, 36)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	ach_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_list.add_theme_constant_override("separation", 6)
	scroll.add_child(ach_list)


func toggle_achievements() -> void:
	if popup_open() or dessert_open:
		return
	close_window()
	tree_root.visible = false
	ach_root.visible = not ach_root.visible
	_refresh_achievements()


func _set_ach_tab(t: String) -> void:
	ach_tab = t
	_refresh_achievements()


func _ach_row(title: String, desc: String, right: String, btn_text: String, enabled: bool, cb: Callable, style: int) -> void:
	# style: 0 잠김/진행 중, 1 받을 수 있음, 2 완료
	var row := PanelContainer.new()
	var bgs: Array[Color] = [Color(0.18, 0.14, 0.11), Color(0.32, 0.25, 0.12), Color(0.2, 0.26, 0.15)]
	var bds: Array[Color] = [Color(0.35, 0.3, 0.25), Color(1.0, 0.8, 0.4), Color(0.55, 0.75, 0.4)]
	var bg: Color = bgs[style]
	var bd: Color = bds[style]
	row.add_theme_stylebox_override("panel", sb(bg, bd, 2 if style == 1 else 1, 8, 8))
	ach_list.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	h.add_child(tv)
	var tl := _label(Label.new(), 17, Color(1, 0.95, 0.85) if style > 0 else Color(0.8, 0.75, 0.68))
	tl.text = title
	tv.add_child(tl)
	var dl := _label(Label.new(), 13, Color(0.8, 0.75, 0.65))
	dl.text = desc
	tv.add_child(dl)
	var rl := _label(Label.new(), 13, Color(0.75, 0.9, 1.0))
	rl.text = right
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(rl)
	if btn_text != "":
		var b := _button(btn_text, cb, 14)
		b.custom_minimum_size = Vector2(96, 36)
		b.disabled = not enabled
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)


func _refresh_achievements() -> void:
	if not ach_root.visible:
		return
	ach_pearls.text = "사막 진주  %d" % GameState.pearls
	for t in ach_tab_btns:
		(ach_tab_btns[t] as Button).disabled = t == ach_tab
	for c in ach_list.get_children():
		ach_list.remove_child(c)
		c.queue_free()
	if ach_tab == "ach":
		var done := GameState.achieved.size()
		var head := _label(Label.new(), 14, Color(0.85, 0.8, 0.7))
		head.text = "달성 %d / %d   ·   업적과 진주, 복장은 '처음부터'를 눌러도 남아요" % [done, GameState.ACHIEVEMENTS.size()]
		ach_list.add_child(head)
		# 받을 수 있는 것 → 진행 중 → 받은 것 순서
		var order: Array = []
		for pass_i in 3:
			for a in GameState.ACHIEVEMENTS:
				var id: String = a["id"]
				var st := 2 if GameState.claimed.has(id) else (1 if GameState.achieved.has(id) else 0)
				if (pass_i == 0 and st == 1) or (pass_i == 1 and st == 0) or (pass_i == 2 and st == 2):
					order.append([a, st])
		for e in order:
			var a: Dictionary = e[0]
			var st: int = e[1]
			var prog := ""
			if st == 0:
				prog = "  (%s / %s)" % [GameState.fmt(minf(GameState.stat(a["stat"]), float(a["goal"]))), GameState.fmt(float(a["goal"]))]
			var btns: Array[String] = ["", "보상 받기", "받음"]
			var btn: String = btns[st]
			_ach_row(a["name"], String(a["desc"]) + prog, GameState.reward_text(a["reward"]), btn, st == 1, _on_claim.bind(a["id"]), st)
	elif ach_tab == "stats":
		var rows := [
			["플레이 시간", GameState.fmt_time(GameState.stat("playtime"))],
			["지금 스테이지", "%d / %d%s" % [GameState.stage, GameState.MAX_STAGE, "  (클리어함)" if GameState.game_cleared else ""]],
			["빨아들인 모래", GameState.fmt(GameState.stat("sand"))],
			["찾은 바늘 조각", GameState.fmt(GameState.stat("needles"))],
			["만든 포대", GameState.fmt(GameState.stat("sacks"))],
			["만든 유리", GameState.fmt(GameState.stat("glass"))],
			["만든 공예품", GameState.fmt(GameState.stat("crafts"))],
			["준 선물", GameState.fmt(GameState.stat("gifts"))],
			["부순 벽돌", GameState.fmt(GameState.stat("bricks"))],
			["필살기 사용", GameState.fmt(GameState.stat("ults"))],
			["주운 반짝이", GameState.fmt(GameState.stat("sparkles"))],
			["누적 판매액", GameState.fmt(GameState.total_sales)],
			["자리 비운 동안 번 돈", GameState.fmt(GameState.stat("offline_money"))],
			["업적", "%d / %d" % [GameState.achieved.size(), GameState.ACHIEVEMENTS.size()]],
			["복장", "%d / %d" % [GameState.owned_costumes.size(), GameState.COSTUMES.size()]],
		]
		for r in rows:
			var h := HBoxContainer.new()
			ach_list.add_child(h)
			var a := _label(Label.new(), 17, Color(0.9, 0.85, 0.75))
			a.text = r[0]
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(a)
			var b := _label(Label.new(), 17, Color(1, 0.95, 0.85))
			b.text = r[1]
			h.add_child(b)
	else:
		var info := _label(Label.new(), 14, Color(0.85, 0.8, 0.7))
		info.text = "복장은 업적으로 해금되고, 사막 진주로 사서 입혀요.  (지금은 임시로 색만 바뀌어요)"
		ach_list.add_child(info)
		for target in ["heroine", "cat"]:
			var head := _label(Label.new(), 19, Color(1, 0.8, 0.45) if target == "cat" else Color(1, 0.65, 0.8))
			head.text = "디저트 캐릭터" if target == "heroine" else "고양이"
			ach_list.add_child(head)
			for id in GameState.COSTUME_ORDER:
				var c: Dictionary = GameState.COSTUMES[id]
				if c["target"] != target:
					continue
				var owned := GameState.owned_costumes.has(id)
				var wearing: bool = GameState.equipped.get(target, "") == id
				var desc := ""
				var btn := ""
				var enabled := false
				var cb: Callable
				var st := 0
				if owned:
					desc = "입는 중" if wearing else "보유"
					btn = "입는 중" if wearing else "입기"
					enabled = not wearing
					cb = GameState.wear_costume.bind(id)
					st = 2
				elif GameState.costume_unlocked(id):
					desc = "해금됨"
					btn = "진주 %d" % int(c["price"])
					enabled = GameState.pearls >= int(c["price"])
					cb = GameState.buy_costume.bind(id)
					st = 1
				else:
					desc = "업적 '%s' 보상을 받으면 해금" % GameState.costume_source(id)
					btn = "잠김"
				_ach_row(c["name"], desc, "", btn, enabled, cb, st)


func _on_pearls_changed() -> void:
	refresh()
	_refresh_achievements()


func _on_costume_changed(_target: String) -> void:
	_refresh_achievements()


func _on_claim(id: String) -> void:
	if GameState.claim(id):
		var r: Dictionary = GameState.achievement(id)["reward"]
		if r.has("costume"):
			show_banner("복장 '%s' 해금! 옷장에서 살 수 있어요" % GameState.COSTUMES[r["costume"]]["name"])
		refresh()
		_refresh_achievements()


func _on_achievement(id: String) -> void:
	show_banner("업적 달성!  '%s'  (J)" % GameState.achievement(id)["name"])
	Sfx.play("chime", 1.25, -3.0)
	refresh()
	_refresh_achievements()
	ach_btn.pivot_offset = ach_btn.size * 0.5
	var tw := ach_btn.create_tween()
	tw.tween_property(ach_btn, "scale", Vector2(1.25, 1.25), 0.12)
	tw.tween_property(ach_btn, "scale", Vector2.ONE, 0.2)


# ── 필살기 게이지 ───────────────────────────────────────────
func _build_ult_gauge() -> void:
	ult_panel.position = Vector2(1000, 560)
	ult_panel.custom_minimum_size = Vector2(260, 0)
	ult_panel.add_theme_stylebox_override("panel", sb(Color(0.12, 0.08, 0.06, 0.88), Color(0.85, 0.45, 0.4), 2, 12, 10))
	ult_panel.visible = false
	add_child(ult_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	ult_panel.add_child(v)
	v.add_child(_label(ult_name, 16, Color(1, 0.8, 0.7)))
	ult_bar.custom_minimum_size = Vector2(0, 16)
	ult_bar.max_value = 1.0
	ult_bar.show_percentage = false
	ult_bar.add_theme_stylebox_override("background", sb(Color(0.28, 0.2, 0.15), Color(0, 0, 0, 0), 0, 6, 0))
	ult_bar.add_theme_stylebox_override("fill", sb(Color(1.0, 0.45, 0.35), Color(0, 0, 0, 0), 0, 6, 0))
	v.add_child(ult_bar)
	_style_button(ult_btn, 15)
	ult_btn.custom_minimum_size = Vector2(0, 36)
	ult_btn.pressed.connect(func(): ult_requested.emit())
	v.add_child(ult_btn)


func _refresh_ult() -> void:
	var id := GameState.equipped_ult
	ult_panel.visible = id != "" and not dessert_open
	if id == "":
		return
	ult_name.text = "필살기: %s" % GameState.SKILLS[id]["name"]
	if GameState.ult_active != "":
		ult_bar.value = GameState.ult_left / maxf(0.01, float(GameState.ULT_DURATION[GameState.ult_active]))
		ult_btn.text = "발동 중  %.0f초" % ceilf(GameState.ult_left)
		ult_btn.disabled = true
	else:
		ult_bar.value = GameState.ult_gauge
		ult_btn.disabled = not GameState.ult_ready()
		ult_btn.text = "발동 (R)" if GameState.ult_ready() else "흡입해서 충전  %d%%" % int(GameState.ult_gauge * 100.0)


# ── 다음 목표 / 흡입 리듬 / 돈 카운터 ─────────────────────────
func _build_goal_and_rhythm() -> void:
	_label(goal_label, 16, Color(1, 0.95, 0.8))
	goal_label.add_theme_constant_override("outline_size", 8)
	goal_label.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03, 0.9))
	goal_label.position = Vector2(440, 74)
	goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(goal_label)
	rhythm_box.position = Vector2(540, 640)
	rhythm_box.custom_minimum_size = Vector2(200, 0)
	rhythm_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rhythm_box)
	_label(rhythm_label, 15, Color(1, 0.95, 0.85))
	rhythm_label.add_theme_constant_override("outline_size", 6)
	rhythm_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	rhythm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhythm_box.add_child(rhythm_label)
	rhythm_bar.custom_minimum_size = Vector2(200, 10)
	rhythm_bar.max_value = 1.0
	rhythm_bar.show_percentage = false
	rhythm_bar.add_theme_stylebox_override("background", sb(Color(0.15, 0.1, 0.08, 0.7), Color(0, 0, 0, 0), 0, 5, 0))
	rhythm_bar.add_theme_stylebox_override("fill", sb(Color(1.0, 0.8, 0.35), Color(0, 0, 0, 0), 0, 5, 0))
	rhythm_box.add_child(rhythm_bar)


func set_goal(text: String) -> void:
	goal_label.text = text


const RHYTHM_COLORS := [Color(0.85, 0.8, 0.7), Color(0.6, 0.9, 1.0), Color(0.75, 1.0, 0.5), Color(1.0, 0.6, 0.3)]

func _update_rhythm() -> void:
	var tier := GameState.rhythm_tier()
	var frenzy := GameState.frenzy_left > 0.0
	rhythm_box.visible = (GameState.rhythm > 0.01 or frenzy) and not dessert_open
	rhythm_bar.value = GameState.rhythm
	var t := "흡입 리듬 ×%s" % str(GameState.RHYTHM_MULTS[tier])
	if frenzy:
		t += "   모래 광풍 ×3 (%d초)" % int(ceilf(GameState.frenzy_left))
	rhythm_label.text = t
	var col: Color = RHYTHM_COLORS[tier]
	rhythm_label.add_theme_color_override("font_color", col)
	(rhythm_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = col


## 돈은 바로 바뀌지 않고 굴러 올라감. 늘어날 때 살짝 커졌다 돌아옴
func _update_money_counter(delta: float) -> void:
	var target := GameState.money
	if target > _shown_money + 0.5:
		_money_pop = 1.0
	if absf(target - _shown_money) < 0.5 or target < _shown_money:
		_shown_money = target
	else:
		_shown_money = lerpf(_shown_money, target, clampf(delta * 6.0, 0.0, 1.0))
	money_label.text = "돈 %s" % GameState.fmt(_shown_money)
	_money_pop = maxf(0.0, _money_pop - delta * 4.0)
	money_label.pivot_offset = money_label.size * 0.5
	money_label.scale = Vector2.ONE * (1.0 + 0.12 * _money_pop)
	money_label.add_theme_color_override("font_color", Color(1, 0.96, 0.88).lerp(Color(0.7, 1.0, 0.55), _money_pop))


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
	ach_root.visible = false
	close_window()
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
