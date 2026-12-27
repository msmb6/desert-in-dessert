extends CanvasLayer
## 디저트 모드 화면 (전용 씬): 캐릭터와 대화하고 선물을 주며 호감도를 올립니다.
## 이 화면에 있는 동안에도 사막(데저트)에서는 고양이들이 계속 일합니다.

signal closed
signal event_requested(id: String)

var root := Control.new()
var portrait := TextureRect.new()
var name_label := Label.new()
var level_label := Label.new()
var aff_bar := ProgressBar.new()
var aff_label := Label.new()
var status_label := Label.new()
var dialog_name := Label.new()
var dialog_text := Label.new()
var gift_panel := VBoxContainer.new()
var gift_hint := Label.new()
var gift_rows := {}
var event_btn: Button
var dress_btn: Button
var talk_btn: Button
var gift_btn: Button
var dress_panel := PanelContainer.new()   # 옷 고르기 메뉴 (누르면 뜨고, 옷 그림을 누르면 바뀜)
var dress_grid := GridContainer.new()
var event_panel := GridContainer.new()
var event_scroll := ScrollContainer.new()
var fade := ColorRect.new()
var bg := TextureRect.new()
const BG_SEK := "res://assets/dessert/tent.png"   # 세크메트: 카라반 천막
var who := "nefer"                 # 지금 보고 있는 히로인 (nefer / sekhmet)
var who_tabs := {}
var title_label := Label.new()
var face_icon: TextureRect
var _t := 0.0
var _tween: Tween


