class_name SandField3D
extends Node3D
## 3D 모래밭. 칸마다 기둥(박스) 하나를 MultiMesh로 그립니다.
## 모래는 층(layer) 단위로 깎이고, 벽돌/피라미드는 체력이 있습니다.

signal absorbed(amount: float, world_pos: Vector3)
signal sucked_from(points: PackedVector3Array)       # 알갱이 효과용
signal block_hit(world_pos: Vector3, broken: bool, color: Color)
signal needle_found(world_pos: Vector3)
signal pyramid_destroyed
signal progress_changed(ratio: float)

const COLS := 40
const ROWS := 40
const CELL := 0.5
const SAND_LAYERS := 3
const LAYER_H := 0.12
const BRICK_H := 0.55
const PYR_LAYER_H := 0.32
const PYR_MAX_LAYERS := 12

enum { EMPTY, SAND, BRICK, PYRAMID }

const SAND_LIGHT := Color(0.97, 0.85, 0.6)
const SAND_DARK := Color(0.86, 0.68, 0.42)
const BRICK_COLOR := Color(0.72, 0.32, 0.22)
const PYR_A := Color(0.88, 0.73, 0.44)
const PYR_B := Color(0.8, 0.64, 0.36)

var types := PackedByteArray()
var layers := PackedInt32Array()
var hp := PackedFloat32Array()
var max_hp := PackedFloat32Array()
var shade := PackedFloat32Array()

var needle_index := -1
var needle_done := false
var is_final := false
var total_cells := 0
var remaining := 0
var pyr_total := 0
var pyr_left := 0

var mm := MultiMesh.new()
var mmi := MultiMeshInstance3D.new()


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(CELL * 0.96, 1.0, CELL * 0.96)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	box.material = mat
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = COLS * ROWS
	mm.mesh = box
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mmi)


func half_extent() -> Vector2:
	return Vector2(COLS, ROWS) * CELL * 0.5


func cell_pos(i: int) -> Vector3:
	return Vector3(((i % COLS) + 0.5) * CELL - COLS * CELL * 0.5, 0.0, ((i / COLS) + 0.5) * CELL - ROWS * CELL * 0.5)


func index_at(p: Vector3) -> int:
	var x := int(floor((p.x + COLS * CELL * 0.5) / CELL))
	var z := int(floor((p.z + ROWS * CELL * 0.5) / CELL))
	if x < 0 or z < 0 or x >= COLS or z >= ROWS:
		return -1
	return z * COLS + x


func contains(p: Vector3) -> bool:
	return index_at(p) >= 0


func cell_height(i: int) -> float:
	match types[i]:
		SAND: return layers[i] * LAYER_H
		BRICK: return BRICK_H
		PYRAMID: return layers[i] * PYR_LAYER_H
	return 0.0


func surface_height(p: Vector3) -> float:
	var i := index_at(p)
	return cell_height(i) if i >= 0 else 0.0


# ── 스테이지 생성 ───────────────────────────────────────────
func generate(stage: int) -> void:
	var n := COLS * ROWS
	types.resize(n)
	layers.resize(n)
	hp.resize(n)
	max_hp.resize(n)
	shade.resize(n)
	is_final = stage >= GameState.MAX_STAGE
	needle_done = false
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.09

	for i in n:
		types[i] = SAND
		var nv := noise.get_noise_2d(i % COLS, i / COLS)
		layers[i] = clampi(SAND_LAYERS + int(round(nv * 1.5)), 1, SAND_LAYERS + 1)
		hp[i] = 0.0
		max_hp[i] = 0.0
		shade[i] = nv + rng.randf_range(-0.15, 0.15)

	if stage >= GameState.BRICK_START_STAGE:
		var ratio := clampf(0.12 + (stage - GameState.BRICK_START_STAGE) * 0.07, 0.0, 0.55)
		var target := int(n * ratio)
		var placed := 0
		var bhp := GameState.brick_hp(stage)
		var guard := 0
		while placed < target and guard < 2000:
			guard += 1
			var w := rng.randi_range(2, 6)
			var h := rng.randi_range(1, 4)
			var x0 := rng.randi_range(0, COLS - w)
			var z0 := rng.randi_range(0, ROWS - h)
			for z in range(z0, z0 + h):
				for x in range(x0, x0 + w):
					var i := z * COLS + x
					if types[i] == SAND:
						types[i] = BRICK
						hp[i] = bhp
						max_hp[i] = bhp
						placed += 1

	pyr_total = 0
	if is_final:
		var c := Vector2i(COLS / 2, ROWS / 2)
		var php := GameState.pyramid_block_hp()
		for i in n:
			var d := maxi(absi(i % COLS - c.x), absi(i / COLS - c.y))
			var lv := PYR_MAX_LAYERS - d
			if lv > 0:
				types[i] = PYRAMID
				layers[i] = lv
				hp[i] = php
				max_hp[i] = php
				pyr_total += lv
		needle_index = -1
	else:
		needle_index = rng.randi_range(0, n - 1)

	pyr_left = pyr_total
	total_cells = n
	remaining = n
	for i in n:
		_update_instance(i)
	progress_changed.emit(progress())


