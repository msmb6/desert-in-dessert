class_name Flame
extends RefCounted
## 불꽃 모양 하나 (모닥불·용광로·사자 제단에서 같이 씀). 예전엔 주황 고깔 하나라 불로 안 보였음 (12/26 "비주얼 쪽으로 고칠 곳은?")
## 밑동은 불룩하고 노랗게, 끝은 가늘고 붉게 휘어짐. 끝이 일렁이는 건 셰이더(시간)라서 합쳐 놓아도(MeshBaker) 움직임

const ROWS := [[0.0, 0.55], [0.12, 0.92], [0.28, 1.0], [0.46, 0.80], [0.66, 0.46], [0.85, 0.17], [1.0, 0.0]]      # [높이, 굵기]
const COLS := [[0.0, Color(1.0, 0.94, 0.52)], [0.25, Color(1.0, 0.76, 0.20)], [0.55, Color(1.0, 0.44, 0.07)], [1.0, Color(0.86, 0.15, 0.04)]]
const SIDES := 7

static var _mat: ShaderMaterial = null
static var _meshes := {}


static func mat() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		# UV.y = 불꽃 안에서의 높이(0~1), UV.x = 불꽃마다 다른 박자
		sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;\nvoid vertex(){ float h = UV.y * UV.y; float p = UV.x * 6.2832; VERTEX.x += (sin(TIME * 6.0 + p) + 0.5 * sin(TIME * 13.0 + p * 2.0)) * 0.07 * h; VERTEX.z += sin(TIME * 7.5 + p * 1.7) * 0.05 * h; VERTEX.y += sin(TIME * 9.0 + p) * 0.06 * h; }\nvoid fragment(){ ALBEDO = COLOR.rgb; }"
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_meta("no_outline", true)
	return _mat


static func _mesh(seed_: int) -> ArrayMesh:
	if _meshes.has(seed_):
		return _meshes[seed_]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 77 + 5
	var bend := Vector2.from_angle(rng.randf() * TAU) * 0.35
	var beat := rng.randf()
	var rings := []
	for r in ROWS:
		var t: float = r[0]
		var c: Color = COLS[-1][1]
		for k in COLS.size() - 1:
			if t <= float(COLS[k + 1][0]):
				c = (COLS[k][1] as Color).lerp(COLS[k + 1][1], (t - float(COLS[k][0])) / (float(COLS[k + 1][0]) - float(COLS[k][0])))
				break
		var pts := []
		for i in SIDES:
			var a := TAU * i / SIDES + t * 1.1      # 위로 갈수록 살짝 비틀림
			pts.append(Vector3(cos(a) * float(r[1]) + bend.x * t * t, t, sin(a) * float(r[1]) + bend.y * t * t))
		rings.append([t, c, pts])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rings.size() - 1:
		for i in SIDES:
			var j := (i + 1) % SIDES
			for e in [[k, i], [k + 1, i], [k + 1, j], [k, i], [k + 1, j], [k, j]]:
				var ring: Array = rings[e[0]]
				st.set_color(ring[1])
				st.set_uv(Vector2(beat, ring[0]))
				st.set_normal(Vector3.UP)
				st.add_vertex(ring[2][e[1]])
	_meshes[seed_] = st.commit()
	return _meshes[seed_]


## 불꽃 하나. r = 굵기(반지름), h = 높이, lean = 기울기(도)
static func one(parent: Node3D, pos: Vector3, r: float, h: float, seed_: int, lean := Vector2.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _mesh(seed_ % 6)
	m.material_override = mat()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	m.scale = Vector3(r, h, r)
	m.rotation_degrees = Vector3(lean.y, 0, -lean.x)
	parent.add_child(m)
	return m


## 가운데 큰 불꽃 하나와 둘레의 작은 불꽃들
static func fire(parent: Node3D, pos: Vector3, size: float, around := 4) -> void:
	one(parent, pos, 0.30 * size, 1.0 * size, 0)
	for k in around:
		var a := TAU * k / around + 0.5
		one(parent, pos + Vector3(cos(a), 0, sin(a)) * 0.26 * size, 0.17 * size, (0.62 if k % 2 == 0 else 0.46) * size, k + 1, Vector2(cos(a), sin(a)) * 14.0)