func _ready() -> void:
	layer = 15
	visible = false
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR      # 304px 그림을 네 배로 키우면 도트가 인물보다 굵어 어지러움 → 초점이 나간 배경처럼 부드럽게 (12/26)
	if ResourceLoader.exists(Heroine.BACKGROUND):
		bg.texture = load(Heroine.BACKGROUND)
	root.add_child(bg)
	# 배경을 살짝 어둡게 — 창·대사 상자가 묻히지 않게 (배경 그림이 밝고 복잡함)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.04, 0.02, 0.32)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	# 초상화: 배경까지 있는 일러스트(ComfyUI)라 금테 액자에 넣어 보여줌
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UISkin.window("pink", 12))
	frame.position = Vector2(760, 24)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	portrait.custom_minimum_size = Vector2(400, 585)
	portrait.pivot_offset = Vector2(200, 585)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 그림을 누르면 반응 (표정 + 짧은 대사, 호감도는 안 오름)
	portrait.mouse_filter = Control.MOUSE_FILTER_STOP
	portrait.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	portrait.gui_input.connect(_on_portrait_input)
	frame.add_child(portrait)
	_apply_costume()
	GameState.costume_changed.connect(_on_costume_changed)
	GameState.pearls_changed.connect(_refresh_events)

	# 왼쪽 패널: 이름, 호감도, 버튼
	var panel := PanelContainer.new()
	panel.position = Vector2(40, 20)
	panel.custom_minimum_size = Vector2(380, 0)
	panel.add_theme_stylebox_override("panel", UISkin.window("pink", 22))
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	# 히로인 고르기 (책갈피 탭)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 4)
	v.add_child(th)
	for e in [["nefer", "네페르"], ["sekhmet", "세크메트"]]:
		var tb := Button.new()
		tb.text = e[1]
		tb.icon = UISkin.icon(e[0])
		tb.expand_icon = false
		tb.add_theme_constant_override("icon_max_width", 26)
		tb.custom_minimum_size = Vector2(150, 42)
		tb.pressed.connect(_set_who.bind(e[0]))
		th.add_child(tb)
		who_tabs[e[0]] = tb
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 10)
	v.add_child(nh)
	nh.visible = false      # 이름은 위 탭에 이미 있음 (12/14 UI 줄이기)
	face_icon = UISkin.icon_rect("nefer", 48)
	nh.add_child(face_icon)
	_lab(name_label, 28, Color(0.6, 0.25, 0.35))
	name_label.text = Heroine.NAME
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nh.add_child(name_label)
	_lab(title_label, 14, Color(0.5, 0.4, 0.4))
	title_label.text = Heroine.TITLE
	title_label.visible = false
	v.add_child(title_label)
	v.add_child(_lab(level_label, 18, Color(0.85, 0.3, 0.45)))
	aff_bar.custom_minimum_size = Vector2(0, 16)
	aff_bar.max_value = 1.0
	aff_bar.show_percentage = false
	UISkin.bar(aff_bar, Color(0.95, 0.45, 0.6))
	v.add_child(aff_bar)
	v.add_child(_lab(aff_label, 14, Color(0.45, 0.33, 0.33)))
	talk_btn = _btn("대화하기", _on_talk_btn)
	v.add_child(talk_btn)
	gift_btn = _btn("선물하기", _toggle_gifts)
	v.add_child(gift_btn)
	gift_panel.visible = false
	gift_panel.add_theme_constant_override("separation", 6)
	v.add_child(gift_panel)
	for id in GameState.CRAFT_ORDER:
		if GameState.CRAFTS[id]["kind"] != "gift":
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		gift_panel.add_child(h)
		var gp := "res://assets/ui/craft/%s.png" % id
		if ResourceLoader.exists(gp):
			var gi := TextureRect.new()
			gi.texture = load(gp)
			gi.custom_minimum_size = Vector2(34, 34)
			gi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			gi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			gi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			h.add_child(gi)
		var l := _lab(Label.new(), 15, Color(0.35, 0.25, 0.25))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := _btn("주기", _on_gift.bind(id))
		b.custom_minimum_size = Vector2(70, 34)
		h.add_child(b)
		gift_rows[id] = {"label": l, "btn": b}
	var hint := _lab(gift_hint, 14, Color(0.5, 0.4, 0.4))
	hint.text = "선물은 용광로에서 포대로 구워요."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gift_panel.add_child(hint)
	event_btn = _btn("이벤트", _toggle_events)
	v.add_child(event_btn)
	event_panel.columns = 2
	event_panel.add_theme_constant_override("h_separation", 6)
	event_panel.add_theme_constant_override("v_separation", 6)
	event_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_scroll.visible = false
	event_scroll.custom_minimum_size = Vector2(0, 222)   # 목록이 길어도 아래 대화창을 덮지 않게
	event_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UISkin.scroll(event_scroll)
	event_scroll.add_child(event_panel)
	v.add_child(event_scroll)
	dress_btn = _btn("옷 갈아입기", _toggle_dress_menu)
	v.add_child(dress_btn)
	# '사막으로'는 패널에서 빼서 대화창 왼쪽에 크게 (12/14)
	_lab(status_label, 14, Color(0.42, 0.36, 0.32))
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(status_label)

	var back := _btn("◀  사막으로  (Q)", close)
	_back = back
	back.position = Vector2(40, 598)
	back.custom_minimum_size = Vector2(380, 78)      # 이벤트 목록 두 줄이 온전히 보이게 조금 아래로
	back.add_theme_font_size_override("font_size", 22)
	root.add_child(back)

	# 대화 상자
	var box := PanelContainer.new()
	box.position = Vector2(440, 560)          # 왼쪽 패널과 나란히 (패널이 길어져도 안 겹치게)
	box.custom_minimum_size = Vector2(800, 130)
	box.add_theme_stylebox_override("panel", UISkin.window("pink", 24))
	root.add_child(box)
	var dv := VBoxContainer.new()
	box.add_child(dv)
	_lab(dialog_name, 20, Color(0.75, 0.3, 0.45))
	dialog_name.text = Heroine.NAME
	dv.add_child(dialog_name)
	_lab(dialog_text, 21, Color(0.25, 0.15, 0.15))
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size = Vector2(752, 0)
	dv.add_child(dialog_text)

	# 모드 전환 연출 (모래 → 설탕처럼 하얗게 번쩍)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(1, 0.97, 0.94, 0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	_build_dress_menu()


func _toggle_events() -> void:
	event_scroll.visible = not event_scroll.visible
	gift_panel.visible = false
	dress_btn.visible = not event_scroll.visible      # 목록을 펼치면 '사막으로' 버튼에 반쯤 가렸음 (12/23)
	status_label.visible = not event_scroll.visible
	_refresh_events()


