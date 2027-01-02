extends CanvasLayer
## 화면 UI
##   항상 보이는 것: 상단 정보바, 모래 통, 조작 안내
##   물건을 눌렀을 때 뜨는 창: 작업대 / 상인 수레 / 포대자루 / 건설 부지(건설하기) / 용광로 / 공방
##   연구 책상을 누르면 스킬트리
##   그 밖: 스킬트리(K), 팝업, 안내 문구

signal reset_requested
signal menu_requested
signal dessert_requested
signal heroine_requested(who: String)   # 제사장의 집 / 사자 제단을 누르면 그 히로인으로
signal ult_requested
signal follow_toggled
signal home_view_requested
signal suck_lock_toggled
var suck_lock := false     # main.gd가 알려 줌 (리듬 막대에 표시)
signal built(pad: int)
signal event_requested(id: String)
signal gallery_requested(tab: String)
signal next_mountain_requested

const BinView := preload("res://scripts/bin_view.gd")

var economy: Node:
	set(v):
		economy = v
		bin_view.economy = v
		machine.economy = v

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
var machine := SandMachine.new()

# 상호작용 창
var window := PanelContainer.new()
var window_title := Label.new()
var window_icon := UISkin.icon_rect("workbench", 34)
var window_body := VBoxContainer.new()
var window_scroll := ScrollContainer.new()   # 내용이 화면보다 길면 스크롤
var window_kind := ""
var window_index := 0
var _w := {}          # 지금 열린 창의 갱신할 컨트롤들
var _w_rows := {}     # 업그레이드 키 -> {lv, btn}
var buy_mode := 1     # 업그레이드 한 번에 사는 양 — 12/14부터 늘 1 (버튼 숨김)

var popup_root := Control.new()
var popup_title := Label.new()
var popup_body := Label.new()
var _popup_box: PanelContainer
var _popup_loop: HBoxContainer
var _popup_img: TextureRect      # 팝업 위 그림 (다녀오셨어요 등, 평소엔 숨김)
const LOOP_STEPS := [["sand", "모래산 파기"], ["sack", "통 눌러 붓기"], ["coin", "돈"], ["arrow_up", "업그레이드"], ["needle", "제단에 바늘"]]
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
var goal_panel := PanelContainer.new()
# 할 일 카드 (왼쪽 위): 지금 해야 할 일 하나만 크게
# 오른쪽 "지금 살 수 있는 업그레이드" 상점 (창 세 개를 뒤지지 않아도 되게)
var dock := PanelContainer.new()
var dock_list := VBoxContainer.new()
var dock_title := Label.new()
var dock_rows: Array = []          # [{key, row, name, eff, btn}]
var dock_folded := false
var dock_fold_btn: Button = null
var dock_allowed := false          # 튜토리얼 초반엔 숨김
var _dock_t := 0.0
const DOCK_ROWS := 3         # 한 번에 고를 것이 너무 많으면 헷갈림 → 싼 순서로 3개까지 (12/14 4 → 3)
const UPGRADE_ICON := {"vacuum": "tool_vacuum", "shovel": "up_shovel", "radius": "up_radius", "speed": "up_speed", "partner": "up_partner", "price": "up_price",
	"drill": "tool_drill", "bin": "up_bin", "sack": "sack", "pour": "up_pour", "kiln_speed": "up_kiln"}   # 업그레이드마다 그림으로 구분
const DOCK_ICON := {"workbench": "workbench", "sack": "sack", "merchant": "merchant", "kiln": "glass", "craft": "dessert"}
var side_arrow: TextureRect = null
var _side_pos := Vector2.ZERO
var pointer := VBoxContainer.new()   # 튜토리얼 화살표 (누를 곳을 가리킴)
var pointer_label := Label.new()
var _pointer_pos := Vector2.ZERO
var _pointer_target := ""
var guide_panel := PanelContainer.new()
var guide_title := Label.new()
var guide_text := Label.new()
var guide_sub := Label.new()
var guide_bar := ProgressBar.new()
var guide_sugg_box := VBoxContainer.new()
var guide_sugg_btns: Array = []
var _sugg_t := 0.0
var guide_icon: TextureRect = null
var guide_face: TextureRect = null
var guide_target := ""       # 반짝이게 할 단축바 버튼 id ("bin" = 모래 통)
var guide_skill := ""        # 부탁이 배우라고 하는 스킬: 스킬트리를 열면 그 단추가 반짝임
var guide_tutorial := false  # 튜토리얼 중이면 다른 빨간 배지는 숨김 (하나만 보이게)
var _guide_t := 0.0
var rhythm_box := VBoxContainer.new()
var rhythm_label := Label.new()
var rhythm_bar := ProgressBar.new()
var hotbar := HBoxContainer.new()
var hot_btns := {}          # id -> Button
var _hold_key := ""         # 업그레이드 버튼을 누르고 있는 중이면 그 키 (연속 구매)
var _hold_t := 0.0
var _shown_money := 0.0
var _money_hold := 0.0     # 아직 '받기' 안 누른 보상 몫 — 돈 칸에서 빼고 보여 줌 (12/21: 다녀오셨어요 창 뒤에서 이미 늘어 있던 것)
var _money_pop := 0.0

var _sale_acc := 0.0
var money_pill_ref: Control = null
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
	_build_guide()
	_build_dock()
	_build_pointer()
	_build_popup()
	GameState.money_changed.connect(func(_v): refresh())
	GameState.saved.connect(_on_saved)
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


func _style_button(btn: Button, font_size := 15, kind := "gold") -> void:
	UISkin.button(btn, kind, font_size)


## 창 오른쪽 위 X 버튼
func _close_button(cb: Callable, tip: String) -> Button:
	var x := Button.new()
	x.icon = UISkin.icon("cross")
	x.expand_icon = true
	x.custom_minimum_size = Vector2(44, 40)
	x.tooltip_text = tip
	UISkin.button(x, "red", 14)
	x.add_theme_constant_override("icon_max_width", 26)
	x.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x.pressed.connect(cb)
	return x


func _button(text: String, cb: Callable, font_size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 40)
	_style_button(b, font_size)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


# ── 상단 바 / 하단 ──────────────────────────────────────────
var stock_pills := {}   # 이름 -> [pill, label]

func _pill(icon_name: String, l: Label, font_size: int, col := Color(1, 0.96, 0.88)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UISkin.pill())
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	h.add_child(UISkin.icon_rect(icon_name, 30 if font_size >= 22 else 26))
	_label(l, font_size, col)
	UISkin.outline(l, 5)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	return p


var bless_pill: PanelContainer
var bless_label := Label.new()
var _bless_who := ""

func _update_bless_pill() -> void:
	if bless_pill == null:
		return
	var G := GameState
	var on := G.blessing_left() > 0.0
	bless_pill.visible = on
	if not on:
		return
	if _bless_who != G.blessing:
		_bless_who = G.blessing
		var ic: TextureRect = bless_pill.get_child(0).get_child(0)
		ic.texture = UISkin.icon("heart")
	var what := "모래 값" if G.blessing == "nefer" else "흡입·고양이"
	bless_label.text = "%s +%d%%  %d:%02d" % [what, int(round(G.blessing_power * 100.0)), int(G.blessing_left()) / 60, int(G.blessing_left()) % 60]
	bless_pill.tooltip_text = G.blessing_text()


func _build_top_bar() -> void:
	var h := HBoxContainer.new()
	h.position = Vector2(14, 10)
	h.size = Vector2(1252, 46)
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	# 스테이지 칸은 뺌 — 할 일 카드 머리글("스테이지 n / 4")과 겹쳤음 (12/14 "UI 최대한 줄여")
	var money_pill := _pill("coin", money_label, 24)
	money_pill_ref = money_pill
	UISkin.pixel(money_label)
	UISkin.pixel(stage_label)
	money_label.custom_minimum_size = Vector2(110, 0)
	var mh: HBoxContainer = money_pill.get_child(0)
	_label(rate_label, 14, Color(0.75, 1.0, 0.6))
	rate_label.mouse_filter = Control.MOUSE_FILTER_STOP     # 툴팁 보이게
	UISkin.outline(rate_label, 4)
	rate_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mh.add_child(rate_label)
	money_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	money_pill.tooltip_text = "누르면 수입 내역"
	money_pill.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			show_popup("수입 내역", _income_breakdown(), [["닫기", func(): pass]]))
	h.add_child(money_pill)
	for e in [["sack", "포대 — 판매 기계에서 '포대로'를 고르면 담겨요. 건물을 짓고, 주문에 납품하고, 용광로에서 선물을 구울 때 써요."],
			["glass", "유리 — 용광로에서 포대를 녹여 만들어요. 포대보다 비싸게 팔리고 공방 재료가 돼요."],
			["dessert", "선물 — 용광로에서 포대로 구워요. 디저트 모드에서 히로인에게."],
			["pearl", "사막 진주 — 업적·보물상자·레일라 특가로 얻어요. 상점의 '옷 가게'에서 히로인 옷을 사요."]]:
		var l := Label.new()
		var p := _pill(e[0], l, 18)
		p.tooltip_text = e[1]
		h.add_child(p)
		stock_pills[e[0]] = [p, l]
		if e[0] == "sack":
			# 포대 숫자를 누르면 바로 모두 팔기 (팔 때마다 상인 창 열기 → 팔기 → 닫기 세 번 누르던 것)
			p.mouse_filter = Control.MOUSE_FILTER_STOP
			p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			p.tooltip_text = "누르면 포대 모두 팔기"
			p.gui_input.connect(_on_sack_pill_input)
	stock_label.visible = false
	# 히로인의 축복: 위쪽 줄 재료 칸 옆 (어떤 창도 가리지 않는 자리)
	bless_pill = _pill("heart", bless_label, 16, Color(1.0, 0.75, 0.85))
	bless_pill.visible = false
	bless_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(bless_pill)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(spacer)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", UISkin.pill())
	pp.tooltip_text = "모래산을 얼마나 치웠는지 — 10%마다 히로인과 나눌 새 화제"
	pp.mouse_filter = Control.MOUSE_FILTER_STOP
	pp.visible = false    # '제단까지 n층'은 할 일 카드 막대 + 산 위 ▼ 표시와 같은 정보라 뺌
	h.add_child(pp)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 6)
	pp.add_child(ph)
	ph.add_child(UISkin.icon_rect("sand", 26))
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 0)
	ph.add_child(pv)
	_label(progress_label, 14, Color(1, 0.92, 0.75))
	UISkin.outline(progress_label, 4)
	pv.add_child(progress_label)
	progress.custom_minimum_size = Vector2(200, 12)
	progress.show_percentage = false
	progress.max_value = 1.0
	UISkin.bar(progress, Color(1.0, 0.78, 0.35))
	pv.add_child(progress)
	# 오른쪽 위: 도움말 / 메뉴 (예전 '처음부터' 휴지통은 메뉴 안으로 옮김 — 실수로 누르기 쉬운 자리였음)
	var helpb := Button.new()
	helpb.text = "?"
	helpb.tooltip_text = "도움말 — 게임 방법과 화면 설명 (F1)"
	helpb.custom_minimum_size = Vector2(42, 40)
	UISkin.button(helpb, "blue", 20)
	helpb.pressed.connect(show_help)
	helpb.visible = false   # 도움말은 F1 / 메뉴(ESC) 안으로
	h.add_child(helpb)
	var reset := Button.new()
	reset.icon = UISkin.icon("settings")
	reset.expand_icon = true
	reset.tooltip_text = "메뉴 (ESC) — 환경설정, 타이틀, 처음부터"
	reset.custom_minimum_size = Vector2(48, 44)
	UISkin.button(reset, "gold", 12)
	for st in ["normal", "hover", "pressed"]:      # 안쪽 여백이 커서 톱니바퀴가 점처럼 작았음 (12/23)
		var rs := reset.get_theme_stylebox(st).duplicate() as StyleBox
		rs.set_content_margin_all(5.0)
		reset.add_theme_stylebox_override(st, rs)
	reset.add_theme_constant_override("icon_max_width", 34)
	reset.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset.pressed.connect(func(): menu_requested.emit())
	h.add_child(reset)


func _build_bottom() -> void:
	bin_view.position = Vector2(24, 490)
	add_child(bin_view)
	machine.z_index = 60
	add_child(machine)
	machine.payout_done.connect(coin_fly)
	bin_view.clicked.connect(func():
		if machine.open_ and not machine.auto:
			if Time.get_ticks_msec() - machine.opened_ms > GameState.CLICK_CALM:      # 통을 두 번 누르면 기계가 떴다 바로 닫혀 하나도 안 팔렸음 (자동 작업 181)
				machine.close()
		elif not popup_open() and not tree_open() and not dessert_open:
			close_window()
			machine.close()      # 작은 자동 기계가 떠 있으면 큰 기계로
			machine.open())
	_build_tool_bar()
	var bt := _label(Label.new(), 15, UISkin.TEXT_GOLD)
	bt.text = "모래 통"
	UISkin.pixel(bt)
	UISkin.outline(bt, 5)
	bt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bt.position = Vector2(24, 468)
	bt.size = Vector2(150, 20)
	bt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bt.visible = false     # 통 그림만으로 충분 (이름은 마우스를 올리면)
	bin_view.tooltip_text = "모래 통 — 차면 눌러서 판매 기계에 부어요"
	add_child(bt)
	var help := _label(Label.new(), 15, Color(1, 0.97, 0.9, 1.0))   # 12→14: 모래 위 12px는 1024 창에서 거의 안 읽힘 (12/21)
	controls_help = help    # 처음 3분만 보이고 사라짐 (익숙해지면 글자만 차지함. F1 도움말에 그대로 있음)
	help.text = "Space = 손 떼도 계속 파기  ·  WASD 이동  ·  휠 확대  ·  오른쪽 드래그 회전"
	help.add_theme_stylebox_override("normal", UISkin.strip())
	help.position.y = 16.0      # 맨 위 가운데 빈자리: 아래쪽은 하단 바·건물과 겹침 (자동 작업 38)
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help.name = "Help"
	add_child(help)
	help.reset_size()
	help.position.x = 730.0 - help.size.x * 0.5
	_build_hotbar()


## 아래쪽 메뉴 바: 작업장까지 카메라를 옮기지 않아도 바로 열 수 있게. 할 일이 있으면 금색 테두리 + ●
const HOTBAR := [
	["workbench", "작업대", "1", "workbench"], ["sacks", "포대자루", "2", "sack"], ["merchant", "상점", "3", "coin"],
	["build", "건설", "4", "build"], ["skill", "스킬", "K", "skill"], ["ach", "업적", "J", "ach"], ["dessert", "디저트", "Q", "heart"]]
const HOTBAR_HELP := {"workbench": "도구를 바꾸고 업그레이드해요", "sacks": "모은 포대를 팔거나 주문에 넣어요",
	"merchant": "새 도구·설계도·주문·옷을 봐요", "build": "포대로 건물을 지어요", "skill": "스킬 포인트로 영구 능력을 배워요",
	"ach": "업적 보상을 받고 도감·통계를 봐요", "dessert": "히로인과 대화하고 선물을 줘요"}
var hot_badges := {}        # id -> 빨간 배지(할 일 있음)
var _hot_state := {}        # id -> 마지막으로 칠한 상태 (매 프레임 다시 칠하지 않게)

func _build_hotbar() -> void:
	var cc := CenterContainer.new()
	cc.position = Vector2(0, 640)
	cc.size = Vector2(1280, 60)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UISkin.hud_panel(8))
	cc.add_child(panel)
	hotbar.add_theme_constant_override("separation", 8)
	panel.add_child(hotbar)
	for e in HOTBAR:
		var id: String = e[0]
		var b: Button
		match id:
			"skill": b = skill_btn
			"ach": b = ach_btn
			"dessert": b = dessert_btn
			_: b = Button.new()
		_style_button(b, 14, "pink" if id == "dessert" else "gold")
		b.icon = UISkin.icon(e[3])
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.custom_minimum_size = Vector2(112, 54)      # 12/23 사용자: 하단 바를 가로로 넓게 → 이름도 늘 보이게
		b.tooltip_text = "%s  [%s 키]\n%s" % [e[1], e[2], HOTBAR_HELP[id]]
		b.pressed.connect(_on_hot_btn.bind(id))
		hotbar.add_child(b)
		hot_btns[id] = b
		var badge := TextureRect.new()
		badge.texture = UISkin.tex("badge")
		badge.size = Vector2(24, 24)      # 원래 크기 그대로 (18로 줄이면 도트가 찌그러짐)
		badge.position = Vector2(96, -9)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.visible = false
		b.add_child(badge)
		hot_badges[id] = badge


var _hotbar_guard := 0.0

func _on_hot_btn(id: String) -> void:
	if _hotbar_guard > 0.0:
		return
	_on_hotbar(id)


func _on_hotbar(id: String) -> void:
	Sfx.play("click", 1.0, -6.0)
	match id:
		"skill": toggle_tree()
		"ach": toggle_achievements()
		"dessert": dessert_requested.emit()
		"build": open_window("build", -1)
		"help": show_help()
		_: open_window(id, 0)


func _hotbar_attention(id: String) -> bool:
	match id:
		# 업그레이드는 오른쪽 상점이 알려 주니 단축바 빨간 표시는 '해야 할 일'에만
		"workbench": return false
		"sacks": return economy != null and economy.is_full()
		"merchant":
			if GameState.new_event_count("레일라") > 0 or GameState.goods_ready():
				return true
			for i in GameState.orders.size():
				if GameState.can_fill_order(i):
					return true
			return GameState.sacks >= 20 and not GameState.auto_sell
		"build":
			for t in GameState.BUILD_ORDER:
				if GameState.can_build(t):
					return true
			return false
		"dessert": return GameState.new_event_count("네페르") + GameState.new_event_count("세크메트") > 0
		"skill": return GameState.any_skill_buyable()
		"ach": return GameState.unclaimed_count() > 0
	return false


var _hot_seen := {}
var _new_menus: Array = []
var controls_help: Label = null

func _refresh_hotbar() -> void:
	_new_menus.clear()
	_refresh_hotbar_inner()
	if not _new_menus.is_empty():     # 같이 나타난 메뉴는 리본 하나로 (알림이 우르르 쌓이지 않게)
		show_banner("새 메뉴: " + " · ".join(PackedStringArray(_new_menus)))


func _refresh_hotbar_inner() -> void:
	(hotbar.get_parent() as Control).visible = hot_btns.values().any(func(x): return (x as Button).visible)      # 단추가 하나도 없는 첫 1분 동안 빈 틀이 까만 조각으로 보였음 (자동 작업 167)
	for e in HOTBAR:
		var id: String = e[0]
		var b: Button = hot_btns[id]
		var on := _hotbar_attention(id)
		var label: String = e[1]
		var cnt := 0
		var G := GameState
		var veteran := G.stage >= 2 or G.loop > 1 or not bool(G.settings.get("tutorial", true))
		match id:
			# 처음엔 쓸 수 있게 된 버튼만 하나씩 나타남 (점진적 공개)
			# 작업대(=오른쪽 업그레이드 상점과 같음)·포대자루(=왼쪽 아래 모래 통과 같음)는 겹쳐서 버튼에서 뺌. 단축키 1·2는 그대로
			"sacks": b.visible = false
			"workbench": b.visible = false
			"merchant": b.visible = veteran or G.stat("sacks") >= 1.0 or G.total_sales > 0.0
			"build": b.visible = veteran or G.build_unlocked("research") or G.has_building("research")
			"ach": b.visible = veteran or (G.achieved.size() > 0 and G.has_building("research"))   # 튜토리얼 중엔 숨김 (할 일과 상관없는 새 메뉴가 끼어들지 않게)
		match id:
			"skill":
				b.visible = GameState.has_building("research")
				if not GameState.all_skills_learned():
					cnt = GameState.skill_points
			"ach":
				cnt = GameState.unclaimed_count()
			"dessert":
				b.visible = GameState.dessert_unlocked()
		# 아이콘 + 이름 (12/23: 줄을 넓히면서 이름을 늘 보여 줌). 스킬 포인트·업적 보상 개수는 빨간 배지 안에
		b.text = label
		# 새로 나타난 버튼은 톡 튀어나오며 등장 + 리본 알림
		var was: bool = _hot_seen.get(id, b.visible)
		if b.visible and not was:
			b.pivot_offset = b.size * 0.5
			b.scale = Vector2(0.2, 0.2)
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_new_menus.append(String(e[1]))
			_hotbar_guard = 0.6     # 버튼이 새로 생기면 줄이 옆으로 밀림 → 잠깐 클릭 무시 (엉뚱한 버튼 눌림 방지)
		_hot_seen[id] = b.visible
		var badge: TextureRect = hot_badges[id]
		if guide_tutorial:
			on = id == guide_target     # 튜토리얼 중엔 할 일 버튼 하나만 표시
		badge.visible = on
		if on:
			badge.texture = UISkin.badge(cnt)
			badge.position.x = b.size.x - 16.0
			badge.pivot_offset = Vector2(12, 12)
			# 깜빡이는 표시가 여러 개면 정신없음 → 튜토리얼 대상 하나만 통통, 나머지는 가만히
			badge.scale = Vector2.ONE * ((1.0 + 0.12 * absf(sin(Time.get_ticks_msec() * 0.006))) if guide_tutorial and GameState.settings.get("shake", true) else 1.0)
		var open: bool = (window.visible and window_kind == id) or (id == "skill" and tree_root.visible) or (id == "ach" and ach_root.visible)
		var kind := "pink" if id == "dessert" else ("blue" if open else "gold")
		if _hot_state.get(id, "") != kind:
			_hot_state[id] = kind
			_style_button(b, 16, kind)
			b.add_theme_constant_override("icon_max_width", 34)


func refresh() -> void:
	stage_label.text = "%d / %d" % [GameState.stage, GameState.MAX_STAGE]
	_refresh_tree()
	_refresh_ult()


func _process(delta: float) -> void:
	_tick_thumbs()
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("hud", _pt0)


