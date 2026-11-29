extends Node2D
## 파티클, 떠오르는 숫자, 흡입구 커서, 찾은 바늘 표시

const FONT := preload("res://assets/fonts/NotoSansKR-Bold-subset.otf")
const MAX_PARTICLES := 500

var particles: Array = []   # {pos, vel, target, life, max_life, color, size, suck}
var texts: Array = []       # {pos, text, life, color}
var cursor_visible := false
var cursor_pos := Vector2.ZERO
var cursor_radius := 30.0
var cursor_active := false
var needle_pos := Vector2.INF
var _t := 0.0


func spawn_suck(from: Vector2, to: Vector2, color: Color) -> void:
	if particles.size() >= MAX_PARTICLES:
		return
	particles.append({
		"pos": from, "vel": Vector2(randf_range(-40, 40), randf_range(-40, 40)), "target": to,
		"life": 0.35, "max_life": 0.35, "color": color, "size": randf_range(2.5, 4.5), "suck": true,
	})


func spawn_debris(at: Vector2, color: Color, count: int) -> void:
	for k in count:
		if particles.size() >= MAX_PARTICLES:
			return
		particles.append({
			"pos": at, "vel": Vector2(randf_range(-120, 120), randf_range(-180, -40)), "target": at,
			"life": 0.6, "max_life": 0.6, "color": color, "size": randf_range(2.0, 5.0), "suck": false,
		})


func float_text(at: Vector2, text: String, color := Color(1, 0.95, 0.6)) -> void:
	if texts.size() > 40:
		texts.pop_front()
	texts.append({"pos": at + Vector2(randf_range(-10, 10), 0), "text": text, "life": 0.9, "color": color})


func show_needle(at: Vector2) -> void:
	needle_pos = at


func clear_needle() -> void:
	needle_pos = Vector2.INF


func _process(delta: float) -> void:
	_t += delta
	for k in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[k]
		p.life -= delta
		if p.life <= 0.0:
			particles.remove_at(k)
			continue
		if p.suck:
			var to_t: Vector2 = p.target - p.pos
			p.vel = p.vel.lerp(to_t * 14.0, clampf(delta * 12.0, 0.0, 1.0))
		else:
			p.vel = p.vel + Vector2(0.0, 600.0 * delta)
		p.pos += p.vel * delta
	for k in range(texts.size() - 1, -1, -1):
		var tx: Dictionary = texts[k]
		tx.life -= delta
		tx.pos = tx.pos + Vector2(0.0, -40.0 * delta)
		if tx.life <= 0.0:
			texts.remove_at(k)
	queue_redraw()


func _draw() -> void:
	for p in particles:
		var a: float = clampf(p.life / p.max_life, 0.0, 1.0)
		var c: Color = p.color
		c.a = a
		var s: float = p.size
		draw_rect(Rect2(p.pos - Vector2(s, s) * 0.5, Vector2(s, s)), c)

	if needle_pos != Vector2.INF:
		var glow := 0.5 + 0.5 * sin(_t * 6.0)
		draw_circle(needle_pos, 26.0 + glow * 8.0, Color(1, 1, 0.7, 0.25 + 0.2 * glow))
		var a := needle_pos + Vector2(-16, 14)
		var b := needle_pos + Vector2(16, -14)
		draw_line(a, b, Color(0.24, 0.14, 0.1), 6.0)
		draw_line(a, b, Color(0.9, 0.93, 0.97), 3.0)
		draw_circle(needle_pos + Vector2(12, -10.5), 2.0, Color(0.24, 0.14, 0.1))

	if cursor_visible:
		var col: Color = Color(1, 1, 1, 0.85) if cursor_active else Color(1, 1, 1, 0.45)
		draw_arc(cursor_pos, cursor_radius, 0.0, TAU, 48, col, 2.0, true)
		if cursor_active:
			for k in 6:
				var ang := _t * 5.0 + k * TAU / 6.0
				var r1 := cursor_radius * (1.0 - fmod(_t * 2.0 + k * 0.17, 1.0) * 0.7)
				draw_line(cursor_pos + Vector2.from_angle(ang) * r1,
					cursor_pos + Vector2.from_angle(ang) * (r1 - 6.0), Color(1, 1, 1, 0.7), 2.0)
		draw_circle(cursor_pos, 4.0, col)

	for tx in texts:
		var c2: Color = tx.color
		c2.a = clampf(tx.life / 0.4, 0.0, 1.0)
		var pos: Vector2 = tx.pos
		draw_string_outline(FONT, pos - Vector2(60, 0), tx.text, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, 4, Color(0, 0, 0, c2.a * 0.8))
		draw_string(FONT, pos - Vector2(60, 0), tx.text, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, c2)
