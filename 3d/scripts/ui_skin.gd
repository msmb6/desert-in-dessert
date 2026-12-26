class_name UISkin
## 게임 UI 스킨 — 텍스처 9-slice 패널/버튼/막대 (assets/ui, tools/make_ui.py 로 생성)
## 밋밋한 단색 둥근 사각형 대신: 금빛 테두리 나무 창, 아래 턱이 있는 입체 버튼, 홈 파인 카드, 광택 막대

const P := "res://assets/ui/%s.png"
static var _tex := {}

const TEXT_DARK := Color(0.2, 0.1, 0.03)
const TEXT_CREAM := Color(1.0, 0.95, 0.85)
const TEXT_GOLD := Color(1.0, 0.82, 0.45)
const PIXEL_FONT := preload("res://assets/fonts/Galmuri11-Bold-subset.ttf")


## 제목·리본·숫자용 픽셀 글꼴 (갈무리11, OFL). 본문은 읽기 쉬운 기본 글꼴 그대로
static func pixel(c: Control) -> void:
	c.add_theme_font_override("font", PIXEL_FONT)


static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(P % name) if ResourceLoader.exists(P % name) else null
	return _tex[name]


static func icon(name: String) -> Texture2D:
	return tex("icons/" + name)


## 할 일 배지. n이 0이면 '!' 그림, 아니면 같은 도트로 개수를 찍음 ('스킬 1'이 '1번 스킬'로 읽히던 것 → 이름 뒤 숫자 대신 배지에)
const _BADGE := ["...oooooo...", "..oorrrroo..", ".orrrrrrrro.", "oorrrrrrrroo", "orrrrrrrrrro", "orrrrrrrrrro", "orrrrrrrrrro", "orrrrrrrrrro", "oossssssssoo", ".osssssssso.", "..oossssoo..", "...oooooo..."]
const _DIGIT := [[0, 2, 7, 2, 0], [2, 6, 2, 2, 7], [7, 1, 7, 4, 7], [7, 1, 7, 1, 7], [5, 5, 7, 1, 1], [7, 4, 7, 1, 7], [7, 4, 7, 5, 7], [7, 1, 1, 2, 2], [7, 5, 7, 5, 7], [7, 5, 7, 1, 7]]      # 3×5 도트, 0번은 '+'

static func badge(n: int) -> Texture2D:
	if n <= 0:
		return tex("badge")
	var key := "badge#%d" % mini(n, 10)
	if not _tex.has(key):
		var col := {"o": Color("3c100c"), "r": Color("e23a30"), "s": Color("ba2624")}
		var im := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		for y in 12:
			for x in 12:
				var c: String = _BADGE[y][x]
				if c != ".":
					im.fill_rect(Rect2i(x * 2, y * 2, 2, 2), col[c])
		var ds: Array = [n] if n < 10 else [9, 0]
		for k in ds.size():
			for y in 5:
				for x in 3:
					if int(_DIGIT[ds[k]][y]) >> (2 - x) & 1:
						im.fill_rect(Rect2i(13 - ds.size() * 4 + k * 8 + x * 2, 7 + y * 2, 2, 2), Color("fff8e8"))
		_tex[key] = ImageTexture.create_from_image(im)
	return _tex[key]


