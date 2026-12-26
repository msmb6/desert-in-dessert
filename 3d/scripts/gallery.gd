class_name Gallery
extends CanvasLayer
## 갤러리 (12/23 사용자): 한 번 본 장면을 다시 보기. 일반 스토리 / 네페르 / 세크메트 / 레일라로 나눔.
## 첫 화면, 일시정지 메뉴, 업적 창의 '갤러리' 탭에서 열림. 본 기록(GameState.gallery)은 처음부터 다시 해도 유지.

signal play_requested(id: String)

const STORY := [
	["intro", "사막에서 눈을 뜨다", "게임을 시작하면"],
	["nefer_meet", "네페르와의 첫 만남", "제사장의 집을 지으면"],
	["clear_1", "첫 번째 제단", "스테이지 1을 끝내면"],
	["dessert_unlock", "사자 제단의 무희", "사자 제단을 지으면"],
	["clear_2", "두 번째 제단", "스테이지 2를 끝내면"],
	["clear_3", "세 번째 제단", "스테이지 3을 끝내면"],
	["pyramid", "잠든 피라미드", "스테이지 4에 들어서면"],
	["ending", "설탕 사막", "피라미드를 무너뜨리면"],
	["ending_sparkle", "반짝이 축제의 끝", "무한 모드 4번째 산을 끝내면"],
	["ending_cats", "고양이 대행진의 끝", "무한 모드 8번째 산을 끝내면"],
	["ending_gold", "황금 모래의 끝", "무한 모드 12번째 산을 끝내면"],
]
const TABS := [["story", "일반 스토리", "needle"], ["네페르", "네페르", "nefer"], ["세크메트", "세크메트", "sekhmet"], ["레일라", "레일라", "leila"], ["함께", "함께", "heart"], ["cats", "고양이들", "miu"], ["album", "사진첩", "camera"]]

const NEW_HINT := "★ 새 이야기  눌러서 보기"
const CAT_TITLES := ["미우의 모닥불", "우유의 낮잠 자리", "초코의 별 언덕", "호두의 작업대", "카라멜의 오븐"]

var tab := "story"
var cutscene: CanvasLayer = null
var root := Control.new()
var grid := GridContainer.new()
var count_l := Label.new()
var tab_btns := {}
var unlock_btn: Button      # 엔딩을 본 뒤 모두 열기 (12/23 사용자)


func _ready() -> void:
	layer = 31        # 메뉴(30) 위. 다시 보는 동안만 만화를 더 위로 올림
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UISkin.window("", 22))
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	for t in TABS:
		var b := _button(String(t[1]), 18)
		b.icon = UISkin.icon(String(t[2]))
		b.add_theme_constant_override("icon_max_width", 26)
		b.custom_minimum_size = Vector2(108, 44)
		b.pressed.connect(_set_tab.bind(String(t[0])))
		head.add_child(b)
		tab_btns[t[0]] = b
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	count_l.add_theme_font_size_override("font_size", 17)
	count_l.add_theme_color_override("font_color", UISkin.TEXT_GOLD)
	head.add_child(count_l)
	unlock_btn = _button("전체 해금", 16)
	unlock_btn.custom_minimum_size = Vector2(108, 44)
	unlock_btn.pressed.connect(_unlock_all)
	head.add_child(unlock_btn)
	var x := _button("닫기", 16)
	UISkin.button(x, "red", 16)
	x.custom_minimum_size = Vector2(80, 44)
	x.pressed.connect(close)
	head.add_child(x)
	var scroll := ScrollContainer.new()
	UISkin.scroll(scroll)
	scroll.custom_minimum_size = Vector2(1136, 526)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)


func _button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	UISkin.button(b, "gold", size)
	return b


func open(which := "") -> void:
	if which != "":
		tab = which
	visible = true
	_refresh()


func close() -> void:
	visible = false


func _set_tab(t: String) -> void:
	tab = t
	_refresh()