func _process_body(delta: float) -> void:
	_tick_banners(delta)
	if GameState.debug or GameState.trial:
		_tick_notes(delta)
	_hotbar_guard = maxf(0.0, _hotbar_guard - delta)
	if controls_help:
		controls_help.visible = GameState.stat("playtime") < 180.0 and GameState.stage < 2 and GameState.loop <= 1
	_tick_tip_card(delta)
	machine.avoid = tip_card.get_global_rect() if tip_card != null and is_instance_valid(tip_card) and tip_card.visible else Rect2()
	_update_money_counter(delta)
	_tick_haggle(delta)
	_tick_bellows(delta)
	if _merchant_face_t > 0.0:
		_merchant_face_t -= delta
		if _merchant_face_t <= 0.0 and window.visible and window_kind == "merchant":
			_merchant_face(["smile", "think"].pick_random(), GameState.fresh_pick(MERCHANT_HELLO, "leila_hi", 3), 0.0)
	_update_rhythm()
	_refresh_hotbar()
	_pulse_guide_target(delta)
	_move_pointer()
	if tree_open() or popup_open() or window.visible:   # 덮는 창이 뜨는 즉시 숨김 (0.25초 늦게 사라지던 것)
		guide_panel.visible = false
		if tree_open() or popup_open():
			dock.visible = false
	_sugg_t -= delta
	if _sugg_t <= 0.0:
		_sugg_t = 0.5
		_refresh_suggestions()
	_dock_t -= delta
	if _dock_t <= 0.0:
		_dock_t = 0.25
		_refresh_dock()
	# 오른쪽 상점 버튼도 누르고 있으면 연속 구매 (같은 줄을 계속)
	if not _dock_hold.is_empty():
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_dock_hold = {}
		else:
			_dock_hold_t -= delta
			if _dock_hold_t <= 0.0:
				_dock_hold_t = 0.12
				if GameState.can_buy(String(_dock_hold.get("key", ""))):
					_dock_buy(_dock_hold)
	# 업그레이드 버튼을 누르고 있으면 연속 구매
	if _hold_key != "":
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not window.visible:
			_hold_key = ""
		else:
			_hold_t -= delta
			if _hold_t <= 0.0:
				_hold_t = 0.09
				_on_buy(_hold_key)
	_sale_cd -= delta
	machine.economy.away = dessert_open
	if machine.economy.wants_auto_machine() and not machine.open_ and not dessert_open and not popup_open() and not input_blocked and visible:
		machine.open(true)
	# 창을 보는 동안 저절로 뜬 작은 기계는 창 뒤에서 부음. 앞에 떠서 상점의 사기·납품 단추와 스킬의 배우기 단추를 덮고 있었음 (자동 작업 197)
	machine.z_index = 0 if machine.auto and (window.visible or tree_open()) else 60
	_gain_t -= delta
	if _sale_acc > 0.0 and _sale_cd <= 0.0:
		_sale_cd = 0.5
		_float_money("+" + GameState.fmt(_sale_acc))
		_sale_acc = 0.0
	var gifts := GameState.gift_count()
	_set_pill("sack", GameState.sacks > 0 or GameState.stat("sacks") > 0.0, str(GameState.sacks))
	# 포대가 많이 쌓이면 숫자를 금색으로 (깜빡이지 않고, "눌러서 팔 수 있음"을 은근히)
	var sl: Label = stock_pills["sack"][1]
	sl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if GameState.sacks >= 10 and GameState.total_sales > 0.0 else Color(1, 0.96, 0.88))
	_set_pill("glass", false, "")     # 유리는 없앰 (12/14)
	_set_pill("dessert", gifts > 0, str(gifts))
	_set_pill("pearl", GameState.pearls > 0, str(GameState.pearls))
	_refresh_ult()
	if window.visible:
		_refresh_window()


func _cat_bond_text() -> String:
	var parts := PackedStringArray()
	for i in GameState.cat_count():
		parts.append("%s %s" % [GameState.CAT_NAMES[i], GameState.cat_hearts(i)])
	return "  ".join(parts)


func _stage_times_text() -> String:
	var parts := PackedStringArray()
	for k in range(1, GameState.MAX_STAGE + 1):
		var t := GameState.stat("stage_best_%d" % k)
		if t <= 0.0:
			t = GameState.stat("stage_time_%d" % k)
		parts.append(GameState.fmt_time(t) if t > 0.0 else "-")
	return " / ".join(parts)


func _on_sack_pill_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if GameState.sacks > 0 and GameState.total_sales > 0.0 and not popup_open():     # 첫 판매는 상인 수레에서 (튜토리얼), 실수로 다 팔지 않게 확인 (자동 작업 237)
			var n := GameState.sacks
			var val := n * GameState.sack_value()
			show_popup("포대 모두 팔기", "가진 포대 %d개를 모두 팔까요?\n예상 판매가: %s" % [n, GameState.fmt(val)], [
				["모두 팔기", func():
					if GameState.sacks > 0:
						GameState.sell_sacks(GameState.sacks)
						var pp: Control = stock_pills["sack"][0]
						pp.pivot_offset = pp.size * 0.5
						pp.scale = Vector2(1.15, 1.15)
						pp.create_tween().tween_property(pp, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)],
				["취소", func(): pass]])


func _set_pill(id: String, show: bool, text: String) -> void:
	var e: Array = stock_pills[id]
	(e[0] as Control).visible = show
	(e[1] as Label).text = text


func _on_sold(amount: float, _kind: String) -> void:
	_sale_acc += amount
	if window.visible and window_kind == "merchant" and _kind != "order" and _merchant_face_t <= 0.5:
		_merchant_face("laugh", GameState.fresh_pick(["감사합니다~ 또 오세요!", "음~ 고운 모래네요. 주판이 신나요!", "이걸로 카라반 낙타 간식 사야지~"], "leila_sold", 3))


## 판 돈 표시: 돈 칸 안의 '+n/초' 자리에 잠깐 '+판 돈'을 보여 줌
## (떠오르는 글자는 돈·초당 수입·할 일 카드 중 하나와 늘 겹쳤음 — 12/23)
var _gain_text := ""
var _gain_t := 0.0

func _float_money(text: String) -> void:
	if machine.covering():     # 판매 기계가 떠 있으면 거기 큰 숫자가 있음
		return
	_gain_text = text
	_gain_t = 0.9


var quiet_sp := false      # 산을 끝낸 창에 같은 말이 나올 때 (자동 작업 124)

func _on_skill_point(n: int) -> void:
	if not quiet_sp and hot_btns.has("skill") and (hot_btns["skill"] as Control).visible:      # 처음엔 곧바로 '새 메뉴: 스킬'이 나옴
		show_banner("스킬 포인트 +%d  (K키로 스킬트리)" % n)
	skill_btn.pivot_offset = skill_btn.size * 0.5
	var tw := skill_btn.create_tween()
	tw.tween_property(skill_btn, "scale", Vector2(1.25, 1.25), 0.12)
	tw.tween_property(skill_btn, "scale", Vector2.ONE, 0.2)


var income_rate := 0.0
var _saved_label: Label = null
var _saved_at := -999.0

## 자동 저장 표시: 오른쪽 아래에 은은하게 (너무 자주 뜨지 않게 30초에 한 번)
func _on_saved() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _saved_at < 30.0:
		return
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.ddSaveBad", true)):      # 저장이 안 되고 있는데 '저장됨'이라고 하지 않게 (100)
		return
	_saved_at = now
	if _saved_label == null:
		_saved_label = _label(Label.new(), 14, Color(1, 0.95, 0.85))
		UISkin.outline(_saved_label, 4)
		_saved_label.text = "저장됨"
		_saved_label.position = Vector2(1180, 694)
		_saved_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_saved_label)
	_saved_label.modulate.a = 0.0
	var tw := _saved_label.create_tween()
	tw.tween_property(_saved_label, "modulate:a", 0.75, 0.3)
	tw.tween_interval(1.2)
	tw.tween_property(_saved_label, "modulate:a", 0.0, 0.6)

var _rate_smooth := 0.0
var _rate_sum := 0.0
var _rate_w := 0.0

func set_rate(per_sec: float) -> void:
	# "약 n초 후"는 순간 수입 말고 약 40초 평균으로 (한 번 판 걸로 '5초 후'라고 속이지 않게)
	var dt := get_process_delta_time()
	# 첫 판매부터 평균을 냄. 처음엔 모인 시간만큼만으로 나눔 — 0에서 천천히 올라와 '약 7분 후'라고 겁주던 것 (12/23, 실제 20초)
	if per_sec > 0.0 or _rate_w > 0.0:
		var k := clampf(dt / 40.0, 0.0, 1.0)
		_rate_sum += (per_sec - _rate_sum) * k
		_rate_w += (1.0 - _rate_w) * k
	_rate_smooth = _rate_sum / maxf(0.12, _rate_w)
	income_rate = _rate_smooth
	if _rate_smooth > 1.0:
		GameState.stats["active_rate"] = _rate_smooth    # 오프라인 보상 상한용 (12/18)
	# 표시도 평균값으로: 팔 때만 확 튀고 평소엔 "+0/초"로 보이면 고장 난 것처럼 보임. 아직 수입이 없으면 숨김
	rate_label.text = ("+%s/초" % GameState.fmt(_rate_smooth)) if _rate_smooth >= 1.0 else ""
	if _gain_t > 0.0:
		rate_label.text = _gain_text
	rate_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4) if _gain_t > 0.0 else Color(0.75, 1.0, 0.6))
	rate_label.custom_minimum_size.x = 62.0 if rate_label.text != "" else 0.0
	rate_label.tooltip_text = _income_breakdown()


## 아직 못 사는 업그레이드에 붙는 안내. 가진 포대를 팔면 살 수 있으면 그렇게 알려 줌
## (수동 판매라 수입이 들쭉날쭉해서 "약 12분 후"처럼 겁주는 숫자가 나오던 문제)
func _wait_hint(cost: float) -> String:
	var G := GameState
	var lack := cost - G.money
	var stock := G.sacks * G.sack_value()
	if stock >= lack and G.sacks > 0:
		return "포대를 팔면 살 수 있어요"
	# 통에 든 모래로 모자란 돈이 채워지면 초를 세지 않고 할 일을 알려 줌 ('약 37초 후'인데 부으면 8초 만에 사지던 것). 셈에서 통을 빼 보니 오히려 짧게 틀려서 초는 그대로 (자동 작업 132)
	if G.bin * G.sand_price() >= lack and G.mach_pref != "sack":
		return "곧 살 수 있어요" if machine.open_ or G.has_skill("auto_pour") else "통을 팔면 살 수 있어요"
	if G.stage == 1 and G.loop <= 1 and G.mach_pref != "sack" and not G.has_skill("auto_pour"):      # 1장은 손으로 파야만 벎 → 할 일로 (자동 작업 168)
		var jars := ceili((lack - stock) / maxf(0.01, G.bin_capacity() * G.sand_price()))
		return "통 %d번 팔면 살 수 있어요" % jars if jars <= 9 else "돈 %s 부족" % G.fmt(maxf(1.0, ceilf(lack)))
	# '약 N초 후'는 쿨타임·방치 대기로 오해됨 → 모자란 돈으로 통일 (자동 작업 241)
	return "돈 %s 부족" % G.fmt(maxf(1.0, ceilf(lack)))


## "+N/초"에 마우스를 올리면 보이는 수입 계산 근거
func _income_breakdown() -> String:
	var G := GameState
	var lines := ["최근 판매한 돈의 초당 평균 (약 40초 기준)", "", "모래 1개 값  %s" % G.fmt(G.sand_price())]
	lines.append("· 스테이지 %d  ×%s" % [G.stage, str(snappedf(G.stage_value_mult(), 0.1))])
	if G.level("price") > 0:
		lines.append("· 단골 거래 Lv.%d  ×%s" % [G.level("price"), str(snappedf(1.0 + 0.25 * G.level("price"), 0.01))])
	if G.dex_bonus() > 0.0:
		lines.append("· 도감 보너스  +%d%%" % int(round(G.dex_bonus() * 100.0)))
	if G.bless_mult("nefer") > 1.0:
		lines.append("· 네페르의 축복  ×%s" % str(snappedf(G.bless_mult("nefer"), 0.01)))
	if G.loop > 1:
		lines.append("· 무한 모드 보너스  ×%s" % str(snappedf(G.loop_mult(), 0.01)))
	lines.append("")
	lines.append("연속 ×%s (쉬지 않고 계속하면 올라가요)" % str(G.RHYTHM_MULTS[G.rhythm_tier()]))
	lines.append("포대 1개 = 모래 %s = %s" % [G.fmt(G.sack_size()), G.fmt(G.sack_value())])
	return "\n".join(PackedStringArray(lines))


func set_progress(ratio: float, label: String, tip := "") -> void:
	progress.value = ratio
	progress_label.text = label if tip != "" else "%s  %d%%" % [label, int(ratio * 100.0)]
	if tip != "":
		var n: Node = progress
		while n != null and not (n is PanelContainer):
			n = n.get_parent()
		if n != null:
			(n as Control).tooltip_text = tip


var _banners: Array = []

var _banner_queue: Array = []

var note_log: Array = []      # 시험용(?debug·?trial만): 알림마다 [뜬 때(게임 시간), 종류, 글, 실제로 보인 시간, 읽는 데 필요한 시간, 노드]
var _note_t := 0.0
func _note(kind: String, text: String, n: Node) -> void:
	if GameState.debug or GameState.trial:
		note_log.append([_note_t, kind, text, 0.0, UISkin.read_sec(text), n])


func _tick_notes(delta: float) -> void:
	_note_t += delta
	for r in note_log.slice(-16):
		if is_instance_valid(r[5]) and (r[5] as Control).is_visible_in_tree() and (r[5] as Control).modulate.a > 0.5:
			r[3] += delta

## 화면 위 리본 알림. 한 번에 하나씩만 보여 줌 (여러 개가 한꺼번에 오면 줄 세워서 차례로 — 겹쳐 쌓이면 지저분하고 못 읽음)
## 같은 글자가 이미 떠 있으면 "×2"로 합침
## group: 같은 묶음이 떠 있거나 기다리면 줄을 서지 않고 그 글을 바꿈 ("반짝이 등장!" → "반짝이! 돈 +1.5K")
## minor: 없어도 되는 소식. 다른 알림이 있으면 넘어감 (처음 10분에 10초 동안 8개까지 몰리던 것 — 자동 작업 124)
func show_banner(text: String, group := "", minor := false) -> void:
	_banners = _banners.filter(func(b): return is_instance_valid(b))
	if minor and _banners.size() + _banner_queue.size() + _toasts.size() + _toast_queue.size() + _cards.size() + _card_queue.size() > 0:
		return
	if group != "":
		for b in _banners:
			if b.get_meta("group", "") == group and not b.get_meta("leaving", false):
				_retext_banner(b, text)
				return
		for q in _banner_queue:
			if q[1] == group:
				q[0] = text
				return
	for b in _banners:
		var bp := b as PanelContainer
		if bp.get_meta("base", "") == text and bp.modulate.a > 0.3:
			var n: int = int(bp.get_meta("count", 1)) + 1
			bp.set_meta("count", n)
			var bl := bp.get_child(0) as Label
			bl.text = "%s  ×%d" % [text, n]
			bp.reset_size()
			var bsz := bp.get_combined_minimum_size()
			bp.position.x = 640.0 - bsz.x * 0.5
			bp.pivot_offset = bsz * 0.5
			bp.scale = Vector2(1.15, 1.15)
			bp.create_tween().tween_property(bp, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			bp.set_meta("hold", maxf(float(bp.get_meta("hold", 0.0)), 1.6))
			return
	if _banners.size() > 0 or machine.covering():     # 판매 기계 깔때기와 겹치지 않게 닫힌 뒤에
		if not _banner_queue.any(func(q): return q[0] == text):
			_banner_queue.append([text, group])
		return
	_spawn_banner(text, group)


## 떠 있는 띠의 글만 바꿈
func _retext_banner(p: PanelContainer, text: String) -> void:
	var l := p.get_child(0) as Label
	l.text = text
	l.add_theme_font_size_override("font_size", 24)
	for k in ["small", "count"]:
		if p.has_meta(k):
			p.remove_meta(k)
	p.set_meta("base", text)
	p.set_meta("hold", maxf(2.0, UISkin.read_sec(text)))
	p.reset_size()
	p.pivot_offset = p.get_combined_minimum_size() * 0.5
	p.position.x = _fit_banner(p) - p.size.x * 0.5
	p.scale = Vector2(1.12, 1.12)
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for r in note_log:
		if r[5] == p:
			r[5] = null
			r[1] += "(바뀜)"
	_note("띠", text, p)


## 이 말로 시작하는 띠를 거둠 (같은 내용이 창에 이미 나올 때)
func drop_banner(head: String) -> void:
	_banner_queue = _banner_queue.filter(func(q): return not String(q[0]).begins_with(head))
	for b in _banners:
		if is_instance_valid(b) and String(b.get_meta("base", "")).begins_with(head):
			b.set_meta("hold", 0.0)


func _spawn_banner(text: String, group := "") -> void:
	var p := PanelContainer.new()
	p.set_meta("base", text)
	p.set_meta("group", group)
	var st := StyleBoxTexture.new()
	st.texture = UISkin.tex("ribbon")
	st.texture_margin_left = 34.0
	st.texture_margin_right = 34.0
	st.texture_margin_top = 14.0
	st.texture_margin_bottom = 14.0
	st.content_margin_left = 44.0
	st.content_margin_right = 44.0
	st.content_margin_top = 8.0
	st.content_margin_bottom = 12.0
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(Label.new(), 24, Color(1, 0.93, 0.7))
	l.text = text
	UISkin.pixel(l)
	UISkin.outline(l, 6, Color(0.25, 0.08, 0.03, 0.95))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	add_child(p)
	_note("띠", text, p)
	p.add_to_group("hide_on_pause")      # 일시정지 메뉴 위로 리본이 멈춘 채 비치지 않게 (다시 시작하면 _tick_banners가 되살림)
	_banners.append(p)
	p.reset_size()
	var sz := p.get_combined_minimum_size()
	p.position = Vector2(640.0 - sz.x * 0.5, _banner_y())
	p.pivot_offset = sz * 0.5
	p.position.x = _fit_banner(p) - p.size.x * 0.5
	p.scale = Vector2(0.6, 0.6)
	p.modulate.a = 0.0
	# 뒤에 기다리는 알림이 있으면 짧게, 없으면 넉넉히. 단, 글을 다 읽을 시간은 늘 (긴 글도 2초, 밀리면 1.2초였음 — 자동 작업 120)
	p.set_meta("hold", maxf(1.2 if _banner_queue.size() > 0 else 2.0, UISkin.read_sec(text)))
	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.15)
	tw.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 위쪽 알림(리본·업적 카드·그림 카드)이 화면의 이 자리를 덮고 있나 — 뒤의 '▼ n층' 글자가 비치지 않게 (자동 작업 90·92)
func notice_over(at: Vector2) -> bool:
	for c in _banners + _toasts + _cards:
		if is_instance_valid(c) and (c as Control).visible and (c as Control).get_global_rect().grow_individual(70.0, 22.0, 70.0, 22.0).has_point(at):
			return true
	return false


## 업적 알림이 떠 있으면 리본은 그 아래로 (같은 자리에 겹쳐 둘 다 못 읽던 것, 12/23)
func _banner_y() -> float:
	var y := 104.0
	for t in _toasts:
		if is_instance_valid(t) and (t as Control).visible and not t.is_queued_for_deletion():
			y = maxf(y, (t as Control).position.y + (t as Control).size.y + 8.0)
	return y


func _tick_banners(delta: float) -> void:
	_banners = _banners.filter(func(b): return is_instance_valid(b))
	var covered := ach_root.visible or tree_open() or (window.visible and window_kind == "merchant") or popup_open()     # 화면을 덮는 창의 탭·제목을 가리지 않게 (도움말·클리어 창·만화도 — 자동 작업 213)
	for t in _toasts:
		if is_instance_valid(t):
			(t as Control).visible = not covered
	for t in _toasts + _cards:      # 창에 가려 안 보이는 동안은 시간도 멈춤 — 업적 창을 열면 못 본 채 사라졌음 (자동 작업 121)
		var ntw: Tween = t.get_meta("tw") if is_instance_valid(t) and t.has_meta("tw") else null
		if ntw and ntw.is_valid() and covered != bool(t.get_meta("held", false)):      # 멈춘 것만 다시 돌림 — 막 끝난 것까지 돌리려다 콘솔에 오류가 남았음 (자동 작업 160)
			t.set_meta("held", covered)
			if covered:
				ntw.pause()
			else:
				ntw.play()
	if _card_queue.size() > 0 and not machine.covering() and not covered and not popup_open() and _cards.is_empty():
		var cq: Array = _card_queue.pop_front()
		show_item_card(cq[0], cq[1], cq[2], cq[3], cq[4], cq[5])
	_toast_waited = _toast_waited + delta if _toast_queue.size() > 0 and not covered else 0.0
	if _toast_queue.size() > 0 and not machine.covering() and not covered and (_toast_waited > 12.0 or not _toast_must_wait()):
		_toast_waited = 0.0
		var tq: Array = _toast_queue.pop_front()
		_spawn_toast(tq[0], tq[1], tq[2])
	if _banners.is_empty() and _banner_queue.size() > 0 and not machine.covering():
		_next_banner()
	# 위에서부터 업적 카드 → 리본 → 그림 카드 순서로 쌓아 서로 겹치지 않게 (12/23)
	_toasts = _toasts.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	_cards = _cards.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	for t in _toasts + _cards:
		(t as Control).position.x = lerpf((t as Control).position.x, _free_x(t), minf(1.0, delta * 12.0))
	var top := _banner_y()      # 업적 카드가 실제로 끝나는 곳 아래 (칸 높이를 68로 어림해서 겹쳤음 — 자동 작업 47)
	for b in _banners:
		var bp := b as PanelContainer
		bp.position.y = lerpf(bp.position.y, top, minf(1.0, delta * 12.0))
	var cy := maxf(150.0, top + (52.0 if _banners.size() > 0 else 0.0))
	for c in _cards:
		var cp := c as PanelContainer
		_fit_card(cp)
		cp.visible = not covered      # 넓은 상점·업적·스킬트리 위를 덮지 않게 (자동 작업 48)
		cp.position.y = lerpf(cp.position.y, cy, minf(1.0, delta * 12.0))
		cy += cp.size.y + 6.0
	for b in _banners:
		var p := b as PanelContainer
		p.visible = not popup_open() and not tree_open() and not (window.visible and window_kind == "merchant") and not machine.covering()      # 팝업·스킬트리·업적·넓은 상인 화면·판매 기계 위로 리본이 겹치지 않게 (자동 작업 231)
		var cx := _fit_banner(p)
		p.position.x = lerpf(p.position.x, cx - p.size.x * 0.5, minf(1.0, delta * 12.0))
		if p.get_meta("leaving", false):
			continue
		if not p.visible and float(p.get_meta("hid", 0.0)) < 8.0:      # 창에 가려 못 보는 동안은 세지 않음. 오래 가려져 있으면 때가 지난 소식이니 그냥 보냄 (자동 작업 120)
			p.set_meta("hid", float(p.get_meta("hid", 0.0)) + delta)
			continue
		var hold: float = float(p.get_meta("hold", 2.0)) - delta
		p.set_meta("hold", hold)
		if hold <= 0.0:
			p.set_meta("leaving", true)
			var tw := p.create_tween()
			tw.tween_property(p, "modulate:a", 0.0, 0.25 if _banner_queue.size() > 0 else 0.4)
			tw.tween_callback(_banner_done.bind(p))


## 위쪽 알림이 쓸 수 있는 가로 자리: 왼쪽(열린 창 또는 할 일 카드)의 끝 ~ 오른쪽 상점의 시작
func _free_span(p: Control) -> Vector2:
	var lx := 0.0
	if window.visible:
		lx = window.position.x + window.size.x
	elif guide_panel.is_visible_in_tree() and p.position.y < guide_panel.global_position.y + guide_panel.size.y:
		lx = guide_panel.global_position.x + guide_panel.size.x
	return Vector2(lx, dock.position.x if dock.visible and p.position.y < dock.position.y + dock.size.y else 1280.0)


## 화면의 y0~y1 높이에서 왼쪽·오른쪽 창에 가리지 않는 가로 자리 (고양이 말이 쓸 자리 — 자동 작업 201)
func clear_span(y0: float, y1: float) -> Vector2:
	var lx := 8.0
	var rx := 1272.0
	for c in [window, guide_panel, tip_card, bin_view, tool_bar]:
		if c != null and (c as Control).is_visible_in_tree():
			var r := (c as Control).get_global_rect()
			if r.position.y < y1 and r.end.y > y0:
				lx = maxf(lx, r.end.x + 8.0)
	if machine.open_ and machine.auto and machine.visible and y1 > 322.0 and y0 < 632.0:      # 저절로 뜬 작은 기계
		lx = maxf(lx, 460.0)
	if dock.is_visible_in_tree() and dock.global_position.y < y1 and dock.global_position.y + dock.size.y > y0:
		rx = dock.global_position.x - 8.0
	return Vector2(lx, rx)