func _refresh_events() -> void:
	if event_btn:
		var n := GameState.new_event_count(H().NAME)
		event_btn.text = "이벤트" + ("  ★%d" % n if n > 0 else "")
	if not event_scroll.visible:
		return
	for c in event_panel.get_children():
		event_panel.remove_child(c)
		c.queue_free()
	var who_name: String = H().NAME
	# 이야기가 많아져서, 아직 안 본 새 이야기를 맨 앞에 (12/23)
	var mine: Array = GameState.EVENTS.filter(func(e): return e["who"] == who_name or e["who"] == "함께")
	var is_new := func(e) -> bool: return not GameState.events_seen.has(e["id"]) and GameState.event_unlocked(e)
	for e in mine.filter(is_new) + mine.filter(func(e): return not is_new.call(e)):
		var ok := GameState.event_unlocked(e)
		var seen := GameState.events_seen.has(e["id"])
		event_panel.add_child(_event_card(e, ok, seen))


## 이벤트 카드: 볼 수 있으면 그림, 잠긴 건 어두운 그림자 + 여는 조건 (12/23)
func _event_card(e: Dictionary, ok: bool, seen: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(156, 108)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not ok
	b.clip_contents = true
	b.tooltip_text = String(e["title"]) if ok else GameState.event_need_text(e)
	var edge := Color(0.95, 0.4, 0.6) if ok and not seen else (Color(0.85, 0.65, 0.7) if ok else Color(0.45, 0.38, 0.42))
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, _sb(Color(0.16, 0.11, 0.15), Color(1, 0.75, 0.85) if st == "hover" else edge, 3, 5, 0))
	var im := Comics.key_image(String(e["id"]))
	if ResourceLoader.exists(im):
		var pic := TextureRect.new()
		pic.texture = Comics.fit(im, 1.47)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.offset_left = 3
		pic.offset_top = 3
		pic.offset_right = -3
		pic.offset_bottom = -3
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not ok:
			pic.modulate = Color(0.13, 0.1, 0.14)
		b.add_child(pic)
	var l := _lab(Label.new(), 14, Color(1, 0.97, 0.95) if ok else Color(0.95, 0.8, 0.86))
	var nt := GameState.event_need_text(e)
	if e["who"] != "함께":      # '함께' 이야기는 누구 호감도인지 이름이 있어야 함 (83)
		nt = nt.replace("네페르 ", "").replace("세크메트 ", "")
	if ": 업적" in nt:      # 카드가 좁아 짧게 (전체 글은 마우스를 올리면)
		nt = nt.get_slice(": ", 1)
	elif nt.begins_with("상점의 '옷 가게'에서"):
		nt = "상점에서 옷 사기"
	l.text = ("★ " if ok and not seen else "") + (String(e["title"]) if ok else nt)
	UISkin.outline(l, 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -27
	l.offset_bottom = -3
	l.offset_left = 3
	l.offset_right = -3
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := StyleBoxFlat.new()      # 그림 위에서도 제목이 읽히게 어두운 띠
	strip.bg_color = Color(0.12, 0.06, 0.1, 0.78)
	l.add_theme_stylebox_override("normal", strip)
	b.add_child(l)
	b.pressed.connect(_on_event.bind(e["id"]))
	return b


func _on_event(id: String) -> void:
	event_requested.emit(id)


func _sb(bg: Color, border: Color, bw: int, radius: int, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


func _lab(l: Label, font_size: int, color: Color) -> Label:
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 42)
	UISkin.button(b, "pink", 16)
	b.custom_minimum_size = Vector2(0, 46)
	b.pressed.connect(cb)
	return b


## 지금 히로인의 데이터 (Heroine / HeroineSek 둘 다 같은 이름의 상수를 가짐)
func H():
	return HeroineSek if who == "sekhmet" else Heroine


func _set_who(id: String) -> void:
	who = id
	for k in who_tabs:
		UISkin.tab(who_tabs[k] as Button, k == who, 16)
		(who_tabs[k] as Button).add_theme_constant_override("icon_max_width", 26)
	name_label.text = H().NAME
	dialog_name.text = H().NAME
	title_label.text = H().TITLE
	face_icon.texture = UISkin.icon(who)
	var bgp: String = BG_SEK if who == "sekhmet" and ResourceLoader.exists(BG_SEK) else Heroine.BACKGROUND
	if ResourceLoader.exists(bgp):
		bg.texture = load(bgp)
	_apply_costume()
	_refresh_events()
	_refresh_dress_btn()
	_refresh_talk_btn()
	dress_panel.visible = false
	if visible:
		var gl: String = Comics.now(H().pick(H().GREETINGS, GameState.aff_level(who), "hi"))
		_say(gl)
		var gf := _guess_face(gl, "shy")
		if gf != "shy":
			_sek_face(gf)
		_flash_small()


func _flash_small() -> void:
	if not bool(GameState.settings.get("shake", true)):      # '화면 흔들림·깜빡임'을 끄면 번쩍이지 않음 (자동 작업 91)
		return
	fade.color.a = 0.5
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.3)


