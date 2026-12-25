extends CanvasLayer
## 디버그 모드 (?debug): 스테이지 바로 이동, 디저트(네페르·세크메트) 바로 열기, 호감도·이벤트 해금
## 본 세이브와 따로 저장됨 (user://debug_*). 왼쪽 아래 '디버그' 버튼 또는 F1로 열고 닫기.

var main: Node = null
var panel: PanelContainer
var toggle_btn: Button
var info: Label


func _ready() -> void:
	layer = 25      # 디저트(15)·HUD(5) 위, 만화(20) 위, 메뉴(30) 아래
	process_mode = Node.PROCESS_MODE_ALWAYS
	toggle_btn = Button.new()
	toggle_btn.text = "디버그 (F1)"
	toggle_btn.add_to_group("debug_ui")
	UISkin.button(toggle_btn, "pink", 13)
	toggle_btn.position = Vector2(690, 8)     # 위쪽 가운데 (왼쪽 위 HUD·디저트 탭과 안 겹치게)
	toggle_btn.pressed.connect(_toggle)
	add_child(toggle_btn)

	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UISkin.window("", 16.0))
	panel.position = Vector2(600, 52)
	panel.visible = false
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	v.add_child(_title("스테이지 바로 가기"))
	var hs := HBoxContainer.new()
	hs.add_theme_constant_override("separation", 6)
	v.add_child(hs)
	for s in range(1, GameState.MAX_STAGE + 1):
		hs.add_child(_btn("%d" % s, _go_stage.bind(s), "gold", 56))

	v.add_child(_title("히로인"))
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 6)
	v.add_child(hh)
	hh.add_child(_btn("네페르 보기", _open_dessert.bind("nefer"), "pink", 120))
	hh.add_child(_btn("세크메트 보기", _open_dessert.bind("sekhmet"), "pink", 120))
	var ha := HBoxContainer.new()
	ha.add_theme_constant_override("separation", 6)
	v.add_child(ha)
	ha.add_child(_btn("네페르 호감 +1", _aff_up.bind("nefer"), "gold", 120))
	ha.add_child(_btn("세크메트 호감 +1", _aff_up.bind("sekhmet"), "gold", 120))
	v.add_child(_btn("이벤트·옷 전부 열기", _unlock_all, "green", 246))

	v.add_child(_title("자원"))
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 6)
	v.add_child(hr)
	hr.add_child(_btn("돈 +100만", func(): GameState.add_money(1e6), "gold", 120))
	hr.add_child(_btn("스킬 +10", func(): GameState.give_skill_points(10), "gold", 120))
	var hx := HBoxContainer.new()
	hx.add_theme_constant_override("separation", 6)
	v.add_child(hx)
	hx.add_child(_btn("보물상자 열기", _debug_chest, "gold", 120))
	hx.add_child(_btn("도구 전부", _unlock_tools, "gold", 120))
	hx.add_child(_btn("진주 +30", func(): GameState.pearls += 30; GameState.pearls_changed.emit(), "gold", 120))

	v.add_child(_title("테스트 속도 (디버그에서만)"))
	var hsp := HBoxContainer.new()
	hsp.add_theme_constant_override("separation", 6)
	v.add_child(hsp)
	for sp in [1, 3, 10]:
		hsp.add_child(_btn("속도 ×%d" % sp, _set_speed.bind(float(sp)), "gold", 78))
	var hin := HBoxContainer.new()
	hin.add_theme_constant_override("separation", 6)
	v.add_child(hin)
	for m in [1, 10, 100]:
		hin.add_child(_btn("수입 ×%d" % m, _set_income.bind(float(m)), "gold", 78))

	info = Label.new()
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", Color(1, 0.93, 0.75))
	v.add_child(info)


func _title(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", UISkin.TEXT_GOLD)
	return l


func _btn(t: String, cb: Callable, kind: String, w: float) -> Button:
	var b := Button.new()
	b.text = t
	UISkin.button(b, kind, 14)
	b.custom_minimum_size = Vector2(w, 36)
	b.pressed.connect(cb)
	return b


func _set_speed(sp: float) -> void:
	GameState.base_time_scale = sp
	Engine.time_scale = sp


func _set_income(m: float) -> void:
	GameState.debug_income = m


func _toggle() -> void:
	panel.visible = not panel.visible


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F1:
		_toggle()
		get_viewport().set_input_as_handled()


func _process(_d: float) -> void:
	var on_title: bool = main != null and bool(main.get("_title"))
	toggle_btn.visible = not on_title and not get_tree().paused
	if on_title or get_tree().paused:
		panel.visible = false
	if panel.visible:
		info.text = "지금 %d스테이지 · 네페르 Lv.%d · 세크메트 Lv.%d\n속도 ×%s · 수입 ×%s" % [
			GameState.stage, GameState.affection_level, GameState.sek_affection_level,
			str(GameState.base_time_scale), str(GameState.debug_income)]


func _go_stage(s: int) -> void:
	panel.visible = false      # 이동한 화면을 가리지 않게
	if main and main.has_method("debug_go_stage"):
		main.debug_go_stage(s)


func _open_dessert(who: String) -> void:
	panel.visible = false
	if main and main.has_method("debug_open_dessert"):
		main.debug_open_dessert(who)


func _aff_up(who: String) -> void:
	var lv: int = GameState.sek_affection_level if who == "sekhmet" else GameState.affection_level
	if lv + 1 >= GameState.AFFECTION_LEVELS.size():
		return
	var cur: float = GameState.sek_affection if who == "sekhmet" else GameState.affection
	var need: float = float(GameState.AFFECTION_LEVELS[lv + 1]) - cur + 0.01
	GameState.add_affection(need / (1.0 + GameState.wardrobe_bonus(who)), who)
	_refresh_dessert()


func _unlock_all() -> void:
	for who in ["nefer", "sekhmet"]:
		for i in 8:
			var lv: int = GameState.sek_affection_level if who == "sekhmet" else GameState.affection_level
			if lv >= 4:
				break
			_aff_up(who)
	if GameState.stat("orders") < 40.0:
		GameState.set_stat("orders", 40.0)
	for cid in GameState.COSTUMES:
		if not GameState.owned_costumes.has(cid):
			GameState.owned_costumes.append(cid)
	GameState.save_game()
	_refresh_dessert()


func _unlock_tools() -> void:
	GameState.shovel_unlocked = true
	GameState.drill_unlocked = true
	for g in GameState.GOODS:
		if String(g["id"]).begins_with("bp_") and not GameState.goods.has(g["id"]):
			GameState.goods.append(g["id"])
	GameState.levels["vacuum"] = 1      # 청소기도 (12/15부터 2장에서 사는 물건)
	GameState.save_game()
	if main and main.get("hud"):
		main.hud.set_tool(main.tool)


func _debug_chest() -> void:
	panel.visible = false
	if main and main.has_method("_on_chest_opened"):
		main._on_chest_opened(Vector3(0, 2, 0), ["common", "common", "rare", "epic"].pick_random())


func _refresh_dessert() -> void:
	if main and main.get("dessert") and main.dessert.visible:
		main.dessert._refresh_events()