## 업적 알림·그림 카드의 왼쪽 x: 가운데가 안 되면 빈자리 안으로 비킴 (왼쪽 창의 닫기 단추를 덮던 것 — 자동 작업 166)
func _free_x(p: Control) -> float:
	var sp := _free_span(p)
	var w := p.get_combined_minimum_size().x
	return maxf(sp.x + 8.0, minf(640.0 - w * 0.5, sp.y - w - 8.0))


## 그림 카드가 할 일 카드와 업그레이드 창 사이보다 넓으면 아랫줄을 두 줄로. '제단을 찾았어요!' 카드가 업그레이드 창을 덮고 있었음 (자동 작업 215)
func _fit_card(p: PanelContainer) -> void:
	var room := _free_span(p)
	var over := p.size.x - (room.y - room.x - 16.0)
	if over <= 0.0 or not p.has_meta("ll") or p.get_meta("wrapped", false):
		return
	p.set_meta("wrapped", true)
	var ll: Label = p.get_meta("ll")
	ll.custom_minimum_size.x = maxf(220.0, ll.size.x - over)
	ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.reset_size()
	p.pivot_offset = p.size * 0.5


## 리본이 왼쪽(창 또는 할 일 카드)과 오른쪽 상점을 덮지 않게: 가운데가 안 되면 둘 사이로 옮기고, 그래도 넓으면 글씨를 줄임. 돌려주는 값 = 리본 가운데 x
## (창이 열렸을 때만 하던 것을 할 일 카드에도 — 자동 작업 89)
func _fit_banner(p: PanelContainer) -> float:
	var sp := _free_span(p)
	var lx := sp.x
	var rx := sp.y
	var avail := rx - lx - 12.0
	var lbl := p.get_child(0) as Label
	if p.size.x > avail and not p.get_meta("small", false):
		p.set_meta("small", true)
		lbl.add_theme_font_size_override("font_size", 17)
	elif p.size.x > avail and p.get_meta("small", false) and avail >= 140.0:      # 글씨를 줄여도 창 사이보다 넓으면 줄바꿈 + 여백 축소해 좌우 창을 덮지 않게 (자동 작업 245)
		var st := p.get_theme_stylebox("panel") as StyleBoxTexture
		if st and st.content_margin_left > 24.0:
			st.content_margin_left = 22.0
			st.content_margin_right = 22.0
		var target_w := maxf(100.0, avail - 52.0)
		if not p.get_meta("wrapped", false) or lbl.custom_minimum_size.x > target_w + 1.0:
			p.set_meta("wrapped", true)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.custom_minimum_size.x = target_w
			p.size = Vector2.ZERO
			p.reset_size()
			p.pivot_offset = p.size * 0.5
	# 글씨를 줄여도 최소 크기는 다음 프레임에 바뀜 → 바뀐 뒤에 띠도 줄임 (글씨만 작아지고 띠는 그대로 넓었음)
	if p.size.x > p.get_combined_minimum_size().x + 1.0:
		p.reset_size()
		p.pivot_offset = p.size * 0.5
	var half := p.size.x * 0.5 + 6.0
	return 640.0 if not window.visible and 640.0 - half >= lx and 640.0 + half <= rx else (lx + rx) * 0.5


func _banner_done(p: PanelContainer) -> void:
	_banners.erase(p)
	p.queue_free()
	if _banners.is_empty() and _banner_queue.size() > 0:
		_next_banner()


func _next_banner() -> void:
	var q: Array = _banner_queue.pop_front()
	_spawn_banner(q[0], q[1])


# ── 상호작용 창 ─────────────────────────────────────────────
func _build_window() -> void:
	window.position = Vector2(16, 80)
	window.custom_minimum_size = Vector2(400, 0)
	window.add_theme_stylebox_override("panel", UISkin.window("", 20))
	window.visible = false
	add_child(window)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	window.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_theme_constant_override("separation", 8)
	window_icon.custom_minimum_size = Vector2(34, 34)
	head.add_child(window_icon)
	_label(window_title, 24, UISkin.TEXT_GOLD)
	UISkin.pixel(window_title)
	UISkin.outline(window_title, 6)
	window_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(window_title)
	head.add_child(_close_button(close_window, "닫기 (ESC)"))
	window_body.add_theme_constant_override("separation", 8)
	window_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UISkin.scroll(window_scroll)
	v.add_child(window_scroll)
	window_scroll.add_child(window_body)
	window_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func window_open() -> bool:
	return window.visible


## 물건을 눌렀을 때 호출. 같은 물건을 다시 누르면 닫힘
var _win_ms := -9999      # 왼쪽 창을 연 때

func open_window(kind: String, index: int) -> void:
	machine.close()
	if popup_open():
		return
	if kind == "pad":
		kind = GameState.pads[index]["type"] if GameState.pads[index]["type"] != "" else "build"
	if kind == "research":
		toggle_tree()
		return
	if kind == "lodge":          # 고양이들 옷 갈아입히기
		_on_shop_clothes()
		return
	if kind == "priest" or kind == "lion":
		heroine_requested.emit("nefer" if kind == "priest" else "sekhmet")
		return
	if window.visible and window_kind == kind and window_index == index:
		if Time.get_ticks_msec() - _win_ms > GameState.CLICK_CALM:      # 두 번 누르는 버릇(더블 클릭)이면 열리자마자 닫혀 아무 일도 안 난 것처럼 보였음 (자동 작업 181)
			close_window()
		return
	_win_ms = Time.get_ticks_msec()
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
	window_icon.texture = UISkin.icon({"workbench": "workbench", "merchant": "merchant", "sacks": "sack", "build": "build", "kiln": "up_kiln", "craft": "dessert"}.get(kind, "build"))
	match kind:
		"workbench": _build_workbench()
		"merchant": _build_merchant()
		"sacks": _build_sacks()
		"build": _build_build()
		"kiln": _build_kiln()
		"craft": _build_craft()
	window.visible = true
	UISkin.paint_area(window, kind)                     # 창마다 다른 색
	window_title.add_theme_color_override("font_color", UISkin.area_title(kind))
	guide_panel.visible = false      # 할 일 카드는 창과 같은 자리라 바로 숨김
	_fit_window.call_deferred()
	_refresh_window()
	Sfx.play("open", 1.0, -9.0)
	# 살짝 커지면서 열림
	window.pivot_offset = Vector2(0, 0)
	window.scale = Vector2(0.94, 0.94)
	window.modulate.a = 0.0
	var tw := window.create_tween().set_parallel(true)
	tw.tween_property(window, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(window, "modulate:a", 1.0, 0.1)


func _toggle_drain() -> void:
	bin_view._draining = not bin_view._draining and GameState.bin > 0.0
	Sfx.play("click", 1.0 if bin_view._draining else 0.8, -6.0)


## 창 높이를 내용에 맞추되 화면(약 560px)을 넘으면 스크롤
func _fit_window() -> void:
	var need := window_body.get_combined_minimum_size()
	window_scroll.custom_minimum_size = Vector2(need.x + 16.0, minf(need.y, {"merchant": 520.0, "kiln": 470.0}.get(window_kind, 440.0)))   # 창 아래가 단축바(y≈640)를 덮지 않게
	window.reset_size()
	# 상인은 넓은 화면 (왼쪽 거래 + 오른쪽 레일라) — 오른쪽 상점과 겹치지 않게 조금 위·왼쪽에
	if window_kind == "merchant":
		window.position = Vector2(14, 58)
	elif window_kind == "kiln" or 80.0 + window.size.y > bin_view.position.y - 6.0:
		# 용광로 등 세로로 긴 창이 왼쪽 아래 모래 통·도구 단추를 덮지 않게 오른쪽으로 비킴 (자동 작업 233)
		window.position = Vector2(244.0 if tool_bar.visible else 184.0, 66.0 if window_kind == "kiln" else 80.0)
	else:
		window.position = Vector2(16, 80)


func close_window() -> void:
	_stop_holds()
	if window.visible:
		Sfx.play("close", 1.0, -10.0)
	window.visible = false
	window_kind = ""
	_restore_hud_cards()


func _restore_hud_cards() -> void:
	if not tree_open() and not popup_open() and not window.visible and not dessert_open:
		if guide_text.text != "":
			guide_panel.visible = true
		_refresh_dock()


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
			if where != "kiln":
				_sep()
			var hh := HBoxContainer.new()
			window_body.add_child(hh)
			var _l1 := _label(Label.new(), 16, Color(1, 0.8, 0.45))
			_l1.text = "업그레이드"
			hh.visible = where != "kiln"      # 용광로는 하나뿐이라 제목 없이
			if hh.visible:
				_w["upg_head"] = [window_body.get_child(hh.get_index() - 1), hh]
			_l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hh.add_child(_l1)
			var mb := _button("", _cycle_buy_mode, 13)
			mb.visible = false     # 살 양(×10·최대)은 없앰 — 한 번에 여러 개 사면 얼마나 샀는지 체감이 안 됨 (12/14). 누르고 있으면 하나씩 연속 구매
			mb.custom_minimum_size = Vector2(110, 30)
			mb.tooltip_text = "한 번에 살 양 바꾸기"
			hh.add_child(mb)
			_w["buy_mode"] = mb
			any = true
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UISkin.card("", 9))
		window_body.add_child(row)
		var h := HBoxContainer.new()
		row.add_child(h)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		h.add_child(tv)
		var lv := _label(Label.new(), 16)
		tv.add_child(lv)
		var desc := _label(Label.new(), 13, Color(0.85, 0.8, 0.7))
		desc.text = u["desc"]
		desc.visible = false          # 설명 줄은 툴팁으로 (효과 줄 "a → b"가 같은 말) — 12/14 UI 줄이기
		row.tooltip_text = u["desc"]
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		tv.add_child(desc)
		var eff := _label(Label.new(), 14, Color(0.75, 1.0, 0.65))
		tv.add_child(eff)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 42)
		btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS   # 누르는 순간 구매, 누르고 있으면 연속 구매
		btn.tooltip_text = "누르고 있으면 계속 사요"
		_style_button(btn, 15, "green")
		btn.icon = UISkin.icon("coin")
		btn.add_theme_constant_override("icon_max_width", 24)
		btn.pressed.connect(_on_buy_press.bind(key))
		h.add_child(btn)
		_w_rows[key] = {"row": row, "lv": lv, "btn": btn, "eff": eff}


var _leila_replay := -1

func _on_deal() -> void:
	if GameState.buy_deal():
		_merchant_face("laugh", GameState.fresh_pick(["거래 성립! 진주는 귀한 거니까 소중히요~", "후훗, 단골손님한테만 주는 특가예요!", "오늘 장사 잘되네요~ 고마워요!"], "leila_deal", 3))
		Sfx.play("cash")
		_refresh_window()


func _on_merchant_story() -> void:
	var id := GameState.first_new_event("레일라")
	if id == "":
		# 새 이야기가 없으면 본 것들을 차례로 다시 (누를 때마다 다음 것)
		var seen: Array = GameState.EVENTS.filter(func(e): return e["who"] == "레일라" and GameState.events_seen.has(e["id"]))
		if not seen.is_empty():
			_leila_replay = (_leila_replay + 1) % seen.size()
			id = seen[_leila_replay]["id"]
	if id != "":
		event_requested.emit(id)


func _on_fill_order(i: int) -> void:
	if _list_moved():
		return
	if GameState.fill_order(i):
		_list_ms = Time.get_ticks_msec()
		_merchant_face("wow", "와아, 딱 맞춰 오셨네요! 거래 성립~ 이건 덤이에요!", 3.0)
		Sfx.play("coins", 1.0, -2.0)
		Sfx.play("confirm", 1.0, -4.0)
		show_banner("주문 납품 완료!")
	else:
		Sfx.play("error", 1.0, -8.0)


func _on_buy_press(key: String) -> void:
	_on_buy(key)
	_hold_key = key
	_hold_t = 0.4


func _on_buy(key: String) -> void:
	if buy_mode == 1 and not GameState.can_buy(key) and _can_sell_buy(key):     # 상점과 같게: 모자란 만큼 포대를 팔고 삼
		GameState.sell_sacks(int(ceilf((GameState.upgrade_cost(key) - GameState.money) / maxf(0.01, GameState.sack_value()))))
	var got := GameState.buy_n(key, buy_mode)
	if got > 0 and _w_rows.has(key):
		var b: Button = _w_rows[key]["btn"]
		_float_at(b, "+%d레벨" % got if got > 1 else "레벨 업!", Color(0.7, 1.0, 0.5))
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.12, 1.12), 0.06)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)
	if got > 0:
		Sfx.play("pop", 1.0 + 0.04 * minf(GameState.level(key), 20.0), -2.0)
		Sfx.play("coins", 1.1, -8.0)
	elif _hold_key == "":
		Sfx.play("error", 1.0, -8.0)


## 버튼 위에서 떠오르는 작은 글자 (구매 피드백)
func _float_at(c: Control, text: String, col: Color) -> void:
	var l := _label(Label.new(), 16, col)
	l.text = text
	UISkin.outline(l, 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.position = c.get_global_rect().position + Vector2(c.size.x * 0.5 - 30.0, -6.0)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 34.0, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tw.chain().tween_callback(l.queue_free)


func _cycle_buy_mode() -> void:
	buy_mode = 1
	_refresh_window()


func _build_workbench() -> void:
	window_title.text = "작업대"
	var _l2 := _text(14, Color(0.85, 0.8, 0.7))
	_l2.text = "파는 도구와 고양이를 손보는 곳이에요. (모래 통은 포대 창에서)"
	_upgrade_rows("workbench")


const MERCHANT_IMG := "res://assets/character/merchant/%s.png"
const MERCHANT_NAME := "레일라  (사막여우 카라반 상인)"
const MERCHANT_HELLO := ["어서 오세요~ 모래라면 레일라가 제일 비싸게 사요!", "오늘은 뭘 가져왔어요? 귀가 쫑긋하네요.", "포대를 많이 모아 오면 기분이 좋아져요!", "포대가 쌓이면 언제든 오세요~"]
const MERCHANT_POKE := [["shy", "꺅, 귀는 예민하다구요!"], ["wink", "후훗, 단골손님 특별 서비스는 없어요~"], ["think", "음… 값 깎으려는 거죠? 다 보여요."], ["pout", "꼬리 만지면 수수료 받을 거예요!"], ["shy", "자, 장사 중이라구요… 손님!"]]
var _merchant_face_t := 0.0

func _merchant_face(expr: String, line: String, secs := 2.5) -> void:
	if not _w.has("m_face"):
		return
	var tex := _merchant_tex(expr)
	if tex:
		(_w["m_face"] as TextureRect).texture = tex
	(_w["m_line"] as Label).text = line
	_merchant_face_t = maxf(secs, UISkin.read_sec(line))


const MERCHANT_BIG := "res://assets/character/merchant/big_%s.png"   # 넓은 상인 화면용 큰 그림 (없으면 얼굴 그림을 크게)
## [표정, 대사, 조건] — 조건이 맞을 때만 (12/17 "바늘도 안 찾았는데 바늘 얘기" 같은 어긋남 고침)
const MERCHANT_TALK := [
	["smile", "포대 한 아름씩 가져와 주는 손님은 처음이에요. 단골 장부 맨 앞에 적어 둘게요~", "sold"],   # 12/18: '포대 숫자 누르면 안 와도 된다'는 상인답지 않고 헷갈린다는 피드백
	["think", "주문 게시판 포대는 모아서 납품하면 값을 더 쳐 드려요. 장사는 타이밍이죠~", "orders"],
	["laugh", "용광로에서 포대로 선물을 구울 수 있대요. 누구 주려고요? 후훗.", "kiln"],
	["wow", "제단 밑에서 바늘 조각을 찾았다면서요? 사막에 소문 다 났어요!", "needle"],
	["think", "보물상자에서 나온 건 도감에 모아 둬요. 한 종류 모을 때마다 모래 값이 조금씩 올라요~", "dex"],
	["laugh", "모래 폭풍이 불면 장사가 잘돼요. 다들 모래를 털러 오거든요!", "storm"],
	["smile", "모래산 밑바닥엔 낡은 제단이 있대요. 거기까지 파 보면 뭔가 있을지도요?", "no_needle"],
	["think", "새 도구랑 건물 설계도는 제가 팔아요. 강화는 오른쪽 칸에서, 짓는 건 건설에서요~", ""],
]


func _talk_ok(cond: String) -> bool:
	var G := GameState
	match cond:
		"sold": return G.total_sales > 0.0
		"orders": return G.orders.size() > 0
		"kiln": return G.build_unlocked("kiln") or G.has_building("kiln")
		"needle": return G.stat("needles") >= 1.0 or G.stage >= 2 or G.loop > 1
		"no_needle": return G.stat("needles") < 1.0 and G.stage == 1 and G.loop <= 1
		"dex": return G.dex.size() > 0
		"storm": return G.has_skill("ult_storm")
	return true


var _talk_i := -1
var _haggle_on := false
var _haggle_x := 0.0          # 0~1, 움직이는 바늘 위치
var _haggle_dir := 1.0
var _haggle_zone := 0.5       # 초록 칸 가운데

func _build_merchant() -> void:
	window_title.text = "레일라 상점"
	# 넓은 화면: 왼쪽 = 팔기·주문·업그레이드(스크롤), 오른쪽 = 레일라 큰 그림 + 대사 + 대화·흥정
	var real_body := window_body
	var wide := HBoxContainer.new()
	wide.add_theme_constant_override("separation", 16)
	real_body.add_child(wide)
	var left_scroll := ScrollContainer.new()
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.custom_minimum_size = Vector2(430, 470)
	UISkin.scroll(left_scroll)
	wide.add_child(left_scroll)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(360, 490)      # 높이는 늘 같게: 레일라 말이 두세 줄이 되면 몇 픽셀 넘쳐 스크롤 막대가 생기고 아래 단추가 잘렸음 → 그림이 그만큼 줄어듦 (자동 작업 173)
	wide.add_child(right)
	_build_merchant_right(right)
	window_body = left          # 아래 기존 내용(_text·_sep·_upgrade_rows)은 왼쪽 칸으로
	_build_merchant_left()
	window_body = real_body


func _build_merchant_right(right: VBoxContainer) -> void:
	var fp := PanelContainer.new()
	fp.add_theme_stylebox_override("panel", UISkin.card("gold", 3))
	fp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(fp)
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2(354, 230)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.texture = _merchant_tex("smile")
	fp.add_child(face)
	face.mouse_filter = Control.MOUSE_FILTER_STOP
	face.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	face.tooltip_text = "쓰다듬기"
	face.gui_input.connect(_on_merchant_poke)
	_w["m_face"] = face
	# 대사창 (히로인 화면처럼 이름 + 말)
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UISkin.card("", 10))
	right.add_child(dp)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 2)
	dp.add_child(dv)
	var mn := _label(Label.new(), 15, Color(1, 0.7, 0.55))
	mn.text = "레일라"
	UISkin.outline(mn, 4)
	dv.add_child(mn)
	var ml := _label(Label.new(), 15)
	ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ml.custom_minimum_size = Vector2(330, 48)      # 두 줄 높이 (한 줄일 때도 같게 — 그림이 들썩이지 않게)
	var hello := _merchant_context_line()
	ml.text = hello[1]
	face.texture = _merchant_tex(hello[0])
	dv.add_child(ml)
	_w["m_line"] = ml
	if not GameState.seen_comics.has("leila_hello"):
		GameState.seen_comics.append("leila_hello")
		GameState.save_game()
		ml.text = "어서 오세요! 포대는 제가 사 드릴게요~"
		face.texture = _merchant_tex("wow")
		_merchant_face_t = 5.0
	# 흥정 막대 (흥정하기를 누르면 나타남: 움직이는 바늘을 초록 칸에서 멈추기)
	var hb := Control.new()
	hb.size = Vector2(334, 26)
	hb.position = Vector2(10, 262)       # 그림 아래쪽 위에 겹쳐서 (나타날 때 버튼이 밀려 내려가지 않게)
	hb.visible = false
	hb.mouse_filter = Control.MOUSE_FILTER_STOP
	hb.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_on_haggle())
	face.add_child(hb)
	var bgc := ColorRect.new()
	bgc.color = Color(0.25, 0.14, 0.08, 0.92)
	bgc.size = Vector2(334, 26)
	bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(bgc)
	var good := ColorRect.new()
	good.color = Color(0.45, 0.75, 0.3)
	good.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(good)
	var best := ColorRect.new()
	best.color = Color(1.0, 0.85, 0.3)
	best.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(best)
	var nd := ColorRect.new()
	nd.color = Color(1, 1, 1)
	nd.size = Vector2(4, 34)
	nd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(nd)
	_w["hg_bar"] = hb
	_w["hg_good"] = good
	_w["hg_best"] = best
	_w["hg_needle"] = nd
	# 상호작용 버튼: 대화 · 흥정 / 이야기 · 특가
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 8)
	right.add_child(r1)
	var tb := _button("대화하기", _on_merchant_talk, 15)
	_style_button(tb, 15, "pink")
	tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tb.custom_minimum_size = Vector2(0, 38)
	r1.add_child(tb)
	var hgb := _button("흥정하기", _on_haggle, 15)
	_style_button(hgb, 15, "green")
	hgb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hgb.custom_minimum_size = Vector2(0, 38)
	r1.add_child(hgb)
	_w["hg_btn"] = hgb
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 8)
	right.add_child(r2)
	var sb := _button("레일라의 이야기", _on_merchant_story, 14)
	_style_button(sb, 14, "pink")
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.custom_minimum_size = Vector2(0, 34)
	r2.add_child(sb)
	_w["m_story"] = sb
	var db := _button("진주 특가", _on_deal, 14)
	_style_button(db, 14, "gold")
	db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	db.custom_minimum_size = Vector2(0, 34)
	r2.add_child(db)
	_w["m_deal"] = db
	# 옷도 상점에서 (12/23: 업적 창 안 '옷장' 탭에만 있어 어디서 사는지 알기 어려웠음)
	var cb := _button("옷 가게", _on_shop_clothes, 14)
	_style_button(cb, 14, "pink")
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.custom_minimum_size = Vector2(0, 34)
	r2.add_child(cb)
	_w["m_clothes"] = cb


## 열 때 인사: 지금 상황을 보고 말함 (가진 포대·납품 가능한 주문·흥정 중·새 이야기)
func _merchant_context_line() -> Array:
	var G := GameState
	var orders_shown := (G.total_sales > 0.0 and G.level("shovel") >= 1) or G.total_sales >= 500.0 or G.stage >= 2
	for i in G.orders.size():
		if orders_shown and G.can_fill_order(i):
			return ["wow", "어머, 주문하신 물건 다 모아 오셨네요! 왼쪽에서 납품해 주세요~"]
	if G.new_event_count("레일라") > 0:
		return ["think", "저기… 시간 있어요? 해 줄 이야기가 있는데. ('레일라의 이야기')"]
	if G.haggle_left() > 0.0:
		return ["laugh", "흥정한 값은 아직 유효해요. 지금 파는 게 이득이죠~"]
	if G.sacks >= 50:
		return ["wow", "포대가 %d개나! 오늘 장사 대박이네요~" % G.sacks]
	if G.sacks == 0 and G.total_sales > 0.0:
		return ["think", "오늘은 빈손이에요? 그럼 수다라도 떨다 가요~"]
	return ["smile", GameState.fresh_pick(MERCHANT_HELLO, "leila_hi", 3)]


