class_name SandField3D
extends Node3D
## 3D 모래밭.
## 스테이지 하나 = 라운드 3개. 가운데 네모 구역부터 열리고, 다 빨아들이면 구역이 넓어집니다.
## 마지막 라운드의 바깥 띠 어딘가에 바늘이 숨어 있습니다.
## 모래 칸은 둥근 모래 더미, 벽돌/피라미드는 박스로 그립니다 (각각 MultiMesh).
##
## ▶ 경도(hardness)
##   모래 더미마다 경도가 있고, 한 번 빨아들일 때마다 3 → 2 → 1 → 0 처럼 1씩 줄어듭니다.
##   줄어들 때마다 모래를 얻으므로, 경도가 높은 더미일수록 총 얻는 모래가 많습니다.
##   경도가 높을수록 더미가 높고 색이 진합니다. 스테이지가 오를수록 경도가 높아집니다.

signal absorbed(amount: float, world_pos: Vector3)
signal sucked_from(points: PackedVector3Array)       # 알갱이 효과용
signal block_hit(world_pos: Vector3, broken: bool, color: Color)
signal needle_found(world_pos: Vector3)
signal pyramid_destroyed
signal progress_changed(ratio: float)
signal round_cleared(r: int)

const COLS := 32
const ROWS := 32
const CELL := 0.5
const LAYER_H := 0.12          # 경도 1당 더미 높이
const HARD_MAX := 9            # 색 계산용 최대 경도
const BRICK_H := 0.55
const PYR_LAYER_H := 0.32
const PYR_MAX_LAYERS := 9
const ROUND_SIZES := [10, 20, 32]   # 라운드마다 열리는 네모 구역 크기(칸)

enum { EMPTY, SAND, BRICK, PYRAMID }

const SAND_LIGHT := Color(0.95, 0.83, 0.6)    # 경도 낮음
const SAND_DARK := Color(0.72, 0.5, 0.28)     # 경도 높음
const BRICK_COLOR := Color(0.72, 0.32, 0.22)
const PYR_A := Color(0.88, 0.73, 0.44)
const PYR_B := Color(0.8, 0.64, 0.36)

var types := PackedByteArray()
var layers := PackedInt32Array()   # 모래: 현재 경도 / 피라미드: 남은 층
var hard0 := PackedInt32Array()    # 처음 경도 (색깔용)
var hp := PackedFloat32Array()
var max_hp := PackedFloat32Array()
var shade := PackedFloat32Array()

var needle_index := -1
var needle_done := false
var is_final := false
var remaining := 0          # 현재 구역에 남은 칸
var active_total := 0
var pyr_total := 0
var pyr_left := 0
var pyr_top := 0            # 피라미드 맨 위 층 (이 층만 깎을 수 있음)
var round_num := 1
var active := Rect2i(0, 0, COLS, ROWS)
var _stage := 1
var _rng := RandomNumberGenerator.new()

var mm_sand := MultiMesh.new()    # 둥근 모래 더미
var mm_block := MultiMesh.new()   # 벽돌, 피라미드


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = make_grain_texture()
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(2.5, 2.5, 2.5)
	mat.roughness = 1.0

	var mound := SphereMesh.new()
	mound.radius = 0.5
	mound.height = 1.0
	mound.radial_segments = 14
	mound.rings = 7
	mound.material = mat
	_make_mm(mm_sand, mound)

	var box := BoxMesh.new()
	box.size = Vector3(CELL, 1.0, CELL)
	box.material = mat
	_make_mm(mm_block, box)


func _make_mm(m: MultiMesh, mesh: Mesh) -> void:
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.instance_count = COLS * ROWS
	m.mesh = mesh
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


## 모래 알갱이 느낌의 얼룩 텍스처 (밝은 바탕 + 어두운/밝은 점)
static func make_grain_texture() -> ImageTexture:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.08
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for y in size:
		for x in size:
			var v := 0.9 + noise.get_noise_2d(x, y) * 0.06
			var r := rng.randf()
			if r < 0.10:
				v -= rng.randf_range(0.12, 0.25)
			elif r < 0.16:
				v += rng.randf_range(0.05, 0.1)
			v = clampf(v, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.97, v * 0.92))
	return ImageTexture.create_from_image(img)


## 스테이지별 경도 범위
static func hardness_range(stage: int) -> Vector2i:
	var lo := 1 + (stage - 1) / 2
	var hi := 3 + (stage - 1)
	return Vector2i(lo, mini(hi, HARD_MAX))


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


func in_active(i: int) -> bool:
	return active.has_point(Vector2i(i % COLS, i / COLS))


func contains(p: Vector3) -> bool:
	var i := index_at(p)
	return i >= 0 and in_active(i)


func cell_height(i: int) -> float:
	match types[i]:
		SAND: return layers[i] * LAYER_H
		BRICK: return BRICK_H
		PYRAMID: return layers[i] * PYR_LAYER_H
	return 0.0


