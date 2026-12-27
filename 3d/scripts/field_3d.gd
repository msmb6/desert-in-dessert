class_name SandField3D
extends Node3D
## 3D 모래밭 — 거대한 삼각형(원뿔) 모래산. 빨아들이면 위의 모래가 흘러내려 와서
## 산은 항상 삼각형을 유지한 채 조금씩 낮아집니다.
##
## ▶ 흘러내림 (모래 안식각)
##   이웃 칸과의 높이 차이가 MAX_SLOPE 층보다 크면, 높은 칸의 모래가 한 층씩 낮은 칸으로 흘러내립니다.
##   밑동을 빨면 위에서 모래가 쏟아져 내려오고, 그게 연쇄적으로 위로 번져 갑니다.
##
## ▶ 층 구성 (칸마다 아래부터)
##   [고정된 단단한 층: 벽돌 또는 돌 피라미드]  +  [그 위의 모래]
##   - 모래만 흘러내립니다. 벽돌·돌은 제자리에 고정.
##   - 벽돌: 2스테이지부터 산 속 아래쪽에 박혀 있음. 계속 누르면 깨져서 모래가 됨 (나중에 망치 기능으로 교체)
##   - 돌 피라미드: 마지막 스테이지. 맨 위 층만 깎을 수 있음
##   - 모래 경도: 한 번 빨 때마다 3→2→1→0. 많이 치울수록(산 속 모래일수록) 단단해짐
##
## ▶ 바늘: 산 정중앙 밑바닥. 모래가 계속 가운데로 흘러드니 결국 거의 다 치워야 나옴 (과정을 즐기는 게임)
##
## ▶ 그리기: 지형을 CHUNK×CHUNK 칸 조각으로 나눠, 바뀐 조각만 다시 만듭니다.

signal absorbed(amount: float, world_pos: Vector3)
signal sucked_from(points: PackedVector3Array)
signal block_hit(world_pos: Vector3, broken: bool, color: Color)
signal block_bounced(world_pos: Vector3)      # 드릴이 아닌 도구가 벽돌·돌에 닿음 (안 깨짐, 12/23)
signal needle_found(world_pos: Vector3)
signal pyramid_destroyed
signal crumbled   # 피라미드 남은 돌이 한꺼번에 무너짐
signal progress_changed(ratio: float)
signal brick_reached
signal sand_slid(world_pos: Vector3)   # 흘러내림 연출용
signal altar_sealed(world_pos: Vector3)   # 제단에 닿았지만 미우의 부탁이 남아 아직 안 깨어남

## 제단 문: 그 장의 미우의 부탁을 다 들어줘야 제단이 깨어남 (12/15 — 삽이 너무 빨리 제단에 닿아 부탁 도중 다음 산으로 넘어가던 것)
var gate_open := true
var _sealed_told := false

func _gate_ok() -> bool:
	if gate_open:
		return true
	if not _sealed_told:
		_sealed_told = true
		altar_sealed.emit.call_deferred(col_pos(needle_col))
	return false

## 문이 열린 뒤 이미 파 놓은 제단을 확인 (main이 주기적으로 부름)
func check_needle() -> void:
	if needle_col >= 0 and not needle_done and gate_open and top[needle_col] <= 0:
		needle_done = true
		needle_found.emit(col_pos(needle_col))

const N := 72                 # 한 변의 칸 수
const CELL := 0.4             # 칸 크기 (m) → 밭 28.8m
const LAYER_H := 0.3          # 한 층 높이 (m)
const CHUNK := 12             # 그리기 조각 크기 (칸)
const MAX_SLOPE := 2          # 이웃과 이 층수보다 높이 차이가 나면 흘러내림 (안식각)
const MESH_PER_FRAME := 2     # 한 프레임에 다시 만드는 그리기 조각 수 (12/18: 조각 하나 3ms → 0.8ms라 2개로, 파인 자리가 늦게 보이던 것 줄임)
var _full_rebuild := false    # 새 산을 만들었을 땐 한 번에 전부 (조각조각 나타나지 않게)
const SLIDES_PER_FRAME := 600 # 한 프레임에 처리할 흘러내림 검사 수 (클수록 빨리 무너짐)
const PYR_LAYERS := 20        # 마지막 스테이지 피라미드 높이(층)
## 피라미드는 계단처럼 위에서부터 깨짐 — 예전엔 '전체 맨 위 층'만 깰 수 있어서 먼 곳 한 칸이 전부 막았음(봇: 1%에 50초)
## → 옆 칸보다 2층 넘게 낮아지지 않게만 (12/16)
const PYR_SLACK := 2

enum { SAND, BRICK, STONE, ROCK }

const SAND_LIGHT := Color(0.86, 0.7, 0.47)
const SAND_DARK := Color(0.66, 0.48, 0.28)
const BRICK_COLOR := Color(0.7, 0.32, 0.22)
const STONE_A := Color(0.93, 0.89, 0.78)   # 12/18: 예전 색(0.88,0.74,0.46)은 모래(0.86,0.70,0.47)와 거의 같아 피라미드가 안 보였음 → 연회색 석회암
const STONE_B := Color(0.79, 0.74, 0.63)
const ROCK_COLOR := Color(0.8, 0.65, 0.43)    # 다 치운 땅바닥 (바깥 사막과 비슷하게)

var top := PackedInt32Array()      # 칸의 현재 꼭대기 높이(층). 땅 = 0
var solid := PackedInt32Array()    # 아래쪽 고정 층 높이 (벽돌/돌). 그 위가 모래
var solid_type := PackedByteArray()# BRICK 또는 STONE
var cur := PackedFloat32Array()    # 맨 위 층의 남은 경도(모래) / 체력(벽돌·돌)
var orig_top := PackedInt32Array() # 처음 높이 (깊이 경도 계산용)
var shade := PackedFloat32Array()

var stage := 1
var depth_max := 40           # 산 꼭대기 높이(층)
var is_final := false
var sand_total := 0           # 처음 모래 층 수 (벽돌이 깨져 생긴 모래 포함해서 늘어남)
var sand_removed := 0
var needle_col := -1
var needle_done := false
var pyr_top := -1             # 피라미드 맨 위 층 (이 층만 깎을 수 있음), 없으면 -1
var pyr_left := 0
var pyr_total := 0
var pyr_destroyed := false   # 끝판 클리어 신호를 이미 보냈는지 (저장 안 함 — 불러온 뒤 0이면 다시 한 번 보냄)
var peak := 0                 # 남은 가장 높은 층 (캐시)
var _peak_dirty := false
var _pyr_dirty := false
var _peak_cd := 0.0
var _brick_announced := false