func _merchant_tex(expr: String) -> Texture2D:
	for path in [MERCHANT_BIG % expr, MERCHANT_IMG % expr, MERCHANT_IMG % "smile"]:
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _on_merchant_poke(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var pk: Array = GameState.fresh_pick(MERCHANT_POKE, "leila_poke", 3)
		_merchant_face(pk[0], pk[1], 2.5)
		Sfx.play("pop", randf_range(1.1, 1.3), -6.0)
		_merchant_hop()


func _merchant_hop() -> void:
	if not _w.has("m_face"):
		return
	var f: Control = _w["m_face"]
	f.pivot_offset = f.size * Vector2(0.5, 1.0)
	var tw := f.create_tween()
	tw.tween_property(f, "scale", Vector2(1.03, 0.97), 0.06)
	tw.tween_property(f, "scale", Vector2(0.98, 1.03), 0.08)
	tw.tween_property(f, "scale", Vector2.ONE, 0.1)


func _on_merchant_talk() -> void:
	for k in MERCHANT_TALK.size():
		_talk_i = (_talk_i + 1) % MERCHANT_TALK.size()
		if _talk_ok(String(MERCHANT_TALK[_talk_i][2])):
			break
	var t: Array = MERCHANT_TALK[_talk_i]
	_merchant_face(t[0], t[1], 6.0)
	Sfx.play("pop", 0.9, -8.0)
	_merchant_hop()


## 흥정: 처음 누르면 바늘이 좌우로 움직이고, 한 번 더 누르면(또는 막대를 누르면) 멈춤
func _on_haggle() -> void:
	if not _w.has("hg_bar"):
		return
	if not _haggle_on:
		if GameState.haggle_wait() > 0.0:
			_merchant_face("think", "방금 했잖아요~ %d초만 쉬었다 해요." % int(ceilf(GameState.haggle_wait())), 3.0)
			Sfx.play("error", 1.0, -8.0)
			return
		_haggle_on = true
		_haggle_x = 0.0
		_haggle_dir = 1.0
		_haggle_zone = randf_range(0.25, 0.8)
		var bar: Control = _w["hg_bar"]
		bar.visible = true
		var w := 334.0
		(_w["hg_good"] as ColorRect).position = Vector2((_haggle_zone - 0.11) * w, 0)
		(_w["hg_good"] as ColorRect).size = Vector2(0.22 * w, 26)
		(_w["hg_best"] as ColorRect).position = Vector2((_haggle_zone - 0.035) * w, 0)
		(_w["hg_best"] as ColorRect).size = Vector2(0.07 * w, 26)
		_merchant_face("think", "흐응~ 얼마를 원하시는데요? (노란 칸에서 멈추기 · Space)", 30.0)
		Sfx.play("click", 1.1, -6.0)
		return
	_haggle_on = false
	var d := absf(_haggle_x - _haggle_zone)
	var grade := 2 if d <= 0.035 else (1 if d <= 0.11 else 0)
	var m := GameState.do_haggle(grade)
	var lines := [
		["pout", "후훗, 그 값엔 못 사요~ 30초 뒤에 다시 와요!"],
		["smile", "좋아요, 포대 값 +%d%% (2분)! 단골이니까요~" % int(round((m - 1.0) * 100.0))],
		["wow", "에엣, 이건 손해인데…! 포대 값 +%d%% (2분)!" % int(round((m - 1.0) * 100.0)) ],
	]
	_merchant_face(lines[grade][0], lines[grade][1], 4.0)
	Sfx.play("cash" if grade > 0 else "error", 1.0 + 0.1 * grade, -4.0)
	if grade > 0:
		_float_at(_w["hg_btn"], "포대 값 +%d%%" % int(round((m - 1.0) * 100.0)), Color(0.7, 1.0, 0.5))
	var bar2: Control = _w["hg_bar"]
	var tw := bar2.create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func(): if is_instance_valid(bar2): bar2.visible = false)
	_refresh_window()


func _tick_haggle(delta: float) -> void:
	if not _haggle_on or not _w.has("hg_needle") or not window.visible or window_kind != "merchant":
		_haggle_on = false
		return
	_haggle_x += _haggle_dir * delta * 0.9
	if _haggle_x >= 1.0:
		_haggle_x = 1.0
		_haggle_dir = -1.0
	elif _haggle_x <= 0.0:
		_haggle_x = 0.0
		_haggle_dir = 1.0
	var nd := _w["hg_needle"] as ColorRect
	nd.position = Vector2(_haggle_x * 334.0 - 2.0, -4.0)
	# 바늘이 칸 안에 들어오면 색이 바뀜 (언제 눌러야 하는지 눈으로 바로)
	var d := absf(_haggle_x - _haggle_zone)
	nd.color = Color(1.0, 0.9, 0.3) if d <= 0.035 else (Color(0.6, 1.0, 0.5) if d <= 0.11 else Color(1, 1, 1))
	nd.size = Vector2(6, 38) if d <= 0.11 else Vector2(4, 34)


func _build_merchant_left() -> void:
	_w["sack_info"] = _text(16)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	window_body.add_child(h)
	var b1 := _button("포대 1개 팔기", func(): GameState.sell_sacks(1))
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.visible = false      # 팔기 버튼은 하나만 (버튼이 많으면 헷갈림)
	h.add_child(b1)
	var b2 := _button("포대 모두 팔기", func(): GameState.sell_sacks(GameState.sacks))
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b2)
	_w["sell1"] = b1
	_w["sellall"] = b2
	var ab := _button("", _toggle_auto_sell, 14)
	ab.custom_minimum_size = Vector2(0, 32)
	window_body.add_child(ab)
	_w["autosell"] = ab
	_w["glass_info"] = _text(16)
	var bg := _button("유리 모두 팔기", func(): GameState.sell_glass())
	window_body.add_child(bg)
	_w["sellglass"] = bg
	_w["craft_info"] = _text(16)
	var bc := _button("판매용 공예품 모두 팔기", func(): GameState.sell_crafts())
	window_body.add_child(bc)
	_w["sellcraft"] = bc
	# 상품: 설계도·새 도구 (지금 살 수 있는 것만 줄로)
	_w["goods"] = {}
	for g in GameState.GOODS:
		_goods_row(g)
	_snack_row()
	# 주문 게시판
	_sep()
	_w["orders_sep"] = window_body.get_child(window_body.get_child_count() - 1)
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 6)
	window_body.add_child(oh)
	oh.add_child(UISkin.icon_rect("order", 28))
	_w["orders_head"] = oh
	var ot := _label(Label.new(), 16, UISkin.TEXT_GOLD)
	ot.text = "주문"
	ot.tooltip_text = "모아서 납품하면 더 비싸게"
	oh.add_child(ot)
	_w["orders"] = []
	for i in GameState.ORDER_SLOTS:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UISkin.card("", 8))
		window_body.add_child(row)
		var orh := HBoxContainer.new()
		orh.add_theme_constant_override("separation", 8)
		row.add_child(orh)
		var face := UISkin.icon_rect("customer_1", 42)      # 주문한 손님 (12/23)
		face.mouse_filter = Control.MOUSE_FILTER_PASS
		orh.add_child(face)
		var ic := UISkin.icon_rect("sack", 28)
		orh.add_child(ic)
		var l := _label(Label.new(), 14)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		orh.add_child(l)
		var b := _button("납품", _on_fill_order.bind(i), 14)
		_style_button(b, 14, "green")
		b.custom_minimum_size = Vector2(80, 38)
		orh.add_child(b)
		(_w["orders"] as Array).append({"row": row, "face": face, "icon": ic, "label": l, "btn": b})
	var _l3 := _text(13, Color(0.8, 0.75, 0.65))
	_l3.visible = false    # 긴 설명 문장은 뺌 (글자가 너무 많다는 피드백)
	_upgrade_rows("merchant")
	for gid in _w["goods"]:      # 아직 못 사는 '다음 산에서' 상품은 맨 아래로. 위에 있으면 못 누르는 줄 네 개를 지나야 주문이 나왔음 (자동 작업 206)
		if not GameState.goods_visible(gid) and GameState.goods_soon(gid):
			window_body.move_child(_w["goods"][gid]["row"], -1)


func _on_shop_clothes() -> void:
	close_window()
	if not ach_root.visible:
		toggle_achievements()
	_set_ach_tab("wardrobe")


## 상점 상품 한 줄: 그림 + 이름·설명 + 값
func _goods_row(g: Dictionary) -> void:
	var id := String(g["id"])
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UISkin.card("gold", 8))
	window_body.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	var pic: Control = _bld_pic(id.trim_prefix("bp_"), 48) if id.begins_with("bp_") else UISkin.icon_rect("tool_" + id, 48)
	if pic:
		h.add_child(pic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := _label(Label.new(), 16, UISkin.TEXT_GOLD)
	n.text = String(g["name"])
	v.add_child(n)
	var d := _label(Label.new(), 14)
	d.text = String(g["desc"])
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var b := _button(GameState.fmt(float(g["cost"])), _on_buy_goods.bind(id), 15)
	_style_button(b, 15, "green")
	b.icon = UISkin.icon("coin")
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", 18)
	b.custom_minimum_size = Vector2(100, 42)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	(_w["goods"] as Dictionary)[id] = {"row": row, "btn": b}


## 고양이 간식 (진주): 사 두면 고양이를 누를 때 하나씩 줌
func _snack_row() -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UISkin.card("", 8))
	window_body.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	h.add_child(UISkin.icon_rect("up_snack", 44))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := _label(Label.new(), 16, UISkin.TEXT_GOLD)
	v.add_child(n)
	var d := _label(Label.new(), 14)
	d.text = "산 뒤 고양이를 누르면 줘요 (♥ +2)"
	v.add_child(d)
	var b := _button(str(GameState.SNACK_PEARLS), _on_buy_snack, 15)
	_style_button(b, 15, "green")
	b.icon = UISkin.icon("pearl")
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", 18)
	b.custom_minimum_size = Vector2(100, 42)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	_w["snack"] = {"row": row, "name": n, "btn": b}


func _on_buy_snack() -> void:
	if not _list_moved() and GameState.buy_snack():
		Sfx.play("cash")
		_merchant_face("smile", "생선 모양 과자예요. 저도 하나… 아, 아니에요!")
		_refresh_window()


## 상품을 사면 그 줄이 빠지고 아랫줄이, 주문을 내면 새 주문이 같은 자리로 옴 → 두 번 누르는 버릇이면 그것까지 사거나 내 버림 (진주로 간식을 사기도) → 0.5초는 안 받음 (자동 작업 186)
var _list_ms := -9999

func _list_moved() -> bool:
	return Time.get_ticks_msec() - _list_ms < GameState.CLICK_CALM


func _on_buy_goods(id: String) -> void:
	if _list_moved() or not GameState.buy_goods(id):
		return
	_list_ms = Time.get_ticks_msec()
	Sfx.play("cash")
	if id.begins_with("bp_"):
		var type := id.trim_prefix("bp_")
		show_banner("%s 설계도를 샀어요! 이제 지을 수 있어요" % GameState.BUILDINGS[type]["name"])
		_merchant_face("wow", "설계도 잘 챙기세요! 포대만 있으면 바로 지을 수 있어요.")
	_refresh_window()


func _build_sacks() -> void:
	window_title.text = "포대"
	_w["info"] = _text(16)
	# 왼쪽 아래 모래 통과 똑같이: 한 번 누르면 다 빌 때까지 비움 (한쪽은 '누르고 있기', 한쪽은 '한 번 누르기'면 헷갈림)
	var hold := _button("통 비우기", _toggle_drain, 17)
	hold.custom_minimum_size = Vector2(0, 54)
	hold.tooltip_text = "한 번 누르면 통이 빌 때까지 포대에 담아요. 다시 누르면 멈춤. (E키를 누르고 있어도 돼요)"
	window_body.add_child(hold)
	_w["drain_btn"] = hold
	_w["sack_bar"] = _bar()
	var _l4 := _text(13, Color(0.8, 0.75, 0.65))
	_l4.visible = false
	_upgrade_rows("sack")


## 건설·시설 창: 건물 카드(재료 진행 막대·부족분) + 이미 지은 건물 바로 열기. 빈 부지는 자동으로 고름
const BUILD_EFFECT := {"research": "스킬트리가 열려요 (K)", "kiln": "포대로 히로인 선물을 구워요 (풀무질: Space)", "lodge": "고양이들도 벽돌·돌을 깨요"}

func _build_build() -> void:
	window_title.text = "건설 · 시설"
	_w["pads"] = _text(14, Color(0.9, 0.85, 0.7))
	for type in GameState.BUILD_ORDER:
		var b: Dictionary = GameState.BUILDINGS[type]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UISkin.card("", 11))
		window_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var pic := _bld_pic(type, 72)
		if pic:
			row.add_child(pic)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var head := HBoxContainer.new()
		v.add_child(head)
		var name_l := _label(Label.new(), 18, Color(1, 0.85, 0.55))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_l)
		var btn := _button("", _on_build.bind(type), 15)
		_style_button(btn, 15, "green")
		btn.custom_minimum_size = Vector2(120, 40)
		head.add_child(btn)
		var d := _label(Label.new(), 14, Color(0.85, 0.8, 0.7))
		d.text = BUILD_EFFECT.get(type, b["desc"])
		v.add_child(d)
		var mats := VBoxContainer.new()
		mats.add_theme_constant_override("separation", 2)
		v.add_child(mats)
		var opens := HBoxContainer.new()
		opens.add_theme_constant_override("separation", 6)
		v.add_child(opens)
		for i in GameState.pads.size():
			if GameState.pads[i]["type"] == type:
				var n := opens.get_child_count() + 1
				var ob := _button(("%s %d 열기" % [b["name"], n]) if int(b["max"]) > 1 else "열기", _open_pad.bind(i), 14)
				ob.custom_minimum_size = Vector2(0, 30)
				opens.add_child(ob)
		_w["card_" + type] = {"name": name_l, "btn": btn, "mats": mats, "root": card}
	var tip := _text(12, Color(0.75, 0.7, 0.6))
	tip.visible = false


## 건물 그림 (assets/ui/buildings/<종류>.png — 게임 속 건물을 찍은 것: tools/local_web/building_photos.py). 없으면 null
func _bld_pic(type: String, px: int) -> TextureRect:
	var path := "res://assets/ui/buildings/%s.png" % type
	if not ResourceLoader.exists(path):
		return null
	var t := TextureRect.new()
	t.texture = load(path)
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS      # 3D 건물을 찍은 사진이라 도트처럼 키우면 거칠게 깨짐
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## 시설 창 맨 위: 큰 그림 + 옆에 설명 줄 (창이 글자만 있으면 부실해 보임)
func _bld_header(type: String, px := 104) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	window_body.add_child(h)
	var pic := _bld_pic(type, px)
	if pic:
		var fp := PanelContainer.new()
		fp.add_theme_stylebox_override("panel", UISkin.card("", 4))
		fp.add_child(pic)
		h.add_child(fp)
	var l := _label(Label.new(), 15)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	return l


func _open_pad(i: int) -> void:
	window.visible = false
	open_window("pad", i)


## 재료 한 줄: 이름  가진 양 / 필요량  [막대]
func _material_rows(box: VBoxContainer, cost: Dictionary) -> void:
	var keys := cost.keys()
	while box.get_child_count() < keys.size():
		var h := HBoxContainer.new()
		var l := _label(Label.new(), 14)
		l.custom_minimum_size = Vector2(170, 0)
		h.add_child(l)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(170, 12)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = 1.0
		bar.show_percentage = false
		UISkin.bar(bar, Color(1.0, 0.6, 0.25))
		h.add_child(bar)
		box.add_child(h)
	for i in box.get_child_count():
		var h: HBoxContainer = box.get_child(i)
		h.visible = i < keys.size()
		if not h.visible:
			continue
		var m: String = keys[i]
		var have := GameState.material_have(m)
		var need := float(cost[m])
		var ok := have >= need
		var l: Label = h.get_child(0)
		l.text = "%s  %s / %s" % [GameState.MATERIAL_NAMES[m], GameState.fmt(minf(have, need)), GameState.fmt(need)]
		l.add_theme_color_override("font_color", Color(0.7, 1.0, 0.6) if ok else Color(1, 0.75, 0.6))
		var bar: ProgressBar = h.get_child(1)
		bar.value = clampf(have / maxf(1.0, need), 0.0, 1.0)
		(bar.get_theme_stylebox("fill") as StyleBoxTexture).modulate_color = Color(0.5, 0.85, 0.35) if ok else Color(1.0, 0.6, 0.25)


func _on_build(type: String) -> void:
	var pad := window_index if window_index >= 0 and GameState.pads[window_index]["type"] == "" else GameState.first_empty_pad()
	if pad < 0:
		show_banner("빈 부지가 없어요")
		return
	if GameState.build(pad, type):
		built.emit(pad)
		window_index = -1
		show_banner("%s 건설 완료!" % GameState.BUILDINGS[type]["name"])
		Sfx.play("build", 1.0, -2.0)
		Sfx.play("jingle_build", 1.0, -4.0)
		window.visible = false
		if type != "research":
			open_window("pad", pad)   # 지은 건물 창을 바로 열어 줌
		else:
			open_window("build", -1)


func _build_craft() -> void:
	window_title.text = "공방"
	_w["info"] = _bld_header("craft")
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
			row.add_theme_stylebox_override("panel", UISkin.card("", 8))
			window_body.add_child(row)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			row.add_child(h)
			var ct := craft_tex(id)
			if ct:
				var ci := TextureRect.new()
				ci.texture = ct
				ci.custom_minimum_size = Vector2(44, 44)
				ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				h.add_child(ci)
			var tv := VBoxContainer.new()
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.add_theme_constant_override("separation", 0)
			h.add_child(tv)
			var nl := _label(Label.new(), 16)
			tv.add_child(nl)
			var dl := _label(Label.new(), 14, Color(0.8, 0.75, 0.65))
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
	_w["info"] = _bld_header("kiln", 44)      # 작게 — 아래 '화력' 업그레이드까지 한눈에 (12/23)
	_w["bar"] = _bar()
	# 포대로 바로 선물 굽기 (유리·공방 단계 없앰 — 12/14 재화 줄이기)
	_w["recipes"] = {}
	for id in GameState.CRAFT_ORDER:
		var c: Dictionary = GameState.CRAFTS[id]
		if c["kind"] != "gift":
			continue
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UISkin.card("", 6))      # 8이면 15픽셀 넘쳐서 스크롤 막대가 생기고 화력 줄이 잘렸음 (자동 작업 173)
		window_body.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		row.add_child(h)
		var ct := craft_tex(id)
		if ct:
			var ci := TextureRect.new()
			ci.texture = ct
			ci.custom_minimum_size = Vector2(44, 44)
			ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ci.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(ci)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		h.add_child(tv)
		var nl := _label(Label.new(), 16)
		tv.add_child(nl)
		var dl := _label(Label.new(), 14, Color(0.8, 0.75, 0.65))
		tv.add_child(dl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 40)
		_style_button(btn, 14, "green")
		btn.icon = UISkin.icon("sack")
		btn.add_theme_constant_override("icon_max_width", 22)
		btn.pressed.connect(func():
			economy.order_gift(window_index, id)
			_refresh_window())
		h.add_child(btn)
		_w["recipes"][id] = {"name": nl, "desc": dl, "btn": btn}
	# 풀무질: 바늘이 좌우로 움직일 때 초록(×2)·노란(×3) 칸에서 Space/버튼 → 잠깐 굽는 속도 ↑ (예전 흥정 미니게임)
	_sep()
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(BEL_W, 26)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window_body.add_child(bar)
	var bgc := ColorRect.new()
	bgc.color = Color(0.18, 0.08, 0.05, 0.95)
	bgc.size = Vector2(BEL_W, 26)
	bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(bgc)
	var good := ColorRect.new()
	good.color = Color(0.45, 0.75, 0.3)
	good.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(good)
	var best := ColorRect.new()
	best.color = Color(1.0, 0.85, 0.3)
	best.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(best)
	var nd := ColorRect.new()
	nd.color = Color(1, 1, 1)
	nd.size = Vector2(4, 34)
	nd.position = Vector2(0, -4)
	nd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(nd)
	_w["bel_good"] = good
	_w["bel_best"] = best
	_w["bel_needle"] = nd
	_bel_new_zone()
	var hb := _button("풀무질!  초록 칸에 맞춰 Space", _on_bellows, 16)
	hb.custom_minimum_size = Vector2(0, 46)
	hb.tooltip_text = "흰 줄이 초록·노란 칸에 올 때 누르면 한동안 빨리 구워요"
	_style_button(hb, 16, "red")
	window_body.add_child(hb)
	_w["bel_btn"] = hb
	var _l6 := _text(13, Color(0.8, 0.75, 0.65))
	_l6.visible = false
	_upgrade_rows("kiln")


const BEL_W := 360.0
var _bel_x := 0.0
var _bel_dir := 1.0
var _bel_zone := 0.5

func _bel_new_zone() -> void:
	_bel_zone = randf_range(0.2, 0.8)
	if _w.has("bel_good"):
		(_w["bel_good"] as ColorRect).position = Vector2((_bel_zone - 0.11) * BEL_W, 0)
		(_w["bel_good"] as ColorRect).size = Vector2(0.22 * BEL_W, 26)
		(_w["bel_best"] as ColorRect).position = Vector2((_bel_zone - 0.035) * BEL_W, 0)
		(_w["bel_best"] as ColorRect).size = Vector2(0.07 * BEL_W, 26)


## 용광로가 비어 있음: 풀무질해도 빨라질 것이 없음
func _kiln_idle() -> bool:
	return (GameState.pads[window_index]["craft"] as Array).is_empty()


func _on_bellows() -> void:
	if not _w.has("bel_needle") or economy.bellows_left > 0.0 or economy.bellows_wait > 0.0 or _kiln_idle():
		return
	var d := absf(_bel_x - _bel_zone)
	var grade := 2 if d <= 0.035 else (1 if d <= 0.11 else 0)
	var m: float = economy.bellows_hit(grade)
	if grade > 0:
		Sfx.play("cash", 1.0 + 0.15 * grade, -4.0)
		_float_at(_w["bel_btn"], "굽는 속도 ×%s!" % str(m), Color(1.0, 0.8, 0.4))
	else:
		Sfx.play("error", 1.0, -8.0)
		_float_at(_w["bel_btn"], "빗나감…", Color(0.9, 0.7, 0.6))
	_bel_new_zone()
	_refresh_window()


func _tick_bellows(delta: float) -> void:
	if not window.visible or window_kind != "kiln" or not _w.has("bel_needle"):
		return
	var nd := _w["bel_needle"] as ColorRect
	var busy: bool = economy.bellows_left > 0.0 or economy.bellows_wait > 0.0 or _kiln_idle()
	(nd.get_parent() as Control).modulate.a = 0.35 if busy else 1.0
	if busy:
		return
	_bel_x += _bel_dir * delta * 0.9
	if _bel_x >= 1.0:
		_bel_x = 1.0
		_bel_dir = -1.0
	elif _bel_x <= 0.0:
		_bel_x = 0.0
		_bel_dir = 1.0
	nd.position = Vector2(_bel_x * BEL_W - 2.0, -4.0)
	var d := absf(_bel_x - _bel_zone)
	nd.color = Color(1.0, 0.9, 0.3) if d <= 0.035 else (Color(0.6, 1.0, 0.5) if d <= 0.11 else Color(1, 1, 1))
	nd.size = Vector2(6, 38) if d <= 0.11 else Vector2(4, 34)


func _bar() -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(0, 18)
	p.max_value = 1.0
	p.show_percentage = false
	UISkin.bar(p, Color(1.0, 0.65, 0.28))
	window_body.add_child(p)
	return p


func _toggle_auto_sell() -> void:
	if GameState.auto_sell_unlocked():
		GameState.auto_sell = not GameState.auto_sell
		Sfx.play("click")
		GameState.save_game()