## 세크메트 표정 바꾸기 (shy 기본 / wink 대화 / spin 선물 / grin 레벨업)
var _face_t := 0.0   # 표정이 기본으로 돌아갈 때까지 남은 시간

func _sek_face(expr: String) -> void:
	if who == "nefer":
		# 네페르: 기본 복장이면 nefer/<표정>.png, 복장이면 <복장>_<표정>.png (있을 때만)
		if expr != "shy":
			var nc := GameState.costume_image("heroine")
			var np: String = (nc.trim_suffix(".png") + "_" + expr + ".png") if nc != "" else Heroine.IMG % expr
			if ResourceLoader.exists(np):
				portrait.texture = load(np)
				_face_t = 3.5
		return
	var sc := GameState.costume_image("sekhmet")
	if sc != "":
		# 복장 + 표정 그림 (머리가 기준 그림과 같아서 얼굴만 바꿔 끼운 것)
		var sp: String = sc.trim_suffix(".png") + "_" + expr + ".png"
		if expr != "shy" and ResourceLoader.exists(sp):
			portrait.texture = load(sp)
			_face_t = 4.0
		elif expr == "shy":
			portrait.texture = load(sc)
		return
	if expr != "shy":
		_face_t = 4.0
	var path: String = HeroineSek.IMG % expr
	if ResourceLoader.exists(path):
		portrait.texture = load(path)
		portrait.modulate = Color(1, 1, 1)


## 복장: 복장 그림이 있으면 그 그림, 없으면 기본 그림에 색만 입힘
func _apply_costume() -> void:
	if who == "sekhmet":
		var simg := GameState.costume_image("sekhmet")
		if simg != "":
			portrait.texture = load(simg)
			portrait.modulate = Color(1, 1, 1)
		else:
			_sek_face("shy")
		return
	var img := GameState.costume_image("heroine")
	if img != "":
		portrait.texture = load(img)
		portrait.modulate = Color(1, 1, 1)
	else:
		if ResourceLoader.exists(Heroine.IMAGE):
			portrait.texture = load(Heroine.IMAGE)
		portrait.modulate = GameState.costume_tint("heroine")


func _on_costume_changed(target: String) -> void:
	_refresh_dress_btn()
	if (target == "heroine" and who == "nefer") or (target == "sekhmet" and who == "sekhmet"):
		_apply_costume()
		var outfit: String = GameState.equipped.get(target, "")
		var lines: Dictionary = H().COSTUME_LINES
		if visible and lines.has(outfit):
			_say(lines[outfit])
		elif visible:      # 기본 옷엔 전용 대사가 없어 앞서 입은 옷 얘기가 남아 있던 것 → 평소 인사 (자동 작업 76)
			_say(Comics.now(H().pick(H().GREETINGS, GameState.aff_level(who), "hi")))


func open(want := "") -> void:
	visible = true
	# 건물을 지은 히로인만 (12/15: 네페르 = 제사장의 집, 세크메트 = 사자 제단)
	for k in who_tabs:
		(who_tabs[k] as Control).visible = GameState.heroine_unlocked(k)
	if want != "" and GameState.heroine_unlocked(want):
		who = want
	if not GameState.heroine_unlocked(who):
		who = "sekhmet" if who == "nefer" else "nefer"
	_refresh_events()
	gift_panel.visible = false
	_set_who(who)
	var outfit: String = GameState.equipped.get("heroine" if who == "nefer" else "sekhmet", "")
	var clines: Dictionary = H().COSTUME_LINES
	if clines.has(outfit) and randf() < 0.6:
		_say(clines[outfit])
	_flash()


var _back: Button = null

## 여기 있는 동안 산이 끝났음을 돌아가는 단추에 알림
func set_altar_ready(on: bool) -> void:
	_back.text = "◀  제단이 깨어나요!  (Q)" if on else "◀  사막으로  (Q)"


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _flash() -> void:
	if not bool(GameState.settings.get("shake", true)):      # '화면 흔들림·깜빡임'을 끄면 번쩍이지 않음 (자동 작업 91)
		return
	fade.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.6)