var _queue := PackedInt32Array()   # 흘러내림 검사할 칸
var _qhead := 0                    # 큐 앞쪽 위치 (앞에서 빼는 비용을 없애려고 인덱스로 관리)
var _queued := PackedByteArray()
var _slide_fx_cd := 0.0

var mat := ShaderMaterial.new()
var chunks: Array = []
var chunk_dirty := PackedByteArray()
var _mesh_todo: Array[int] = []      # 이번 묶음에서 아직 안 만든 조각
var _mesh_ready := {}                 # 만들어 두고 끼우기를 기다리는 조각 (번호 -> ArrayMesh)
var _mesh_top := PackedInt32Array()                  # 이번 묶음을 시작한 순간의 칸 높이
var _mesh_quota := 2
var mm_block := MultiMesh.new()    # 벽돌/돌 층은 박스로 덧그림
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var sh := Shader.new()      # 땅(backdrop.gd)과 같은 알갱이 무늬 + 칸마다의 색
	sh.code = "shader_type spatial;
render_mode cull_disabled, diffuse_burley;
" + Backdrop.GRAIN + "
uniform sampler2D wet : repeat_disable, filter_linear, hint_default_black;      // 방금 판 자리 (칸마다 0~1)
uniform float wide = 28.8;
varying vec3 at;
void vertex(){ at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec3 tint = mix(vec3(1.0), vec3(0.97, 0.90, 0.81), smoothstep(0.1, 3.0, at.y));      // 산은 땅보다 붉게 (같은 색이면 묻혀 보임)
	ALBEDO = COLOR.rgb * tint * sand_grain(at.xz + at.y * vec2(0.6, 0.35));
	ALBEDO *= mix(vec3(1.0), vec3(0.72, 0.60, 0.50), texture(wet, at.xz / wide + 0.5).r);
	ROUGHNESS = 1.0;
}"
	mat.shader = sh
	mat.set_shader_parameter("grain", make_grain_texture())
	mat.set_shader_parameter("wide", N * CELL)
	_wet.resize(N * N)
	_wet_tex = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_R8, _wet))
	mat.set_shader_parameter("wet", _wet_tex)
	var nc := N / CHUNK
	for k in nc * nc:
		var mi := MeshInstance3D.new()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # 해(55도)보다 완만해서 바깥엔 그림자가 안 지고, 제 몸에만 검은 얼룩·빗금이 졌음 (12/26)
		add_child(mi)
		chunks.append(mi)
	chunk_dirty.resize(nc * nc)

	var box := BoxMesh.new()
	box.size = Vector3(CELL * 0.94, LAYER_H, CELL * 0.94)
	var bm: ShaderMaterial = mat.duplicate()      # 벽돌·돌은 안 젖음
	bm.set_shader_parameter("wet", null)
	box.material = bm
	mm_block.transform_format = MultiMesh.TRANSFORM_3D
	mm_block.use_colors = true
	mm_block.instance_count = N * N
	mm_block.mesh = box
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm_block
	add_child(mmi)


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
	img.generate_mipmaps()      # 먼 땅이 자글거리고 줄무늬가 지던 것 (12/26)
	return ImageTexture.create_from_image(img)


# ── 좌표 ──────────────────────────────────────────────────
static func half() -> float:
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
	return peak * LAYER_H


# ── 층 정보 ────────────────────────────────────────────────
func top_type(i: int) -> int:
	if top[i] <= 0:
		return ROCK
	if top[i] > solid[i]:
		return SAND
	return solid_type[i]


func sand_hardness() -> float:
	# 많이 치울수록(산 속 모래일수록) 단단해짐 + 스테이지 보정
	# (12/22 시뮬: 2회차는 산 경도를 그대로 둬도 1회차의 약 53% — 조사 목표 '절반쯤'이라 회차 경도 보정은 안 함)
	# 12/22: 4장만 3장 경도로 낮췄다가 되돌림 — 실측(봇)으로 4장이 6분 만에 끝났음 (낮의 시뮬이 틀렸음)
	return float(1 + int(progress() * 3.0)) * pow(1.8, stage - 1) * (1.5 if GameState.loop_rule() == "gold" else 1.0)


## 깊이 보정: 산 밑바닥(제단 쪽)으로 갈수록 모래가 다져져 단단함 → 제단까지 파는 데 시간이 걸리게
func sand_hardness_at(i: int) -> float:
	# 이 칸을 처음 높이에서 얼마나 파 내려갔는지 (흘러내려 쌓인 모래는 0 쪽)
	var depth := 1.0 - float(top[i]) / maxf(1.0, float(orig_top[i]))
	var extra := int(clampf(depth, 0.0, 1.0) * 3.0)
	return ceilf(sand_hardness() + float(maxi(0, extra - int(progress() * 3.0))))


func layer_max(i: int) -> float:
	match top_type(i):
		SAND: return sand_hardness_at(i)
		BRICK: return GameState.brick_hp(stage)
		STONE: return GameState.pyramid_block_hp()
	return INF


func diggable(i: int) -> bool:
	var t := top_type(i)
	if t == ROCK:
		return false
	if t == STONE:
		# 계단처럼: 옆 칸 돌이 나보다 PYR_SLACK층 넘게 높으면 아직 못 깸 (전체 맨 위 층 기준이면 먼 곳 한 칸이 전부 막음)
		var x := i % N
		var z := i / N
		var lim := solid[i] - 1 + PYR_SLACK
		if x > 0 and solid_type[i - 1] == STONE and solid[i - 1] > lim: return false
		if x < N - 1 and solid_type[i + 1] == STONE and solid[i + 1] > lim: return false
		if z > 0 and solid_type[i - N] == STONE and solid[i - N] > lim: return false
		if z < N - 1 and solid_type[i + N] == STONE and solid[i + N] > lim: return false
	return true