static func box(name: String, margin: float, content: float, expand := 0.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex(name)
	s.texture_margin_left = margin
	s.texture_margin_right = margin
	s.texture_margin_top = margin
	s.texture_margin_bottom = margin
	s.set_content_margin_all(content)
	if expand > 0.0:
		s.expand_margin_left = expand
		s.expand_margin_right = expand
		s.expand_margin_top = expand
		s.expand_margin_bottom = expand
	return s


## 큰 창 (금빛 테두리 짙은 나무). kind: "" / "light"(파피루스) / "pink"(디저트)
static func window(kind := "", content := 22.0) -> StyleBoxTexture:
	return box("window" if kind == "" else "window_" + kind, 22.0, content, 6.0)


## 창 안의 카드/줄. kind: "" / "gold"(할 수 있음) / "green"(완료) / "dim"(잠김) / "red" / "light"
static func card(kind := "", content := 10.0) -> StyleBoxTexture:
	return box("card" if kind == "" else "card_" + kind, 10.0, content)


## 항목마다 다른 색 (12/14 "UI가 전부 같은 디자인이라 구분이 안 감")
## 같은 나무 틀에 색을 입혀서: 할 일 = 초록, 업그레이드 = 파랑, 상인 = 주황, 건설 = 돌 회색, 용광로 = 불빛 빨강,
## 공방 = 유리 청록, 스킬 = 보라, 업적 = 금, 포대자루 = 기본 갈색
const AREA_TINT := {
	"guide": Color(0.62, 1.0, 0.68), "dock": Color(0.62, 0.82, 1.0), "workbench": Color(0.62, 0.82, 1.0),
	"merchant": Color(1.0, 0.62, 0.68), "build": Color(0.8, 0.82, 0.9), "kiln": Color(1.0, 0.55, 0.45),
	"craft": Color(0.55, 0.95, 0.9), "skill": Color(0.82, 0.66, 1.0), "ach": Color(1.0, 0.88, 0.45),
}
const AREA_TITLE := {
	"guide": Color(0.7, 1.0, 0.6), "dock": Color(0.6, 0.85, 1.0), "workbench": Color(0.6, 0.85, 1.0),
	"merchant": Color(1.0, 0.62, 0.55), "build": Color(0.88, 0.9, 0.95), "kiln": Color(1.0, 0.6, 0.45),
	"craft": Color(0.55, 1.0, 0.92), "skill": Color(0.85, 0.7, 1.0), "ach": Color(1.0, 0.85, 0.35),
}

static func area_tint(area: String) -> Color:
	return AREA_TINT.get(area, Color.WHITE)

static func area_title(area: String) -> Color:
	return AREA_TITLE.get(area, TEXT_GOLD)

## 영역마다 다른 틀: 나무 그림 틀에 색만 입히면 갈색이 그대로라 구분이 안 됨 → 영역 색 판 + 밝은 테두리 + 그림자
const AREA_BG := {
	"guide": Color(0.07, 0.2, 0.12, 0.94), "dock": Color(0.06, 0.11, 0.24, 0.94), "workbench": Color(0.06, 0.11, 0.24, 0.96),
	"merchant": Color(0.3, 0.06, 0.16, 0.96), "build": Color(0.15, 0.16, 0.19, 0.96), "kiln": Color(0.12, 0.08, 0.07, 0.97),
	"craft": Color(0.04, 0.19, 0.21, 0.96), "skill": Color(0.14, 0.07, 0.25, 0.97), "ach": Color(0.2, 0.14, 0.03, 0.97),
}

static func has_area(area: String) -> bool:
	return AREA_BG.has(area)

static func area_box(area: String, content := 12.0) -> StyleBox:
	if not AREA_BG.has(area):
		return window("", content)
	var s := StyleBoxFlat.new()
	s.bg_color = AREA_BG[area]
	s.border_color = area_title(area)
	s.set_border_width_all(3)
	s.set_corner_radius_all(6)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	s.set_content_margin_all(content)
	return s

## 패널 틀을 영역 디자인으로, 안의 카드들은 영역 색을 진하게 입힘
static func paint_area(panel: Control, area: String, content := 20.0) -> void:
	panel.self_modulate = Color.WHITE
	panel.add_theme_stylebox_override("panel", area_box(area, content))
	_paint_cards(panel, Color.WHITE.lerp(area_tint(area), 0.85) if has_area(area) else Color.WHITE)

static func _paint_cards(n: Node, c: Color) -> void:
	for ch in n.get_children():
		if ch is PanelContainer:
			(ch as PanelContainer).self_modulate = c
		if ch is Control:
			_paint_cards(ch, c)


## 글씨 뒤에 까는 어두운 띠. 노란 모래 위의 노란 글씨는 테두리만 보이고 속이 묻힘 (자동 작업 162)
static func strip(side := 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.10, 0.06, 0.78)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = side
	sb.content_margin_right = side
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 4.0
	return sb


static func hud_panel(content := 8.0) -> StyleBoxTexture:
	return box("hud", 12.0, content)


static func pill(content := 6.0) -> StyleBoxTexture:
	var s := box("pill", 18.0, content)
	s.texture_margin_top = 12.0
	s.texture_margin_bottom = 12.0
	s.content_margin_left = 8.0
	s.content_margin_right = 16.0
	s.content_margin_top = 3.0
	s.content_margin_bottom = 5.0
	return s


static func _btn_box(name: String, top: float, bottom: float, side: float) -> StyleBoxTexture:
	var s := box(name, 12.0, side)
	s.texture_margin_top = 12.0
	s.texture_margin_bottom = 14.0
	s.content_margin_top = top
	s.content_margin_bottom = bottom
	return s


## 입체 버튼. kind: gold / green / pink / blue / red
static func button(b: Button, kind := "gold", font_size := 15) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	var side := 14.0
	b.add_theme_stylebox_override("normal", _btn_box("btn_" + kind, 5.0, 10.0, side))
	b.add_theme_stylebox_override("hover", _btn_box("btn_%s_hover" % kind, 5.0, 10.0, side))
	b.add_theme_stylebox_override("pressed", _btn_box("btn_%s_pressed" % kind, 10.0, 5.0, side))
	b.add_theme_stylebox_override("hover_pressed", _btn_box("btn_%s_pressed" % kind, 10.0, 5.0, side))
	b.add_theme_stylebox_override("disabled", _btn_box("btn_off", 7.0, 8.0, side))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var dark := kind in ["gold", "green", "pink"]
	var fc := TEXT_DARK if dark else TEXT_CREAM
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fc)
	b.add_theme_color_override("font_disabled_color", Color(0.97, 0.93, 0.86))
	b.add_theme_color_override("icon_normal_color", Color(1, 1, 1))
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.75))
	if not dark:
		b.add_theme_constant_override("outline_size", 4)
		b.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03, 0.8))
	else:
		b.add_theme_constant_override("outline_size", 0)     # 파랑→금색으로 바꾼 버튼에 어두운 테두리가 남던 것
	b.add_theme_constant_override("h_separation", 6)
	b.add_theme_constant_override("icon_max_width", int(font_size * 1.5))
	juice(b)