func _refresh_window() -> void:
	match window_kind:
		"merchant":
			if _w.has("autosell"):
				var ab := _w["autosell"] as Button
				ab.visible = GameState.auto_sell_unlocked() or int(GameState.stats.get("orders", 0)) > 0
				if not GameState.auto_sell_unlocked():
					ab.text = "자동 판매 (주문 %d / %d번 뒤)" % [int(GameState.stats.get("orders", 0)), GameState.AUTO_SELL_ORDERS]
					ab.disabled = true
				else:
					ab.disabled = false
					ab.text = "자동 판매 켜짐" if GameState.auto_sell else "자동 판매 꺼짐"
					ab.tooltip_text = "켜 두면 주문용 %d개만 남기고 알아서 팔아요" % GameState.sack_reserve()
			if _w.has("hg_btn"):
				var hgb := _w["hg_btn"] as Button
				# 튜토리얼(첫 판매·첫 업그레이드) 동안은 흥정을 숨김 — 할 일과 상관없는 버튼이 끼어들지 않게
				hgb.visible = false     # 흥정은 없앰 (12/14) — 바늘 미니게임은 용광로 풀무로 옮김
				if _haggle_on:
					hgb.text = "지금!"
				elif GameState.haggle_left() > 0.0:
					hgb.text = "포대 +%d%%  %d초" % [int(round((GameState.haggle_mult - 1.0) * 100.0)), int(ceilf(GameState.haggle_left()))]
				elif GameState.haggle_wait() > 0.0:
					hgb.text = "흥정 %d초 뒤" % int(ceilf(GameState.haggle_wait()))
				else:
					hgb.text = "흥정하기"
			if _w.has("m_deal"):
				var db := _w["m_deal"] as Button
				db.visible = GameState.dessert_unlocked()   # 진주는 옷을 살 수 있을 때부터 쓸모 있음
				db.tooltip_text = "산마다 한 번, 돈으로 사막 진주 1개"
				if GameState.deal_ready():
					db.text = "진주 1개  %s" % GameState.fmt(GameState.deal_price())
					db.disabled = GameState.money < GameState.deal_price()
				else:
					db.text = "특가 완료 (다음 산에서)"
					db.disabled = true
			if _w.has("m_clothes"):
				(_w["m_clothes"] as Button).visible = GameState.dessert_unlocked()
			if _w.has("m_story"):
				var sb := _w["m_story"] as Button
				var nnew := GameState.new_event_count("레일라")
				var any_seen := GameState.events_seen.any(func(x): return str(x).begins_with("ev_leila"))
				sb.visible = any_seen or nnew > 0
				if nnew > 0:
					sb.text = "레일라의 이야기  ★%d" % nnew
				elif any_seen:
					var nxt := ""
					for e in GameState.EVENTS:
						if e["who"] == "레일라" and not GameState.event_unlocked(e):
							nxt = " · 다음은 주문 %d번" % int(e["need"]["orders"])
							break
					sb.text = "레일라의 이야기"
					sb.tooltip_text = "다시 보기%s" % nxt
				else:
					sb.text = "레일라의 이야기  (주문 %d번 납품하면)" % int(GameState.EVENTS.filter(func(e): return e["who"] == "레일라")[0]["need"]["orders"])
				sb.disabled = nnew == 0 and not any_seen
			(_w["sack_info"] as Label).text = "모래 포대 %d개   (개당 %s)" % [GameState.sacks, GameState.fmt(GameState.sack_value())]
			(_w["sell1"] as Button).disabled = GameState.sacks <= 0
			(_w["sellall"] as Button).disabled = GameState.sacks <= 0
			# 누르면 얼마 받는지 버튼에 바로 (흥정 중이면 오른 값으로)
			(_w["sellall"] as Button).text = ("포대 %d개 팔기  +%s" % [GameState.sacks, GameState.fmt(GameState.sacks * GameState.sack_value())]) if GameState.sacks > 0 else "포대 없음"
			if GameState.haggle_left() > 0.0:
				(_w["sellall"] as Button).text += "  (흥정 +%d%%)" % int(round((GameState.haggle_mult - 1.0) * 100.0))
			(_w["sack_info"] as Label).visible = false     # 버튼에 개수·받을 돈이 다 있음 (12/14 UI 줄이기)
			var has_glass_line := GameState.kiln_count() > 0 or GameState.glass > 0.0
			(_w["glass_info"] as Label).visible = false
			(_w["sellglass"] as Button).visible = false
			(_w["glass_info"] as Label).text = "유리 %s개   (개당 %s)" % [GameState.fmt(floorf(GameState.glass)), GameState.fmt(GameState.glass_price())]
			(_w["sellglass"] as Button).disabled = GameState.glass < 1.0
			(_w["sellglass"] as Button).text = ("유리 %s개 팔기  +%s" % [GameState.fmt(floorf(GameState.glass)), GameState.fmt(floorf(GameState.glass) * GameState.glass_price())]) if GameState.glass >= 1.0 else "유리 없음"
			var has_craft := GameState.building_count("craft") > 0
			(_w["craft_info"] as Label).visible = false
			(_w["sellcraft"] as Button).visible = false
			var parts: Array = []
			for id in GameState.CRAFT_ORDER:
				if GameState.CRAFTS[id]["kind"] == "sale" and int(GameState.crafts[id]) > 0:
					parts.append("%s %d" % [GameState.CRAFTS[id]["name"], int(GameState.crafts[id])])
			(_w["craft_info"] as Label).text = "공예품: %s   (합계 %s)" % [", ".join(PackedStringArray(parts)) if parts.size() > 0 else "없음", GameState.fmt(GameState.sale_craft_total())]
			(_w["sellcraft"] as Button).disabled = GameState.sale_craft_total() <= 0.0
			(_w["sellcraft"] as Button).text = ("공예품 팔기  +%s" % GameState.fmt(GameState.sale_craft_total())) if GameState.sale_craft_total() > 0.0 else "공예품 없음"
			(_w["sellcraft"] as Button).tooltip_text = (_w["craft_info"] as Label).text
			var sn: Dictionary = _w["snack"]
			var bonded := true
			for ci in GameState.cat_count():
				bonded = bonded and GameState.cat_level(ci) >= 3
			(sn["row"] as Control).visible = (GameState.stage >= 2 or GameState.loop > 1) and (not bonded or GameState.cat_snacks > 0)
			(sn["name"] as Label).text = "고양이 간식" + ("  (가진 것 %d)" % GameState.cat_snacks if GameState.cat_snacks > 0 else "")
			(sn["btn"] as Button).disabled = GameState.pearls < GameState.SNACK_PEARLS or bonded
			for gid in _w["goods"]:
				var gr: Dictionary = _w["goods"][gid]
				var on_sale := GameState.goods_visible(gid)
				var soon := not on_sale and GameState.goods_soon(gid)     # 다음 산에서 들어올 상품 미리 보기
				(gr["row"] as Control).visible = on_sale or soon
				(gr["row"] as Control).modulate.a = 0.55 if soon else 1.0
				(gr["btn"] as Button).text = "다음 산에서" if soon else GameState.fmt(float(GameState.goods_item(gid)["cost"]))
				(gr["btn"] as Button).disabled = not GameState.can_buy_goods(gid)
			var orows: Array = _w["orders"]
			var orders_on := (GameState.total_sales > 0.0 and GameState.level("shovel") >= 1) or GameState.total_sales >= 500.0 \
					or GameState.stage >= 2 or GameState.tips_seen.has("orders")   # 첫 판매 직후엔 숨김 (한꺼번에 너무 많이 열리지 않게) → 첫 업그레이드 뒤부터
			(_w["orders_head"] as Control).visible = orders_on
			(_w["orders_sep"] as Control).visible = orders_on
			for i in orows.size():
				var r: Dictionary = orows[i]
				(r["row"] as Control).visible = orders_on
				if i >= GameState.orders.size():
					continue
				var o: Dictionary = GameState.orders[i]
				var waiting := float(o["wait"]) > 0.0
				(r["icon"] as TextureRect).texture = _tex_or("res://assets/ui/craft/%s.png" % String(o["kind"]), UISkin.icon(GameState.order_icon(o)))
				var cust := int(o.get("who", i % GameState.CUSTOMERS.size()))
				(r["face"] as TextureRect).texture = UISkin.icon("customer_%d" % (cust + 1))
				(r["face"] as TextureRect).tooltip_text = GameState.CUSTOMERS[cust]
				(r["face"] as TextureRect).modulate = Color(0.12, 0.08, 0.1, 0.7) if waiting else Color.WHITE
				var b: Button = r["btn"]
				if waiting:
					(r["label"] as Label).text = "새 주문까지 %s" % GameState.fmt_time(float(o["wait"]))
					b.text = "대기"
					b.disabled = true
					b.modulate.a = 0.0        # 누를 수 없는 '대기' 버튼은 안 보이게 (버튼 줄이기) — 자리는 유지해서 줄이 흔들리지 않게
				else:
					b.modulate.a = 1.0
					var have := GameState.order_have(o)
					# "가진 것 96 / 7"처럼 보이면 헷갈림 → 다 모았으면 "납품할 수 있어요"
					# 다 모았으면 둘째 줄 없이 (초록 '납품' 버튼이 같은 말), 모자라면 "7 / 21"만
					var prog_t := "" if have >= int(o["need"]) else "\n%d / %d" % [have, int(o["need"])]
					(r["label"] as Label).text = "%s %d개  →  %s%s%s" % [
						GameState.order_name(o), int(o["need"]), GameState.fmt(GameState.order_value(o)),
						"  +진주" if bool(o["pearl"]) else "", prog_t]
					(r["label"] as Label).tooltip_text = "보통 값의 ×%.1f" % float(o["mult"])
					b.text = "납품"
					b.disabled = not GameState.can_fill_order(i)
		"sacks":
			(_w["info"] as Label).text = "모래 통  %s / %s\n포대  %d개   ·   다음 포대 %d%% 참" % [
				GameState.fmt(GameState.bin), GameState.fmt(GameState.bin_capacity()), GameState.sacks, int(100.0 * GameState.sack_fill / maxf(1.0, GameState.sack_size()))]
			(_w["sack_bar"] as ProgressBar).value = GameState.sack_fill / maxf(1.0, GameState.sack_size())
			if _w.has("drain_btn"):
				(_w["drain_btn"] as Button).text = "비우는 중…  (누르면 멈춤)" if bin_view._draining else ("통 비우기" if GameState.bin > 0.0 else "통이 비어 있어요")
		"build":
			var empty := GameState.empty_pad_count()
			var where := ""
			if empty > 0:
				var p := window_index if window_index >= 0 and GameState.pads[window_index]["type"] == "" else GameState.first_empty_pad()
				where = "  →  %d번 부지에 지어져요" % (p + 1)
			var any_bp := GameState.BUILD_ORDER.any(func(t): return GameState.build_unlocked(t))
			(_w["pads"] as Label).text = "레일라 상점에서 설계도를 사면 지을 수 있어요" if not any_bp else ("빈 부지가 없어요" if empty <= 0 else "")
			(_w["pads"] as Label).visible = empty <= 0 or not any_bp      # 부지 안내는 꽉 찼을 때만 (12/14 UI 줄이기)
			for type in GameState.BUILD_ORDER:
				var c: Dictionary = _w["card_" + type]
				var b: Button = c["btn"]
				var bd: Dictionary = GameState.BUILDINGS[type]
				(c["name"] as Label).text = String(bd["name"]) + ("   (%d / %d)" % [GameState.building_count(type), int(bd["max"])] if int(bd["max"]) > 1 else ("   완성" if GameState.build_maxed(type) else ""))
				if c.has("root") and GameState.build_maxed(type) and not c.get("down", false):      # 다 지은 건 아래로: 새로 지을 건물이 목록 밖에 숨어 있었음 (자동 작업 44)
					c["down"] = true
					window_body.move_child(c["root"], -1)
				b.visible = not GameState.build_maxed(type)      # 다 지은 건물에 못 누르는 '최대' 버튼이 남아 있었음 (12/23)
				var mats: VBoxContainer = c["mats"]
				# 설계도가 없는 건물은 안 보임 (상점에서 사면 나타남)
				var gated: bool = not GameState.build_unlocked(type)
				if c.has("root"):
					(c["root"] as Control).visible = not gated
				if not GameState.build_unlocked(type):
					b.text = "설계도 필요"
					b.disabled = true
					mats.visible = false
				elif GameState.build_maxed(type):
					b.text = "최대"
					b.disabled = true
					mats.visible = false
				else:
					mats.visible = true    # 포대가 충분해져도 몇 포대가 드는지 계속 보여 줌 (자동 작업 232)
					_material_rows(mats, GameState.build_cost(type))
					b.text = "건설하기" if empty > 0 else "부지 없음"
					b.disabled = not GameState.can_build(type) or empty <= 0
		"craft":
			var k2: Dictionary = GameState.pads[window_index]
			var q: Array = k2["craft"]
			var now: String = "쉬는 중" if q.is_empty() else "%s 만드는 중 (대기 %d개)" % [GameState.CRAFTS[q[0]]["name"], q.size() - 1]
			(_w["info"] as Label).text = "유리 %s  ·  %s" % [GameState.fmt(floorf(GameState.glass)), now]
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
			var q: Array = k["craft"]
			(_w["info"] as Label).text = ("굽는 중: %s  (대기 %d)" % [GameState.CRAFTS[q[0]]["name"], q.size() - 1]) if not q.is_empty() else "포대로 선물을 구워요"
			(_w["bar"] as ProgressBar).value = float(k["ct"]) if not q.is_empty() else 0.0
			(_w["bar"] as ProgressBar).modulate.a = 0.0 if q.is_empty() else 1.0      # 굽는 것이 없으면 이름 없는 빈 막대만 남아서 감춤 (자리는 그대로 두어 단추가 안 밀림)
			var recipes: Dictionary = _w["recipes"]
			for id in recipes:
				var c: Dictionary = GameState.CRAFTS[id]
				var r: Dictionary = recipes[id]
				(r["name"] as Label).text = "%s%s" % [c["name"], ("   가진 것 %d" % int(GameState.crafts[id])) if int(GameState.crafts[id]) > 0 else ""]
				(r["desc"] as Label).text = "기본 호감 +%d  ·  %.0f초" % [int(c["affection"]), GameState.craft_time(id)]      # 히로인 취향에 따라 달라지므로 '기본' 표기 (자동 작업 238)
				var need := int(c.get("sacks", 3))
				(r["btn"] as Button).text = "%d" % need
				(r["btn"] as Button).tooltip_text = "포대 %d개로 굽기" % need
				(r["btn"] as Button).disabled = GameState.sacks < need or q.size() >= 10
			if _w.has("bel_btn"):
				var bb := _w["bel_btn"] as Button
				if economy.bellows_left > 0.0:
					bb.text = "굽는 속도 ×%s  %d초" % [str(economy.bellows_mult), int(ceilf(economy.bellows_left))]
					bb.disabled = true
				elif economy.bellows_wait > 0.0:
					bb.text = "숨 고르는 중…"
					bb.disabled = true
				elif q.is_empty():      # 빈 용광로에서도 바늘이 움직여서, 누르면 30초짜리 보너스가 그냥 흘러가 버렸음 (자동 작업 203)
					bb.text = "선물을 굽는 동안 할 수 있어요"
					bb.disabled = true
				else:
					bb.text = "풀무질!  초록 칸에 맞춰 Space"
					bb.disabled = false
	for c in _w.get("upg_head", []):      # 아직 살 업그레이드가 하나도 없으면 제목도 뺌 (1장 상점에 '업그레이드' 글자만 덩그러니 있었음 — 자동 작업 170)
		(c as Control).visible = _w_rows.keys().any(func(k): return GameState.upgrade_visible(k))
	for key in _w_rows:
		var r: Dictionary = _w_rows[key]
		(r["row"] as Control).visible = GameState.upgrade_visible(key)
		(r["lv"] as Label).text = "%s  Lv.%d" % [GameState.UPGRADES[key]["name"], GameState.level(key)]
		var eff_t := GameState.upgrade_preview(key)
		if not GameState.is_maxed(key) and not GameState.can_buy(key):
			eff_t += "   (%s)" % ("누르면 포대를 팔아서 사요" if buy_mode == 1 and _can_sell_buy(key) else _wait_hint(GameState.upgrade_cost(key)))
		(r["eff"] as Label).text = eff_t
		(r["row"] as Control).modulate = Color(1, 1, 1, 0.55) if GameState.is_maxed(key) else Color.WHITE
		var btn: Button = r["btn"]
		if GameState.is_maxed(key):
			btn.text = "한계" if GameState.at_cap(key) else "최대"
			btn.tooltip_text = "제단을 깨우면 풀려요" if GameState.at_cap(key) else ""
			btn.disabled = true
		elif buy_mode == 1:
			btn.text = GameState.fmt(GameState.upgrade_cost(key))
			btn.disabled = not (GameState.can_buy(key) or _can_sell_buy(key))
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
	box.add_theme_stylebox_override("panel", UISkin.area_box("skill", 24))
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(UISkin.icon_rect("skill", 34))
	var title := _label(Label.new(), 28, Color(1, 0.8, 0.45))
	title.text = "스킬트리"
	UISkin.outline(title, 6)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_label(tree_points, 20, Color(0.7, 1, 0.6)))
	head.add_child(_close_button(toggle_tree, "닫기 (K)"))
	var info := _label(Label.new(), 13, Color(0.8, 0.75, 0.65))
	info.text = "포인트는 판매 목표 · 제단 도착 · 히로인 호감도로 얻어요.   필살기는 R키"
	info.visible = false     # 포인트 옆 "(다음: …)"과 같은 말 → 툴팁으로 (12/14 UI 줄이기)
	tree_points.tooltip_text = info.text
	tree_points.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(info)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)   # 화면(1280)을 넘어 오른쪽이 잘리던 것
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
		var link := Control.new()   # 위 스킬에서 아래 두 스킬로 갈라지는 선
		link.custom_minimum_size = Vector2(0, 26)
		link.draw.connect(_draw_tree_link.bind(link))
		col.add_child(link)
		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 10)
		col.add_child(r1)
		for id in GameState.SKILLS:
			var sk: Dictionary = GameState.SKILLS[id]
			if int(sk["branch"]) == b:
				var row := int(sk.get("row", 0 if sk["kind"] == "neutral" else 1))
				(r0 if row == 0 else r1).add_child(_make_skill_node(id))


func _draw_tree_link(c: Control) -> void:
	var w := c.size.x
	var col := Color(0.85, 0.65, 0.35, 0.9)
	var top := Vector2(w * 0.5, 0)
	var mid := Vector2(w * 0.5, 12)
	c.draw_line(top, mid, col, 4.0)
	c.draw_line(Vector2(w * 0.25, 12), Vector2(w * 0.75, 12), col, 4.0)
	c.draw_line(Vector2(w * 0.25, 12), Vector2(w * 0.25, 26), col, 4.0)
	c.draw_line(Vector2(w * 0.75, 12), Vector2(w * 0.75, 26), col, 4.0)


func _tex_or(path: String, other: Texture2D) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else other


func _make_skill_node(id: String) -> Control:
	var sk: Dictionary = GameState.SKILLS[id]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(172, 150)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	panel.tooltip_text = String(sk["desc"])
	var pic := TextureRect.new()
	pic.texture = _tex_or("res://assets/ui/skills/%s.png" % id, UISkin.icon("skill"))
	pic.custom_minimum_size = Vector2(0, 64)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	var name_l := _label(Label.new(), 17, Color(1, 0.95, 0.85))
	name_l.text = String(sk["name"])
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UISkin.outline(name_l, 4)
	v.add_child(name_l)
	var desc := _label(Label.new(), 14, Color(0.85, 0.8, 0.7))
	desc.text = String(sk["short"])      # 자세한 설명은 마우스를 올리면
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	tree_nodes[id] = {"panel": panel, "btn": btn, "pic": pic}
	return panel


func _refresh_tree() -> void:
	tree_points.text = "스킬을 모두 배웠어요!" if GameState.all_skills_learned() else "남은 포인트 %d   (%s)" % [GameState.skill_points, GameState.next_sp_hint()]
	for id in tree_nodes:
		var n: Dictionary = tree_nodes[id]
		var sk: Dictionary = GameState.SKILLS[id]
		var btn: Button = n["btn"]
		var panel: PanelContainer = n["panel"]
		(n["pic"] as TextureRect).modulate = Color.WHITE if GameState.has_skill(id) or GameState.skill_unlocked(id) else Color(0.42, 0.4, 0.46)
		if GameState.has_skill(id) and sk["kind"] == "ult":
			btn.text = "장착 중" if GameState.equipped_ult == id else "장착하기"
			btn.disabled = GameState.equipped_ult == id
			panel.add_theme_stylebox_override("panel", UISkin.card("red" if GameState.equipped_ult == id else "green", 10))
		elif GameState.has_skill(id):
			btn.text = "획득함"
			btn.disabled = true
			panel.add_theme_stylebox_override("panel", UISkin.card("green", 10))
		elif GameState.skill_unlocked(id):
			btn.text = "배우기 (%d점)" % int(sk["cost"])
			btn.disabled = not GameState.can_buy_skill(id)
			panel.add_theme_stylebox_override("panel", UISkin.card("gold", 10))
		elif not GameState.skill_stage_ok(id):
			btn.text = "%d스테이지부터" % GameState.ULT_STAGE if int(sk["branch"]) == 2 else "용광로를 지으면"
			btn.disabled = true
			panel.add_theme_stylebox_override("panel", UISkin.card("dim", 10))
		else:
			btn.text = "잠김"; btn.tooltip_text = "위 스킬을 먼저 배워요"
			btn.disabled = true
			panel.add_theme_stylebox_override("panel", UISkin.card("dim", 10))


func toggle_tree() -> void:
	if popup_open():
		return
	if not GameState.has_building("research") and not tree_root.visible:
		show_banner("건설에서 '연구 책상'을 지으면 열려요" if GameState.goods_owned("bp_research") else "상점에서 '연구 책상 설계도'부터 사요")
		return
	close_window()
	ach_root.visible = false
	tree_root.visible = not tree_root.visible
	_refresh_ult()
	_refresh_tree()
	if not tree_root.visible:
		_restore_hud_cards()


func tree_open() -> bool:   # 화면을 덮는 창(스킬트리·업적)이 떠 있는지
	return tree_root.visible or ach_root.visible


var input_blocked := false

## 위에 만화·갤러리·메뉴가 떠 있는지 (main.gd가 넣어 줌). 떠 있으면 단축키가 뒤에서 창을 열지 않게 (자동 작업 23)
var covered: Callable = func() -> bool: return false