# ── 스테이지 생성 ───────────────────────────────────────────
func generate(s: int) -> void:
	GameState.field_hold = false
	_wet.fill(0)
	_wet_on.clear()
	if _wet_tex:
		_wet_tex.update(Image.create_from_data(N, N, false, Image.FORMAT_R8, _wet))
	stage = s
	is_final = s >= GameState.MAX_STAGE
	depth_max = 40 + 6 * s            # 산 꼭대기 높이 (1스테이지 46층 ≈ 13.8m)
	# 맨 처음엔 '연습 모래 더미': 작고 낮아서 삽으로 금방 파짐 (12/15 "튜토리얼 모래산은 금방 파져야")
	_sealed_told = false
	mini_pile = false   # 연습 더미 없앰 — 너무 빨리 끝나서 튜토리얼은 1장 산에서 그대로 (12/16)
	if mini_pile:
		depth_max = 7     # 시험(12/15): 12층이면 산을 고루 파는 사람은 3분이 넘게 걸림 → 7층 + 더 좁게
	# 벽돌은 3장부터 (12/17: 2장 산에도 벽돌 심이 있어서 2장에 드릴이 열리고, '3장 드릴·벽돌' 순서가 어긋났음)
	var brick_frac: float = [0.0, 0.0, 0.42, 0.0][clampi(s - 1, 0, 3)]
	_brick_announced = false
	needle_done = false
	_rng.randomize()

	var n := N * N
	top.resize(n)
	solid.resize(n)
	solid_type.resize(n)
	cur.resize(n)
	orig_top.resize(n)
	shade.resize(n)
	_queued.resize(n)
	_queued.fill(0)
	_queue = PackedInt32Array()
	_qhead = 0
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 0.07
	var ridge := FastNoiseLite.new()
	ridge.seed = _rng.randi()
	ridge.frequency = 0.03
	var c := (N - 1) * 0.5
	sand_total = 0
	sand_removed = 0
	pyr_left = 0
	pyr_destroyed = false
	for i in n:
		var x := i % N
		var z := i / N
		var r := Vector2(x - c, z - c).length() / (N * 0.5)        # 0(가운데) ~ 1(가장자리)
		if mini_pile:
			r *= 3.6
		r += ridge.get_noise_2d(x, z) * 0.06
		var shape := clampf(1.0 - r, 0.0, 1.0)                     # 원뿔 = 삼각형 단면
		var h := maxi(0, int(round(depth_max * shape + noise.get_noise_2d(x, z) * 1.5)))
		var sh := 0
		var st := BRICK
		if is_final:
			var pd := int(maxf(absf(x - c), absf(z - c)))
			sh = maxi(0, PYR_LAYERS - pd)                           # 계단식 돌 피라미드
			st = STONE
			# 모래에 살짝 묻혀 있음 — 예전엔 64층 산 아래 묻혀서 바깥 돌 위에 모래 30층+ → 끝판이 '모래 파기'로 늘어짐(봇 1%에 2분, 12/16)
			h = sh + 3 + int(round(depth_max * 0.13 * shape + noise.get_noise_2d(x, z) * 1.5))   # 12/18: 꼭대기 위 16층 → 약 11층 (봇 기준 모래만 8분 걷던 것)
			pyr_left += sh
			if pd >= PYR_LAYERS:
				# 12/23 사용자: 3→4장으로 갈수록 벽돌이 많아지게 — 피라미드 둘레에 무너진 벽돌 유적
				# (종류는 자리로만 정해짐: 저장본엔 solid_type이 없어서 불러올 때 다시 계산됨)
				st = BRICK
				var ruin := noise.get_noise_2d(x * 2.2 + 90.0, z * 2.2)
				if ruin > 0.02 and h > 3:
					sh = 2 + int(ruin * 14.0)
					h = sh + 2 + int(depth_max * 0.06 * shape)
		elif brick_frac > 0.0:
			# 산 속 아래쪽에 벽돌 덩어리 (가운데일수록 높게, 울퉁불퉁)
			var core := depth_max * brick_frac * clampf(1.0 - r * 1.6, 0.0, 1.0)
			sh = clampi(int(core + noise.get_noise_2d(x * 3.0, z * 3.0) * 3.0), 0, maxi(0, h - 3))
		top[i] = h
		orig_top[i] = h
		solid[i] = sh
		solid_type[i] = st
		sand_total += h - sh
		shade[i] = noise.get_noise_2d(x * 2.0, z * 2.0)
	_edges = PackedFloat32Array()
	pyr_total = pyr_left
	pyr_top = PYR_LAYERS - 1 if is_final else -1
	for i in n:
		cur[i] = layer_max(i)

	# 바늘: 정중앙 밑바닥 (조금만 어긋나게)
	needle_col = -1
	if not is_final:
		var nx := int(c) + _rng.randi_range(-1, 1)
		var nz := int(c) + _rng.randi_range(-1, 1)
		needle_col = nz * N + nx

	_recalc_peak()
	_update_all_caps()
	chunk_dirty.fill(1)
	_full_rebuild = true
	progress_changed.emit(progress())


# ── 저장 / 불러오기 (새로고침해도 파던 산이 그대로 남게) ──────────────
const SAVE_PATH := "user://field.save"