## 버튼 반응: 마우스를 올리면 1.05배, 누르면 0.95배 (한 버튼에 한 번만 연결)
static func juice(b: Button) -> void:
	if b.has_meta("juice"):
		return
	b.set_meta("juice", true)
	var to := func(s: float, t: float) -> void:
		if not b.is_inside_tree():
			return
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(s, s), t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b.mouse_entered.connect(func(): if not b.disabled: to.call(1.05, 0.08))
	b.mouse_exited.connect(func(): to.call(1.0, 0.1))
	b.button_down.connect(func(): to.call(0.95, 0.05))
	b.button_up.connect(func(): to.call(1.05 if b.is_hovered() else 1.0, 0.08))


## 탭 버튼 (창 위쪽에 붙은 책갈피 모양)
static func tab(b: Button, active: bool, font_size := 17) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	var s := box("tab_on" if active else "tab_off", 12.0, 12.0)
	s.content_margin_top = 6.0 if active else 10.0
	s.content_margin_bottom = 4.0
	for k in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(k, s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var fc := TEXT_DARK if active else Color(0.95, 0.85, 0.7)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fc)


## 광택 진행 막대 (fill 은 흰 텍스처에 색을 곱함)
static func bar(p: ProgressBar, color: Color) -> void:
	var bg := StyleBoxTexture.new()
	bg.texture = tex("bar_track")
	bg.texture_margin_left = 9.0
	bg.texture_margin_right = 9.0
	var fill := StyleBoxTexture.new()
	fill.texture = tex("bar_fill")
	fill.texture_margin_left = 9.0
	fill.texture_margin_right = 9.0
	fill.modulate_color = color
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fill)