var _blip_t := 0.0

## 지금 히로인의 가진 옷을 차례로 입히기 (옷장까지 안 가도 되게)
func _costume_target() -> String:
	return "heroine" if who == "nefer" else "sekhmet"


func _owned_for(target: String) -> Array:
	var out: Array = []
	for id in GameState.COSTUME_ORDER:
		if GameState.COSTUMES[id]["target"] == target and GameState.owned_costumes.has(id):
			out.append(id)
	return out


func _cycle_costume() -> void:
	var t := _costume_target()
	var owned := _owned_for(t)
	if owned.size() <= 1:
		_say("아직 다른 옷이 없어요. 업적을 달성하고 상점의 '옷 가게'에서 사 주세요!" if who == "nefer" else "갈아입을 옷이 없잖아~ 업적 깨고 상점 '옷 가게'에서 사 줘!")
		return
	var cur: String = GameState.equipped.get(t, "")
	var nxt: String = owned[(owned.find(cur) + 1) % owned.size()]
	GameState.wear_costume(nxt)
	Sfx.play("pop", 1.2, -4.0)


func _build_dress_menu() -> void:
	dress_panel.add_theme_stylebox_override("panel", UISkin.window("pink", 16))
	dress_panel.position = Vector2(440, 150)
	dress_panel.visible = false
	root.add_child(dress_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	dress_panel.add_child(v)
	var t := _lab(Label.new(), 18, Color(0.75, 0.3, 0.45))
	t.text = "옷 고르기"
	v.add_child(t)
	dress_grid.columns = 3
	dress_grid.add_theme_constant_override("h_separation", 8)
	dress_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(dress_grid)


func _toggle_dress_menu() -> void:
	if dress_panel.visible:
		dress_panel.visible = false
		return
	var t := _costume_target()
	var owned := _owned_for(t)
	if owned.size() <= 1:
		_say("아직 다른 옷이 없어요. 업적을 달성하고 상점의 '옷 가게'에서 사 주세요!" if who == "nefer" else "갈아입을 옷이 없잖아~ 업적 깨고 상점 '옷 가게'에서 사 줘!")
		return
	for c in dress_grid.get_children():
		dress_grid.remove_child(c)
		c.queue_free()
	var cur: String = GameState.equipped.get(t, "")
	var fmt_path: String = "res://assets/character/outfits/%s.png" if t == "heroine" else "res://assets/character/sekhmet/outfits/%s.png"
	for id in owned:
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 120)
		b.tooltip_text = String(GameState.COSTUMES[id]["name"])
		b.text = ""
		var path := fmt_path % id
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path)
		elif t == "heroine" and ResourceLoader.exists(Heroine.IMAGE):
			tex = load(Heroine.IMAGE)
		if tex:
			# 옷 그림의 윗몸 쪽만 잘라서 아이콘으로
			var at := AtlasTexture.new()
			at.atlas = tex
			var sz := tex.get_size()
			at.region = Rect2(sz.x * 0.12, sz.y * 0.1, sz.x * 0.76, sz.y * 0.6)
			var tr := TextureRect.new()
			tr.texture = at
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.offset_left = 5
			tr.offset_top = 5
			tr.offset_right = -5
			tr.offset_bottom = -5
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tr)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 0.93, 0.95)
		sb.border_color = Color(0.95, 0.4, 0.6) if id == cur else Color(0.8, 0.65, 0.65)
		sb.set_border_width_all(4 if id == cur else 2)
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override("normal", sb)
		var sh := sb.duplicate() as StyleBoxFlat
		sh.border_color = Color(1, 0.55, 0.7)
		b.add_theme_stylebox_override("hover", sh)
		b.add_theme_stylebox_override("pressed", sh)
		b.pressed.connect(func():
			GameState.wear_costume(id)
			Sfx.play("pop", 1.2, -4.0)
			dress_panel.visible = false)
		dress_grid.add_child(b)
	dress_panel.visible = true


func _refresh_dress_btn() -> void:
	if dress_btn == null:
		return
	var t := _costume_target()
	var owned := _owned_for(t)
	var cur: String = GameState.equipped.get(t, "")
	dress_btn.text = "옷 갈아입기  %d/%d" % [owned.find(cur) + 1, owned.size()]
	dress_btn.tooltip_text = GameState.COSTUMES[cur]["name"] if GameState.COSTUMES.has(cur) else ""