func _unlock_all() -> void:
	if not GameState.ending_seen():
		return
	for id in all_ids():
		if not GameState.gallery.has(id):
			GameState.gallery.append(id)
	GameState.save_game()
	Sfx.play("jingle_build", 1.1, -3.0)
	_refresh()


## [id, 제목, 여는 조건] 목록
func _entries(t: String) -> Array:
	if t == "story":
		return STORY
	var out: Array = []
	if t == "cats":
		for i in 5:
			out.append(["cat_%d" % (i + 1), CAT_TITLES[i], "%s 쓰다듬어 ♥♥♥" % GameState.CAT_NAMES[i]])
	if t == "album":
		for i in GameState.PHOTOS.size():
			out.append(["ph_%d" % (i + 1), GameState.PHOTOS[i], "무한 모드에서 산 하나를 끝내면"])
		return out
	for e in GameState.EVENTS:
		if e["who"] == ("고양이" if t == "cats" else t):
			out.append([e["id"], e["title"], NEW_HINT if GameState.event_unlocked(e) else GameState.event_need_text(e)])
	return out


func refresh() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	for k in tab_btns:
		UISkin.button(tab_btns[k], "blue" if k == tab else "gold", 16)
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	var list := _entries(tab)
	var seen := 0
	for e in list:
		var ok: bool = GameState.gallery.has(e[0])
		if ok:
			seen += 1
		grid.add_child(_card(String(e[0]), String(e[1]), String(e[2]), ok))
	count_l.text = "%d / %d  " % [seen, list.size()]
	var all_open: bool = all_ids().all(func(id): return GameState.gallery.has(id))
	unlock_btn.visible = not all_open
	unlock_btn.disabled = not GameState.ending_seen()
	unlock_btn.tooltip_text = "아직 못 본 장면까지 모두 열어요" if GameState.ending_seen() else "엔딩을 보면 누를 수 있어요"


func _card(id: String, title: String, need: String, ok: bool) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(216, 166)
	b.focus_mode = Control.FOCUS_NONE
	var fresh := not ok and need == NEW_HINT
	b.disabled = not ok and not fresh
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, UISkin.card("gold" if st == "hover" or fresh else "", 6))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(0, 108 if ok else 92)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if ok else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.clip_contents = true
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ok:
		var path := _thumb(id)
		if ResourceLoader.exists(path):
			pic.texture = Comics.fit(path, 2.0)
	else:
		var dark := _thumb(id) if id.begins_with("ev_") or id.begins_with("cat_") or id.begins_with("ph_") else ""
		if ResourceLoader.exists(dark):      # 이벤트는 어두운 그림자로 살짝 보임 (큰 줄거리는 자물쇠)
			pic.texture = Comics.fit(dark, 2.35)
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.modulate = Color(0.45, 0.4, 0.42) if fresh else Color(0.13, 0.1, 0.14)
		else:
			pic.texture = UISkin.icon("lock")
			pic.modulate = Color(1, 1, 1, 0.45)
	v.add_child(pic)
	var l := Label.new()
	l.text = title if ok or fresh else "???"
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", UISkin.TEXT_GOLD if ok else Color(0.7, 0.65, 0.6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	if not ok:
		var n := Label.new()
		n.text = need
		n.add_theme_font_size_override("font_size", 14)
		n.add_theme_color_override("font_color", Color(0.8, 0.75, 0.68))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(n)
	b.pressed.connect(func(): play_requested.emit(id))
	return b


func _thumb(id: String) -> String:
	return Comics.key_image(id)


func _input(e: InputEvent) -> void:
	if visible and not (cutscene and cutscene.visible) and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


static func all_ids() -> Array:     # 시험용 (디버그의 ddDo("gal"))
	var out: Array = []
	for e in STORY:
		out.append(e[0])
	for e in GameState.EVENTS:
		out.append(e["id"])
	for i in 5:
		out.append("cat_%d" % (i + 1))
	for i in GameState.PHOTOS.size():
		out.append("ph_%d" % (i + 1))
	return out