func surface_height(p: Vector3) -> float:
	var i := index_at(p)
	return cell_height(i) if i >= 0 else 0.0


static func round_rect(r: int) -> Rect2i:
	var size: int = ROUND_SIZES[clampi(r, 1, ROUND_SIZES.size()) - 1]
	return Rect2i((COLS - size) / 2, (ROWS - size) / 2, size, size)


func is_last_round() -> bool:
	return round_num >= GameState.ROUNDS


# ── 스테이지 생성 ───────────────────────────────────────────
## start_round: 이어하기용. 이전 라운드 구역은 이미 파낸 상태로 만듭니다.
func generate(stage: int, start_round: int) -> void:
	var n := COLS * ROWS
	types.resize(n)
	layers.resize(n)
	hard0.resize(n)
	hp.resize(n)
	max_hp.resize(n)
	shade.resize(n)
	is_final = stage >= GameState.MAX_STAGE
	needle_done = false
	needle_index = -1
	pyr_total = 0
	pyr_left = 0
	_stage = stage
	_rng.randomize()
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 0.09
	var hr := hardness_range(stage)

	for i in n:
		types[i] = SAND
		var nv := noise.get_noise_2d(i % COLS, i / COLS)
		# 노이즈로 단단한 지역/무른 지역이 뭉쳐서 나오도록
		var t := clampf(nv * 0.5 + 0.5 + _rng.randf_range(-0.15, 0.15), 0.0, 1.0)
		layers[i] = clampi(hr.x + int(round(t * (hr.y - hr.x))), hr.x, hr.y)
		hard0[i] = layers[i]
		hp[i] = 0.0
		max_hp[i] = 0.0
		shade[i] = nv + _rng.randf_range(-0.15, 0.15)

	if stage >= GameState.BRICK_START_STAGE:
		var ratio := clampf(0.12 + (stage - GameState.BRICK_START_STAGE) * 0.08, 0.0, 0.5)
		var target := int(n * ratio)
		var placed := 0
		var bhp := GameState.brick_hp(stage)
		var guard := 0
		while placed < target and guard < 2000:
			guard += 1
			var w := _rng.randi_range(2, 5)
			var h := _rng.randi_range(1, 3)
			var x0 := _rng.randi_range(0, COLS - w)
			var z0 := _rng.randi_range(0, ROWS - h)
			for z in range(z0, z0 + h):
				for x in range(x0, x0 + w):
					var i := z * COLS + x
					if types[i] == SAND:
						types[i] = BRICK
						hp[i] = bhp
						max_hp[i] = bhp
						placed += 1

	# 이어하기: 이미 끝낸 라운드 구역은 파낸 상태
	if start_round > 1:
		var done := round_rect(start_round - 1)
		for i in n:
			if done.has_point(Vector2i(i % COLS, i / COLS)):
				types[i] = EMPTY
	for i in n:
		_update_instance(i)
	set_round(start_round)


## 라운드 시작: 구역을 넓히고, 마지막 라운드면 바늘(또는 피라미드)을 놓습니다.
func set_round(r: int) -> void:
	round_num = r
	active = round_rect(r)
	if is_last_round():
		if is_final:
			_raise_pyramid()
		else:
			_place_needle()
	remaining = 0
	active_total = 0
	for i in types.size():
		if in_active(i):
			active_total += 1
			if types[i] != EMPTY:
				remaining += 1
	progress_changed.emit(progress())


func _place_needle() -> void:
	# 새로 열린 바깥 띠 구역 중 한 칸
	var inner: Rect2i = round_rect(round_num - 1) if round_num > 1 else Rect2i()
	var candidates: Array = []
	for i in types.size():
		var c := Vector2i(i % COLS, i / COLS)
		if active.has_point(c) and not inner.has_point(c) and types[i] != EMPTY:
			candidates.append(i)
	needle_index = candidates[_rng.randi_range(0, candidates.size() - 1)] if candidates.size() > 0 else -1


## 마지막 스테이지 마지막 라운드: 파낸 가운데 자리에 계단식 피라미드가 솟아오름
func _raise_pyramid() -> void:
	var c := Vector2i(COLS / 2, ROWS / 2)
	var php := GameState.pyramid_block_hp()
	pyr_total = 0
	for i in types.size():
		var d := maxi(absi(i % COLS - c.x), absi(i / COLS - c.y))
		var lv := PYR_MAX_LAYERS - d
		if lv > 0:
			types[i] = PYRAMID
			layers[i] = lv
			hp[i] = php
			max_hp[i] = php
			pyr_total += lv
			_update_instance(i)
	pyr_left = pyr_total
	pyr_top = PYR_MAX_LAYERS


func progress() -> float:
	if is_final and is_last_round():
		return 1.0 - float(pyr_left) / maxf(1.0, pyr_total)
	return 1.0 - float(remaining) / maxf(1.0, active_total)


