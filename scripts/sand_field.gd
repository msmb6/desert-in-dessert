class_name SandField
extends Node2D
## 모래밭. 칸(cell) 단위 격자로 모래/벽돌/피라미드를 관리하고 그립니다.

signal absorbed(amount: float, local_pos: Vector2)
signal block_hit(local_pos: Vector2, broken: bool, color: Color)
signal needle_found(local_pos: Vector2)
signal pyramid_destroyed
signal progress_changed(ratio: float)

const CELL := 20
const COLS := 48
const ROWS := 31

enum { EMPTY, SAND, BRICK, PYRAMID }

const GROUND_COLOR := Color(0.35, 0.24, 0.15)
const SAND_LIGHT := Color(0.96, 0.84, 0.58)
const SAND_DARK := Color(0.86, 0.68, 0.40)
const BRICK_COLOR := Color(0.70, 0.31, 0.21)
const MORTAR_COLOR := Color(0.38, 0.17, 0.12)
const PYRAMID_COLOR := Color(0.87, 0.71, 0.40)
const PYRAMID_EDGE := Color(0.55, 0.41, 0.21)

var types := PackedByteArray()
var hp := PackedFloat32Array()
var max_hp := PackedFloat32Array()
var shade := PackedFloat32Array()

var needle_index := -1
var needle_done := false
var is_final := false
var total_blocks := 0      # 시작 시 비어있지 않은 칸 수
var remaining := 0         # 남은 비어있지 않은 칸 수
var pyramid_total := 0
var pyramid_left := 0


func field_size() -> Vector2:
	return Vector2(COLS * CELL, ROWS * CELL)


func contains_local(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, field_size()).has_point(p)


func cell_center(i: int) -> Vector2:
	return Vector2((i % COLS) * CELL + CELL * 0.5, (i / COLS) * CELL + CELL * 0.5)


# ── 스테이지 생성 ───────────────────────────────────────────
func generate(stage: int) -> void:
	var n := COLS * ROWS
	types.resize(n)
	hp.resize(n)
	max_hp.resize(n)
	shade.resize(n)
	is_final = stage >= GameState.MAX_STAGE
	needle_done = false

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.08

	for i in n:
		types[i] = SAND
		hp[i] = 0.0
		max_hp[i] = 0.0
		shade[i] = noise.get_noise_2d(i % COLS, i / COLS) + rng.randf_range(-0.15, 0.15)

	# 벽돌 덩어리
	if stage >= GameState.BRICK_START_STAGE:
		var ratio := clampf(0.12 + (stage - GameState.BRICK_START_STAGE) * 0.07, 0.0, 0.55)
		var target := int(n * ratio)
		var placed := 0
		var bhp := GameState.brick_hp(stage)
		var guard := 0
		while placed < target and guard < 2000:
			guard += 1
			var w := rng.randi_range(2, 7)
			var h := rng.randi_range(1, 4)
			var x0 := rng.randi_range(0, COLS - w)
			var y0 := rng.randi_range(0, ROWS - h)
			for y in range(y0, y0 + h):
				for x in range(x0, x0 + w):
					var i := y * COLS + x
					if types[i] == SAND:
						types[i] = BRICK
						hp[i] = bhp
						max_hp[i] = bhp
						placed += 1

	# 마지막 스테이지: 피라미드
	pyramid_total = 0
	if is_final:
		var top := 4
		var bottom := ROWS - 2
		var height := float(bottom - top)
		var half := 22.0
		var cx := COLS * 0.5
		var php := GameState.pyramid_block_hp()
		for y in range(top, bottom + 1):
			var hw := half * float(y - top) / height
			for x in COLS:
				if absf(x + 0.5 - cx) <= hw:
					var i := y * COLS + x
					types[i] = PYRAMID
					hp[i] = php
					max_hp[i] = php
					pyramid_total += 1
		needle_index = -1
	else:
		needle_index = rng.randi_range(0, n - 1)

	pyramid_left = pyramid_total
	total_blocks = n
	remaining = n
	queue_redraw()
	progress_changed.emit(progress())


func progress() -> float:
	if is_final:
		return 1.0 - float(pyramid_left) / maxf(1.0, pyramid_total)
	return 1.0 - float(remaining) / maxf(1.0, total_blocks)


