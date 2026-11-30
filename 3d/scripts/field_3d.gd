class_name SandField3D
extends Node3D
## 3D 모래밭 — 땅 위에 솟은 거대한 모래산을 위에서부터 빨아들입니다.
##
## ▶ 구조
##   칸(column)마다 여러 층이 쌓여 있고, 맨 위 층부터 한 층씩 깎아 내려갑니다.
##   가운데가 가장 높은 산 모양이라, 위에서부터 깎을수록 깎는 면이 점점 넓어집니다.
##   땅(높이 0) 밑으로는 못 팝니다. 표면은 칸 높이를 이어 붙인 하나의 매끈한 지형 메시.
##
## ▶ 층 재질
##   모래 (경도: 한 번 빨 때마다 3→2→1→0, 줄 때마다 모래 획득. 속으로 들어갈수록 경도↑)
##   벽돌 (2스테이지부터 산 아래쪽 속에 박혀 있음. 지금은 계속 누르면 깨짐 — 나중에 망치 기능으로 교체)
##   돌 피라미드 (마지막 스테이지: 모래산 속에 묻혀 있고, 드러나면 맨 위 층만 깎을 수 있음)
##
## ▶ 바늘: 산 아래쪽 깊은 층 어딘가에 숨어 있음. 그 층을 빨아들이면 발견.

signal absorbed(amount: float, world_pos: Vector3)
signal sucked_from(points: PackedVector3Array)
signal block_hit(world_pos: Vector3, broken: bool, color: Color)
signal needle_found(world_pos: Vector3)
signal pyramid_destroyed
signal progress_changed(ratio: float)
signal brick_reached

const N := 40                 # 한 변의 칸 수 (모래밭 20m × 20m)
const CELL := 0.5             # 칸 크기 (m)
const LAYER_H := 0.3          # 한 층 높이 (m)
const PYR_LAYERS := 14        # 마지막 스테이지 피라미드 높이(층)

enum { SAND, BRICK, STONE, ROCK }   # 층 재질 (ROCK = 바닥 암반, 못 팜)

const SAND_LIGHT := Color(0.86, 0.7, 0.47)
const SAND_DARK := Color(0.6, 0.4, 0.22)
const BRICK_COLOR := Color(0.7, 0.32, 0.22)
const STONE_A := Color(0.88, 0.74, 0.46)
const STONE_B := Color(0.8, 0.65, 0.38)
const ROCK_COLOR := Color(0.8, 0.65, 0.43)    # 다 치운 땅바닥 (바깥 사막 바닥과 비슷하게)

var top := PackedInt32Array()      # 칸의 현재 꼭대기 높이(층). 땅 = 0
var bottom := PackedInt32Array()   # 더 못 파는 바닥 높이 (땅 = 0)
var orig := PackedInt32Array()     # 처음 꼭대기 높이 (경도·색 계산용)
var pyr_h := PackedInt32Array()    # 마지막 스테이지: 이 높이 아래는 돌 피라미드
var cur := PackedFloat32Array()    # 맨 위 층의 남은 경도(모래) / 체력(벽돌·돌)
var shade := PackedFloat32Array()
var broken := PackedByteArray()   # 맨 위 벽돌 층이 깨져서 모래가 된 상태

var stage := 1
var depth_max := 10           # 산 꼭대기 높이(층)
var brick_level := -1         # 이 높이(층) 아래는 벽돌 (없으면 -1)
var is_final := false
var needle_col := -1
var needle_level := 0         # 바늘이 들어있는 층
var needle_done := false
var total_layers := 0
var removed_layers := 0
var pyr_top := -1             # 피라미드 맨 위 층 (이 층만 깎을 수 있음), 없으면 -1
var pyr_left := 0
var pyr_total := 0
var _brick_announced := false

var mesh_inst := MeshInstance3D.new()
var mat := StandardMaterial3D.new()
var mm_block := MultiMesh.new()    # 벽돌/돌 층은 박스로 덧그림
var _dirty := true
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true   # 색이 하얗게 날아가지 않도록
	mat.albedo_texture = make_grain_texture()
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(2.0, 2.0, 2.0)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_inst.material_override = mat
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_inst)

	var box := BoxMesh.new()
	box.size = Vector3(CELL * 0.94, LAYER_H, CELL * 0.94)
	box.material = mat
	mm_block.transform_format = MultiMesh.TRANSFORM_3D
	mm_block.use_colors = true
	mm_block.instance_count = N * N
	mm_block.mesh = box
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm_block
	add_child(mi)