var _poke_n := 0
var _poke_cd := 0.0

func _on_portrait_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if _poke_cd > 0.0:
		return
	_poke_cd = 0.6
	var lines: Array = H().POKE_LINES
	# 여러 번 연달아 누르면 점점 부끄러워함
	_poke_n += 1
	var idx := mini(_poke_n / 3, lines.size() - 1)
	var line: String = GameState.fresh_pick(lines[idx], "%s_poke%d" % [who, idx], 3)
	_say(line)
	_sek_face(["wink", "grin", "shy"][mini(idx, 2)])
	_hop()
	Sfx.play("pop", randf_range(1.0, 1.2), -6.0)


## 대사 내용으로 표정 고르기 (얼굴만 바꾼 표정 그림: shy / wink / spin(웃음) / grin)
func _guess_face(line: String, fallback: String) -> String:
	for k in ["부끄", "쑥스", "…", "보지 마", "비밀", "몰라"]:
		if line.contains(k):
			return "shy"
	for k in ["하하", "아하하", "후훗", "최고", "좋아!", "신난"]:
		if line.contains(k):
			return "spin"
	for k in ["~", "어때", "알지?", "놀리"]:
		if line.contains(k):
			return "wink"
	if line.contains("!"):
		return "grin"
	return fallback


func _say(text: String) -> void:
	dialog_text.text = text
	dialog_text.visible_ratio = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(dialog_text, "visible_ratio", 1.0, clampf(text.length() * 0.03, 0.3, 2.0))


## 누르면 휴대폰 진동처럼 좌우로 부르르 (예전엔 아래로 내려갔다 올라옴)
var _shake_tw: Tween
var _shake_x := -1.0
func _hop() -> void:
	if not bool(GameState.settings.get("shake", true)):      # 그림 흔들림도 (자동 작업 91)
		return
	if _shake_x < 0.0:
		_shake_x = portrait.position.x
	if _shake_tw:
		_shake_tw.kill()
	portrait.position.x = _shake_x
	_shake_tw = create_tween()
	for k in 6:
		var amp := 7.0 * (1.0 - k / 6.0)
		_shake_tw.tween_property(portrait, "position:x", _shake_x + (amp if k % 2 == 0 else -amp), 0.035)
	_shake_tw.tween_property(portrait, "position:x", _shake_x, 0.035)


var _talk_ms := -9999

## 단추·글쇠로 한 대화: 두 번 누르는 버릇이면 첫마디가 한 글자도 안 보인 채 다음 화제로 넘어가 버림 → 0.5초 안의 두 번째는 안 받음 (자동 작업 185)
func _on_talk_btn() -> void:
	if Time.get_ticks_msec() - _talk_ms < GameState.CLICK_CALM:
		return
	_talk_ms = Time.get_ticks_msec()
	_on_talk()


func _on_talk() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var lv := GameState.aff_level(who)
	var line: String = Comics.now(H().pick(H().TALKS, lv, "talk"))
	_sek_face(_guess_face(line, "wink"))
	var ups := 0
	GameState.add_stat("talks", 1)
	if GameState.talks_left(who) > 0:      # 이야깃거리가 있을 때만 호감도가 오름
		GameState.use_talk(who)
		ups = GameState.add_affection(GameState.TALK_AFFECTION, who)
		line += _gain_text(GameState.TALK_AFFECTION, "   ♥+%d") if ups == 0 else "   ♥+%d" % _real_gain(GameState.TALK_AFFECTION)
	# 축복(잠깐 버프)은 예전처럼 45초마다
	var blv := GameState.aff_level(who)
	if blv >= 1 and now - GameState.last_talk >= GameState.TALK_COOLDOWN:
		GameState.last_talk = now
		GameState.bless(who, blv)
		line += "\n★ " + GameState.blessing_text()
	_after_affection(line, ups)
	_refresh_talk_btn()


func _refresh_talk_btn() -> void:
	if talk_btn:
		var n := GameState.talks_left(who)   # '♥0'만 보이면 뭔지 몰라서 풀어 씀 (12/18)
		talk_btn.text = ("대화하기%s  (새 화제 %d)" % [_gain_text(GameState.TALK_AFFECTION, "  ♥+%d"), n]) if n > 0 else ("대화하기  (잠시 뒤 새 화제)" if GameState.resting else "대화하기  (모래를 파면 새 화제)")
		talk_btn.tooltip_text = "산을 10%% 치울 때마다 새 화제가 하나 생겨요 (최대 %d개). 선물은 언제든 줄 수 있어요" % GameState.TOPIC_MAX