# ── 흡입 ──────────────────────────────────────────────────
## center 반경 안의 칸을 처리합니다. 모래는 흡수, 벽돌/피라미드는 피해.
func suck(center: Vector2, radius: float, damage: float, value: float) -> void:
	var x0 := clampi(int(floor((center.x - radius) / CELL)), 0, COLS - 1)
	var x1 := clampi(int(floor((center.x + radius) / CELL)), 0, COLS - 1)
	var y0 := clampi(int(floor((center.y - radius) / CELL)), 0, ROWS - 1)
	var y1 := clampi(int(floor((center.y + radius) / CELL)), 0, ROWS - 1)
	var r2 := (radius + CELL * 0.35) * (radius + CELL * 0.35)
	var gained := 0.0
	var changed := false
	var found_at := Vector2.INF

	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var i := y * COLS + x
			var t := types[i]
			if t == EMPTY:
				continue
			var c := cell_center(i)
			if c.distance_squared_to(center) > r2:
				continue
			if t == SAND:
				types[i] = EMPTY
				remaining -= 1
				gained += value
				changed = true
				if i == needle_index and not needle_done:
					needle_done = true
					found_at = c
			else:
				hp[i] -= damage
				changed = true
				var col: Color = BRICK_COLOR if t == BRICK else PYRAMID_COLOR
				if hp[i] <= 0.0:
					types[i] = SAND   # 부서지면 아래의 모래가 드러남
					hp[i] = 0.0
					if t == PYRAMID:
						pyramid_left -= 1
					block_hit.emit(c, true, col)
				else:
					block_hit.emit(c, false, col)

	if changed:
		queue_redraw()
		progress_changed.emit(progress())
	if gained > 0.0:
		absorbed.emit(gained, center)
	if found_at != Vector2.INF:
		needle_found.emit(found_at)
	if is_final and pyramid_total > 0 and pyramid_left <= 0:
		pyramid_total = 0   # 한 번만 발생
		pyramid_destroyed.emit()


## 파트너용: 가장 가까운 비어있지 않은 칸
func nearest_block(from: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for i in types.size():
		if types[i] == EMPTY:
			continue
		var c := cell_center(i)
		var d := c.distance_squared_to(from)
		if types[i] != SAND:
			d *= 1.6   # 모래를 조금 더 선호
		if d < best_d:
			best_d = d
			best = c
	return best


# ── 그리기 ─────────────────────────────────────────────────
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, field_size()), GROUND_COLOR)
	for i in types.size():
		var t := types[i]
		if t == EMPTY:
			continue
		var x := (i % COLS) * CELL
		var y := (i / COLS) * CELL
		var r := Rect2(x, y, CELL, CELL)
		match t:
			SAND:
				draw_rect(r, SAND_DARK.lerp(SAND_LIGHT, clampf(shade[i] * 0.5 + 0.5, 0.0, 1.0)))
			BRICK:
				_draw_block(r, i, BRICK_COLOR, MORTAR_COLOR, (i / COLS) % 2 == 0)
			PYRAMID:
				_draw_block(r, i, PYRAMID_COLOR.darkened(clampf(shade[i], -0.3, 0.3) * 0.15), PYRAMID_EDGE, true)
	draw_rect(Rect2(Vector2.ZERO, field_size()), Color(0, 0, 0, 0.6), false, 3.0)


func _draw_block(r: Rect2, i: int, col: Color, edge: Color, offset_row: bool) -> void:
	draw_rect(r, col)
	draw_line(r.position, r.position + Vector2(r.size.x, 0), edge, 2.0)
	var mx: float = r.position.x + (CELL * 0.5 if offset_row else 0.0)
	draw_line(Vector2(mx, r.position.y), Vector2(mx, r.end.y), edge, 2.0)
	# 금 간 표시
	var dmg := 1.0 - hp[i] / maxf(0.001, max_hp[i])
	if dmg > 0.3:
		var c := r.get_center()
		draw_line(c + Vector2(-6, -5), c + Vector2(1, 0), Color(0, 0, 0, 0.55), 1.5)
		draw_line(c + Vector2(1, 0), c + Vector2(-2, 7), Color(0, 0, 0, 0.55), 1.5)
	if dmg > 0.65:
		var c2 := r.get_center()
		draw_line(c2 + Vector2(1, 0), c2 + Vector2(8, -4), Color(0, 0, 0, 0.6), 1.5)
		draw_line(c2 + Vector2(-6, 6), c2 + Vector2(-9, 2), Color(0, 0, 0, 0.6), 1.5)