func save_state() -> void:
	if GameState.field_hold or needle_done or (is_final and pyr_left <= 0 and not GameState.resting):
		return   # 제단이 깨어나는 중(다음 스테이지로 넘어가기 직전)엔 저장하지 않음 — 다시 열면 그 직전부터
	var d := {
		"stage": stage, "top": Marshalls.raw_to_base64(top.to_byte_array()),
		"solid": Marshalls.raw_to_base64(solid.to_byte_array()),
		"cur": Marshalls.raw_to_base64(cur.to_byte_array()),
		"sand_total": sand_total, "sand_removed": sand_removed, "needle_col": needle_col,
		"needle_done": needle_done, "pyr_top": pyr_top, "pyr_left": pyr_left, "mini": mini_pile,
	}
	var f := FileAccess.open(GameState.file_path(SAVE_PATH), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()
	else:
		push_warning("field save failed: %s" % FileAccess.get_open_error())
	if not _save_logged:
		_save_logged = true
		print("[field] 산 상태 저장 (%d칸, 진행 %d%%)" % [top.size(), int(progress() * 100.0)])


var _save_logged := false
var mini_pile := false     # 연습 모래 더미인지

## generate(stage) 뒤에 부름. 저장된 같은 스테이지 산이 있으면 덮어씀
func load_state() -> bool:
	if not FileAccess.file_exists(GameState.file_path(SAVE_PATH)):
		return false
	var f := FileAccess.open(GameState.file_path(SAVE_PATH), FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY or int(d.get("stage", -1)) != stage or bool(d.get("needle_done", false)) \
			or bool(d.get("mini", false)) != mini_pile:
		return false
	var t := Marshalls.base64_to_raw(String(d["top"])).to_int32_array()
	var so := Marshalls.base64_to_raw(String(d["solid"])).to_int32_array()
	var cu := Marshalls.base64_to_raw(String(d.get("cur", ""))).to_float32_array()
	if t.size() != top.size() or so.size() != solid.size():
		return false
	top = t
	solid = so
	if cu.size() == cur.size():
		cur = cu
	else:      # 저장 코드로 옮겨 온 산: 맨 위 층은 성한 것으로 (자동 작업 114)
		for i in top.size():
			cur[i] = layer_max(i)
	sand_total = int(d["sand_total"])
	sand_removed = int(d["sand_removed"])
	needle_col = int(d["needle_col"])
	needle_done = bool(d["needle_done"])
	pyr_top = int(d["pyr_top"])
	pyr_left = int(d["pyr_left"])
	pyr_destroyed = is_final and GameState.resting      # 무한 모드에서 쉬는 중 = 이미 무너진 피라미드 (다시 열어도 엔딩이 또 뜨지 않게)
	_recalc_peak()
	_update_all_caps()
	chunk_dirty.fill(1)
	_full_rebuild = true
	# 흘러내리던 중에 저장된 칸은 불러온 뒤 다시 검사 안 해서 가파른 모래 기둥으로 남던 것 (12/18)
	_queued.fill(0)
	_queue = PackedInt32Array()
	_qhead = 0
	for i in top.size():
		_enqueue(i)
	progress_changed.emit(progress())
	return true


static func clear_save() -> void:
	if FileAccess.file_exists(GameState.file_path(SAVE_PATH)):
		DirAccess.remove_absolute(GameState.file_path(SAVE_PATH))


## 마지막 산: 피라미드 꼭대기(가운데)를 덮은 모래가 몇 층 남았는지 (돌을 하나도 안 깼을 때 안내용)
func pyr_cover_left() -> int:
	if not is_final:
		return 0
	var c := (N - 1) / 2
	var i := c * N + c
	return maxi(0, top[i] - solid[i])


## 피라미드 마지막 몇 %: 남은 돌 몇 칸 찾아 헤매는 꼬리(봇: 마지막 10%에 3분 반) 대신 한꺼번에 무너짐 (12/16)
const CRUMBLE_AT := 0.12   # 12/21: 0.04였을 땐 80%대부터 모래 밑 돌 찾기만 10분 (봇) → 88%에서 나머지가 무너짐

func _crumble_rest(value: float) -> float:
	var g := 0.0
	for i in top.size():
		if solid_type[i] == STONE and solid[i] > 0:
			var k := solid[i]
			top[i] -= k
			solid[i] = 0
			pyr_left -= k
			g += value * 3.0 * float(k)
			cur[i] = layer_max(i)
			_enqueue_around(i)
			_mark_dirty(i)
			_update_cap(i)
	pyr_left = 0
	crumbled.emit()
	return g


## 디버그: 피라미드를 덮은 모래를 걷고 남은 돌을 한꺼번에 무너뜨림 (엔딩 흐름 시험)
## 디버그: 피라미드 위 모래만 걷기 (피라미드 모양·색 확인용, 12/18)
func debug_strip_sand() -> void:
	for i in top.size():
		if top[i] > solid[i] and solid[i] > 0:
			sand_removed += top[i] - solid[i]
			top[i] = solid[i]
			_mark_dirty(i)
			_update_cap(i)
	_recalc_pyr_top()
	progress_changed.emit(progress())


func debug_crumble_all() -> void:
	for i in top.size():
		if top[i] > solid[i]:
			sand_removed += top[i] - solid[i]
			top[i] = solid[i]
			_mark_dirty(i)
			_update_cap(i)
	var g := _crumble_rest(1.0)
	_recalc_pyr_top()
	progress_changed.emit(progress())
	absorbed.emit(g, Vector3.ZERO)
	if not pyr_destroyed:
		pyr_destroyed = true
		pyr_top = -1
		pyramid_destroyed.emit()


## 시험용: 지금 바로 깰 수 있는(모래가 걷힌) 피라미드 돌 칸 수
func diggable_stone_count() -> int:
	var n := 0
	for i in top.size():
		if top_type(i) == STONE and diggable(i):
			n += 1
	return n


func progress() -> float:
	if is_final:
		return 1.0 - float(pyr_left) / maxf(1.0, pyr_total)
	return clampf(float(sand_removed) / maxf(1.0, sand_total), 0.0, 1.0)


# ── 방금 판 자리 ──────────────────────────────────────────
## 파면 그 자리가 속모래처럼 짙어졌다가 몇 초에 걸쳐 마름. 옆 모래가 바로 흘러내려 메우니 8초를 파도 산이 그대로처럼 보였음 (자동 작업 189)
const WET_SEC := 6.0
var _wet := PackedByteArray()
var _wet_on := {}                 # 아직 덜 마른 칸
var _wet_tex: ImageTexture
var _wet_t := 0.0

func _mark_wet(center: Vector3, radius: float) -> void:
	var r := maxf(radius, 0.55) + CELL * 0.5
	var full := 408.0 if radius < 0.6 else 115.0      # 삽은 뚜렷하게, 청소기·고양이는 옅게 (넓은 자리가 겹치면 얼룩처럼 보임)
	var k := int(ceilf(r / CELL))
	var c := index_at(center)
	if c < 0:
		return
	for dz in range(-k, k + 1):
		for dx in range(-k, k + 1):
			var x := c % N + dx
			var z := c / N + dz
			if x < 0 or z < 0 or x >= N or z >= N:
				continue
			var i := z * N + x
			var p := col_pos(i)
			var v := int(clampf(full * (1.0 - Vector2(p.x - center.x, p.z - center.z).length() / r), 0.0, 255.0))
			if v > _wet[i]:
				_wet[i] = v
				_wet_on[i] = true


func _dry(delta: float) -> void:
	_wet_t += delta
	if _wet_t < 0.1 or _wet_on.is_empty():
		return
	var d := int(ceilf(255.0 * _wet_t / WET_SEC))
	_wet_t = 0.0
	for i in _wet_on.keys():
		_wet[i] = maxi(0, _wet[i] - d)
		if _wet[i] == 0:
			_wet_on.erase(i)
	_wet_tex.update(Image.create_from_data(N, N, false, Image.FORMAT_R8, _wet))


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
	var bounced := false
	var bounce_pos := Vector3.ZERO

	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var i := z * N + x
			if not diggable(i):
				continue
			var p := col_pos(i)
			if Vector2(p.x, p.z).distance_squared_to(flat) > r2:
				continue
			var t := top_type(i)
			if t != SAND and damage <= 0.0:
				bounced = true          # 12/23 사용자: 벽돌은 드릴로만 — 청소기·삽은 모래만
				bounce_pos = p
				continue
			if t == SAND:
				cur[i] -= 1.0          # 경도 1 감소 = 모래 한 번 획득
				gained += value
				points.append(p)
				if cur[i] <= 0.0:
					top[i] -= 1
					sand_removed += 1
					cur[i] = layer_max(i)
					_enqueue_around(i)   # 주변 모래가 흘러내릴 수 있음
					if not _brick_announced and top_type(i) == BRICK:
						_brick_announced = true
						brick_reached.emit()
			else:
				cur[i] -= damage
				var col: Color = BRICK_COLOR if t == BRICK else STONE_A
				var cleared := cur[i] <= 0.0
				var crushed := false
				block_hit.emit(p, cleared, col)
				if cleared:
					solid[i] -= 1        # 고정 층이 하나 줄어듦
					if t == BRICK:
						crushed = true   # 부서진 벽돌 = 한 번에 빨려 들어오는 고운 모래 (단단한 모래로 바뀌면 같은 층을 두 번 파는 셈, 3장이 24분 걸림 12/23)
						sand_total += 1  # 깨진 벽돌은 그 자리에서 모래가 됨 (나중에 망치 기능으로 바뀔 부분)
					else:
						top[i] -= 1      # 돌은 빨려 들어감
						gained += 3.0 * GameState.player_sand_mult()   # 돌은 드릴로만 깨니 드릴의 낮은 모래 값과 상관없이 제값
						points.append(p)
						pyr_left -= 1
						pyr_changed = true
						_enqueue_around(i)
					cur[i] = 1.0 if crushed else layer_max(i)
			if i == needle_col and top[i] <= 0 and not needle_done and _gate_ok():
				needle_done = true
				found = true
				found_pos = col_pos(i)
			_mark_dirty(i)
			_update_cap(i)

	if bounced:
		block_bounced.emit(bounce_pos)
	if pyr_changed:
		if is_final and pyr_left > 0 and float(pyr_left) <= float(pyr_total) * CRUMBLE_AT:
			gained += _crumble_rest(1.0)
		_pyr_dirty = true    # 최적화(12/21): 흡입할 때마다 밭 전체를 훑던 것 → 꼭대기 높이처럼 0.3초에 한 번 (값은 표시용)
	progress_changed.emit(progress())
	if gained > 0.0:
		_mark_wet(center, radius)
		absorbed.emit(gained, center)
		sucked_from.emit(points)
	if found:
		needle_found.emit(found_pos)
	elif is_final and pyr_left <= 0 and not pyr_destroyed:
		# (12/16 버그) 예전엔 'pyr_top >= 0'을 봤는데 바로 위에서 _recalc_pyr_top()이 -1로 만들어서 끝판 클리어가 안 떴음
		pyr_destroyed = true
		pyr_top = -1
		pyramid_destroyed.emit()


## 필살기 '대지진': 모래가 드러난 모든 칸에서 겉의 한 층을 한꺼번에 빨아들임 (벽돌·돌은 그대로)
## 얻는 모래 = 그 층을 다 깎는 데 들었을 흡입 횟수(경도)만큼
func quake() -> void:
	var gained := 0.0
	var points := PackedVector3Array()
	var found := false
	var found_pos := Vector3.ZERO
	for i in top.size():
		if top_type(i) != SAND or not diggable(i):
			continue
		gained += maxf(1.0, cur[i])
		top[i] -= 1
		sand_removed += 1
		cur[i] = layer_max(i)
		_enqueue_around(i)
		_mark_dirty(i)
		_update_cap(i)
		if i % 23 == 0:
			points.append(col_pos(i))
		if i == needle_col and top[i] <= 0 and not needle_done and _gate_ok():
			needle_done = true
			found = true
			found_pos = col_pos(i)
	if not _brick_announced:
		for i in top.size():
			if top[i] > 0 and top_type(i) == BRICK:
				_brick_announced = true
				brick_reached.emit()
				break
	progress_changed.emit(progress())
	if gained > 0.0:
		absorbed.emit(gained, Vector3(0, max_surface(), 0))
		sucked_from.emit(points)
	if found:
		needle_found.emit(found_pos)


func _recalc_pyr_top() -> void:
	var t := -1
	for i in top.size():
		if solid_type[i] == STONE and solid[i] > 0:
			t = maxi(t, solid[i] - 1)
	pyr_top = t


func _recalc_peak() -> void:
	var m := 0
	for i in top.size():
		m = maxi(m, top[i])
	peak = m


## 고양이용: 가까운 칸 (밑동부터 파도록 낮은 칸을 살짝 선호)
func nearest_block(from: Vector3) -> Vector3:
	# 최적화(12/17): 고양이 다섯 마리가 0.5초마다 밭 전체(2600칸)를 훑던 것 → 주변 창부터, 없으면 넓혀서
	var cx := clampi(int(floor((from.x + half()) / CELL)), 0, N - 1)
	var cz := clampi(int(floor((from.z + half()) / CELL)), 0, N - 1)
	for win in [8, 18, N]:
		var best := _nearest_in(from, cx, cz, win)
		if best != Vector3.INF:
			return best
	return Vector3.INF


func _nearest_in(from: Vector3, cx: int, cz: int, win: int) -> Vector3:
	var best := Vector3.INF
	var best_s := INF
	var f := Vector2(from.x, from.z)
	var x0 := clampi(cx - win, 0, N - 1)
	var x1 := clampi(cx + win, 0, N - 1)
	var z0 := clampi(cz - win, 0, N - 1)
	var z1 := clampi(cz + win, 0, N - 1)
	var cats_brick := GameState.partner_damage() > 0.0
	var step := 2 if win >= N else 1   # 밭 전체를 볼 땐 절반만
	for z in range(z0, z1 + 1, step):
		for x in range(x0, x1 + 1, step):
			var i := z * N + x
			if top[i] <= 0 or not diggable(i) or (top_type(i) != SAND and not cats_brick):
				continue
			var p := col_pos(i)
			var s := Vector2(p.x, p.z).distance_to(f) + top[i] * LAYER_H * 0.3
			if top_type(i) != SAND:
				# 마지막 산에선 피라미드 돌이 목표라 오히려 돌 먼저 (12/21 봇: 고양이 다섯 마리가 둘레 모래만 파고
				# 드러난 돌 60개는 2분 넘게 아무도 안 건드림 → 손을 놓으면 진행이 멈춤)
				var pen := 3.0
				if is_final and top_type(i) == STONE:
					pen = -2.0
				elif needle_col >= 0 and absi(x - needle_col % N) <= 3 and absi(z - needle_col / N) <= 3:
					pen = 0.0   # 12/21: 제단 바로 위 벽돌은 고양이도 깸 (손을 놓으면 벽돌 층에서 제단 길이 안 열리던 것)
				s += pen
			# 우뚝 선 모래 기둥(이웃보다 2층 넘게 높음)은 먼저 — 고양이가 낮은 곳만 파서 둘레에
			# 안식각(56°) 그대로 버티는 기둥이 높게 남던 것 (12/18)
			var lo := top[i]
			if x > 0: lo = mini(lo, top[i - 1])
			if x < N - 1: lo = mini(lo, top[i + 1])
			if z > 0: lo = mini(lo, top[i - N])
			if z < N - 1: lo = mini(lo, top[i + N])
			if top[i] - lo >= 2:
				s -= 2.5
			if s < best_s:
				best_s = s
				best = p
	return best


# ── 흘러내림 ───────────────────────────────────────────────
func _enqueue(i: int) -> void:
	if i >= 0 and _queued[i] == 0:
		_queued[i] = 1
		_queue.append(i)


func _enqueue_around(i: int) -> void:
	var x := i % N
	var z := i / N
	_enqueue(i)
	if x > 0: _enqueue(i - 1)
	if x < N - 1: _enqueue(i + 1)
	if z > 0: _enqueue(i - N)
	if z < N - 1: _enqueue(i + N)


## 높은 칸 i 의 모래를 가장 낮은 이웃으로 한 층 흘려보냄. 흘렀으면 true
func _try_slide(i: int) -> bool:
	if top[i] <= solid[i]:
		return false                      # 흘러갈 모래가 없음 (벽돌/돌만 남음)
	var x := i % N
	var z := i / N
	var best := -1
	var best_h := top[i] - MAX_SLOPE - 1
	if x > 0 and top[i - 1] <= best_h:
		best = i - 1
		best_h = top[i - 1]
	if x < N - 1 and top[i + 1] <= best_h:
		best = i + 1
		best_h = top[i + 1]
	if z > 0 and top[i - N] <= best_h:
		best = i - N
		best_h = top[i - N]
	if z < N - 1 and top[i + N] <= best_h:
		best = i + N
		best_h = top[i + N]
	if best < 0:
		return false
	top[i] -= 1
	top[best] += 1
	cur[i] = layer_max(i)
	cur[best] = layer_max(best)
	_mark_dirty(i)
	_mark_dirty(best)
	_update_cap(i)
	_update_cap(best)
	_enqueue_around(i)       # 내가 낮아졌으니 위쪽 이웃이 흘러올 수 있음
	_enqueue(best)           # 받은 칸도 더 흘러갈 수 있음
	return true


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("field_3d", _pt0)


func _process_body(delta: float) -> void:
	_dry(delta)
	# 흘러내림 처리 (프레임마다 조금씩 → 우르르 무너지는 모습)
	var _t_sl := Time.get_ticks_usec()
	# 느린 기기(프레임이 드문드문)·배속에선 프레임당 시간이 길어 흘러내림이 파는 속도를 못 따라가
	# 모래 기둥이 우뚝 서 있던 것 (12/18) → 지난 시간에 맞춰 처리량 늘림 (최대 4배)
	var budget := int(SLIDES_PER_FRAME * clampf(delta * 60.0, 1.0, 4.0))
	var slid_at := -1
	while budget > 0 and _qhead < _queue.size():
		budget -= 1
		var i: int = _queue[_qhead]
		_qhead += 1
		_queued[i] = 0
		if _try_slide(i):
			slid_at = i
	if _qhead >= _queue.size():
		_queue.clear()
		_qhead = 0
	elif _qhead > 4096:
		_queue = _queue.slice(_qhead)
		_qhead = 0
	_slide_fx_cd -= delta
	if slid_at >= 0 and _slide_fx_cd <= 0.0:
		_slide_fx_cd = 0.08
		sand_slid.emit(col_pos(slid_at))
	# 바늘 칸이 흘러내림으로 드러났을 수도
	if needle_col >= 0 and not needle_done and top[needle_col] <= 0 and _gate_ok():
		needle_done = true
		needle_found.emit(col_pos(needle_col))

	GameState.prof_add("field.slide", _t_sl)
	var _t_mesh := Time.get_ticks_usec()
	# 바뀐 조각을 한 프레임에 다 다시 만들면 무거움 (12/17) → 몇 프레임에 나눠 만들되, 모두 '시작한 순간의 높이'로 만들어 두고
	# 다 되면 한꺼번에 바꿔 끼움. 예전엔 만든 것부터 바로 끼워서, 많이 파일 때 옆 조각과 높이가 어긋나 틈·그림자 줄이 보였음 (자동 작업 97)
	var any := false
	var nre := 0
	if _full_rebuild:
		_mesh_todo.clear()
		_mesh_ready.clear()
	if _mesh_todo.is_empty() and chunk_dirty.has(1):
		for k in chunk_dirty.size():
			if chunk_dirty[k] == 1:
				_mesh_todo.append(k)
		chunk_dirty.fill(0)
		_mesh_top = top.duplicate()
		_mesh_quota = maxi(MESH_PER_FRAME, int(ceilf(_mesh_todo.size() / 5.0)))      # 밀려도 다섯 프레임 안에
	if not _mesh_todo.is_empty():
		var nc := N / CHUNK
		# 느린 화면에선 지난 시간만큼 더 (최대 4배, 초당 60장이면 그대로 — 자동 작업 95)
		var quota := int(ceilf(_mesh_quota * clampf(delta * 60.0, 1.0, 4.0) - 0.01))
		while not _mesh_todo.is_empty() and (nre < quota or _full_rebuild):
			var k: int = _mesh_todo.pop_back()
			_mesh_ready[k] = _build_chunk(k % nc, k / nc)
			nre += 1
		if _mesh_todo.is_empty():
			for k in _mesh_ready:
				(chunks[k] as MeshInstance3D).mesh = _mesh_ready[k]
			_mesh_ready.clear()
			any = true
	_full_rebuild = false
	GameState.prof_add("field.mesh", _t_mesh)
	GameState.prof["field.chunks"] = float(GameState.prof.get("field.chunks", 0.0)) + float(nre) * 1000.0
	var _t_pk := Time.get_ticks_usec()
	# 최적화(12/17): 꼭대기 높이는 밭 전체(2600칸)를 훑어야 해서 ~1.4ms → 바뀐 게 있어도 0.3초에 한 번만
	_peak_dirty = _peak_dirty or any
	_peak_cd -= delta
	if _peak_dirty and _peak_cd <= 0.0:
		_peak_cd = 0.3
		_peak_dirty = false
		_recalc_peak()
		if _pyr_dirty and not pyr_destroyed:
			_pyr_dirty = false
			_recalc_pyr_top()
	GameState.prof_add("field.peak", _t_pk)


# ── 그리기 ─────────────────────────────────────────────────
func _mark_dirty(i: int) -> void:
	var nc := N / CHUNK
	var x := i % N
	var z := i / N
	var kx0 := clampi(x - 1, 0, N - 1) / CHUNK
	var kx1 := clampi(x + 1, 0, N - 1) / CHUNK
	var kz0 := clampi(z - 1, 0, N - 1) / CHUNK
	var kz1 := clampi(z + 1, 0, N - 1) / CHUNK
	for kz in range(kz0, kz1 + 1):
		for kx in range(kx0, kx1 + 1):
			chunk_dirty[kz * nc + kx] = 1


## _col_color와 같은 결과, 조각 하나 그릴 동안 바뀌지 않는 값(진행도·기본 단단함)은 밖에서 받음
func _col_color_fast(i: int, prog: float, hs: float) -> Color:
	match top_type(i):
		SAND:
			var k := clampf(prog * 0.7 + (1.0 - float(top[i]) / maxf(1.0, depth_max)) * 0.25, 0.0, 1.0)
			var c := SAND_LIGHT.lerp(SAND_DARK, k).lightened(shade[i] * 0.05)
			var depth := 1.0 - float(top[i]) / maxf(1.0, float(orig_top[i]))
			var extra := int(clampf(depth, 0.0, 1.0) * 3.0)
			var hard := ceilf(hs + float(maxi(0, extra - int(prog * 3.0)))) - hs
			if hard > 0.0:
				c = c.lerp(Color(0.62, 0.38, 0.22), 0.12 * hard)
			return c.lerp(SAND_LIGHT, _edge(i))
		BRICK:
			return BRICK_COLOR.lerp(Color(0.85, 0.7, 0.5), 0.15)
		STONE:
			return STONE_A if (top[i] % 2) == 0 else STONE_B     # 층마다 줄무늬 = 계단 피라미드
	return ROCK_COLOR.lerp(SAND_LIGHT, _edge(i))


## 산자락이 얇은 곳과 밭 가장자리는 바깥 땅과 같은 색 (1 → 0). 산 밑에 색이 다른 네모 자국이 보이던 것 (12/26)
var _edges := PackedFloat32Array()
func _edge(i: int) -> float:
	if _edges.is_empty():
		_edges.resize(N * N)
		for k in N * N:
			var x := k % N
			var z := k / N
			var rim := float(mini(mini(x, N - 1 - x), mini(z, N - 1 - z)))
			_edges[k] = 1.0 - smoothstep(0.0, 4.0, rim) * smoothstep(1.0, 7.0, float(orig_top[k]))
	return _edges[i]


func _col_color(i: int) -> Color:
	match top_type(i):
		SAND:
			# 많이 치울수록 속의 짙은 모래가 드러나는 느낌
			var k := clampf(progress() * 0.7 + (1.0 - float(top[i]) / maxf(1.0, depth_max)) * 0.25, 0.0, 1.0)
			var c := SAND_LIGHT.lerp(SAND_DARK, k).lightened(shade[i] * 0.05)
			# 깊이 경도: 깊이 파 들어간 칸일수록 붉고 짙은 '다져진 모래' 색 → 왜 단단한지 눈으로 보이게
			var hard := sand_hardness_at(i) - sand_hardness()
			if hard > 0.0:
				c = c.lerp(Color(0.62, 0.38, 0.22), 0.12 * hard)
			return c
		BRICK:
			return BRICK_COLOR.lerp(Color(0.85, 0.7, 0.5), 0.15)
		STONE:
			return STONE_A if (top[i] % 2) == 0 else STONE_B     # 층마다 줄무늬 = 계단 피라미드
	return ROCK_COLOR


func _h(x: int, z: int) -> float:      # 칸 높이 (밭 밖 = 0)
	if x < 0 or z < 0 or x >= N or z >= N:
		return 0.0
	return top[z * N + x] * LAYER_H


func _corner_h(cx: int, cz: int) -> float:   # 모서리 점 = 주변 4칸 평균
	return (_h(cx - 1, cz - 1) + _h(cx, cz - 1) + _h(cx - 1, cz) + _h(cx, cz)) * 0.25


func _corner_col(cx: int, cz: int) -> Color:
	var col := Color(0, 0, 0)
	var n := 0
	for dz in [-1, 0]:
		for dx in [-1, 0]:
			var x: int = cx + dx
			var z: int = cz + dz
			if x >= 0 and z >= 0 and x < N and z < N:
				col += _col_color(z * N + x)
				n += 1
	return col / float(n) if n > 0 else ROCK_COLOR


const SHADE_K := 1.0 / (4.0 * CELL * CELL * 1.69)      # 1.69 = tan(52.4도)²

func _build_chunk(kx: int, kz: int) -> ArrayMesh:
	# 최적화(12/17): 예전엔 모서리마다 높이·색을 이웃 칸에서 매번 다시 계산(조각 하나 ~3ms)
	# → 조각 주변 칸의 높이·색을 한 번만 계산해 두고 씀
	var x0 := kx * CHUNK
	var z0 := kz * CHUNK
	var n1 := CHUNK + 1
	var vcount := n1 * n1 + CHUNK * CHUNK
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(vcount)
	normals.resize(vcount)
	cols.resize(vcount)
	# 칸 높이·색 창: 칸 좌표 (x0-2 .. x0+CHUNK+1) → 창 좌표 0..W-1
	var W := CHUNK + 4
	var hh := PackedFloat32Array()
	hh.resize(W * W)
	var cc := PackedColorArray()
	cc.resize(W * W)
	var inside := PackedByteArray()
	inside.resize(W * W)
	var prog := progress()
	var hs := sand_hardness()
	for wz in W:
		for wx in W:
			var gx := x0 - 2 + wx
			var gz := z0 - 2 + wz
			var w := wz * W + wx
			if gx < 0 or gz < 0 or gx >= N or gz >= N:
				hh[w] = 0.0
				inside[w] = 0
				continue
			var i := gz * N + gx
			hh[w] = _mesh_top[i] * LAYER_H
			inside[w] = 1
			cc[w] = _col_color_fast(i, prog, hs)
	# 모서리 점 (gx, gz) = 칸 (gx-1..gx, gz-1..gz) 평균 → 창 좌표로는 (gx-x0+1 .. +2)
	var ch := PackedFloat32Array()      # 모서리 높이 창 (n1+2)^2: 모서리 (x0-1 .. x0+CHUNK+1)
	var CW := n1 + 2
	ch.resize(CW * CW)
	for qz in CW:
		for qx in CW:
			var wx := qx      # 모서리 gx = x0-1+qx → 칸 gx-1 = x0-2+qx → 창 wx = qx, 칸 gx → wx+1
			var wz := qz
			ch[qz * CW + qx] = (hh[wz * W + wx] + hh[wz * W + wx + 1] + hh[(wz + 1) * W + wx] + hh[(wz + 1) * W + wx + 1]) * 0.25
	for cz in n1:
		for cx in n1:
			var gx := x0 + cx
			var gz := z0 + cz
			var v := cz * n1 + cx
			var q := (cz + 1) * CW + (cx + 1)
			# 밭의 맨 가장자리는 땅 높이까지 내려 붙임 — 모래가 남아 있으면 옆면이 없어 밑으로 배경이 비쳤음 (자동 작업 96, 그리기만)
			var rim := gx == 0 or gz == 0 or gx == N or gz == N
			verts[v] = Vector3(gx * CELL - half(), 0.0 if rim else ch[q], gz * CELL - half())
			# 빛 계산용 기울기는 52도까지로 눌러 담음 — 해 높이보다 가파른 곳이 새까만 얼룩으로 보이던 것 (12/26)
			var nx := ch[q - 1] - ch[q + 1]
			var nz := ch[q - CW] - ch[q + CW]
			normals[v] = Vector3(nx, 2.0 * CELL * sqrt(1.0 + (nx * nx + nz * nz) * SHADE_K), nz).normalized()
			# 모서리 색 = 둘레 칸(밭 안의 것만) 평균
			var col := Color(0, 0, 0)
			var n := 0
			for dz in 2:
				for dx in 2:
					var w := (cz + 1 + dz) * W + (cx + 1 + dx)
					if inside[w] == 1:
						col += cc[w]
						n += 1
			cols[v] = col / float(n) if n > 0 else ROCK_COLOR
	# 가운데 점: 칸 높이 그대로
	var base := n1 * n1
	for z in CHUNK:
		for x in CHUNK:
			var gx := x0 + x
			var gz := z0 + z
			var i := gz * N + gx
			var v := base + z * CHUNK + x
			var w := (z + 2) * W + (x + 2)
			verts[v] = Vector3((gx + 0.5) * CELL - half(), hh[w], (gz + 0.5) * CELL - half())
			var nx := hh[w - 1] - hh[w + 1]
			var nz := hh[w - W] - hh[w + W]
			normals[v] = Vector3(nx, 2.0 * CELL * sqrt(1.0 + (nx * nx + nz * nz) * SHADE_K), nz).normalized()
			cols[v] = cc[w]
	var idx := PackedInt32Array()
	idx.resize(CHUNK * CHUNK * 12)
	var k := 0
	for z in CHUNK:
		for x in CHUNK:
			var a := z * n1 + x
			var b := a + 1
			var c := a + n1 + 1
			var d := a + n1
			var m := base + z * CHUNK + x
			idx[k] = a
			idx[k + 1] = b
			idx[k + 2] = m
			idx[k + 3] = b
			idx[k + 4] = c
			idx[k + 5] = m
			idx[k + 6] = c
			idx[k + 7] = d
			idx[k + 8] = m
			idx[k + 9] = d
			idx[k + 10] = a
			idx[k + 11] = m
			k += 12
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


## 벽돌/돌 층(맨 위가 드러났을 때)은 박스로 덧그려서 블록처럼 보이게
func _update_cap(i: int) -> void:
	var t := top_type(i)
	if t == BRICK or t == STONE:
		var p := col_pos(i)
		var dmg := 1.0 - cur[i] / maxf(0.001, layer_max(i))
		var col: Color = BRICK_COLOR if t == BRICK else (STONE_A if (top[i] % 2) == 0 else STONE_B)
		mm_block.set_instance_transform(i, Transform3D(Basis(), p - Vector3(0, LAYER_H * 0.5, 0)))
		mm_block.set_instance_color(i, col.darkened(0.35 * dmg))
	else:
		mm_block.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.001, 0.001, 0.001)), Vector3(0, -50, 0)))


func _update_all_caps() -> void:
	for i in N * N:
		_update_cap(i)
