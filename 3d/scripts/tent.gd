class_name Tent
extends RefCounted
## 줄무늬 천막 (탐험대 숙소·주인공의 야영지에서 같이 씀). 입구는 +z 쪽
## 예전 모델은 새빨간 덩어리에 입구가 산 쪽을 보고 있어서 앞에서는 무슨 물건인지 안 보였음 (12/26 "비주얼 쪽으로 고칠 곳은?")

const H := 1.5          # 용마루 높이
const W := 0.92         # 바닥 반폭
const ZF := 0.60        # 앞
const ZB := -0.78       # 뒤
const TH := 0.035       # 천 두께
const STRIPES := 7
const WOOD := Color(0.42, 0.27, 0.15)

static var _cloth: StandardMaterial3D = null


static func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func _add(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## 두 점을 잇는 막대
static func pole(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 8
	c.rings = 1
	var mi := _add(parent, c, mat, (a + b) * 0.5)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(side, up, side.cross(up))


## 옆 천 위의 한 점. side = 왼쪽(-1)/오른쪽(1), s = 뒤(0)→앞(1), t = 용마루(0)→바닥(1)
static func _wall(side: float, s: float, t: float) -> Vector3:
	var y := H * pow(1.0 - t, 1.16) - 0.06 * sin(PI * s) * (1.0 - t)      # 가운데가 살짝 처진 천
	return Vector3(side * (0.02 + (W - 0.02) * t), y, lerpf(ZB, ZF, s) + (1.0 - t) * 0.12 * (s * 2.0 - 1.0))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, want: Vector3, col: Color) -> void:
	var n := Plane(a, b, c).normal
	var p := [a, b, c] if n.dot(want) >= 0.0 else [a, c, b]
	for v in p:
		st.set_color(col)
		st.set_normal(n if n.dot(want) >= 0.0 else -n)
		st.add_vertex(v)


## 네모 천 한 장을 두께 있게 (겉은 col, 안쪽은 어둡게). out = 바깥 방향
static func _patch(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color) -> void:
	var n := Plane(a, b, c).normal
	if n.dot(out) < 0.0:
		n = -n
	_tri(st, a, b, c, n, col)
	_tri(st, a, c, d, n, col)
	var k := n * TH
	var dark := Color(col.r * 0.55, col.g * 0.45, col.b * 0.45)
	_tri(st, a - k, b - k, c - k, -n, dark)
	_tri(st, a - k, c - k, d - k, -n, dark)


static func build(parent: Node3D, stripe: Color, cream: Color, rug: Color) -> void:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.vertex_color_is_srgb = true
		_cloth.roughness = 0.95
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 5
	for side: float in [-1.0, 1.0]:
		var out := Vector3(side, 0.6, 0)
		for k in STRIPES:
			var s0 := float(k) / STRIPES
			var s1 := float(k + 1) / STRIPES
			for r in rows:
				var t0 := float(r) / rows
				var t1 := float(r + 1) / rows
				_patch(st, _wall(side, s0, t0), _wall(side, s1, t0), _wall(side, s1, t1), _wall(side, s0, t1), out, stripe if k % 2 == 0 else cream)
			# 바닥 쪽 삼각 술
			var a := _wall(side, s0, 0.86) + out * 0.012
			var b := _wall(side, s1, 0.86) + out * 0.012
			_tri(st, a, b, (a + b) * 0.5 + (_wall(side, s0, 1.0) - _wall(side, s0, 0.86)) * 0.9, out, cream if k % 2 == 0 else stripe)
		# 앞은 양쪽으로 걷은 휘장, 뒤는 막힘
		for r in rows:
			var t0 := float(r) / rows
			var t1 := float(r + 1) / rows
			for end: float in [1.0, 0.0]:
				var p0 := _wall(side, end, t0)
				var p1 := _wall(side, end, t1)
				var gap := 0.46 if end == 1.0 else 0.0                      # 입구 너비(바닥에서)
				var in0 := Vector3(side * gap * pow(t0, 0.8), p0.y, p0.z + 0.03 * t0 * end)
				var in1 := Vector3(side * gap * pow(t1, 0.8), p1.y, p1.z + 0.03 * t1 * end)
				_patch(st, p0, in0, in1, p1, Vector3(0, 0, end * 2.0 - 1.0), cream)
				if end == 1.0:      # 휘장 안쪽 가장자리 띠
					var w := Vector3(side * 0.075, 0, 0)
					var f := Vector3(0, 0, 0.012)
					_patch(st, in0 + f, in0 + w * minf(1.0, t0 * 4.0) + f, in1 + w + f, in1 + f, Vector3(0, 0, 1), stripe)
	_add(parent, st.commit(), _cloth)

	var wood := _mat(WOOD)
	pole(parent, Vector3(0, H + 0.01, ZB - 0.26), Vector3(0, H + 0.01, ZF + 0.30), 0.032, wood)       # 용마루 막대
	for z: float in [ZF + 0.14, ZB - 0.14]:                                                          # 앞뒤로 엇갈린 기둥
		for side: float in [-1.0, 1.0]:
			pole(parent, Vector3(side * (W + 0.02), 0.0, z - 0.06 * signf(z)), Vector3(-side * 0.13, H + 0.2, z), 0.032, wood)

	# 안: 깔개·방석·매단 등불
	var box := BoxMesh.new()
	box.size = Vector3(0.74, 0.02, 1.5)
	_add(parent, box, _mat(rug), Vector3(0, 0.012, 0.22))
	var trim := BoxMesh.new()
	trim.size = Vector3(0.74, 0.024, 0.07)
	for z: float in [0.93, 0.80]:
		_add(parent, trim, _mat(Color(0.95, 0.78, 0.36)), Vector3(0, 0.013, z))
	var cushion := SphereMesh.new()
	cushion.radius = 0.25
	cushion.height = 0.22
	cushion.radial_segments = 14
	cushion.rings = 6
	_add(parent, cushion, _mat(Color(0.95, 0.72, 0.62)), Vector3(0.05, 0.1, 0.02))
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.85, 0.45)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.7, 0.3)
	glow.emission_energy_multiplier = 1.2
	var lamp := CylinderMesh.new()
	lamp.top_radius = 0.055
	lamp.bottom_radius = 0.07
	lamp.height = 0.14
	lamp.radial_segments = 8
	_add(parent, lamp, glow, Vector3(0, H - 0.42, ZF + 0.22))
	pole(parent, Vector3(0, H, ZF + 0.22), Vector3(0, H - 0.34, ZF + 0.22), 0.01, wood)