func _unhandled_input(e: InputEvent) -> void:
	if not visible or covered.call():
		return   # 타이틀 화면·만화·메뉴가 떠 있음
	if input_blocked and not popup_open():
		return   # 연출 중 (알림 창이 떠 있으면 ESC는 받아야 함 — '처음부터 다시?'에서 메뉴가 겹쳐 뜨던 것, 자동 작업 69)
	if e is InputEventKey and e.pressed and not e.echo:
		if popup_open():      # 알림 창: 다른 단축키는 막고, 단추가 하나뿐이거나 '취소·닫기'가 있으면 ESC로 그걸 누름
			if e.keycode == KEY_ESCAPE:
				_esc_popup()
			get_viewport().set_input_as_handled()
			return
		if e.keycode == KEY_Q and GameState.dessert_unlocked() and not popup_open():
			dessert_requested.emit()
			get_viewport().set_input_as_handled()
		elif dessert_open:
			return
		elif e.keycode == KEY_K:
			toggle_tree()
			get_viewport().set_input_as_handled()
		elif e.keycode in [KEY_1, KEY_2, KEY_3, KEY_4] and not popup_open():
			_on_hotbar(["workbench", "sacks", "merchant", "build"][e.keycode - KEY_1])
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_F1 and not GameState.debug:    # 디버그 모드에선 F1 = 디버그 패널
			show_help()
		elif e.keycode == KEY_U and dock.visible and not window.visible and not popup_open():
			_dock_buy(dock_rows[0])     # 맨 위(가장 싼) 업그레이드 바로 사기
		elif e.keycode == KEY_J:
			toggle_achievements()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_R:
			ult_requested.emit()
		elif e.keycode == KEY_V:
			follow_toggled.emit()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_HOME:
			home_view_requested.emit()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_SPACE and window.visible and window_kind == "kiln" and _w.has("bel_btn"):   # 용광로 창에선 Space = 풀무질
			_on_bellows()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_SPACE and _haggle_on:      # 흥정 중엔 Space = 바늘 멈추기
			_on_haggle()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_SPACE and not popup_open() and not tree_open() and not dessert_open:   # 버튼은 포커스를 안 받으니 창이 열려 있어도 안전
			suck_lock_toggled.emit()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE and (window.visible or tree_root.visible or ach_root.visible):
			close_window()
			tree_root.visible = false
			ach_root.visible = false
			_restore_hud_cards()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE and machine.open_ and not machine.auto:      # 저절로 뜬 작은 기계는 ESC가 닫지 않음: 닫혀도 바로 또 떠서, 메뉴가 안 열리는 것처럼 보였음 (자동 작업 199)
			machine.close()
			get_viewport().set_input_as_handled()


func _esc_popup() -> void:
	var bs := popup_buttons.get_children().filter(func(c): return not c.is_queued_for_deletion())
	for b in bs:
		if bs.size() == 1 or (b as Button).text in ["취소", "닫기"]:
			(b as Button).pressed.emit()
			return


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
	box.add_theme_stylebox_override("panel", UISkin.area_box("ach", 24))
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	for t in [["ach", "업적"], ["dex", "도감"], ["album", "갤러리"], ["wardrobe", "옷장"], ["stats", "통계"]]:
		var tb := _button(t[1], _set_ach_tab.bind(t[0]), 18)
		tb.custom_minimum_size = Vector2(110, 44)
		head.add_child(tb)
		ach_tab_btns[t[0]] = tb
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UISkin.icon_rect("pearl", 28))
	head.add_child(_label(ach_pearls, 20, Color(0.75, 0.95, 1.0)))
	head.add_child(_close_button(toggle_achievements, "닫기 (J)"))
	var scroll := ScrollContainer.new()
	UISkin.scroll(scroll)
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
	_refresh_ult()
	_refresh_achievements()
	if not ach_root.visible:
		_restore_hud_cards()


## 업적 줄 왼쪽 그림 (무슨 업적인지 글 읽기 전에 보이게)
const ACH_ICON := {"sand": "sand", "needles": "needle", "sacks": "sack", "builds": "build", "glass": "glass",
	"affection": "nefer", "both_love": "sekhmet", "blessings": "nefer", "gifts": "dessert", "events": "leila",
	"orders": "merchant", "sales": "coin", "chests": "ach", "dex": "ach", "bricks": "build", "crafts": "glass",
	"pets": "miu", "ults": "ult", "sparkles": "skill", "loop": "flag", "cleared": "flag"}

func craft_tex(id: String) -> Texture2D:
	var path := "res://assets/ui/craft/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


# ── 도구 고르기 (모래 통 오른쪽): Z 청소기 / X 삽 ──
signal tool_requested(t: String)
var tool_bar := VBoxContainer.new()
var _tool_btns := {}

func _build_tool_bar() -> void:
	tool_bar.position = Vector2(166, 530)
	tool_bar.add_theme_constant_override("separation", 6)
	tool_bar.visible = false
	tool_bar.add_to_group("hide_on_pause")
	add_child(tool_bar)
	for e in [["vacuum", "Z  청소기", "tool_vacuum"], ["shovel", "X  삽", "tool_shovel"], ["drill", "C  드릴", "tool_drill"]]:
		var b := Button.new()
		b.text = String(e[1]).substr(0, 1)    # 그림 + 단축키 글자만 (이름은 툴팁)
		var ip := "res://assets/ui/icons/%s.png" % e[2]
		if ResourceLoader.exists(ip):
			b.icon = load(ip)
			b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 30)
		b.custom_minimum_size = Vector2(64, 44)
		b.tooltip_text = {"vacuum": "청소기: 누르고 있으면 넓게 빨아들임 (돈이 잘 벌림)", "shovel": "삽: 누를 때마다 좁고 깊게 팜 (제단까지 길 내기)", "drill": "드릴: 벽돌·돌을 빠르게 부숨 (모래는 거의 안 나옴)"}[e[0]]
		UISkin.button(b, "gold", 14)
		b.pressed.connect(func(): tool_requested.emit(e[0]))
		tool_bar.add_child(b)
		_tool_btns[e[0]] = b
	set_tool("vacuum" if GameState.has_vacuum() else "shovel")


func set_tool(t: String) -> void:
	# 도구가 둘 이상일 때만 (1장은 삽 하나)
	tool_bar.visible = GameState.has_vacuum() or GameState.drill_unlocked
	if _tool_btns.has("shovel"):
		(_tool_btns["vacuum"] as Control).visible = GameState.has_vacuum()
		(_tool_btns["shovel"] as Control).visible = GameState.shovel_unlocked
		(_tool_btns["drill"] as Control).visible = GameState.drill_unlocked
	for k in _tool_btns:
		UISkin.button(_tool_btns[k] as Button, "green" if k == t else "gold", 14)


func dex_tex(id: String) -> Texture2D:
	var path := "res://assets/ui/dex/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


## 보물 그림 카드: 상자를 열면 가운데 위에 그림 + 이름이 톡 튀어나왔다 사라짐 (글자 리본보다 한눈에)
func show_item_card(tex: Texture2D, title: String, line: String, col: Color, hold := 2.4, group := "") -> void:
	if group != "":      # 같은 묶음이 떠 있거나 기다리면 그 카드의 글을 바꿈 (자동 작업 124)
		for c in _cards:
			if is_instance_valid(c) and c.get_meta("group", "") == group and c.modulate.a > 0.95 and not c.is_queued_for_deletion():
				(c.get_meta("tl") as Label).text = title
				(c.get_meta("ll") as Label).text = line
				c.reset_size()
				c.position.x = 640.0 - c.get_combined_minimum_size().x * 0.5
				c.pivot_offset = c.get_combined_minimum_size() * 0.5
				(c.get_meta("tw") as Tween).kill()
				for r in note_log:
					if r[5] == c:
						r[5] = null
						r[1] += "(바뀜)"
				_note("카드", title + line, c)
				_card_life(c, maxf(hold, UISkin.read_sec(title + line)), 1.06)
				return
		for q in _card_queue:
			if q[5] == group:
				q[0] = tex
				q[1] = title
				q[2] = line
				return
	# 판매 기계 뒤에 깔리지 않게 닫힌 뒤에. 카드가 떠 있으면 다음 차례로 — 두 장이 쌓여 산을 가렸음 (자동 작업 49)
	if machine.covering() or not _cards.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion()).is_empty():
		_card_queue.append([tex, title, line, col, hold, group])
		return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UISkin.window("", 12))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_to_group("hide_on_pause")
	add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	if tex:
		var t := TextureRect.new()
		t.texture = tex
		t.custom_minimum_size = Vector2(84, 84)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.add_child(t)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var tl := _label(Label.new(), 22, col)
	tl.text = title
	UISkin.outline(tl, 6)
	v.add_child(tl)
	var ll := _label(Label.new(), 15)
	ll.text = line
	v.add_child(ll)
	p.reset_size()
	_note("카드", title + line, p)
	var sz := p.get_combined_minimum_size()
	_cards.append(p)
	p.position = Vector2(640.0 - sz.x * 0.5, 150.0)
	p.position.x = _free_x(p)
	p.pivot_offset = sz * 0.5
	p.set_meta("group", group)
	p.set_meta("tl", tl)
	p.set_meta("ll", ll)
	_card_life(p, maxf(hold, UISkin.read_sec(title + line)), 0.3)      # 글을 다 읽을 시간은 늘 (자동 작업 121)


func _card_life(p: Control, hold: float, from: float) -> void:
	p.scale = Vector2(from, from)
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	p.set_meta("tw", tw)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


var _quest_n := 0
var _quest_sum := 0.0

## 미우의 부탁을 잇달아 끝내면 카드 한 장으로: "부탁 2개 완료!" (자동 작업 124)
func show_quest_card(tex: Texture2D, reward: float, line: String) -> void:
	var more := _card_queue.any(func(q): return q[5] == "quest") or _cards.any(func(c): return is_instance_valid(c) and c.get_meta("group", "") == "quest" and c.modulate.a > 0.95 and not c.is_queued_for_deletion())
	_quest_n = _quest_n + 1 if more else 1
	_quest_sum = _quest_sum + reward if more else reward
	show_item_card(tex, ("부탁 완료!" if _quest_n == 1 else "부탁 %d개 완료!" % _quest_n) + "  돈 +%s" % GameState.fmt(_quest_sum), line, Color(0.7, 1.0, 0.6), 2.4, "quest")


func _set_ach_tab(t: String) -> void:
	if t == "album":
		gallery_requested.emit("")
		return
	ach_tab = t
	_refresh_achievements()


func _ach_row(title: String, desc: String, right: String, btn_text: String, enabled: bool, cb: Callable, style: int, thumb: Texture2D = null, thumb_tint := Color(1, 1, 1)) -> void:
	# style: 0 잠김/진행 중, 1 받을 수 있음, 2 완료
	var row := PanelContainer.new()
	var kinds: Array[String] = ["dim", "gold", "green"]
	row.add_theme_stylebox_override("panel", UISkin.card(kinds[style], 9))
	ach_list.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	if thumb:
		var tr := TextureRect.new()
		tr.texture = thumb
		tr.custom_minimum_size = Vector2(56, 56) if thumb_tint == Color(1, 1, 1) or style == 0 else Vector2(48, 48)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.modulate = thumb_tint
		if style == 0 and thumb_tint == Color(1, 1, 1):
			tr.modulate = Color(0.35, 0.33, 0.3)   # 잠긴 건 실루엣
		h.add_child(tr)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	h.add_child(tv)
	var tl := _label(Label.new(), 17, Color(1, 0.95, 0.85) if style > 0 else Color(0.8, 0.75, 0.68))
	tl.text = title
	tv.add_child(tl)
	var dl := _label(Label.new(), 14, Color(0.8, 0.75, 0.65))
	dl.text = desc
	tv.add_child(dl)
	var rl := _label(Label.new(), 14, Color(0.75, 0.9, 1.0))
	rl.text = right
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(rl)
	if btn_text != "":
		var b := _button(btn_text, cb, 14)
		if style == 1:
			_style_button(b, 14, "green")
		b.custom_minimum_size = Vector2(100, 40)
		b.disabled = not enabled
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)


func _refresh_achievements() -> void:
	if not ach_root.visible:
		return
	ach_pearls.text = "%d" % GameState.pearls
	for t in ach_tab_btns:
		UISkin.tab(ach_tab_btns[t] as Button, t == ach_tab)
	var gn := GameState.new_event_count("고양이")
	(ach_tab_btns["album"] as Button).text = "갤러리" + (" ★%d" % gn if gn > 0 else "")
	for c in ach_list.get_children():
		ach_list.remove_child(c)
		c.queue_free()
	if ach_tab == "ach":
		var done := GameState.achieved.size()
		var head := _label(Label.new(), 14, Color(0.85, 0.8, 0.7))
		head.text = "달성 %d / %d" % [done, GameState.ACHIEVEMENTS.size()]
		ach_list.add_child(head)
		if GameState.unclaimed_count() > 1:
			var all := _button("보상 모두 받기  (%d개)" % GameState.unclaimed_count(), _claim_all, 15)
			_style_button(all, 15, "green")
			ach_list.add_child(all)
		# 받을 수 있는 것 → 진행 중 → 받은 것 순서
		var order: Array = []
		for pass_i in 3:
			for a in GameState.ACHIEVEMENTS:
				var id: String = a["id"]
				var st := 2 if GameState.claimed.has(id) else (1 if GameState.achieved.has(id) else 0)
				if (pass_i == 0 and st == 1) or (pass_i == 1 and st == 0) or (pass_i == 2 and st == 2):
					order.append([a, st])
		# 진행 중인 건 거의 다 된 것부터, 숨겨진 건 그 뒤 (목표에 가까운 게 먼저 보이게 — 자동 작업 61)
		var near := func(e) -> float:
			if e[1] != 0: return 2.0 if e[1] == 1 else -2.0
			return -1.0 if e[0].get("hidden", false) else minf(1.0, GameState.stat(e[0]["stat"]) / float(e[0]["goal"]))
		for i in order.size(): order[i].append(i)
		order.sort_custom(func(x, y):
			var dx: float = near.call(x)
			var dy: float = near.call(y)
			return dx > dy if absf(dx - dy) > 0.0001 else x[2] < y[2])
		for e in order:
			var a: Dictionary = e[0]
			var st: int = e[1]
			var prog := ""
			if st == 0:
				var num: Callable = GameState.fmt if a["stat"] == "sales" else GameState.comma      # 설명이 '모래 20,000 모으기'면 진행도 12,400 / 20,000으로 ('12.40K / 20.00K'이던 것)
				prog = "  (%s / %s)" % [num.call(minf(GameState.stat(a["stat"]), float(a["goal"]))), num.call(float(a["goal"]))]
			var btns: Array[String] = ["", "받기", ""]   # 받은 건 버튼 없이 (흐리게) — 12/14 UI 줄이기
			var btn: String = btns[st]
			if a.get("hidden", false) and st == 0:
				_ach_row("???", "숨겨진 업적 — 이것저것 해 보면 열려요", "?", "", false, Callable(), 0, UISkin.icon("lock"), Color(0.6, 0.57, 0.52))
				continue
			_ach_row(a["name"], String(a["desc"]) + prog, GameState.reward_text(a["reward"]), btn, st == 1, _on_claim.bind(a["id"]), st, _tex_or("res://assets/ui/ach/%s.png" % String(a["id"]), UISkin.icon("medal")), Color(1, 1, 1) if st > 0 else Color(0.72, 0.68, 0.64))
	elif ach_tab == "dex":
		var head := _label(Label.new(), 14, Color(0.85, 0.8, 0.7))
		head.text = "모은 보물 %d / %d   ·   모래 가치 +%d%%   ·   모래 위로 빛기둥이 서면 그 밑이 보물상자" % [GameState.dex_count(), GameState.DEX.size(), int(round(GameState.dex_bonus() * 100.0))]
		ach_list.add_child(head)
		for d in GameState.DEX:
			var have := int(GameState.dex.get(d["id"], 0))
			var rn: String = GameState.RARITY_NAME[d["rarity"]]
			var dt := dex_tex(String(d["id"]))
			if have > 0:
				_ach_row(d["name"], d["desc"], "%s  ×%d" % [rn, have], "", false, Callable(), 2 if d["rarity"] == "common" else 1, dt)
			else:
				_ach_row("???", {"common": "모래 속 보물상자에서 나와요. 산마다 몇 개씩 묻혀 있어요", "rare": "보물상자에서 가끔 나와요. 파란 빛기둥이 표시예요", "epic": "보물상자에서 아주 드물게 나와요. 금빛 기둥이 표시예요"}[d["rarity"]], rn, "", false, Callable(), 0, dt)   # 못 찾은 건 실루엣
	elif ach_tab == "stats":
		var rows := [
			["플레이 시간", GameState.fmt_time(GameState.stat("playtime"))],
			["지금 스테이지", "%d / %d" % [GameState.stage, GameState.MAX_STAGE] if not GameState.ending_seen() or (GameState.loop <= 1 and not GameState.resting) else ("무한 모드" + ("  %d번째 산" % GameState.endless_no() if GameState.loop > 1 else ""))],
			["파낸 모래", GameState.fmt(GameState.stat("sand"))],
			["찾은 바늘 조각", GameState.fmt(GameState.stat("needles"))],
			["만든 포대", GameState.fmt(GameState.stat("sacks"))],
			["구운 선물", GameState.fmt(GameState.stat("crafts"))],
			["준 선물", GameState.fmt(GameState.stat("gifts"))],
			["부순 벽돌", GameState.fmt(GameState.stat("bricks"))],
			["필살기 사용", GameState.fmt(GameState.stat("ults"))],
			["주운 반짝이", GameState.fmt(GameState.stat("sparkles"))],
			["연 보물상자", GameState.fmt(GameState.stat("chests"))],
			["고양이 쓰다듬기", GameState.fmt(GameState.stat("pets"))],
			["고양이와 친한 정도", _cat_bond_text()],
			["납품한 주문", GameState.fmt(GameState.stat("orders"))],
			["받은 축복", GameState.fmt(GameState.stat("blessings"))],
			["호감도 (네페르 / 세크메트)", "Lv.%d / Lv.%d" % [GameState.affection_level, GameState.sek_affection_level]],
			["여행 사진", "%d / %d" % [GameState.photo_count(), GameState.PHOTOS.size()] if GameState.ending_seen() else "???"],
			["무한 모드에서 끝낸 산", GameState.fmt(maxi(0, GameState.endless_no() - 1)) if GameState.loop > 1 else "-"],
			["본 이벤트", "%d / %d" % [GameState.events_seen.size(), GameState.EVENTS.size()]],
			["스테이지별 최고 기록", _stage_times_text()],
			["도감", "%d / %d" % [GameState.dex_count(), GameState.DEX.size()]],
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
			var gap := Control.new()     # 스크롤 막대에 숫자가 붙던 것
			gap.custom_minimum_size = Vector2(12, 0)
			h.add_child(gap)
	else:
		var info := _label(Label.new(), 14, Color(0.85, 0.8, 0.7))
		info.text = "옷 한 벌마다 호감도 +10%%   (네페르 +%d%% · 세크메트 +%d%%)      진주는 업적·보물상자·레일라에게서" % [int(round(GameState.wardrobe_bonus("nefer") * 100.0)), int(round(GameState.wardrobe_bonus("sekhmet") * 100.0))]
		ach_list.add_child(info)
		for target in ["heroine", "sekhmet", "cat"]:
			var head := _label(Label.new(), 19, Color(1, 0.8, 0.45) if target == "cat" else Color(1, 0.65, 0.8))
			head.text = {"heroine": "네페르", "sekhmet": "세크메트", "cat": "고양이"}[target]
			ach_list.add_child(head)
			var g := GridContainer.new()
			g.columns = 5
			g.add_theme_constant_override("h_separation", 8)
			g.add_theme_constant_override("v_separation", 8)
			ach_list.add_child(g)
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
					# '잠김'만으론 어떤 업적인지 마우스를 올려야 알 수 있었음 (84)
					desc = "업적 '%s' 보상을 받으면 해금" % GameState.costume_source(id)
					btn = "업적 '%s'" % GameState.costume_source(id)
					for a in GameState.ACHIEVEMENTS:      # 이미 깬 업적이면 여기서 바로 보상 받기
						if a["reward"].get("costume", "") == id and GameState.achieved.has(a["id"]):
							btn = "업적 보상 받기"
							enabled = true
							cb = _on_claim.bind(a["id"])
				var th := ""
				var tt := Color(1, 1, 1)
				if target == "cat":
					var cp := "res://assets/partner/outfits/%s_1.png" % id
					if ResourceLoader.exists(cp):
						th = cp
					elif ResourceLoader.exists("res://assets/partner/partner.png"):
						th = "res://assets/partner/partner.png"
						tt = Color(1, 1, 1).lerp(c["tint"], 0.45)
				elif target == "sekhmet":
					var sp := "res://assets/character/sekhmet/outfits/%s.png" % id
					if ResourceLoader.exists(sp):
						th = sp
					elif ResourceLoader.exists(HeroineSek.IMG % "shy"):
						th = HeroineSek.IMG % "shy"
						tt = c["tint"]
				else:
					var hp := "res://assets/character/outfits/%s.png" % id
					if ResourceLoader.exists(hp):
						th = hp
					elif ResourceLoader.exists(Heroine.IMAGE):
						th = Heroine.IMAGE
						tt = c["tint"]
				g.add_child(_costume_card(String(c["name"]), desc, btn, enabled, cb, st, th, tt, target == "cat", wearing))


## 옷장 그림: 큰 그림 열몇 장을 한꺼번에 읽어 옷장을 열거나 '입기'를 누를 때마다 0.2초쯤 멈췄음
## → 한 프레임에 한 장씩 채우고, 옷장을 보는 동안은 들고 있음 (닫으면 놓아줌 — 자동 작업 66)
var _thumbs := {}
var _thumb_q: Array = []

func _tick_thumbs() -> void:
	if not ach_root.visible or ach_tab != "wardrobe":
		if not _thumbs.is_empty() or not _thumb_q.is_empty():
			_thumbs.clear()
			_thumb_q.clear()
		return
	while not _thumb_q.is_empty():
		var e: Array = _thumb_q.pop_front()
		if not is_instance_valid(e[0]) or (e[0] as Node).is_queued_for_deletion():
			continue
		if not _thumbs.has(e[1]):
			var tex: Texture2D = load(e[1])
			if not e[2]:      # 히로인은 윗몸 쪽만 잘라 크게
				var at := AtlasTexture.new()
				at.atlas = tex
				var sz := tex.get_size()
				at.region = Rect2(sz.x * 0.12, sz.y * 0.1, sz.x * 0.76, sz.y * 0.6)
				tex = at
			_thumbs[e[1]] = tex
		(e[0] as TextureRect).texture = _thumbs[e[1]]
		return


## 옷장 카드: 큰 그림 + 이름 + 단추 하나 (12/23 — 줄 목록에선 옷이 손톱만 했음)
func _costume_card(title: String, desc: String, btn_text: String, enabled: bool, cb: Callable, style: int, thumb: String, tint: Color, is_cat: bool, wearing: bool) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(142, 0)
	card.tooltip_text = desc
	var kind := "green" if wearing else (["dim", "gold", ""][style] as String)
	card.add_theme_stylebox_override("panel", UISkin.card(kind, 7))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(0, 138)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.clip_contents = true
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if is_cat else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if _thumbs.has(thumb):
		tr.texture = _thumbs[thumb]
	elif thumb != "":
		_thumb_q.append([tr, thumb, is_cat])
	tr.modulate = tint if style > 0 else Color(0.2, 0.18, 0.22)
	v.add_child(tr)
	var l := _label(Label.new(), 14, Color(1, 0.95, 0.85) if style > 0 else Color(0.8, 0.75, 0.68))
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	v.add_child(l)
	var b := _button(btn_text, cb, 14)
	if style == 1:
		_style_button(b, 14, "green")
	b.custom_minimum_size = Vector2(0, 32)
	b.disabled = not enabled
	b.tooltip_text = desc
	v.add_child(b)
	return card


func _on_pearls_changed() -> void:
	refresh()
	_refresh_achievements()


func _on_costume_changed(_target: String) -> void:
	_refresh_achievements()


func _claim_all() -> void:
	var n := 0
	for id in GameState.achieved.duplicate():
		if not GameState.claimed.has(id):
			_on_claim(id)
			n += 1
	if n > 0:
		Sfx.play("coins", 1.0, -3.0)
		show_banner("업적 보상 %d개 받음!" % n)
		coin_fly(get_viewport().get_visible_rect().size * 0.5, mini(6 + 2 * n, 20))


func _on_claim(id: String) -> void:
	if GameState.claim(id):
		var r: Dictionary = GameState.achievement(id)["reward"]
		if r.has("costume"):
			show_banner("복장 '%s' 해금!" % GameState.costume_label(r["costume"]))
		if r.has("money"):
			coin_fly(get_viewport().get_mouse_position(), 6)     # 누른 '받기' 버튼 자리에서
		refresh()
		_refresh_achievements()


var _toasts: Array = []
var _cards: Array = []
var _card_queue: Array = []

## 오른쪽에서 미끄러져 들어오는 알림 카드 (업적·이벤트)
var _toast_queue: Array = []

func show_toast(icon_name: String, title: String, sub: String) -> void:
	if machine.covering() or ach_root.visible or tree_open() or (window.visible and window_kind == "merchant") or _toast_must_wait():      # 판매 기계 양동이 뒤에 깔려 못 읽던 것 → 닫힌 뒤에
		_toast_queue.append([icon_name, title, sub])
		return
	_spawn_toast(icon_name, title, sub)


var _toast_waited := 0.0

## 업적·새 이벤트 알림은 급하지 않음 → 그림 카드·다른 알림·밀린 띠가 끝난 뒤에 한 장씩. 단 12초 넘게는 안 기다림 (자동 작업 124)
func _toast_must_wait() -> bool:
	var on := func(x): return is_instance_valid(x) and not x.is_queued_for_deletion()
	return _toasts.any(on) or _cards.any(on) or _card_queue.size() + _banner_queue.size() > 0


func _spawn_toast(icon_name: String, title: String, sub: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UISkin.card("gold", 10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var tic := UISkin.icon_rect("ach" if icon_name.begins_with("ach:") else icon_name, 52 if icon_name.begins_with("ach:") else 40)
	if icon_name.begins_with("ach:"):      # 업적은 그 업적의 메달로
		tic.texture = _tex_or("res://assets/ui/ach/%s.png" % icon_name.substr(4), UISkin.icon("ach"))
	h.add_child(tic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var t := _label(Label.new(), 16, UISkin.TEXT_GOLD)
	t.text = title
	UISkin.pixel(t)
	UISkin.outline(t, 4)
	v.add_child(t)
	var sl := _label(Label.new(), 14)
	sl.text = sub
	v.add_child(sl)
	add_child(p)
	_note("알림", title + sub, p)
	_toasts = _toasts.filter(func(x): return is_instance_valid(x))
	var slot := _toasts.size()
	_toasts.append(p)
	p.reset_size()
	var w := p.get_combined_minimum_size().x
	# 화면 위 가운데로 내려와서 몇 초 뒤 올라감 (12/15 "업적은 위쪽에 메시지가 몇 초 뜨는 형식으로")
	var y := 64.0 + 68.0 * slot
	p.position = Vector2(640.0 - w * 0.5, -90.0)
	p.position.x = _free_x(p)
	var tw := p.create_tween()
	tw.tween_property(p, "position:y", y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(3.0, UISkin.read_sec(title + sub)))      # (자동 작업 121)
	p.set_meta("tw", tw)
	tw.tween_property(p, "position:y", -90.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.queue_free)


func _on_achievement(id: String) -> void:
	# 튜토리얼 중엔 업적 알림을 띄우지 않음 (보상은 나중에 업적 창에서 받음)
	if true:     # 늘 띄움 (예전엔 튜토리얼 동안 숨겨서 거의 못 봄)
		# 보상은 바로 받음 (12/17 — '업적 보상 받기 (11)'처럼 쌓여서 아무도 안 누르던 것. 달성 알림이 곧 보상 순간)
		var rw := GameState.reward_text(GameState.achievement(id)["reward"])
		GameState.claim(id)
		show_toast("ach:" + id, "업적 달성!  " + String(GameState.achievement(id)["name"]), String(GameState.achievement(id)["desc"]) + ("   ·   " + rw if rw != "" else ""))
		Sfx.play("jingle_ach", 1.0, -3.0)
	refresh()
	_refresh_achievements()
	ach_btn.pivot_offset = ach_btn.size * 0.5
	var tw := ach_btn.create_tween()
	tw.tween_property(ach_btn, "scale", Vector2(1.25, 1.25), 0.12)
	tw.tween_property(ach_btn, "scale", Vector2.ONE, 0.2)


# ── 필살기 게이지 ───────────────────────────────────────────
func _build_ult_gauge() -> void:
	ult_panel.position = Vector2(1110, 560)
	ult_panel.custom_minimum_size = Vector2(150, 0)
	ult_panel.add_theme_stylebox_override("panel", UISkin.card("red", 10))
	ult_panel.visible = false
	add_child(ult_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	ult_panel.add_child(v)
	v.add_child(_label(ult_name, 16, Color(1, 0.8, 0.7)))
	ult_name.visible = false    # 이름은 툴팁으로 (12/14 UI 줄이기)
	ult_bar.custom_minimum_size = Vector2(0, 10)
	ult_bar.max_value = 1.0
	ult_bar.show_percentage = false
	UISkin.bar(ult_bar, Color(1.0, 0.45, 0.35))
	v.add_child(ult_bar)
	_style_button(ult_btn, 15, "red")
	ult_btn.icon = UISkin.icon("ult")
	ult_btn.add_theme_constant_override("icon_max_width", 26)
	ult_btn.custom_minimum_size = Vector2(0, 36)
	ult_btn.pressed.connect(func(): ult_requested.emit())
	v.add_child(ult_btn)


func _refresh_ult() -> void:
	var id := GameState.equipped_ult
	ult_panel.visible = id != "" and not dessert_open and not tree_open()   # 스킬트리 오른쪽 아래 카드(대지진)를 가리던 것 (12/18)
	if id == "":
		return
	ult_name.text = "필살기: %s" % GameState.SKILLS[id]["name"]
	ult_btn.tooltip_text = ult_name.text + "  (R)"
	if GameState.ult_active != "":
		ult_bar.value = GameState.ult_left / maxf(0.01, float(GameState.ULT_DURATION[GameState.ult_active]))
		ult_btn.text = "%.0f초" % ceilf(GameState.ult_left)
		ult_btn.disabled = true
	else:
		ult_bar.value = GameState.ult_gauge
		ult_btn.disabled = not GameState.ult_ready()
		ult_btn.text = "발동 R" if GameState.ult_ready() else "%d%%" % int(GameState.ult_gauge * 100.0)


# ── 다음 목표 / 흡입 리듬 / 돈 카운터 ─────────────────────────
func _build_goal_and_rhythm() -> void:
	var gc := CenterContainer.new()
	gc.position = Vector2(0, 60)
	gc.size = Vector2(1280, 34)
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gc)
	goal_panel.add_theme_stylebox_override("panel", UISkin.pill())
	goal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gc.add_child(goal_panel)
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 6)
	goal_panel.add_child(gh)
	gh.add_child(UISkin.icon_rect("flag", 22))
	_label(goal_label, 15, Color(1, 0.95, 0.8))
	UISkin.outline(goal_label, 4)
	goal_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gh.add_child(goal_label)
	rhythm_box.position = Vector2(540, 596)
	rhythm_box.custom_minimum_size = Vector2(180, 0)
	rhythm_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rhythm_box)
	rhythm_box.add_to_group("hide_on_pause")
	_label(rhythm_label, 15, Color(1, 0.95, 0.85))
	rhythm_label.add_theme_constant_override("outline_size", 6)
	rhythm_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	rhythm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhythm_box.add_child(rhythm_label)
	rhythm_bar.custom_minimum_size = Vector2(180, 14)
	rhythm_bar.max_value = 1.0
	rhythm_bar.show_percentage = false
	UISkin.bar(rhythm_bar, Color(1.0, 0.8, 0.35))
	rhythm_box.add_child(rhythm_bar)


func set_goal(text: String) -> void:
	# 예전 가운데 목표 줄은 쓰지 않음 → 할 일 카드의 작은 줄로
	goal_panel.visible = false
	guide_sub.text = text.trim_prefix("다음 목표:  ").replace("   ·   ", "\n")
	guide_sub.visible = guide_sub.text != "" and not guide_tutorial


func _build_dock() -> void:
	dock.position = Vector2(1280 - 14 - 310, 62)
	dock.custom_minimum_size = Vector2(310, 0)
	dock.add_theme_stylebox_override("panel", UISkin.area_box("dock", 10))       # 업그레이드 = 파랑
	add_child(dock)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	dock.add_child(v)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 6)
	v.add_child(th)
	th.add_child(UISkin.icon_rect("workbench", 20))
	_label(dock_title, 15, UISkin.area_title("dock"))
	UISkin.pixel(dock_title)
	UISkin.outline(dock_title, 4)
	dock_title.text = "업그레이드"
	dock_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_title.clip_text = true
	th.add_child(dock_title)
	var fold := Button.new()
	fold.text = "▲"
	fold.custom_minimum_size = Vector2(32, 28)
	_style_button(fold, 12, "blue")
	fold.tooltip_text = "업그레이드 목록 접기/펴기"
	fold.pressed.connect(func():
		dock_folded = not dock_folded
		fold.text = "▼" if dock_folded else "▲"
		dock_list.visible = not dock_folded
		GameState.settings["dock_folded"] = dock_folded     # 접은 상태 기억
		GameState.save_settings())
	th.add_child(fold)
	dock_fold_btn = fold
	dock_folded = bool(GameState.settings.get("dock_folded", false))
	fold.text = "▼" if dock_folded else "▲"
	dock_list.add_theme_constant_override("separation", 5)
	dock_list.visible = not dock_folded
	v.add_child(dock_list)
	for i in DOCK_ROWS:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UISkin.hud_panel(6))
		row.self_modulate = Color.WHITE.lerp(UISkin.area_tint("dock"), 0.85)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		dock_list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		row.add_child(h)
		var ic := UISkin.icon_rect("workbench", 36)
		h.add_child(ic)
		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", 0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.custom_minimum_size = Vector2(150, 0)
		h.add_child(tv)
		var nm := _label(Label.new(), 14, Color(1, 0.96, 0.86))
		UISkin.outline(nm, 4)
		nm.clip_text = true
		tv.add_child(nm)
		var ef := _label(Label.new(), 14, Color(0.75, 1.0, 0.65))
		UISkin.outline(ef, 3)
		ef.clip_text = true
		tv.add_child(ef)
		var b := Button.new()
		b.custom_minimum_size = Vector2(86, 34)
		_style_button(b, 14, "green")
		b.icon = UISkin.icon("coin")
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 16)   # 값이 '15.38K'처럼 길면 동전이 점처럼 찌그러지던 것 (12/21)
		h.add_child(b)
		var entry := {"key": "", "row": row, "icon": ic, "name": nm, "eff": ef, "btn": b}
		b.pressed.connect(func():
			_dock_keep = Time.get_ticks_msec() + 600
			_dock_buy(entry))
		row.gui_input.connect(func(e: InputEvent):      # 값 단추(86픽셀)만이 아니라 줄(290픽셀) 아무 데나 눌러도 사짐 (자동 작업 184)
			if e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not b.disabled:
				_dock_keep = Time.get_ticks_msec() + 600
				_dock_buy(entry))
		b.button_down.connect(_dock_hold_start.bind(entry))     # 누르고 있으면 연속 구매
		dock_rows.append(entry)