## 모래 알갱이 느낌의 얼룩 텍스처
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


# ── 좌표 ──────────────────────────────────────────────────
func half() -> float:
	return N * CELL * 0.5


func col_pos(i: int) -> Vector3:
	return Vector3(((i % N) + 0.5) * CELL - half(), top[i] * LAYER_H, ((i / N) + 0.5) * CELL - half())


func index_at(p: Vector3) -> int:
	var x := int(floor((p.x + half()) / CELL))
	var z := int(floor((p.z + half()) / CELL))
	if x < 0 or z < 0 or x >= N or z >= N:
		return -1
	return z * N + x


func contains(p: Vector3) -> bool:
	return index_at(p) >= 0


func surface_height(p: Vector3) -> float:
	var i := index_at(p)
	return top[i] * LAYER_H if i >= 0 else 0.0


func max_surface() -> float:
	var m := -INF
	for i in top.size():
		m = maxf(m, top[i] * LAYER_H)
	return m


func min_surface() -> float:
	var m := INF
	for i in top.size():
		m = minf(m, top[i] * LAYER_H)
	return m


## 남은 모래산의 가장 높은 층
func peak_layers() -> int:
	var m := 0
	for i in top.size():
		m = maxi(m, top[i])
	return m


# ── 층 정보 ────────────────────────────────────────────────
## level = 층 번호 (그 층은 높이 level ~ level+1 사이)
func layer_type(i: int, level: int) -> int:
	if level < bottom[i]:
		return ROCK
	if is_final and level < pyr_h[i]:
		return STONE
	if level < brick_level and orig[i] - level > 3:   # 산 속(겉 3층 아래) 아래쪽에 벽돌
		return BRICK
	return SAND


func layer_max(i: int, level: int) -> float:
	match layer_type(i, level):
		SAND:
			var d := orig[i] - level      # 겉에서부터 몇 층 들어왔는지
			return float(1 + d / 6 + (stage - 1) / 2)    # 속으로 갈수록, 스테이지가 오를수록 단단
		BRICK:
			return GameState.brick_hp(stage)
		STONE:
			return GameState.pyramid_block_hp()
	return INF


func top_type(i: int) -> int:
	if top[i] <= bottom[i]:
		return ROCK
	var t := layer_type(i, top[i] - 1)
	if t == BRICK and broken[i] == 1:
		return SAND
	return t


func diggable(i: int) -> bool:
	var t := top_type(i)
	if t == ROCK:
		return false
	if t == STONE and top[i] - 1 < pyr_top:
		return false
	return true


# ── 스테이지 생성 ───────────────────────────────────────────
func generate(s: int) -> void:
	stage = s
	is_final = s >= GameState.MAX_STAGE
	depth_max = 30 + 5 * s            # 산 꼭대기 높이 (1스테이지 35층 ≈ 10.5m)
	var brick_frac: float = [0.0, 0.3, 0.4, 0.5, 0.35][clampi(s - 1, 0, 4)]
	brick_level = int(depth_max * brick_frac) if brick_frac > 0.0 else -1
	_brick_announced = false
	needle_done = false
	_rng.randomize()

	var n := N * N
	top.resize(n)
	bottom.resize(n)
	orig.resize(n)
	pyr_h.resize(n)
	cur.resize(n)
	shade.resize(n)
	broken.resize(n)
	broken.fill(0)
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 0.09
	var ridge := FastNoiseLite.new()
	ridge.seed = _rng.randi()
	ridge.frequency = 0.04
	var c := (N - 1) * 0.5
	total_layers = 0
	pyr_left = 0
	for i in n:
		var x := i % N
		var z := i / N
		var r := Vector2(x - c, z - c).length() / (N * 0.5)        # 0(가운데) ~ 1(가장자리)
		r += ridge.get_noise_2d(x, z) * 0.12                       # 산등성이가 울퉁불퉁하게
		var shape := pow(clampf(1.0 - r, 0.0, 1.0), 0.8)           # 불룩하게 쌓인 모래산
		var h := int(round(depth_max * shape + noise.get_noise_2d(x, z) * 2.5))
		if r < 1.0:
			h = maxi(h, 1)                                          # 가장자리까지 모래가 얇게 깔림
		h = maxi(h, 0)
		bottom[i] = 0
		pyr_h[i] = 0
		if is_final:
			var pd := int(maxf(absf(x - c), absf(z - c)))
			var ph := PYR_LAYERS - pd
			if ph > 0:
				pyr_h[i] = ph
				h = maxi(h, ph + 3)                                 # 피라미드는 모래 속에 묻혀 있음
				pyr_left += ph
		top[i] = h
		orig[i] = h
		shade[i] = noise.get_noise_2d(x * 2.0, z * 2.0)
		total_layers += h
	pyr_total = pyr_left
	pyr_top = PYR_LAYERS - 1 if is_final else -1
	for i in n:
		cur[i] = layer_max(i, top[i] - 1)

	needle_col = -1
	if not is_final:
		var cands: Array = []
		for i in n:
			if orig[i] >= depth_max * 0.4:
				cands.append(i)
		needle_col = cands[_rng.randi_range(0, cands.size() - 1)]
		var h2 := orig[needle_col]
		needle_level = _rng.randi_range(0, int(h2 * 0.5))          # 산 아래쪽 절반 어딘가

	removed_layers = 0
	_dirty = true
	progress_changed.emit(progress())


