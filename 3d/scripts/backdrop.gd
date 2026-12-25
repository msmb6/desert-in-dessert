class_name Backdrop
extends Node3D
## 땅과 먼 배경: 사막 바닥, 모래언덕, 지평선의 능선, 하늘
## 12/26 사용자 "비주얼 쪽으로 고칠 곳은?" — 땅이 네모난 판이라 끝과 모서리가 보이고, 하늘은 한 가지 갈색, 언덕은 빵 덩어리 모양이었음
## 땅·언덕은 한 재질(ground_mat): 멀수록 모래 먼지(HAZE)에 잠겨 하늘 아래쪽과 이어짐
## (엔진의 안개는 이 렌더러에서 해·그림자와 겹치면 먼 땅이 레몬색으로 번져서 안 씀)

const FAR := 420.0
const HAZE := Color(0.93, 0.74, 0.52)              # 지평선의 모래 먼지 색
const SKY := [[-12.0, HAZE], [0.0, HAZE], [5.0, Color(0.95, 0.80, 0.62)], [14.0, Color(0.88, 0.79, 0.68)], [32.0, Color(0.66, 0.72, 0.74)], [90.0, Color(0.45, 0.60, 0.70)]]
## [거리, 능선 높이, 땅 색에 가까운 정도, 모양] 먼 것부터
const RIDGES := [[330.0, 34.0, 0.16, 5], [255.0, 22.0, 0.30, 9]]
## 모래언덕 [x, z, 길이, 폭, 높이, 바람 방향(도)]. 완만한 등과 가파른 앞면이 있는 초승달 모양
## 시작 화면 뒤쪽(-z)을 채우고, 돌려 봐도 허전하지 않게 사방 멀리에도 둠. 부지(z 18)·야영지·난파선(42, 4)은 비움
const DUNES := [
	[-19.0, -40.0, 20.0, 26.0, 3.0, 20.0], [9.0, -43.0, 22.0, 30.0, 3.6, -15.0], [36.0, -36.0, 18.0, 24.0, 2.8, 25.0],
	[-44.0, -28.0, 20.0, 26.0, 3.2, 5.0], [-47.0, 2.0, 18.0, 24.0, 2.6, 40.0], [57.0, -14.0, 20.0, 26.0, 3.0, -10.0],
	[-36.0, -66.0, 34.0, 44.0, 6.0, 10.0], [22.0, -74.0, 38.0, 50.0, 7.0, -8.0], [68.0, -56.0, 34.0, 44.0, 5.6, 18.0], [-80.0, -30.0, 36.0, 46.0, 6.2, 30.0],
	[-62.0, 34.0, 30.0, 40.0, 4.6, -20.0], [60.0, 38.0, 30.0, 40.0, 4.6, 15.0], [-26.0, 62.0, 30.0, 42.0, 4.6, 25.0], [24.0, 66.0, 32.0, 44.0, 5.0, -12.0],
	[-6.0, -118.0, 56.0, 80.0, 11.0, 6.0], [-98.0, -88.0, 56.0, 76.0, 11.0, 24.0], [104.0, -92.0, 56.0, 76.0, 11.0, -14.0],
	[118.0, 8.0, 50.0, 70.0, 9.0, 12.0], [-124.0, 22.0, 50.0, 70.0, 9.0, -8.0], [84.0, 96.0, 52.0, 72.0, 9.5, 20.0], [-88.0, 100.0, 52.0, 72.0, 9.5, -16.0], [0.0, 128.0, 56.0, 78.0, 10.0, 4.0],
]

static var _ground: ShaderMaterial = null


func _ready() -> void:
	add_child(_sky())
	for r in RIDGES:
		add_child(_ridge(r[0], r[1], r[2], r[3]))
	_floor()
	add_child(_dunes())


## 모래 알갱이: 두 크기를 겹쳐 가까이서도 보통 거리에서도 보이게 (땅과 모래산이 같이 씀)
const GRAIN := "uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
vec3 sand_grain(vec2 p){ return texture(grain, p * 2.0).rgb * mix(1.0, clamp(texture(grain, p * 0.21).r / 0.82, 0.6, 1.2), 0.45); }"


## 땅·언덕 재질
static func ground_mat() -> ShaderMaterial:
	if _ground == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;
render_mode diffuse_burley;
" + GRAIN + "
uniform vec3 sand : source_color;
uniform vec3 haze : source_color;
uniform float field_half;
varying vec3 at;
void vertex(){ at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec2 p = at.xz;
	float r = length(p);
	float near_mt = smoothstep(0.0, 8.0, length(max(abs(p) - field_half, 0.0)));      // 모래산 바로 옆은 산 밑 색과 똑같이
	float wide = sin(p.x * 0.13 + 1.9 * sin(p.y * 0.071)) * sin(p.y * 0.10 + 1.6 * sin(p.x * 0.052 + 1.0));      // 넓고 옅은 얼룩
	float wave = sin(p.x * 1.5 + p.y * 1.05 + 1.7 * sin(p.y * 0.31) + 1.2 * sin(p.x * 0.23)) * (1.0 - smoothstep(38.0, 85.0, r));      // 바람 물결
	vec3 c = sand * sand_grain(p) * (1.0 + near_mt * (0.075 * wide + 0.028 * wave));
	float f = 1.0 - exp(-pow(max(r - 50.0, 0.0) / 95.0, 1.6));
	ALBEDO = c * (1.0 - f);
	EMISSION = haze * f;
	ROUGHNESS = 1.0;
}"
		_ground = ShaderMaterial.new()
		_ground.shader = sh
		_ground.set_shader_parameter("grain", SandField3D.make_grain_texture())
		_ground.set_shader_parameter("sand", SandField3D.SAND_LIGHT)
		_ground.set_shader_parameter("haze", HAZE)
		_ground.set_shader_parameter("field_half", SandField3D.N * SandField3D.CELL * 0.5)
	return _ground