## 취향: 좋아하는 선물은 호감도 ×1.5, 덜 좋아하는 건 ×0.8
func _gift_mult(id: String) -> float:
	var likes: Dictionary = H().GIFT_LIKES
	return float(likes.get(id, 1.0))


## 옷 보너스까지 더한, 실제로 오르는 호감도 (버튼과 대사에 같은 숫자가 나오게 — 12/23)
func _real_gain(v: float) -> int:
	return int(round(v * (1.0 + GameState.wardrobe_bonus(who))))


## 하트가 다 찼으면 더 오를 게 없으니 숫자를 안 붙임 ('최고 레벨!' 옆에 ♥+3이 나왔음 — 자동 작업 94)
func _gain_text(v: float, form: String) -> String:
	return "" if GameState.aff_level(who) + 1 >= GameState.AFFECTION_LEVELS.size() else form % _real_gain(v)


func _toggle_gifts() -> void:
	gift_panel.visible = not gift_panel.visible
	event_scroll.visible = false
	dress_btn.visible = true


func _on_gift(id: String) -> void:
	if int(GameState.crafts[id]) <= 0:
		return
	GameState.crafts[id] = int(GameState.crafts[id]) - 1
	GameState.add_stat("gifts", 1)
	var gain := float(GameState.CRAFTS[id]["affection"]) * _gift_mult(id)
	var ups := GameState.add_affection(gain, who)
	_hop()
	var gline: String = H().GIFT_LINES.get(id, "고마워!")
	_sek_face("spin" if _gift_mult(id) > 1.0 else _guess_face(gline, "grin"))
	_after_affection(gline + (_gain_text(gain, "   ♥+%d") if ups == 0 else "   ♥+%d" % _real_gain(gain)), ups)   # 선물도 대화처럼 얼마 올랐는지 보여 줌 (12/18)


func _after_affection(line: String, ups: int) -> void:
	if ups > 0:
		Sfx.play("jingle_love", 1.0, -3.0)
		var lv := GameState.aff_level(who)
		var ups_lines: Array = H().LEVEL_UP_LINES
		var up_line: String = ups_lines[mini(lv, ups_lines.size() - 1)]
		_sek_face("grin")
		# 스킬 포인트는 하트 2·4·6에서만 — 하트마다 '+1'이라고 말하던 것 (12/23)
		var sp := range(lv - ups + 1, lv + 1).filter(func(l): return GameState.AFFECTION_SP_LEVELS.has(l)).size()
		_say("%s\n%s   (호감도 Lv.%d!%s)" % [line, up_line, lv, "  스킬 포인트 +%d" % sp if sp > 0 else ""])
		_hop()
	else:
		_say(line)


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("dessert", _pt0)