func progress() -> float:
	if is_final:
		return 1.0 - float(pyr_left) / maxf(1.0, pyr_total)
	return float(removed_layers) / maxf(1.0, total_layers)


# ── 흡입 ──────────────────────────────────────────────────
func suck(center: Vector3, radius: float, damage: float, value: float) -> void:
	var x0 := clampi(int(floor((center.x - radius + half()) / CELL)), 0, N - 1)
	var x1 := clampi(int(floor((center.x + radius + half()) / CELL)), 0, N - 1)
	var z0 := clampi(int(floor((center.z - radius + half()) / CELL)), 0, N - 1)
	var z1 := clampi(int(floor((center.z + radius + half()) / CELL)), 0, N - 1)
	var r2 := (radius + CELL * 0.35) * (radius + CELL * 0.35)
	var flat := Vector2(center.x, center.z)
	var gained := 0.0
	var points := PackedVector3Array()
	var found := false
	var found_pos := Vector3.ZERO
	var pyr_changed := false

	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var i := z * N + x
			if not diggable(i):
				continue
			var p := col_pos(i)
			if Vector2(p.x, p.z).distance_squared_to(flat) > r2:
				continue
			var t := top_type(i)
			var cleared := false
			if t == SAND:
				cur[i] -= 1.0          # 경도 1 감소
				gained += value
				points.append(p)
				cleared = cur[i] <= 0.0
			else:
				cur[i] -= damage
				var col: Color = BRICK_COLOR if t == BRICK else STONE_A
				cleared = cur[i] <= 0.0
				block_hit.emit(p, cleared, col)
				if cleared:
					if t == BRICK:
						# 벽돌이 깨지면 같은 자리에 모래 층이 됨 (나중에 망치 기능으로 바뀔 부분)
						broken[i] = 1
						cur[i] = float(1 + (stage - 1) / 2)
						cleared = false
						_dirty = true
						continue
					gained += value * 3.0
					points.append(p)
					pyr_left -= 1
					pyr_changed = true
			if cleared:
				top[i] -= 1
				broken[i] = 0
				removed_layers += 1
				if i == needle_col and top[i] == needle_level and not needle_done:
					needle_done = true
					found = true
					found_pos = col_pos(i)
				cur[i] = layer_max(i, top[i] - 1)
				if not _brick_announced and top_type(i) == BRICK:
					_brick_announced = true
					brick_reached.emit()
			_dirty = true

	if pyr_changed:
		_recalc_pyr_top()
	progress_changed.emit(progress())
	if gained > 0.0:
		absorbed.emit(gained, center)
		sucked_from.emit(points)
	if found:
		needle_found.emit(found_pos)
	elif is_final and pyr_left <= 0 and pyr_top >= 0:
		pyr_top = -1
		pyramid_destroyed.emit()


func _recalc_pyr_top() -> void:
	# 아직 남아 있는 돌 층 중 가장 높은 층 (위에 모래가 덮여 있어도 포함)
	var t := -1
	for i in top.size():
		var remain := mini(top[i], pyr_h[i])
		if remain > 0:
			t = maxi(t, remain - 1)
	pyr_top = t