func _update_instance(i: int) -> void:
	var p := cell_pos(i)
	var t := types[i]
	var hidden := Transform3D(Basis.from_scale(Vector3(0.001, 0.001, 0.001)), p + Vector3(0, -0.1, 0))
	if t == SAND:
		var h := cell_height(i)
		# 구의 위쪽 절반만 바닥 위로 나오게: 높이 h, 이웃과 살짝 겹치게 넓게
		var w := CELL * 1.5
		mm_sand.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(w, h * 2.0, w)), p))
		var hard := clampf(float(hard0[i] - 1) / float(HARD_MAX - 1), 0.0, 1.0)
		var col := SAND_LIGHT.lerp(SAND_DARK, hard).lightened(clampf(shade[i], -1.0, 1.0) * 0.06)
		mm_sand.set_instance_color(i, col)
		mm_block.set_instance_transform(i, hidden)
		return
	mm_sand.set_instance_transform(i, hidden)
	if t == EMPTY:
		mm_block.set_instance_transform(i, hidden)
		return
	var h2 := cell_height(i)
	var col2 := Color.WHITE
	var sx := 1.0
	var dmg := 1.0 - hp[i] / maxf(0.001, max_hp[i])
	if t == BRICK:
		col2 = BRICK_COLOR.darkened(0.35 * dmg)
		sx = 0.92
	else:
		col2 = (PYR_A if layers[i] % 2 == 0 else PYR_B).darkened(0.3 * dmg)
	mm_block.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sx, h2, sx)), p + Vector3(0, h2 * 0.5, 0)))
	mm_block.set_instance_color(i, col2)


# ── 흡입 ──────────────────────────────────────────────────
func suck(center: Vector3, radius: float, damage: float, value: float) -> void:
	var hx := COLS * CELL * 0.5
	var hz := ROWS * CELL * 0.5
	var x0 := clampi(int(floor((center.x - radius + hx) / CELL)), active.position.x, active.end.x - 1)
	var x1 := clampi(int(floor((center.x + radius + hx) / CELL)), active.position.x, active.end.x - 1)
	var z0 := clampi(int(floor((center.z - radius + hz) / CELL)), active.position.y, active.end.y - 1)
	var z1 := clampi(int(floor((center.z + radius + hz) / CELL)), active.position.y, active.end.y - 1)
	var r2 := (radius + CELL * 0.35) * (radius + CELL * 0.35)
	var flat := Vector2(center.x, center.z)
	var gained := 0.0
	var points := PackedVector3Array()
	var found := false
	var found_pos := Vector3.ZERO
	var pyr_changed := false

	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var i := z * COLS + x
			var t := types[i]
			if t == EMPTY:
				continue
			# 피라미드는 맨 위 평평한 층만 깎을 수 있음
			if t == PYRAMID and layers[i] < pyr_top:
				continue
			var p := cell_pos(i)
			if Vector2(p.x, p.z).distance_squared_to(flat) > r2:
				continue
			var top := p + Vector3(0, cell_height(i), 0)
			if t == SAND:
				# 경도 1 감소 = 모래 한 번 획득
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
			elif t == BRICK:
				hp[i] -= damage
				if hp[i] <= 0.0:
					types[i] = SAND
					layers[i] = maxi(1, hard0[i])
					block_hit.emit(top, true, BRICK_COLOR)
				else:
					block_hit.emit(top, false, BRICK_COLOR)
			else:
				hp[i] -= damage
				if hp[i] <= 0.0:
					# 피라미드 한 층이 모래가 되어 빨려 들어감
					layers[i] -= 1
					pyr_left -= 1
					pyr_changed = true
					hp[i] = max_hp[i]
					gained += value * 3.0
					points.append(top)
					points.append(top)
					if layers[i] <= 0:
						types[i] = EMPTY
						remaining -= 1
					block_hit.emit(top, true, PYR_A)
				else:
					block_hit.emit(top, false, PYR_A)
			_update_instance(i)

	if pyr_changed:
		_recalc_pyr_top()
	progress_changed.emit(progress())
	if gained > 0.0:
		absorbed.emit(gained, center)
		sucked_from.emit(points)
	if found:
		needle_found.emit(found_pos)
	elif is_final and is_last_round() and pyr_total > 0 and pyr_left <= 0:
		pyr_total = 0
		pyramid_destroyed.emit()
	elif remaining <= 0 and not is_last_round():
		round_cleared.emit(round_num)


func _recalc_pyr_top() -> void:
	var top := 0
	for i in types.size():
		if types[i] == PYRAMID and layers[i] > top:
			top = layers[i]
	pyr_top = top


func nearest_block(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	var f := Vector2(from.x, from.z)
	for z in range(active.position.y, active.end.y):
		for x in range(active.position.x, active.end.x):
			var i := z * COLS + x
			var t := types[i]
			if t == EMPTY or (t == PYRAMID and layers[i] < pyr_top):
				continue
			var p := cell_pos(i)
			var d := Vector2(p.x, p.z).distance_squared_to(f)
			if t != SAND:
				d *= 1.6
			if d < best_d:
				best_d = d
				best = p
	return best