## HUD 글자: 바깥선으로 어떤 배경 위에서도 읽히게
static func outline(l: Control, size := 6, col := Color(0.12, 0.06, 0.02, 0.9)) -> void:
	l.add_theme_constant_override("outline_size", size)
	l.add_theme_color_override("font_outline_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_offset_x", 0)


static func icon_rect(name: String, px := 28) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon(name)
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


## 슬라이더: 홈 파인 트랙 + 금빛 채움 + 둥근 손잡이
static func slider(s: HSlider) -> void:
	var bg := StyleBoxTexture.new()
	bg.texture = tex("bar_track")
	bg.texture_margin_left = 9.0
	bg.texture_margin_right = 9.0
	bg.content_margin_top = 7.0
	bg.content_margin_bottom = 7.0
	var fill := StyleBoxTexture.new()
	fill.texture = tex("bar_fill")
	fill.texture_margin_left = 9.0
	fill.texture_margin_right = 9.0
	fill.modulate_color = Color(1.0, 0.75, 0.32)
	fill.content_margin_top = 7.0
	fill.content_margin_bottom = 7.0
	s.add_theme_stylebox_override("slider", bg)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	s.add_theme_icon_override("grabber", tex("knob"))
	s.add_theme_icon_override("grabber_highlight", tex("knob"))


## 켜기/끄기 스위치
static func toggle(c: CheckButton) -> void:
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_icon_override("checked", tex("switch_on"))
	c.add_theme_icon_override("unchecked", tex("switch_off"))
	c.add_theme_icon_override("checked_disabled", tex("switch_on"))
	c.add_theme_icon_override("unchecked_disabled", tex("switch_off"))
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		c.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		c.add_theme_color_override(k, TEXT_CREAM)


## 스크롤 막대
static func scroll(sc: ScrollContainer) -> void:
	var bar := sc.get_v_scroll_bar()
	var track := StyleBoxTexture.new()
	track.texture = tex("bar_track")
	track.texture_margin_top = 9.0
	track.texture_margin_bottom = 9.0
	track.texture_margin_left = 6.0
	track.texture_margin_right = 6.0
	track.content_margin_left = 6.0
	track.content_margin_right = 6.0
	var grab := StyleBoxTexture.new()
	grab.texture = tex("bar_fill")
	grab.texture_margin_top = 9.0
	grab.texture_margin_bottom = 9.0
	grab.texture_margin_left = 6.0
	grab.texture_margin_right = 6.0
	grab.modulate_color = Color(0.9, 0.65, 0.3)
	var grab_hi: StyleBoxTexture = grab.duplicate()
	grab_hi.modulate_color = Color(1.0, 0.78, 0.4)
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", grab)
	bar.add_theme_stylebox_override("grabber_highlight", grab_hi)
	bar.add_theme_stylebox_override("grabber_pressed", grab_hi)
	bar.custom_minimum_size.x = 14


## 받침에 맞는 조사 붙이기: josa("연구 책상", "을", "를") → "연구 책상을"
static func josa(word: String, with_final: String, without_final: String) -> String:
	if word.is_empty():
		return word
	var c := word.unicode_at(word.length() - 1)
	var has_final := c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0
	return word + (with_final if has_final else without_final)


## 글을 다 읽는 데 걸리는 시간(초). 넷플릭스 한국어 자막 지침처럼 1초에 12글자(영문·숫자·빈칸·기호는 반 글자) + 눈이 옮겨 가는 0.6초 (자동 작업 120)
static func read_sec(text: String) -> float:
	var n := 0.0
	for i in text.length():
		n += 1.0 if text.unicode_at(i) > 0x2e80 else 0.5
	return 0.6 + n / 12.0


## 한 줄짜리 칸: 보통은 14로, 글이 칸보다 길면 잘리는 대신 12까지만 줄임 (자동 작업 122)
static func fit_line(l: Label, width: float) -> void:
	var f := l.get_theme_font("font")
	var fs := 14
	while fs > 12 and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxf(width, l.size.x):
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)