## 고양이용: 가까우면서 높은 칸(위에서부터 파도록)
func nearest_block(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_s := INF
	var f := Vector2(from.x, from.z)
	for i in top.size():
		if not diggable(i):
			continue
		var p := col_pos(i)
		var s := Vector2(p.x, p.z).distance_to(f) - top[i] * LAYER_H * 3.0
		if top_type(i) == BRICK:
			s += 2.0
		if s < best_s:
			best_s = s
			best = p
	return best


# ── 그리기: 칸 높이를 이어 붙인 지형 메시 ─────────────────────────
func _process(_d: float) -> void:
	if _dirty:
		_dirty = false
		_rebuild()


func _col_color(i: int) -> Color:
	match top_type(i):
		SAND:
			var d := orig[i] - (top[i] - 1)      # 겉에서 얼마나 들어왔는지
			var k := clampf(float(d) / 18.0, 0.0, 1.0)
			return SAND_LIGHT.lerp(SAND_DARK, k * 0.8).lightened(shade[i] * 0.05)
		BRICK:
			return BRICK_COLOR.lerp(Color(0.85, 0.7, 0.5), 0.15)
		STONE:
			return STONE_A
	return ROCK_COLOR


func _rebuild() -> void:
	var n1 := N + 1
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(n1 * n1 + N * N)
	cols.resize(n1 * n1 + N * N)
	# 모서리 점: 주변 칸 높이 평균 (바깥은 땅 높이 0)
	for cz in n1:
		for cx in n1:
			var h := 0.0
			var cnt := 0
			var col := Color(0, 0, 0)
			var ccnt := 0
			for dz in [-1, 0]:
				for dx in [-1, 0]:
					var x: int = cx + dx
					var z: int = cz + dz
					if x >= 0 and z >= 0 and x < N and z < N:
						var i := z * N + x
						h += top[i] * LAYER_H
						col += _col_color(i)
						ccnt += 1
					cnt += 1
			verts[cz * n1 + cx] = Vector3(cx * CELL - half(), h / cnt, cz * CELL - half())
			cols[cz * n1 + cx] = col / float(maxi(1, ccnt)) if ccnt > 0 else SAND_LIGHT
	# 가운데 점: 칸 높이 그대로
	var base := n1 * n1
	for i in N * N:
		verts[base + i] = col_pos(i)
		cols[base + i] = _col_color(i)

	var idx := PackedInt32Array()
	idx.resize(N * N * 12)
	var k := 0
	for z in N:
		for x in N:
			var a := z * n1 + x
			var b := a + 1
			var c := a + n1 + 1
			var d := a + n1
			var m := base + z * N + x
			for tri in [[a, b, m], [b, c, m], [c, d, m], [d, a, m]]:
				idx[k] = tri[0]
				idx[k + 1] = tri[1]
				idx[k + 2] = tri[2]
				k += 3

	# 법선
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for t in range(0, idx.size(), 3):
		var p0 := verts[idx[t]]
		var p1 := verts[idx[t + 1]]
		var p2 := verts[idx[t + 2]]
		var fn := (p2 - p0).cross(p1 - p0)
		normals[idx[t]] += fn
		normals[idx[t + 1]] += fn
		normals[idx[t + 2]] += fn
	for v in normals.size():
		normals[v] = normals[v].normalized() if normals[v].length_squared() > 0.0 else Vector3.UP

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh_inst.mesh = am

	# 벽돌/돌 층은 박스로 덧그려서 블록처럼 보이게
	var hidden := Transform3D(Basis.from_scale(Vector3(0.001, 0.001, 0.001)), Vector3(0, -50, 0))
	for i in N * N:
		var t := top_type(i)
		if t == BRICK or t == STONE:
			var p := col_pos(i)
			var dmg := 1.0 - cur[i] / maxf(0.001, layer_max(i, top[i] - 1))
			var col: Color = BRICK_COLOR if t == BRICK else (STONE_A if (top[i] % 2) == 0 else STONE_B)
			mm_block.set_instance_transform(i, Transform3D(Basis(), p - Vector3(0, LAYER_H * 0.5, 0)))
			mm_block.set_instance_color(i, col.darkened(0.35 * dmg))
		else:
			mm_block.set_instance_transform(i, hidden)
