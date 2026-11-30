extends Control
## 유리 가마 표시: 굽는 칸 진행도, 대기 중인 모래, (풀무 스킬) 온도 막대와 풀무 버튼

var economy: Node
var _font: Font
var _t := 0.0
const W := 230.0


func _ready() -> void:
	custom_minimum_size = Vector2(W, 150)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = get_theme_default_font()


func _bellows_rect() -> Rect2:
	return Rect2(12, 112, W - 24, 30)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if economy and GameState.has_skill("bellows"):
			economy.bellows_held = mb.pressed and _bellows_rect().has_point(mb.position)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and economy and not Input.is_key_pressed(KEY_F):
		economy.bellows_held = false


func _process(delta: float) -> void:
	_t += delta
	visible = GameState.has_skill("kiln")
	size.y = 150.0 if GameState.has_skill("bellows") else 108.0
	if visible:
		queue_redraw()


func _text(pos: Vector2, s: String, sz: int, col: Color, width := W, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string_outline(_font, pos, s, align, width, sz, 4, Color(0, 0, 0, 0.7))
	draw_string(_font, pos, s, align, width, sz, col)


func _draw() -> void:
	if economy == null:
		return
	var has_bellows := GameState.has_skill("bellows")
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.15, 0.1, 0.07, 0.88))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.4, 0.2), false, 3.0)
	_text(Vector2(12, 26), "유리 가마", 18, Color(1, 0.75, 0.45))
	_text(Vector2(0, 26), "대기 %s" % GameState.fmt(GameState.kiln_buffer), 14, Color(0.9, 0.85, 0.75), W - 12, HORIZONTAL_ALIGNMENT_RIGHT)

	# 칸별 진행도
	var y := 40.0
	for k in economy.slots.size():
		var s: Dictionary = economy.slots[k]
		var bar := Rect2(12, y, W - 24, 22)
		draw_rect(bar, Color(0.28, 0.2, 0.15))
		if s["sand"] > 0.0:
			var glow := Color(1.0, 0.55, 0.2).lerp(Color(1, 0.85, 0.4), 0.5 + 0.5 * sin(_t * 5.0 + k))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(s["t"], 0.0, 1.0), bar.size.y)), glow)
			_text(bar.position + Vector2(6, 16), "모래 %s → 유리" % GameState.fmt(s["sand"]), 13, Color(1, 1, 1))
		else:
			_text(bar.position + Vector2(6, 16), "비어 있음 (통을 비우면 들어와요)", 12, Color(0.75, 0.7, 0.65))
		y += 28.0

	if has_bellows:
		var tb := Rect2(12, 98, W - 24, 8)
		draw_rect(tb, Color(0.25, 0.2, 0.18))
		var zone: Vector2 = economy.temp_zone()
		var z0 := zone.x
		var z1 := zone.y
		draw_rect(Rect2(tb.position.x + tb.size.x * z0, tb.position.y, tb.size.x * (z1 - z0), tb.size.y), Color(0.3, 0.8, 0.35, 0.8))
		var temp: float = economy.temp
		var tx := tb.position.x + tb.size.x * temp
		draw_rect(Rect2(tx - 2, tb.position.y - 4, 4, tb.size.y + 8), Color(1, 0.4, 0.2) if economy.overheat <= 0.0 else Color(1, 1, 1))
		var br := _bellows_rect()
		var pressed: bool = economy.bellows_held
		draw_rect(br, Color(0.85, 0.55, 0.25) if not pressed else Color(0.7, 0.42, 0.18))
		var label := "풀무 (F) — 초록 구간이면 ×2"
		if economy.overheat > 0.0:
			label = "너무 뜨거워요! 잠깐 쉬는 중"
		elif economy.temp_in_zone():
			label = "적정 온도! 굽는 속도 ×2"
		_text(br.position + Vector2(0, 21), label, 14, Color(0.15, 0.08, 0.03), br.size.x, HORIZONTAL_ALIGNMENT_CENTER)