func _process_body(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if event_btn and int(_t * 2.0) != int((_t - delta) * 2.0):
		var n := GameState.new_event_count(H().NAME)
		event_btn.text = ("이벤트  ★%d" % n) if n > 0 else "이벤트"
		event_btn.modulate = Color(1.0, 1.0, 1.0) if n == 0 else Color(1.0, 0.92 + (0.08 * sin(_t * 6.0) if bool(GameState.settings.get("shake", true)) else 0.0), 0.7)
		for k in who_tabs:
			var nm: String = "네페르" if k == "nefer" else "세크메트"
			(who_tabs[k] as Button).text = nm + ("  ●" if GameState.new_event_count(nm) > 0 else "")
	portrait.scale = Vector2(1.0, 1.0 + sin(_t * 1.6) * 0.006)   # 숨쉬는 느낌
	_poke_cd = maxf(0.0, _poke_cd - delta)
	# 대사가 써지는 동안 글자 소리 (네페르는 낮게, 세크메트는 높게)
	if dialog_text.visible_ratio < 1.0:
		_blip_t -= delta
		if _blip_t <= 0.0:
			_blip_t = 0.07
			var base := 0.9 if who == "nefer" else 1.15
			Sfx.play("blip", base + randf_range(-0.06, 0.06), -14.0)
	if _poke_cd <= 0.0 and _poke_n > 0 and fmod(_t, 4.0) < delta:
		_poke_n = maxi(0, _poke_n - 1)
	if _face_t > 0.0:
		_face_t -= delta
		if _face_t <= 0.0:
			_apply_costume()
	var lv := GameState.aff_level(who)
	var cur_aff := GameState.aff(who)
	var levels := GameState.AFFECTION_LEVELS
	level_label.text = "호감도 Lv.%d  %s" % [lv, "♥".repeat(mini(lv, 7)) + "♡".repeat(maxi(0, 7 - lv))]
	if lv + 1 < levels.size():
		var lo: float = levels[lv]
		var hi: float = levels[lv + 1]
		aff_bar.value = (cur_aff - lo) / (hi - lo)
		var wb := int(round(GameState.wardrobe_bonus(who) * 100.0))
		# 하트가 오르면 무엇이 열리는지 (자동 작업 54)
		var gets: Array = []
		var nkey := "affection" if who == "nefer" else "affection_sek"
		if GameState.EVENTS.any(func(e): return int(e["need"].get(nkey, 0)) == lv + 1 and e["who"] == H().NAME):
			gets.append("새 이벤트")
		if GameState.AFFECTION_SP_LEVELS.has(lv + 1):
			gets.append("스킬 포인트")
		aff_label.text = "다음 하트까지 %d" % int(ceil(hi - cur_aff)) + ("  →  " + " + ".join(PackedStringArray(gets)) if not gets.is_empty() else "")
		aff_label.tooltip_text = "옷 보너스 +%d%% (옷을 살수록 호감이 더 잘 올라요)" % wb if wb > 0 else ""
	else:
		aff_bar.value = 1.0
		aff_label.text = "최고 레벨!"
	for id in gift_rows:
		var r: Dictionary = gift_rows[id]
		var c: Dictionary = GameState.CRAFTS[id]
		var m := _gift_mult(id)
		var tag := "  ♥좋아함" if m > 1.0 else ("" if m >= 1.0 else "  …시큰둥")
		(r["label"] as Label).text = "%s ×%d%s%s" % [c["name"], int(GameState.crafts[id]), _gain_text(float(c["affection"]) * m, "  (+%d)"), tag]
		(r["btn"] as Button).disabled = int(GameState.crafts[id]) <= 0
	# 굽는 법은 구워 둔 선물이 없을 때만 (글씨를 키우니 맨 아래 축복 줄이 '사막으로' 단추에 닿았음 — 자동 작업 123)
	gift_hint.visible = not gift_rows.keys().any(func(k): return int(GameState.crafts[k]) > 0)
	gift_btn.text = "선물하기" + ("  (%d개 있음)" % GameState.gift_count() if GameState.gift_count() > 0 else "")
	status_label.visible = not event_scroll.visible and not (gift_panel.visible and gift_hint.visible)     # 이벤트 목록을 펼치면 축복 줄이 '사막으로' 단추에 반쯤 가렸음 (자동 작업 93)
	status_label.text = ""     # 고양이·통 상태 줄은 뺌 (축복이 있을 때만 한 줄)
	status_label.tooltip_text = "단축키  T 대화 · G 선물 · E 이벤트 · C 옷 · Tab 캐릭터\n호감도 Lv.1부터 대화하면 축복(잠깐 버프)을 받아요"
	var bt := GameState.blessing_text()
	if bt != "":
		status_label.text = "★ " + bt


## 단축키: T 대화 / G 선물 목록 / E 이벤트 / C 옷 갈아입기 / Tab 히로인 바꾸기
var covered: Callable = func() -> bool: return false      # 위에 만화·메뉴가 떠 있는지 (main.gd가 넣어 줌)

func _unhandled_key_input(e: InputEvent) -> void:
	if not visible or covered.call() or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	match (e as InputEventKey).keycode:
		KEY_ESCAPE:      # 펼친 목록부터 접고, 없으면 사막으로
			if dress_panel.visible: dress_panel.visible = false
			elif gift_panel.visible: _toggle_gifts()
			elif event_scroll.visible: _toggle_events()
			else: close()
		KEY_T: _on_talk_btn()
		KEY_G: _toggle_gifts()
		KEY_E: _toggle_events()
		KEY_C: _toggle_dress_menu()
		KEY_TAB:
			var other := "sekhmet" if who == "nefer" else "nefer"
			if GameState.heroine_unlocked(other):
				_set_who(other)
		_: return
	get_viewport().set_input_as_handled()