func progress() -> float:
	if is_final:
		return 1.0 - float(pyr_left) / maxf(1.0, pyr_total)
	return 1.0 - float(remaining) / maxf(1.0, total_cells)


func _update_instance(i: int) -> void:
	var p := cell_pos(i)
	var t := types[i]
	if t == EMPTY:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1, 0.001, 1)), p + Vector3(0, -0.05, 0)))
		return
	var h := cell_height(i)
	var col := Color.WHITE
	var sx := 1.0
	match t:
		SAND:
			col = SAND_DARK.lerp(SAND_LIGHT, clampf(shade[i] * 0.5 + 0.5, 0.0, 1.0))
			col = col.darkened(0.06 * (SAND_LAYERS + 1 - layers[i]))
		BRICK:
			col = BRICK_COLOR.darkened(0.35 * (1.0 - hp[i] / maxf(0.001, max_hp[i])))
			sx = 0.92
		PYRAMID:
			col = (PYR_A if layers[i] % 2 == 0 else PYR_B).darkened(0.3 * (1.0 - hp[i] / maxf(0.001, max_hp[i])))
	mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sx, h, sx)), p + Vector3(0, h * 0.5, 0)))
	mm.set_instance_color(i, col)


# ── 흡입 ──────────────────────────────────────────────────
func suck(center: Vector3, radius: float, damage: float, value: float) -> void:
	var hx := COLS * CELL * 0.5
	var hz := ROWS * CELL * 0.5
	var x0 := clampi(int(floor((center.x - radius + hx) / CELL)), 0, COLS - 1)
	var x1 := clampi(int(floor((center.x + radius + hx) / CELL)), 0, COLS - 1)
	var z0 := clampi(int(floor((center.z - radius + hz) / CELL)), 0, ROWS - 1)
	var z1 := clampi(int(floor((center.z + radius + hz) / CELL)), 0, ROWS - 1)
	var r2 := (radius + CELL * 0.35) * (radius + CELL * 0.35)
	var flat := Vector2(center.x, center.z)
	var gained := 0.0
	var points := PackedVector3Array()
	var found := false
	var found_pos := Vector3.ZERO

	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var i := z * COLS + x
			var t := types[i]
			if t == EMPTY:
				continue
			var p := cell_pos(i)
			if Vector2(p.x, p.z).distance_squared_to(flat) > r2:
				continue
			var top := p + Vector3(0, cell_height(i), 0)
			if t == SAND:
				layers[i] -= 1
				gained += value
				points.append(top)
				if layers[i] <= 0:
					types[i] = EMPTY
					remaining -= 1
					if i == needle_index and not needle_done:
						needle_done = true
						found = true
						found_pos = p
			else:
				hp[i] -= damage
				var col: Color = BRICK_COLOR if t == BRICK else PYR_A
				if hp[i] <= 0.0:
					if t == BRICK:
						types[i] = SAND
						layers[i] = 2
					else:
						layers[i] -= 1
						pyr_left -= 1
						hp[i] = max_hp[i]
						if layers[i] <= 0:
							types[i] = SAND
							layers[i] = 1
					block_hit.emit(top, true, col)
				else:
					block_hit.emit(top, false, col)
			_update_instance(i)

	progress_changed.emit(progress())
	if gained > 0.0:
		absorbed.emit(gained, center)
		sucked_from.emit(points)
	if found:
		needle_found.emit(found_pos)
	if is_final and pyr_total > 0 and pyr_left <= 0:
		pyr_total = 0
		pyramid_destroyed.emit()


func nearest_block(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	var f := Vector2(from.x, from.z)
	for i in types.size():
		if types[i] == EMPTY:
			continue
		var p := cell_pos(i)
		var d := Vector2(p.x, p.z).distance_squared_to(f)
		if types[i] != SAND:
			d *= 1.6
		if d < best_d:
			best_d = d
			best = p
	return best