## 바닥: 가운데(모래밭 자리)는 뚫어서 파 내려간 자리가 보이게 네 조각으로
func _floor() -> void:
	var h := SandField3D.N * SandField3D.CELL * 0.5
	for r: Rect2 in [Rect2(-FAR, -FAR, FAR * 2.0, FAR - h), Rect2(-FAR, h, FAR * 2.0, FAR - h), Rect2(-FAR, -h, FAR - h, h * 2.0), Rect2(h, -h, FAR - h, h * 2.0)]:
		var pm := PlaneMesh.new()
		pm.size = r.size
		var piece := MeshInstance3D.new()
		piece.mesh = pm
		piece.material_override = ground_mat()
		piece.position = Vector3(r.position.x + r.size.x * 0.5, 0.0, r.position.y + r.size.y * 0.5)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # 평평한 바닥은 그림자를 받기만 (12/18)
		add_child(piece)


## 언덕 한 곳의 높이. u = 바람 방향(-1~1), v = 옆(-1~1)
static func _dune_h(u: float, v: float, steep: float) -> float:
	var side := cos(clampf(v, -1.0, 1.0) * PI * 0.5)
	side *= side
	var crest := 0.12 + 0.45 * v * v                    # 마루가 양 끝에서 앞으로 휘어 초승달이 됨
	var x := u - crest
	var h := 0.0
	if x < 0.0:
		h = smoothstep(-1.0 - crest, 0.0, x)
	else:
		h = pow(clampf(1.0 - x / steep, 0.0, 1.0), 1.25)
	return h * side


func _dunes() -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var nu := 22
	var nv := 16
	for d in DUNES:
		var base := verts.size()
		var yaw := deg_to_rad(float(d[5]))
		var ax := Vector3(cos(yaw), 0, sin(yaw))        # 바람 방향 (오른쪽으로 불어 가파른 면이 그늘짐)
		var az := Vector3(-sin(yaw), 0, cos(yaw))
		var hu := float(d[2]) * 0.5
		var hv := float(d[3]) * 0.5
		var top := float(d[4])
		var steep := clampf(top / 0.56 / hu, 0.2, 0.8)   # 앞면 기울기는 진짜 모래처럼 30도 안팎
		for j in nv + 1:
			for i in nu + 1:
				var u := float(i) / nu * 2.0 - 1.0
				var v := float(j) / nv * 2.0 - 1.0
				var e := 0.01
				var h := _dune_h(u, v, steep) * top
				var du := (_dune_h(u + e, v, steep) - _dune_h(u - e, v, steep)) * top / (2.0 * e * hu)
				var dv := (_dune_h(u, v + e, steep) - _dune_h(u, v - e, steep)) * top / (2.0 * e * hv)
				verts.append(Vector3(d[0], h - 0.03, d[1]) + ax * u * hu + az * v * hv)
				norms.append((Vector3.UP - ax * du - az * dv).normalized())
		for j in nv:
			for i in nu:
				var a := base + j * (nu + 1) + i
				idx.append_array([a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = ground_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _flat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _sky() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 24
	for k in SKY.size() - 1:
		for i in seg:
			var q := []
			for e in [[k, i], [k, i + 1], [k + 1, i + 1], [k + 1, i]]:
				var el := deg_to_rad(float(SKY[e[0]][0]))
				var az := TAU * float(e[1]) / seg
				q.append([SKY[e[0]][1], Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el)) * FAR * 1.6])
			for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				st.set_color(v[0])
				st.add_vertex(v[1])
	return _mesh(st)


## 둥글게 두른 능선. 위는 햇빛에 밝고 밑동은 먼지에 잠김
func _ridge(dist: float, height: float, near: float, seed_: int) -> MeshInstance3D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.9
	noise.fractal_octaves = 2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 96
	var top := []
	for i in seg + 1:
		var az := TAU * float(i % seg) / seg
		var d := Vector2(cos(az), sin(az))
		var h := height * clampf(0.45 + 0.75 * noise.get_noise_2d(d.x * 3.0, d.y * 3.0) + 0.25 * noise.get_noise_2d(d.x * 9.0 + 40.0, d.y * 9.0), 0.06, 1.0)
		top.append([d, h])
	for i in seg:
		var a: Array = top[i]
		var b: Array = top[i + 1]
		var c := HAZE.lerp(Color(0.80, 0.53, 0.32), near)
		for e in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]:
			var d: Vector2 = e[0][0]
			st.set_color(HAZE if float(e[1]) == 0.0 else c)
			st.add_vertex(Vector3(d.x * dist, -1.0 + float(e[0][1]) * float(e[1]), d.y * dist))
	return _mesh(st)


func _mesh(st: SurfaceTool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _flat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