## 돈은 모자라도 가진 포대를 팔면 살 수 있는지 (첫 판매는 튜토리얼대로 상인 수레에서)
func _can_sell_buy(key: String) -> bool:
	var G := GameState
	return G.total_sales > 0.0 and G.sacks > 0 and not G.is_maxed(key) \
			and G.money + G.sacks * G.sack_value() >= G.upgrade_cost(key)


var _dock_hold: Dictionary = {}
var _dock_hold_t := 0.0
var _dock_keep := 0          # 이때까지는 줄 순서를 그대로 둠
var _dock_shown: Array = []

func _dock_hold_start(entry: Dictionary) -> void:
	# 누른 순간의 업그레이드로 고정 (사고 나면 줄 순서가 바뀌어 다른 걸 사게 되지 않게)
	_dock_hold = {"key": String(entry.get("key", "")), "btn": entry["btn"]}
	_dock_hold_t = 0.45


func _dock_buy(entry: Dictionary) -> void:
	var key: String = entry["key"]
	if key == "":
		return
	if not GameState.can_buy(key) and _can_sell_buy(key):
		# 모자란 만큼만 포대를 팔고 바로 삼 (창을 열고 닫는 수고 덜기, 남은 포대는 그대로)
		var need := int(ceilf((GameState.upgrade_cost(key) - GameState.money) / maxf(0.01, GameState.sack_value())))
		GameState.sell_sacks(need)
	if GameState.buy_n(key, 1) > 0:
		Sfx.play("pop", 1.0 + 0.04 * minf(GameState.level(key), 20.0), -2.0)
		Sfx.play("coins", 1.1, -8.0)
		_float_at(entry["btn"], "레벨 업!", Color(0.7, 1.0, 0.5))
		_refresh_dock()
	else:
		Sfx.play("error", 1.0, -8.0)


## 보이는 업그레이드 중 다 안 산 것을 싼 순서로
func _refresh_dock() -> void:
	var show := dock_allowed and not tree_open() and not popup_open() and not dessert_open
	dock.visible = show
	if not show:
		return
	var keys: Array = []
	for k in GameState.UPGRADES:
		if String(GameState.UPGRADES[k]["where"]) == "kiln":
			continue      # 화력은 선물 구울 때만 쓰임 → 용광로 창 안에서만 (12/23 사용자: 어디 쓰는지 모르겠음)
		if GameState.upgrade_visible(k) and not GameState.is_maxed(k):
			keys.append(k)
	keys.sort_custom(func(a, b): return GameState.upgrade_cost(a) < GameState.upgrade_cost(b))
	var n_aff := 0
	for k in keys:
		if GameState.can_buy(k):
			n_aff += 1
	# 살 수 있는 것 + 다음 것 1개만 (HUD가 화면을 너무 차지하지 않게)
	var shown: Array = []
	for k in keys:
		if GameState.can_buy(k):
			shown.append(k)
	var extra := 2 if shown.size() < 2 else 1      # 살 게 없을 땐 다음 것 2개까지 (앞으로 뭘 살지 보이게)
	for k in keys:
		if not GameState.can_buy(k) and extra > 0:
			shown.append(k)
			extra -= 1
	# 튜토리얼이 가리키는 업그레이드는 돈이 모자라도 꼭 보이게 (안 보이면 "어디서 사요?"가 됨)
	if guide_target.begins_with("dock:"):
		var want := guide_target.substr(5)
		if keys.has(want):
			shown.erase(want)
			shown.push_front(want)      # 맨 위로 (살 수 있는 게 많아도 잘리지 않게)
	keys = shown.slice(0, DOCK_ROWS)
	# 하나 사는 순간 싼 순서가 바뀌어, 같은 자리를 빠르게 또 누르면 다른 것이 사졌음 (네 번에 세 번) → 누른 뒤 0.6초는 순서 그대로 (자동 작업 183)
	if Time.get_ticks_msec() < _dock_keep:
		keys = _dock_shown.filter(func(k): return GameState.upgrade_visible(k) and not GameState.is_maxed(k))
	else:
		_dock_shown = keys
	# 장비 한계에 닿은 것: 제단을 깨우면 풀린다고 알려 줌 (돈이 넘쳐도 기능이 쏟아지지 않게 하는 브레이크)
	var capped := 0
	for k in GameState.UPGRADES:
		if GameState.upgrade_visible(k) and GameState.at_cap(k) and String(GameState.UPGRADES[k]["where"]) != "kiln":
			capped += 1
	if keys.is_empty() and capped > 0:
		dock_title.text = "장비 한계! 제단을 깨우면 풀려요"
		dock_title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
	else:
		dock_title.text = "업그레이드" + ("  (제단에서 풀림 %d)" % capped if capped > 0 else "")
		dock_title.add_theme_color_override("font_color", UISkin.area_title("dock"))
	if GameState.loop > 1 or GameState.stage >= GameState.MAX_STAGE:      # 4장·무한 모드는 산별 한계가 없음 (자동 작업 243)
		dock_title.tooltip_text = "모든 장비 한계가 풀려 있어요. 최대 레벨까지 올릴 수 있어요."
	else:
		dock_title.tooltip_text = "산마다 올릴 수 있는 레벨에 한계(Lv%d)가 있어요. 제단을 깨우면 다음 산에서 더 올라가요." % GameState.STAGE_CAP[clampi(GameState.stage - 1, 0, GameState.STAGE_CAP.size() - 1)]
	dock_title.mouse_filter = Control.MOUSE_FILTER_STOP
	for i in DOCK_ROWS:
		var e: Dictionary = dock_rows[i]
		var row: Control = e["row"]
		if i >= keys.size():
			row.visible = false
			e["key"] = ""
			continue
		var k: String = keys[i]
		row.visible = true
		e["key"] = k
		var u: Dictionary = GameState.UPGRADES[k]
		(e["icon"] as TextureRect).texture = UISkin.icon(UPGRADE_ICON.get(k, DOCK_ICON.get(String(u["where"]), "workbench")))
		(e["name"] as Label).text = "%s  Lv.%d" % [u["name"], GameState.level(k)]
		var msn0 := GameState.milestone_next(k)
		var ms_soon := not msn0.is_empty() and int(msn0[0]) == GameState.level(k) + 1
		(e["name"] as Label).add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if ms_soon else Color(1, 0.95, 0.85))   # 다음 레벨이 단계면 금색
		var eff := GameState.upgrade_preview(k)
		var can := GameState.can_buy(k)
		var sell_buy := not can and _can_sell_buy(k)
		if sell_buy:
			eff = "포대를 팔아서 사기"
		elif not can:
			eff = _wait_hint(GameState.upgrade_cost(k))
		if (e["eff"] as Label).text != eff:
			(e["eff"] as Label).text = eff
			UISkin.fit_line(e["eff"], 150.0)
		var b: Button = e["btn"]
		b.text = GameState.fmt(GameState.upgrade_cost(k))
		b.disabled = not (can or sell_buy)
		row.mouse_default_cursor_shape = Control.CURSOR_ARROW if b.disabled else Control.CURSOR_POINTING_HAND
		var msn := GameState.milestone_next(k)
		row.tooltip_text = "%s — %s\n%s%s%s" % [u["name"], u["desc"], GameState.upgrade_preview(k),
				("\n★ Lv%d: %s — %s" % [int(msn[0]), msn[1], msn[2]]) if not msn.is_empty() else "",
				"\n(U키: 맨 위 업그레이드 바로 사기)" if i == 0 else ""]
		row.modulate = Color.WHITE if can else Color(1, 1, 1, 0.88)      # 0.7이면 값이 회색 위 회색이라 얼마를 모아야 하는지 안 읽혔음 (자동 작업 39)


func _build_pointer() -> void:
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer.alignment = BoxContainer.ALIGNMENT_CENTER
	pointer.add_theme_constant_override("separation", 0)
	_label(pointer_label, 17, Color(1, 0.95, 0.6))
	UISkin.pixel(pointer_label)
	pointer_label.add_theme_stylebox_override("normal", UISkin.strip())
	pointer_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pointer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pointer.add_child(pointer_label)
	var ar := UISkin.icon_rect("arrow_up", 48)
	ar.flip_v = true
	ar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pointer.add_child(ar)
	pointer.visible = false
	pointer.add_to_group("hide_on_pause")
	add_child(pointer)
	# 오른쪽 상점 줄은 위에서 내려 가리키면 윗줄을 가리키는 것처럼 보임 → 왼쪽에서 옆으로 가리키는 화살표
	side_arrow = UISkin.icon_rect("arrow_up", 52)
	side_arrow.rotation = PI * 0.5        # 위 → 오른쪽
	side_arrow.pivot_offset = Vector2(26, 26)
	side_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_arrow.visible = false
	side_arrow.add_to_group("hide_on_pause")
	add_child(side_arrow)


func set_pointer(pos: Vector2, text: String) -> void:
	_pointer_target = ""
	if side_arrow:
		side_arrow.visible = false
	_pointer_pos = pos
	pointer_label.text = text
	pointer.visible = text != "" and not window.visible and not popup_open() and not tree_open()


## 단축바 버튼이나 모래 통 위를 가리킴
func set_pointer_target(target: String) -> void:
	var c: Control = null
	# 창을 이미 열었으면 창 안에서 누를 버튼을 가리킴 (튜토리얼: 상인 → 팔기, 건설 → 연구 책상)
	if window.visible and not popup_open() and not tree_open():
		var wb: Control = null
		if target == "merchant" and window_kind == "merchant" and _w.has("sellall"):
			wb = _w["sellall"]
		elif target == "build" and window_kind == "build" and _w.has("card_research"):
			wb = (_w["card_research"] as Dictionary)["btn"]
		if wb != null and wb.is_visible_in_tree() and not (wb as Button).disabled:
			var wr := wb.get_global_rect()
			_pointer_target = target
			if side_arrow:
				side_arrow.visible = false
			_pointer_pos = Vector2(wr.get_center().x, wr.position.y)
			pointer_label.text = "여기!"
			pointer.visible = true
			return
	if ((window.visible or machine.open_) and target == "bin") or tree_open() or popup_open() or dessert_open:
		set_pointer(Vector2.ZERO, "")     # 창이나 판매 기계가 열려 있으면 화살표 숨김 (자동 작업 231)
		return
	if target == "bin":
		c = bin_view
	elif target.begins_with("dock:"):
		for e in dock_rows:
			if String(e.get("key", "")) == target.substr(5) and (e["row"] as Control).is_visible_in_tree():
				var rr := (e["row"] as Control).get_global_rect()
				set_pointer(Vector2.ZERO, "")
				_side_pos = Vector2(rr.position.x - 60.0, rr.get_center().y - 26.0)
				side_arrow.visible = not window.visible
				_pointer_target = target
				return
	elif hot_btns.has(target) and (hot_btns[target] as Control).visible:
		c = hot_btns[target]
	if c == null:
		set_pointer(Vector2.ZERO, "")
		return
	var r := c.get_global_rect()
	var top := r.position.y - (24.0 if target == "bin" else 0.0)    # 모래 통은 이름표 위로
	set_pointer(Vector2(r.get_center().x, top), "여기!" if target != "bin" else "눌러서 팔기!")
	_pointer_target = target


func _move_pointer() -> void:
	if get_tree().paused:      # 일시정지 메뉴 위로 화살표가 비치지 않게
		pointer.visible = false
		if side_arrow:
			side_arrow.visible = false
		return
	if side_arrow and side_arrow.visible:
		side_arrow.position = _side_pos + Vector2(-8.0 * absf(sin(Time.get_ticks_msec() * 0.006)), 0)
	if not pointer.visible:
		return
	pointer.reset_size()
	var sz := pointer.get_combined_minimum_size()
	var bob := 8.0 * absf(sin(Time.get_ticks_msec() * 0.006))
	pointer.position = _pointer_pos - Vector2(sz.x * 0.5, sz.y + 4.0 + bob)


var edge_hint := Label.new()

## 화면 밖 목표(제단) 방향 표시
func set_edge_hint(pos: Vector2, text: String) -> void:
	if edge_hint.get_parent() == null:
		_label(edge_hint, 16, Color(1.0, 0.86, 0.35))
		UISkin.pixel(edge_hint)
		edge_hint.add_theme_stylebox_override("normal", UISkin.strip())
		edge_hint.mouse_filter = Control.MOUSE_FILTER_STOP      # 누르면 처음 시점으로 (산을 놓쳤을 때만 뜨는 글이라 여기가 제일 찾기 쉬움 — 자동 작업 187)
		edge_hint.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		edge_hint.tooltip_text = "처음 시점으로  (Home)"
		edge_hint.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				home_view_requested.emit())
		add_child(edge_hint)
	edge_hint.text = text
	edge_hint.visible = text != "" and not window.visible and not tree_open() and not popup_open() and not dessert_open
	if edge_hint.visible:
		edge_hint.reset_size()
		# 할 일 카드·업그레이드 칸·모래 통·아래 바와 겹치면 화면 가운데 쪽으로 당김 (자동 작업 163)
		var step := (Vector2(640, 380) - pos).normalized() * 12.0
		var boxes := [guide_panel, tip_card, dock, bin_view, hotbar.get_parent()].filter(func(c): return c != null and is_instance_valid(c) and (c as Control).is_visible_in_tree())
		for k in 40:
			var r := Rect2(pos - edge_hint.size * 0.5, edge_hint.size).grow(6.0)
			if not boxes.any(func(c): return (c as Control).get_global_rect().intersects(r)):
				break
			pos += step
		edge_hint.position = pos - edge_hint.size * 0.5


# ── 새 기능 카드: 화면 가운데를 막는 팝업 대신 할 일 카드 아래에 작게 (플레이를 끊지 않음) ──
var tip_card: PanelContainer = null
var _tip_card_t := 0.0

func show_tip_card(title: String, body: String, btn_text: String, target: String) -> void:
	if tip_card and is_instance_valid(tip_card):
		tip_card.queue_free()
	tip_card = PanelContainer.new()
	tip_card.custom_minimum_size = Vector2(360, 0)
	tip_card.add_theme_stylebox_override("panel", UISkin.hud_panel(10))
	tip_card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(tip_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	tip_card.add_child(v)
	var th := HBoxContainer.new()
	v.add_child(th)
	var tl := _label(Label.new(), 15, Color(1.0, 0.82, 0.45))
	tl.text = "★ 새 기능 · " + title
	UISkin.pixel(tl)
	UISkin.outline(tl, 4)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tl)
	var x := Button.new()
	x.text = "×"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(28, 24)
	x.tooltip_text = "닫기"
	x.pressed.connect(_close_tip_card)
	th.add_child(x)
	var bl := _label(Label.new(), 14, Color(1, 0.97, 0.88))
	bl.text = body
	UISkin.outline(bl, 4)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.custom_minimum_size = Vector2(340, 0)
	v.add_child(bl)
	var b := Button.new()
	b.text = btn_text
	b.custom_minimum_size = Vector2(340, 30)
	_style_button(b, 14, "gold")
	b.pressed.connect(_on_tip_card_btn.bind(target))
	v.add_child(b)
	_tip_card_t = 25.0
	tip_card.modulate.a = 0.0
	tip_card.create_tween().tween_property(tip_card, "modulate:a", 1.0, 0.2)
	_place_tip_card()


func _on_tip_card_btn(target: String) -> void:
	_close_tip_card()
	if target != "none":
		_on_hotbar(target)


func _close_tip_card() -> void:
	if tip_card and is_instance_valid(tip_card):
		tip_card.queue_free()
	tip_card = null


func _place_tip_card() -> void:
	if tip_card == null or not is_instance_valid(tip_card):
		return
	var y := 62.0
	if guide_panel.visible:
		y = guide_panel.position.y + guide_panel.size.y + 8.0
	tip_card.position = Vector2(14, y)
	tip_card.visible = not window.visible and not tree_open() and not popup_open() and not dessert_open


func _tick_tip_card(delta: float) -> void:
	if tip_card == null or not is_instance_valid(tip_card):
		return
	_place_tip_card()
	if tip_card.visible:
		_tip_card_t -= delta
		if _tip_card_t <= 0.0:
			_close_tip_card()


func _build_guide() -> void:
	guide_panel.position = Vector2(14, 62)
	guide_panel.custom_minimum_size = Vector2(360, 0)
	guide_panel.add_theme_stylebox_override("panel", UISkin.area_box("guide", 10))   # 할 일 = 초록
	guide_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(guide_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_panel.add_child(v)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 6)
	v.add_child(th)
	guide_face = UISkin.icon_rect("miu", 38)      # 부탁하는 미우 얼굴 (12/23)
	guide_face.visible = false
	th.add_child(guide_face)
	guide_icon = UISkin.icon_rect("miu", 34)      # 고양이 미우가 알려 주는 느낌 (단계마다 할 일 그림으로 바뀜)
	th.add_child(guide_icon)
	guide_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label(guide_title, 14, UISkin.area_title("guide"))
	UISkin.pixel(guide_title)
	UISkin.outline(guide_title, 4)
	th.add_child(guide_title)
	_label(guide_text, 17, Color(1, 0.97, 0.88))
	UISkin.outline(guide_text, 5)
	guide_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_text.custom_minimum_size = Vector2(340, 0)
	v.add_child(guide_text)
	guide_bar.custom_minimum_size = Vector2(340, 10)
	guide_bar.max_value = 1.0
	guide_bar.show_percentage = false
	UISkin.bar(guide_bar, Color(0.55, 0.9, 0.45))
	v.add_child(guide_bar)
	guide_sugg_box.add_theme_constant_override("separation", 4)
	v.add_child(guide_sugg_box)
	for i in 3:
		var sb := Button.new()
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sb.custom_minimum_size = Vector2(340, 28)
		_style_button(sb, 14, "gold")
		sb.mouse_filter = Control.MOUSE_FILTER_STOP
		sb.pressed.connect(func(): _on_suggestion(i))
		guide_sugg_box.add_child(sb)
		guide_sugg_btns.append(sb)
	_label(guide_sub, 14, Color(1, 0.92, 0.78, 0.9))
	UISkin.outline(guide_sub, 4)
	guide_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_sub.custom_minimum_size = Vector2(340, 0)
	v.add_child(guide_sub)


## main.gd가 0.25초마다 부름. title = "할 일 2/6" 같은 머리글, prog < 0 이면 막대 숨김
func set_guide(title: String, text: String, prog: float, target: String, tutorial: bool, icon := "miu") -> void:
	guide_title.text = title
	if guide_icon and String(guide_icon.get_meta("icon", "miu")) != icon:
		guide_icon.set_meta("icon", icon)
		guide_icon.texture = UISkin.icon(icon)
	if guide_face:
		guide_face.visible = title.contains("미우") and icon != "miu"
	guide_text.text = text
	guide_bar.visible = prog >= 0.0
	guide_bar.value = clampf(prog, 0.0, 1.0)
	if target.begins_with("dock:") and target != guide_target and dock_folded and dock_fold_btn != null:
		dock_fold_btn.pressed.emit()   # 할 일이 상점을 가리키는데 접혀 있으면 펴 줌 (12/17 — 접힌 채로 '오른쪽에서 사기'만 떠 있었음)
	guide_target = target
	guide_tutorial = tutorial
	guide_panel.visible = text != "" and not tree_open() and not popup_open() and not window.visible and not dessert_open


## 할 일 카드 아래 "추천" 버튼 (누르면 바로 그 창으로) — 업그레이드는 오른쪽 상점이 맡음
var _suggs: Array = []

func _suggestions() -> Array:
	var G := GameState
	var out: Array = []
	# 미우의 부탁이 가리키는 곳이 있으면 그게 추천 1순위 (12/17 — '용광로 짓기' 부탁인데 추천은 '주문 납품하기'라 헷갈림)
	if G.resting:      # 무한 모드에서 쉬는 중: 새 이벤트가 있으면 같이
		out.append(["다음 모래산 부르기", "next_mountain"])
		if G.new_event_count("네페르") + G.new_event_count("세크메트") > 0:
			out.append(["히로인 새 이벤트", "dessert"])
		return out
	const QUEST_GO := {"build": "건설 열기", "skill": "스킬트리 열기", "dessert": "디저트 열기", "merchant": "상점 열기", "kiln": "용광로 열기"}
	if QUEST_GO.has(guide_target):
		if G.unclaimed_count() > 0:
			out.append(["업적 보상 받기 (%d)" % G.unclaimed_count(), "claim_ach"])
		out.insert(0, [String(QUEST_GO[guide_target]), guide_target])
		return out.slice(0, 1)
	if guide_target.begins_with("dock:"):
		return []    # 상점 줄이 반짝이니 따로 추천하지 않음
	# 선물을 굽고 나면 어디에 쓰는지 아무 말이 없었음 → 처음엔 맨 먼저, 줘 본 뒤엔 다른 할 일이 없을 때 (자동 작업 174)
	var gift := ["구운 선물 주러 가기 (%d)" % G.gift_count(), "dessert"]
	var can_give: bool = G.dessert_unlocked() and G.gift_count() > 0 and G.hearts_left()
	if can_give and G.stat("gifts") < 1.0:
		out.append(gift)
	for i in G.orders.size():
		if G.can_fill_order(i):
			out.append(["주문 납품하기", "merchant"])
			break
	for t in G.BUILD_ORDER:
		if G.can_build(t):
			out.append(["%s 짓기" % String(G.BUILDINGS[t]["name"]), "build"])
			break
	var ev := G.new_event_count("레일라")
	if ev > 0:
		out.append(["레일라 새 이야기", "merchant"])
	if G.dessert_unlocked() and G.new_event_count("네페르") + G.new_event_count("세크메트") > 0:
		out.append(["히로인 새 이벤트", "dessert"])
	if G.unclaimed_count() > 0:
		out.append(["업적 보상 받기 (%d)" % G.unclaimed_count(), "claim_ach"])
	if G.has_building("research") and G.any_skill_buyable():
		out.append(["스킬 배우기 (%d)" % G.skill_points, "skill"])
	if G.sacks >= 20 and not G.auto_sell:
		out.append(["포대 %d개 팔기" % G.sacks, "sell_sacks"])
	if can_give:
		out.append(gift)
	return out.slice(0, 1)     # 추천은 하나만 (버튼이 여러 개면 뭘 해야 할지 오히려 헷갈림)


func _refresh_suggestions() -> void:
	_suggs = [] if guide_tutorial else _suggestions()
	for i in guide_sugg_btns.size():
		var b: Button = guide_sugg_btns[i]
		b.visible = i < _suggs.size()
		if b.visible:
			# 부탁과 상관없는 추천은 그렇게 보이게 — 바로 밑에 있어 부탁을 하는 방법처럼 읽혔음 (자동 작업 52)
			var side: bool = not GameState.resting and not guide_target in ["build", "skill", "dessert", "merchant", "kiln"]
			b.text = ("틈나면:  " if side else "▶ ") + String(_suggs[i][0])


func _on_suggestion(i: int) -> void:
	if i < _suggs.size():
		var t := String(_suggs[i][1])
		if t == "claim_ach":
			_claim_all()      # 업적 창을 열고 받고 닫을 필요 없이 바로 받기
		elif t == "next_mountain":
			next_mountain_requested.emit()
		elif t == "kiln":
			open_window("pad", GameState.first_pad("kiln"))
		elif t == "sell_sacks":
			GameState.sell_sacks(GameState.sacks)     # 상인 창을 열 필요 없이 바로 팔기
		else:
			_on_hotbar(t)


func _pulse_guide_target(delta: float) -> void:
	_guide_t += delta
	var glow := 1.0 + 0.35 * (0.5 + 0.5 * sin(_guide_t * 6.0)) if GameState.settings.get("shake", true) else 1.2      # 흔들림·깜빡임을 끄면 켜진 채로
	for id in hot_btns:
		var b: Button = hot_btns[id]
		b.modulate = Color(glow, glow, glow * 0.8) if id == guide_target else Color.WHITE
	bin_view.modulate = Color(glow, glow, glow * 0.8) if guide_target == "bin" else Color.WHITE
	if tree_root.visible:      # '필살기 배우기'인데 배울 수 있는 단추 네 개가 똑같아서, 다른 것에 포인트를 쓰기 쉬웠음 (자동 작업 205)
		for id in tree_nodes:
			var tb: Button = tree_nodes[id]["btn"]
			var want: bool = id == guide_skill and not tb.disabled
			tb.modulate = Color(glow, glow, glow * 0.8) if want else Color.WHITE
			if want and not tb.is_hovered():      # 밝기만으로는 금색 단추라 티가 안 나서 크기도 살짝
				tb.pivot_offset = tb.size * 0.5
				tb.scale = Vector2.ONE * (1.0 + 0.2 * (glow - 1.0))
				tb.set_meta("glow", true)
			elif not want and tb.has_meta("glow"):
				tb.remove_meta("glow")
				tb.scale = Vector2.ONE


const RHYTHM_COLORS := [Color(0.85, 0.8, 0.7), Color(0.6, 0.9, 1.0), Color(0.75, 1.0, 0.5), Color(1.0, 0.6, 0.3)]

func _update_rhythm() -> void:
	ult_panel.visible = GameState.equipped_ult != "" and not dessert_open and not tree_open()
	var tier := GameState.rhythm_tier()
	var frenzy := GameState.frenzy_left > 0.0
	var bt := GameState.blessing_text()
	_update_bless_pill()
	bt = ""     # 축복은 위쪽 줄 작은 칸에 (아래 가운데는 넓은 상인 창과 겹쳤음 — 12/14)
	rhythm_box.visible = (GameState.rhythm > 0.01 or frenzy or bt != "") and not dessert_open \
			and not (pointer.visible and _pointer_target != "bin") and not ach_root.visible and not tree_open() and not popup_open() \
			and not (window.visible and window_kind == "merchant")    # 단축바 화살표·넓은 상인 창 아래 버튼과 겹치지 않게 (12/18)
	rhythm_bar.value = GameState.rhythm
	# 단축바 바로 오른쪽 (예전 자리는 건설 부지·건물 위라 글자가 겹쳤음 — 12/23)
	var hp := hotbar.get_parent() as Control
	rhythm_box.position = Vector2(hp.get_global_rect().end.x + 16.0 if hp.visible else 550.0, 650.0)      # 아직 단추가 없으면 가운데
	var t := "연속 ×%s" % str(GameState.RHYTHM_MULTS[tier])   # 짧게 (12/14 UI 줄이기)
	if tier >= GameState.RHYTHM_MULTS.size() - 1:
		t += "!"
	if suck_lock:
		t += "  · 자동"
	if frenzy:
		t += "  광풍 ×3 %d초" % int(ceilf(GameState.frenzy_left))
	if bt != "":
		t += "   ★ " + bt
	rhythm_label.text = "" if t == "연속 ×1" else t     # ×1은 아무 효과가 없는데 늘 떠서 건설 자리를 가렸음 (12/23)
	var col: Color = RHYTHM_COLORS[tier]
	rhythm_label.add_theme_color_override("font_color", col)
	(rhythm_bar.get_theme_stylebox("fill") as StyleBoxTexture).modulate_color = col


## 12/18 도파민: 큰 보상(부탁 완료·다녀오셨어요·스테이지 클리어)은 동전이 화면에서 돈 칸으로 날아 들어감
func coin_fly(from: Vector2, count: int = 10) -> void:
	var to := money_label.get_global_rect().get_center()
	var tex := UISkin.icon("coin")
	for k in count:
		var c := TextureRect.new()
		c.texture = tex
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.size = Vector2(26, 26)
		c.pivot_offset = Vector2(13, 13)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.position = from - Vector2(13, 13)
		c.z_index = 100
		add_child(c)
		var spread := Vector2(randf_range(-70, 70), randf_range(-60, 30))
		var tw := c.create_tween()
		tw.tween_interval(0.035 * k)
		tw.tween_property(c, "position", from + spread - Vector2(13, 13), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position", to - Vector2(13, 13), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(c, "scale", Vector2.ONE * 0.6, 0.45)
		tw.tween_callback(func():
			_money_pop = 1.0
			if k % 3 == 0:
				Sfx.play("coins", randf_range(1.0, 1.3), -14.0))
		tw.tween_callback(c.queue_free)


## 돈은 바로 바뀌지 않고 굴러 올라감. 늘어날 때 살짝 커졌다 돌아옴
func _update_money_counter(delta: float) -> void:
	var target := maxf(0.0, GameState.money - _money_hold)
	if target > _shown_money + 0.5:
		_money_pop = 1.0
	if absf(target - _shown_money) < 0.5 or target < _shown_money:
		_shown_money = target
	else:
		_shown_money = lerpf(_shown_money, target, clampf(delta * 6.0, 0.0, 1.0))
	money_label.text = GameState.fmt(floorf(_shown_money))   # 돈 칸은 소수점 없이 ("4.1" 같은 표시 방지)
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
	box.add_theme_stylebox_override("panel", UISkin.window("light", 28))
	center.add_child(box)
	_popup_box = box
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	_label(popup_title, 30, Color(0.75, 0.35, 0.1))
	popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(popup_title)
	_popup_img = TextureRect.new()
	_popup_img.custom_minimum_size = Vector2(608, 416)
	_popup_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_popup_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_popup_img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_popup_img.visible = false
	v.add_child(_popup_img)
	# 도움말용 그림 줄: 모래산 → 모래 통 → 포대 → 상인 → 업그레이드
	_popup_loop = HBoxContainer.new()
	_popup_loop.alignment = BoxContainer.ALIGNMENT_CENTER
	_popup_loop.add_theme_constant_override("separation", 6)
	for i in LOOP_STEPS.size():
		var e: Array = LOOP_STEPS[i]
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		var ic := UISkin.icon_rect(e[0], 48)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(ic)
		var cl := _label(Label.new(), 15, Color(0.35, 0.18, 0.06))
		cl.text = e[1]
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(cl)
		_popup_loop.add_child(cv)
		if i < LOOP_STEPS.size() - 1:
			var ar := _label(Label.new(), 26, Color(0.75, 0.45, 0.15))
			ar.text = "→"
			ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_popup_loop.add_child(ar)
	_popup_loop.visible = false
	v.add_child(_popup_loop)
	_label(popup_body, 18, Color(0.2, 0.12, 0.08))
	popup_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(popup_body)
	popup_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	popup_buttons.add_theme_constant_override("separation", 12)
	v.add_child(popup_buttons)


## 12/18 도파민: 돌아왔을 때 '다녀오셨어요!'를 글 한 줄 대신 그림 + 돈이 차오르는 숫자로
func show_welcome(secs: float, money: float, cb: Callable) -> void:
	_money_hold = money
	_shown_money = maxf(0.0, GameState.money - money)
	show_popup("다녀오셨어요!", "", [["받기", func():
		if _body_tw and _body_tw.is_valid():
			_body_tw.kill()
		coin_fly(get_viewport().get_visible_rect().size * 0.5, 14)
		get_tree().create_timer(0.65).timeout.connect(func(): _money_hold = 0.0)   # 동전이 돈 칸에 닿을 무렵 굴러 올라감
		cb.call()]])
	var path := "res://assets/ui/welcome.png"
	if ResourceLoader.exists(path):
		_popup_img.texture = load(path)
		_popup_img.custom_minimum_size = Vector2(608, 416)
		_popup_img.visible = true
	_popup_box.custom_minimum_size = Vector2(660, 0)
	var head := "고양이들이 %s 동안 일했어요\n" % GameState.fmt_time(secs)
	popup_body.add_theme_font_size_override("font_size", 22)
	var tw := popup_body.create_tween()
	_body_tw = tw
	tw.tween_method(func(x: float): popup_body.text = head + "돈 +" + GameState.fmt(x), 0.0, money, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): Sfx.play("cash", 1.0, -4.0))
	_popup_box.reset_size()


## 그림 한 장 + 글 + 버튼 하나짜리 창 (회차 규칙 등, 12/18)
func show_picture_popup(title: String, img_path: String, body: String, button: String, cb: Callable) -> void:
	show_popup(title, body, [[button, cb]])
	if ResourceLoader.exists(img_path):
		_popup_img.texture = Comics.fit(img_path, 16.0 / 9.0)
		_popup_img.custom_minimum_size = Vector2(608, 342)
		_popup_img.visible = true
	_popup_box.custom_minimum_size = Vector2(660, 0)
	popup_body.add_theme_font_size_override("font_size", 20)
	_popup_box.reset_size()


## buttons = [["버튼 글자", Callable], ...]
## 도움말 한 장: 핵심 순환, 화면 구역, 조작
func show_help() -> void:
	var t := "목표: 산 한가운데 밑바닥의 제단 찾기 (산 4개, 마지막은 피라미드).  위 그림 순서대로 돌아가요.\n\n"
	t += "왼쪽 위 = 할 일     오른쪽 = 업그레이드     아래 = 상점 · 건설 · 스킬 · 업적 · 디저트\n왼쪽 아래 모래 통 = 누르면 판매 기계 (돈으로 / 포대로)     포대 = 건설·선물·주문 재료\n위쪽 포대 숫자 = 누르면 바로 팔기     새 도구·설계도 = 상점에서\n\n"
	t += "용광로 = 포대로 선물 굽기 (건물을 누르면 열림)     디저트 = 히로인과 대화하고 선물 주기 → ♥가 오르면 새 이야기\n고양이 = 누르면 쓰다듬기, ♥가 오르면 잔재주와 이야기     본 이야기는 갤러리에서 다시 보기\n\n"
	t += "마우스 누르고 있기 = 파기·흡입  (Space = 손 떼도 계속)     WASD = 카메라     휠 = 확대     오른쪽 드래그 = 회전\nZ = 청소기 · X = 삽 · C = 드릴 (얻은 뒤)     R = 필살기     U = 맨 위 업그레이드 사기\nK = 스킬트리 · J = 업적 · Q = 디저트(얻은 뒤)     V = 도구 따라가기     Home = 처음 시점     ESC = 메뉴"
	show_popup("도움말", t, [["닫기", func(): pass]])
	_popup_box.custom_minimum_size = Vector2(860, 0)      # 도움말은 넓게, 왼쪽 정렬
	_popup_loop.visible = true
	popup_body.custom_minimum_size = Vector2(800, 0)
	popup_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	popup_body.add_theme_font_size_override("font_size", 16)
	_popup_box.reset_size()


var _body_tw: Tween     # '다녀오셨어요' 숫자 차오르기 — 다음 창이 뜨면 멈춤 (12/21: 받기를 바로 누르면 남은 tween이 클리어 창 글을 덮어씀)

func show_popup(title: String, body: String, buttons: Array) -> void:
	if _body_tw and _body_tw.is_valid():
		_body_tw.kill()
	_body_tw = null
	tree_root.visible = false
	ach_root.visible = false
	close_window()
	popup_title.text = title
	popup_body.text = body
	_popup_box.custom_minimum_size = Vector2(440, 0)
	_popup_loop.visible = false
	_popup_img.visible = false
	popup_body.custom_minimum_size = Vector2(0, 0)
	popup_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_body.add_theme_font_size_override("font_size", 18)
	for c in popup_buttons.get_children():
		popup_buttons.remove_child(c)      # 바로 빼야 함 — 타이머에서 부르면 옛 단추가 한 장면 동안 같이 보이고 눌리기도 했음 ('계속'이 두 개 — 자동 작업 182)
		c.queue_free()
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(160, 48)
		_style_button(btn, 18, "red" if String(b[0]) in ["초기화", "삭제"] else ("gold" if String(b[0]) in ["취소", "닫기"] else "green"))
		btn.pressed.connect(_on_popup_button.bind(b[1]))
		popup_buttons.add_child(btn)
	popup_root.visible = true
	_popup_guard = GameState.click_guard()


var _popup_guard := -1

func _on_popup_button(cb: Callable) -> void:
	if GameState.click_ignored(_popup_guard):      # 산을 연타하던 손이 가운데 뜬 클리어 창을 보이자마자 넘겼음 (자동 작업 177)
		return
	_popup_guard = -1
	hide_popup()
	cb.call()


func hide_popup() -> void:
	popup_root.visible = false
	_restore_hud_cards()


func popup_open() -> bool:
	return popup_root.visible
