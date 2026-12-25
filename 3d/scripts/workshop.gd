extends Node3D
## 구덩이 옆 작업장. 물건을 누르면 그 물건의 창이 열립니다.
##   기본 설치: 작업대(업그레이드) / 상인 수레(판매) / 포대자루(모래 통 비우기 → 봉투 → 포대)
##   건설 부지 ×5: 재료를 내고 연구 책상 / 용광로 / 공방을 건설 (스테이지별 해금)
## 모양은 임시(기본 도형)라서 나중에 모델로 바꾸면 됩니다.

signal clicked(kind: String, index: int)

const FONT := preload("res://assets/fonts/NotoSansKR-Bold-subset.otf")

# 위치: 모래산(가운데, 밑동 지름 약 29m) 오른쪽에 기본 시설, 앞쪽에 건설 부지
const MODEL_SCALE := 1.5
# 12/15 "오른쪽 세로 건물이 따닥따닥 붙어 있음" → 간격을 넓힘 (z 3.4 → 6)
const POS_WORKBENCH := Vector3(18.5, 0, -9.0)   # 세로 간격 6 → 9 (12/16 "세로 간격 더")
const POS_MERCHANT := Vector3(18.5, 0, 0.0)
const POS_SACKS := Vector3(18.5, 0, 9.0)
const POS_PADS := [Vector3(-7.6, 0, 17.8), Vector3(-3.8, 0, 17.8), Vector3(0.0, 0, 17.8), Vector3(3.8, 0, 17.8), Vector3(7.6, 0, 17.8)]

var stations: Array = []  # {kind, index, key, aabb} — 클릭 판정용 상자
var hovered := ""
const MERCHANT_FACE := "res://assets/character/merchant/face_round.png"
var icons := {}           # "kind:index" -> Sprite3D (이름표 위 아이콘, 할 일 있으면 통통)
var labels := {}          # "kind:index" -> Label3D
var roots := {}           # "kind:index" -> Node3D
var rims := {}            # "kind:index" -> 바닥 테두리 재질 (오른쪽 건물: 마우스 올리면 금색)
const RIM_COLOR := Color(0.32, 0.18, 0.09)
const RIM_HOVER := Color(1.0, 0.78, 0.25)
const MAT_COLOR := Color(0.66, 0.56, 0.43)      # 받침 돌판 (더 밝으면 햇빛에 하얀 종이처럼 보임)
var sack_meshes: Array = []
var pad_empty: Array = []     # 빈 부지 표시
var pad_research: Array = []  # 연구 책상 모델
var pad_kilns: Array = []     # 용광로 모델
var pad_crafts: Array = []    # 공방 모델
var pad_priest: Array = []    # 제사장의 집 (네페르)
var pad_lodge: Array = []     # 탐험대 숙소 (고양이들)
var pad_lion: Array = []      # 사자 제단 (세크메트)
var pad_fires: Array = []
var pad_fire_mats: Array = []
var _t := 0.0


## 같은 색·질감이면 같은 재질을 같이 씀 → 합칠 때 면 수(그리기 호출)가 줄어듦 (12/17 최적화)
## 나중에 색을 바꾸는 재질(테두리 등)은 _mat_unique로
var _mat_cache := {}

func _mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [c.to_html(), rough, metal]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := _mat_unique(c, rough, metal)
	_mat_cache[key] = m
	return m


func _mat_unique(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal * 0.2     # 이 게임엔 비출 하늘 그림이 없어서 금속 값이 크면 새까맣게 나옴 (포대 깔때기·용광로 지붕 — 12/23)
	return m


const LION_TOP := 0.86       # 사자 제단 돌 단의 윗면
const LION_FOOT := 0.497     # 사자상 모델에서 발바닥 높이 (tools/paint_models.py)

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	mi.mesh = b
	mi.position = pos
	parent.add_child(mi)
	return mi


func _rbox(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3) -> MeshInstance3D:
	var mi := _box(parent, size, pos, mat)
	mi.rotation_degrees = rot_deg
	return mi


func _sph(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, scl: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.material = mat
	mi.mesh = m
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _tor(parent: Node3D, inner: float, outer: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 24
	m.material = mat
	mi.mesh = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## AI(ComfyUI Hunyuan3D)로 만든 모델 넣기: 정점 색 재질, 크기·돌림·위치. 파일이 없으면 false
func _ai_model(parent: Node3D, path: String, scl: float, yaw: float, pos: Vector3) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var ps: PackedScene = load(path)
	var m: Node3D = ps.instantiate()
	m.scale = Vector3.ONE * scl
	m.rotation_degrees = Vector3(0, yaw, 0)
	m.position = pos
	parent.add_child(m)
	_override_mat(m, _facet())
	return true


## 정점 색 + 각진 면. 매끈하게 칠하면 녹은 버터처럼 보여서, 다른 소품(야자수·바위)처럼 면이 또렷하게 (12/26)
var _facet_mat: ShaderMaterial = null

func _facet() -> ShaderMaterial:
	if _facet_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nvoid fragment(){ ALBEDO = COLOR.rgb; ROUGHNESS = 0.7; vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); NORMAL = dot(n, VERTEX) > 0.0 ? -n : n; }"
		_facet_mat = ShaderMaterial.new()
		_facet_mat.shader = sh
	return _facet_mat


const SACK_MODEL := "res://assets/models/sack_ai.glb"
var _sack_scene: PackedScene = null


func _override_mat(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_override_mat(c, mat)


## 포대 하나: 아래가 넓적한 자루 몸통 + 좁아지는 어깨 + 끈으로 묶은 목 + 위로 벌어진 매듭 + 앞 줄무늬 인쇄
## (예전엔 납작한 공 하나라 "떡 같다" — 12/16). yaw = 돌림, tilt = 눕힘(°)
func _sack(parent: Node3D, pos: Vector3, scl: float, tint: Color, yaw: float, tilt: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = Vector3(0, yaw, tilt)
	n.scale = Vector3.ONE * scl
	parent.add_child(n)
	# ComfyUI Hunyuan3D 2.1로 만든 포대 모델 (12/16) — 정점 색에 끈 띠·바닥 그늘, 색은 재질로
	if _sack_scene == null and ResourceLoader.exists(SACK_MODEL):
		_sack_scene = load(SACK_MODEL)
	if _sack_scene != null:
		var m: Node3D = _sack_scene.instantiate()
		m.scale = Vector3.ONE * 0.85
		n.add_child(m)
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.albedo_color = tint
		sm.roughness = 1.0
		_override_mat(m, sm)
		return n
	var cloth := _mat(tint, 1.0)
	var cloth_dark := _mat(tint.darkened(0.18), 1.0)
	var rope := _mat(Color(0.42, 0.28, 0.14), 0.9)
	var ink := _mat(Color(0.55, 0.22, 0.15), 1.0)
	_cyl(n, 0.27, 0.25, 0.08, Vector3(0, 0.04, 0), cloth_dark)                       # 바닥 (평평하게 앉음)
	_sph(n, 0.3, 0.62, Vector3(0, 0.3, 0), cloth, Vector3(1.0, 1.0, 0.82))           # 몸통
	_cyl(n, 0.09, 0.24, 0.2, Vector3(0, 0.56, 0), cloth)                             # 어깨
	_cyl(n, 0.07, 0.08, 0.08, Vector3(0, 0.68, 0), cloth_dark)                       # 목
	var knot := _tor(n, 0.06, 0.1, Vector3(0, 0.68, 0), rope)                          # 끈
	knot.scale = Vector3(1, 1.6, 1)
	_cyl(n, 0.13, 0.06, 0.12, Vector3(0, 0.77, 0), cloth)                            # 벌어진 매듭
	for k in 3:
		_rbox(n, Vector3(0.05, 0.1, 0.02), Vector3(cos(k * 2.1) * 0.1, 0.84, sin(k * 2.1) * 0.1), cloth_dark, Vector3(0, k * 60.0, 15))
	for k in 2:
		_box(n, Vector3(0.28, 0.035, 0.02), Vector3(0, 0.26 + k * 0.07, 0.245), ink)    # 인쇄 줄
	_rbox(n, Vector3(0.012, 0.5, 0.012), Vector3(0.0, 0.3, -0.246), cloth_dark, Vector3(0, 0, 0))   # 뒤 솔기
	return n


func _cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = h
	c.material = mat
	mi.mesh = c
	mi.position = pos
	parent.add_child(mi)
	return mi


func _label(parent: Node3D, text: String, y: float) -> Label3D:
	var l := Label3D.new()
	l.font = FONT
	l.text = text
	l.font_size = 24
	l.outline_size = 8
	l.pixel_size = 0.0011
	l.fixed_size = true        # 카메라가 가까워도 글자가 화면을 덮지 않게 (항상 같은 크기)
	l.modulate = Color(1, 0.96, 0.85)
	l.outline_modulate = Color(0.15, 0.08, 0.04, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, y, 0)
	parent.add_child(l)
	return l


## 클릭할 수 있는 물건 하나 (보이지 않는 상자 영역 + 마우스 올리면 강조)
func _station(kind: String, index: int, pos: Vector3, pick_size: Vector3, label_text: String, label_y: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var key := "%s:%d" % [kind, index]
	pick_size *= MODEL_SCALE
	stations.append({"kind": kind, "index": index, "key": key,
		"aabb": AABB(pos + Vector3(-pick_size.x * 0.5, 0, -pick_size.z * 0.5), pick_size)})
	# 이름은 모델 바로 아래 (위에 떠 있던 아이콘 대신 — 12/14)
	labels[key] = _label(root, label_text, 0.0)
	labels[key].offset = Vector2(0, -28)
	var ic := Sprite3D.new()
	ic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ic.no_depth_test = true
	ic.render_priority = 5
	ic.pixel_size = 0.0008
	ic.fixed_size = true
	ic.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ic.position = Vector3(0, label_y, 0)
	ic.offset = Vector2(0, 50)   # 이름표 바로 위 (화면 픽셀 기준)
	root.add_child(ic)
	icons[key] = ic
	roots[key] = root
	var model := Node3D.new()      # 모델은 크게 (공간이 넉넉함 — 12/14)
	model.scale = Vector3.ONE * MODEL_SCALE
	root.add_child(model)
	if kind in ["workbench", "merchant", "sacks"]:
		# 오른쪽 건물은 테두리가 없어서 모래 바닥에 묻혀 보임 (12/16) → 진한 테두리 + 밝은 돌판 받침
		var w := pick_size.x / MODEL_SCALE + 0.5
		var d := pick_size.z / MODEL_SCALE + 0.5
		var rim := _mat_unique(RIM_COLOR, 0.9)
		rim.emission_enabled = true
		rim.emission = Color.BLACK
		_box(model, Vector3(w, 0.1, d), Vector3(0, 0.05, 0), rim)
		_box(model, Vector3(w - 0.3, 0.14, d - 0.3), Vector3(0, 0.07, 0), _mat(MAT_COLOR, 0.95))
		rims[key] = rim
	return model


## 마우스 광선이 맞는 물건 (가장 가까운 것). 없으면 {}
func pick(from: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for st in stations:
		var box: AABB = st["aabb"]
		var hit = box.intersects_ray(from, dir)
		if hit != null:
			var d := from.distance_to(hit)
			if d < best_d:
				best_d = d
				best = st
	return best


func click(from: Vector3, dir: Vector3) -> bool:
	var st := pick(from, dir)
	if st.is_empty():
		return false
	clicked.emit(st["kind"], st["index"])
	return true


## 마우스를 올린 물건 강조
func set_hover(from: Vector3, dir: Vector3, enabled: bool) -> void:
	var st: Dictionary = pick(from, dir) if enabled else {}
	var key: String = st.get("key", "")
	if key == hovered:
		return
	if hovered != "":
		_hover(hovered, false)
	hovered = key
	if hovered != "":
		_hover(hovered, true)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hovered != "" else Input.CURSOR_ARROW)


func _hover(key: String, on: bool) -> void:
	var l: Label3D = labels[key]
	l.modulate = Color(1, 0.85, 0.35) if on else Color(1, 0.96, 0.85)
	var r: Node3D = roots[key]
	r.scale = Vector3.ONE * (1.06 if on else 1.0)
	if rims.has(key):
		var m: StandardMaterial3D = rims[key]
		m.albedo_color = RIM_HOVER if on else RIM_COLOR
		m.emission = Color(0.5, 0.35, 0.05) if on else Color.BLACK


func _ready() -> void:
	var wood := _mat(Color(0.55, 0.36, 0.2))
	var wood_dark := _mat(Color(0.4, 0.25, 0.14))
	var stone := _mat(Color(0.55, 0.52, 0.48), 0.95)
	var iron := _mat(Color(0.18, 0.17, 0.17), 0.4, 0.7)

	# ── 오른쪽 세 건물: 12/16 "모델링 퀄리티 올려줘, 포대도 떡 같다" → 부품을 나눠 다시 만듦 (받침판 위 y=B)
	const B := 0.14
	var plank_a := _mat(Color(0.62, 0.41, 0.23))
	var plank_b := _mat(Color(0.56, 0.36, 0.2))
	var plank_c := _mat(Color(0.67, 0.46, 0.27))
	var steel := _mat(Color(0.62, 0.64, 0.68), 0.3, 0.85)
	var red_paint := _mat(Color(0.78, 0.2, 0.16), 0.5)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.85, 0.45)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.7, 0.3)
	glow.emission_energy_multiplier = 1.2

	# 작업대: 판자 세 장 상판 + 다리·가로대 + 아래 선반 + 뒤 공구판(망치·렌치·톱) + 바이스 + 공구함 + 등불
	var wb := _station("workbench", 0, POS_WORKBENCH, Vector3(2.4, 2.0, 1.6), "작업대", 2.3)
	for i in 3:
		_box(wb, Vector3(2.0, 0.1, 0.32), Vector3(0, B + 0.86, -0.34 + i * 0.34), [plank_a, plank_b, plank_c][i])
	_box(wb, Vector3(2.04, 0.06, 0.06), Vector3(0, B + 0.8, 0.5), wood_dark)               # 앞 테
	for x in [-0.88, 0.88]:
		for z in [-0.42, 0.42]:
			_box(wb, Vector3(0.13, 0.82, 0.13), Vector3(x, B + 0.41, z), wood_dark)
		_box(wb, Vector3(0.08, 0.08, 0.84), Vector3(x, B + 0.22, 0), wood_dark)            # 옆 가로대
	_box(wb, Vector3(1.76, 0.06, 0.8), Vector3(0, B + 0.28, 0), plank_b)                     # 아래 선반
	_box(wb, Vector3(0.5, 0.26, 0.34), Vector3(-0.5, B + 0.44, 0.05), wood)                   # 선반 위 나무 상자
	_box(wb, Vector3(0.52, 0.04, 0.36), Vector3(-0.5, B + 0.58, 0.05), wood_dark)
	for x in [-0.95, 0.95]:
		_box(wb, Vector3(0.1, 1.05, 0.1), Vector3(x, B + 1.38, -0.46), wood_dark)          # 공구판 기둥
	_box(wb, Vector3(1.8, 0.78, 0.05), Vector3(0, B + 1.38, -0.47), _mat(Color(0.74, 0.6, 0.42)))
	_box(wb, Vector3(1.9, 0.08, 0.08), Vector3(0, B + 1.8, -0.46), wood_dark)
	# 공구판에 걸린 망치·렌치·톱
	_box(wb, Vector3(0.05, 0.42, 0.04), Vector3(-0.6, B + 1.32, -0.43), wood)
	_box(wb, Vector3(0.2, 0.08, 0.07), Vector3(-0.6, B + 1.55, -0.42), steel)
	_box(wb, Vector3(0.05, 0.4, 0.03), Vector3(-0.25, B + 1.34, -0.43), steel)
	_rbox(wb, Vector3(0.16, 0.07, 0.03), Vector3(-0.25, B + 1.56, -0.43), steel, Vector3(0, 0, 25))
	_box(wb, Vector3(0.5, 0.17, 0.015), Vector3(0.3, B + 1.35, -0.43), steel)
	_box(wb, Vector3(0.14, 0.2, 0.05), Vector3(0.6, B + 1.35, -0.43), red_paint)
	for i in 4:
		_box(wb, Vector3(0.04, 0.04, 0.03), Vector3(-0.8 + i * 0.5, B + 1.68, -0.43), wood_dark)   # 못
	# 바이스 (앞 왼쪽 모서리)
	_box(wb, Vector3(0.24, 0.16, 0.2), Vector3(-0.78, B + 1.0, 0.42), iron)
	_box(wb, Vector3(0.24, 0.12, 0.05), Vector3(-0.78, B + 1.02, 0.55), iron)
	var screw := _cyl(wb, 0.025, 0.025, 0.3, Vector3(-0.78, B + 0.98, 0.62), steel)
	screw.rotation_degrees = Vector3(90, 0, 0)
	_box(wb, Vector3(0.26, 0.03, 0.03), Vector3(-0.78, B + 0.98, 0.77), steel)
	# 빨간 공구함
	_box(wb, Vector3(0.52, 0.22, 0.28), Vector3(-0.1, B + 1.02, 0.05), red_paint)
	_box(wb, Vector3(0.54, 0.05, 0.3), Vector3(-0.1, B + 1.15, 0.05), _mat(Color(0.6, 0.12, 0.1), 0.5))
	_box(wb, Vector3(0.26, 0.04, 0.04), Vector3(-0.1, B + 1.25, 0.05), iron)
	# 고치는 중인 청소기 머리 (민트 돔)
	_sph(wb, 0.2, 0.26, Vector3(0.5, B + 0.98, 0.08), _mat(Color(0.55, 0.9, 0.8), 0.4), Vector3(1, 1, 1))
	_cyl(wb, 0.22, 0.22, 0.05, Vector3(0.5, B + 0.93, 0.08), _mat(Color(0.25, 0.25, 0.28), 0.8))
	# 등불
	_cyl(wb, 0.07, 0.08, 0.04, Vector3(0.85, B + 0.93, -0.25), iron)
	_cyl(wb, 0.06, 0.06, 0.16, Vector3(0.85, B + 1.03, -0.25), glow)
	_cyl(wb, 0.0, 0.08, 0.08, Vector3(0.85, B + 1.15, -0.25), iron)

	# 상인 수레: 판자 짐칸 + 바큇살 바퀴 + 손잡이 + 줄무늬 차양(술 장식) + 짐(상자·항아리·양탄자·포대) + 등불·간판
	var mc := _station("merchant", 0, POS_MERCHANT, Vector3(2.4, 2.4, 1.6), "레일라 상점", 2.7)
	_box(mc, Vector3(2.0, 0.1, 1.15), Vector3(0, B + 0.72, 0), plank_b)                    # 바닥
	for z in [-0.55, 0.55]:
		for i in 2:
			_box(mc, Vector3(2.0, 0.15, 0.06), Vector3(0, B + 0.86 + i * 0.17, z), [plank_a, plank_c][i])
	for x in [-0.98, 0.98]:
		_box(mc, Vector3(0.06, 0.32, 1.15), Vector3(x, B + 0.94, 0), plank_a)
	_box(mc, Vector3(1.9, 0.06, 0.06), Vector3(0, B + 0.62, 0), wood_dark)                  # 차축 받침
	for z in [-0.68, 0.68]:
		var wheel := Node3D.new()
		wheel.position = Vector3(0, B + 0.46, z)
		mc.add_child(wheel)
		var rim_t := _tor(wheel, 0.36, 0.45, Vector3.ZERO, wood_dark)
		rim_t.rotation_degrees = Vector3(90, 0, 0)
		var hub := _cyl(wheel, 0.08, 0.08, 0.14, Vector3.ZERO, iron)
		hub.rotation_degrees = Vector3(90, 0, 0)
		for k in 8:
			_rbox(wheel, Vector3(0.05, 0.72, 0.04), Vector3.ZERO, wood, Vector3(0, 0, k * 22.5))
	for z in [-0.4, 0.4]:
		_rbox(mc, Vector3(1.0, 0.07, 0.07), Vector3(1.4, B + 0.5, z), wood_dark, Vector3(0, 0, -22))   # 손잡이
	_box(mc, Vector3(0.07, 0.07, 0.9), Vector3(1.86, B + 0.3, 0), wood_dark)
	for x in [-0.93, 0.93]:
		for z in [-0.52, 0.52]:
			_box(mc, Vector3(0.07, 1.25, 0.07), Vector3(x, B + 1.62, z), wood_dark)          # 차양 기둥
	var awn_red := _mat(Color(0.85, 0.25, 0.2), 0.9)
	var awn_cream := _mat(Color(0.97, 0.9, 0.75), 0.9)
	for side in [-1, 1]:
		for i in 6:
			_rbox(mc, Vector3(0.36, 0.05, 0.72), Vector3(-0.9 + i * 0.36, B + 2.33, side * 0.33), awn_red if i % 2 == 0 else awn_cream, Vector3(side * 16, 0, 0))
	for i in 12:
		_rbox(mc, Vector3(0.12, 0.12, 0.03), Vector3(-1.02 + i * 0.185, B + 2.17, 0.7), awn_red if i % 2 == 0 else awn_cream, Vector3(0, 0, 45))
	_box(mc, Vector3(2.16, 0.07, 0.07), Vector3(0, B + 2.46, 0), wood_dark)                  # 용마루
	# 짐
	_box(mc, Vector3(0.46, 0.4, 0.44), Vector3(-0.55, B + 0.97, -0.15), plank_c)
	_box(mc, Vector3(0.48, 0.05, 0.46), Vector3(-0.55, B + 1.18, -0.15), wood_dark)
	_box(mc, Vector3(0.36, 0.3, 0.36), Vector3(-0.58, B + 1.36, -0.18), plank_a)
	var clay := _mat(Color(0.78, 0.45, 0.28), 0.8)
	for px in [0.05, 0.36]:
		_sph(mc, 0.17, 0.32, Vector3(px, B + 0.95, 0.2), clay, Vector3(1, 1, 1))
		_cyl(mc, 0.07, 0.09, 0.1, Vector3(px, B + 1.12, 0.2), clay)
		_cyl(mc, 0.09, 0.07, 0.03, Vector3(px, B + 1.18, 0.2), clay)
	var rug := _cyl(mc, 0.12, 0.12, 0.85, Vector3(0.25, B + 0.9, -0.3), _mat(Color(0.35, 0.3, 0.65), 0.9))
	rug.rotation_degrees = Vector3(0, 0, 90)
	for rx in [-0.1, 0.25, 0.6]:
		var band := _cyl(mc, 0.125, 0.125, 0.05, Vector3(rx, B + 0.9, -0.3), _mat(Color(0.95, 0.75, 0.3), 0.6))
		band.rotation_degrees = Vector3(0, 0, 90)
	_sack(mc, Vector3(0.72, B + 0.77, 0.15), 0.62, Color(0.76, 0.63, 0.42), 0.0, 8.0)
	# 등불 + 간판 (앞 기둥)
	_cyl(mc, 0.006, 0.006, 0.2, Vector3(0.93, B + 2.1, 0.62), iron)
	_cyl(mc, 0.07, 0.07, 0.16, Vector3(0.93, B + 1.92, 0.62), glow)
	_cyl(mc, 0.0, 0.09, 0.08, Vector3(0.93, B + 2.04, 0.62), iron)
	_box(mc, Vector3(0.5, 0.32, 0.04), Vector3(-0.6, B + 1.85, 0.6), plank_c)
	var coin := _cyl(mc, 0.1, 0.1, 0.03, Vector3(-0.6, B + 1.85, 0.63), _mat(Color(0.98, 0.78, 0.25), 0.3, 0.7))
	coin.rotation_degrees = Vector3(90, 0, 0)

	# 포대자루: 나무 깔판 위에 묶은 포대(목·끈·매듭)가 쌓임 + 뒤에 모래 받는 깔때기
	var sp := _station("sacks", 0, POS_SACKS, Vector3(2.0, 1.8, 1.6), "포대자루", 2.1)
	for z in [-0.5, 0.0, 0.5]:
		_box(sp, Vector3(1.8, 0.08, 0.12), Vector3(0, B + 0.04, z), wood_dark)               # 깔판 받침
	for i in 6:
		_box(sp, Vector3(0.26, 0.05, 1.3), Vector3(-0.75 + i * 0.3, B + 0.105, 0), [plank_a, plank_c][i % 2])
	var top := B + 0.13
	var spots := [[Vector3(-0.55, top, 0.32), 0.0, 4.0], [Vector3(0.0, top, 0.34), 30.0, -3.0], [Vector3(0.55, top, 0.3), -20.0, 5.0],
		[Vector3(-0.55, top, -0.3), 15.0, -4.0], [Vector3(0.0, top, -0.32), -10.0, 3.0], [Vector3(0.55, top, -0.28), 40.0, -5.0],
		[Vector3(0.12, top + 0.88, -0.1), 0.0, 82.0], [Vector3(-0.12, top + 0.88, 0.14), 0.0, -82.0]]   # 위에 눕힌 둘
	var tints := [Color(0.78, 0.65, 0.44), Color(0.72, 0.6, 0.4), Color(0.8, 0.68, 0.48), Color(0.74, 0.62, 0.41)]
	for i in spots.size():
		var sd: Array = spots[i]
		var sk := _sack(sp, sd[0], 1.0, tints[i % tints.size()], sd[1], sd[2])
		sk.visible = false
		sack_meshes.append(sk)
	# 깔때기 (호스가 여기로 들어옴) — 까만 철이라 정체 모를 버섯처럼 보여서 구리색 + 모래 (12/23)
	var copper := _mat(Color(0.86, 0.50, 0.28), 0.6)
	for x in [-0.3, 0.3]:
		for z in [-0.85, -0.45]:
			_box(sp, Vector3(0.06, 1.2, 0.06), Vector3(x, B + 0.6, z), wood_dark)
	_cyl(sp, 0.42, 0.12, 0.45, Vector3(0, B + 1.4, -0.65), copper)
	_cyl(sp, 0.45, 0.45, 0.07, Vector3(0, B + 1.63, -0.65), copper)
	_cyl(sp, 0.37, 0.37, 0.03, Vector3(0, B + 1.665, -0.65), _mat(Color(0.88, 0.70, 0.42), 1.0))     # 안에 담긴 모래
	_cyl(sp, 0.1, 0.1, 0.2, Vector3(0, B + 1.08, -0.65), copper)

	# 건설 부지: 연구 책상 / 용광로 / 공방 모델을 미리 만들어 두고 지어진 것만 보이게
	var brick := _mat(Color(0.62, 0.36, 0.25), 0.95)
	for i in POS_PADS.size():
		var pad := _station("pad", i, POS_PADS[i], Vector3(2.4, 2.4, 2.4), "", 2.6)
		# 받침: 오른쪽 건물들과 같은 밝은 돌판 + 진한 테두리 (회색 원판이라 따로 놀던 것 — 12/26)
		var prim := _mat_unique(RIM_COLOR, 0.9)
		prim.emission_enabled = true
		prim.emission = Color.BLACK
		_cyl(pad, 1.18, 1.18, 0.09, Vector3(0, 0.045, 0), prim)
		_cyl(pad, 1.06, 1.06, 0.12, Vector3(0, 0.06, 0), _mat(MAT_COLOR, 0.95))
		rims["pad:%d" % i] = prim
		# 빈 부지 표시 (말뚝 4개)
		var empty := Node3D.new()
		pad.add_child(empty)
		for a in 4:
			var ang := TAU * a / 4.0 + PI / 4.0
			_box(empty, Vector3(0.08, 0.5, 0.08), Vector3(cos(ang) * 0.85, 0.37, sin(ang) * 0.85), wood_dark)
		pad_empty.append(empty)

		# 연구 책상
		# 12/17 다시: 판자 상판·다리·가로대 + 쌓인 책 + 펼친 책 + 두루마리 + 잉크병·깃펜 + 등불 + 별자리 지도
		var rd := Node3D.new()
		pad.add_child(rd)
		var pa := _mat(Color(0.5, 0.31, 0.17))
		var pb := _mat(Color(0.45, 0.28, 0.15))
		for k in 3:
			_box(rd, Vector3(1.8, 0.1, 0.3), Vector3(0, 0.82, -0.3 + k * 0.3), [pa, pb, pa][k])
		for x in [-0.78, 0.78]:
			for z in [-0.36, 0.36]:
				_box(rd, Vector3(0.11, 0.78, 0.11), Vector3(x, 0.39, z), wood_dark)
			_box(rd, Vector3(0.07, 0.07, 0.72), Vector3(x, 0.2, 0), wood_dark)
		_box(rd, Vector3(1.5, 0.07, 0.07), Vector3(0, 0.2, 0.36), wood_dark)
		var page := _mat(Color(0.96, 0.92, 0.8))
		var book_cols := [Color(0.55, 0.15, 0.2), Color(0.18, 0.32, 0.55), Color(0.25, 0.45, 0.28), Color(0.6, 0.42, 0.15)]
		for k in 4:     # 쌓인 책 (조금씩 비뚤게)
			_rbox(rd, Vector3(0.42, 0.09, 0.3), Vector3(-0.6, 0.92 + k * 0.095, -0.12), _mat(book_cols[k]), Vector3(0, k * 9.0 - 12.0, 0))
			_rbox(rd, Vector3(0.38, 0.07, 0.27), Vector3(-0.585, 0.92 + k * 0.095, -0.12), page, Vector3(0, k * 9.0 - 12.0, 0))
		# 펼친 책
		_rbox(rd, Vector3(0.3, 0.03, 0.38), Vector3(-0.08, 0.885, 0.08), _mat(book_cols[0]), Vector3(0, 0, 6))
		_rbox(rd, Vector3(0.3, 0.03, 0.38), Vector3(0.21, 0.885, 0.08), _mat(book_cols[0]), Vector3(0, 0, -6))
		_rbox(rd, Vector3(0.28, 0.02, 0.35), Vector3(-0.08, 0.905, 0.08), page, Vector3(0, 0, 6))
		_rbox(rd, Vector3(0.28, 0.02, 0.35), Vector3(0.21, 0.905, 0.08), page, Vector3(0, 0, -6))
		# 두루마리 두 개 + 별자리 지도
		for k in 2:
			var scroll := _cyl(rd, 0.055, 0.055, 0.5, Vector3(0.55, 0.93, -0.25 + k * 0.13), _mat(Color(0.93, 0.85, 0.65)))
			scroll.rotation_degrees = Vector3(0, 15 * k, 90)
		_rbox(rd, Vector3(0.45, 0.01, 0.32), Vector3(0.5, 0.875, 0.22), _mat(Color(0.2, 0.25, 0.5)), Vector3(0, -10, 0))
		for k in 5:
			_box(rd, Vector3(0.025, 0.012, 0.025), Vector3(0.36 + k * 0.07, 0.885, 0.15 + (k % 2) * 0.1), _mat(Color(1.0, 0.92, 0.5)))
		# 잉크병 + 깃펜
		_cyl(rd, 0.05, 0.06, 0.09, Vector3(0.05, 0.92, -0.25), _mat(Color(0.1, 0.1, 0.14), 0.3))
		var quill := _cyl(rd, 0.004, 0.02, 0.34, Vector3(0.09, 1.04, -0.25), _mat(Color(0.97, 0.97, 0.95)))
		quill.rotation_degrees = Vector3(0, 0, -25)
		# 등불 (빛)
		var lamp_glow := StandardMaterial3D.new()
		lamp_glow.albedo_color = Color(1.0, 0.85, 0.45)
		lamp_glow.emission_enabled = true
		lamp_glow.emission = Color(1.0, 0.7, 0.3)
		lamp_glow.emission_energy_multiplier = 1.3
		_cyl(rd, 0.08, 0.1, 0.04, Vector3(0.72, 0.89, -0.05), _mat(Color(0.85, 0.65, 0.25), 0.35, 0.7))
		_cyl(rd, 0.06, 0.06, 0.14, Vector3(0.72, 0.98, -0.05), lamp_glow)
		_cyl(rd, 0.0, 0.08, 0.08, Vector3(0.72, 1.09, -0.05), _mat(Color(0.85, 0.65, 0.25), 0.35, 0.7))
		pad_research.append(rd)

		# 용광로: 벽돌 돔 + 굴뚝 + 불빛 나는 아궁이
		var kiln := Node3D.new()
		pad.add_child(kiln)
		# 12/23: AI 모델(번들거리는 갈색 뚝배기 모양)은 용광로로 안 보여서, 건설 창 그림처럼 불이 보이는 벽돌 화로로 다시 만듦
		var kb := _mat(Color(0.60, 0.33, 0.22), 0.95)
		var kb2 := _mat(Color(0.50, 0.27, 0.18), 0.95)
		var kstone := _mat(Color(0.66, 0.55, 0.40), 0.95)
		_box(kiln, Vector3(1.75, 0.16, 1.6), Vector3(0, 0.16, 0), kstone)
		for row in 6:     # 벽돌을 한 줄씩 어긋나게, 위로 갈수록 좁아짐
			var w := 1.42 - row * 0.05
			var y := 0.32 + row * 0.165
			for k in 4:
				var bx := -w * 0.5 + w * (k + 0.5) / 4.0
				var shade: Material = kb if (k + row) % 2 == 0 else kb2
				_box(kiln, Vector3(w / 4.0 - 0.025, 0.145, 0.2), Vector3(bx, y, -w * 0.5 + 0.1), shade)
				if row > 2 or k == 0 or k == 3:     # 앞 가운데 아래 세 줄은 아궁이 구멍
					_box(kiln, Vector3(w / 4.0 - 0.025, 0.145, 0.2), Vector3(bx, y, w * 0.5 - 0.1), shade)
				for sx in [-1.0, 1.0]:
					_box(kiln, Vector3(0.2, 0.145, w / 4.0 - 0.025), Vector3(sx * (w * 0.5 - 0.1), y, bx), shade)
		_box(kiln, Vector3(1.0, 0.95, 0.9), Vector3(0, 0.72, -0.08), _mat(Color(0.2, 0.09, 0.05), 1.0))      # 속 그을음 (벽돌 사이 줄눈)
		_box(kiln, Vector3(0.78, 0.12, 0.26), Vector3(0, 0.82, 0.58), kstone)      # 아궁이 위 돌
		for q in 4:                                                                 # 위 테두리 돌
			var ang := q * PI * 0.5
			_box(kiln, Vector3(1.36, 0.14, 0.24) if q % 2 == 0 else Vector3(0.24, 0.14, 1.36), Vector3(sin(ang) * 0.56, 1.33, cos(ang) * 0.56), kstone)
		var ember := StandardMaterial3D.new()
		ember.albedo_color = Color(1.0, 0.42, 0.1)
		ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_box(kiln, Vector3(0.9, 0.06, 0.9), Vector3(0, 1.3, 0), ember)
		Flame.fire(kiln, Vector3(0, 1.3, 0), 0.85, 5)                                 # 위로 솟는 불꽃
		var fire_mat := StandardMaterial3D.new()
		fire_mat.albedo_color = Color(1, 0.5, 0.15)
		fire_mat.emission_enabled = true
		fire_mat.emission = Color(1, 0.45, 0.1)
		fire_mat.emission_energy_multiplier = 0.4
		var mouth := _box(kiln, Vector3(0.66, 0.44, 0.1), Vector3(0, 0.48, 0.45), fire_mat)   # 아궁이 불빛
		pad_kilns.append(kiln)
		pad_fires.append(mouth)
		pad_fire_mats.append(fire_mat)

		# 공방 (작업 탁자 + 유리 공예품)
		var cb := Node3D.new()
		pad.add_child(cb)
		_box(cb, Vector3(1.5, 0.1, 0.9), Vector3(0, 0.75, 0), wood)
		for x in [-0.65, 0.65]:
			for z in [-0.35, 0.35]:
				_box(cb, Vector3(0.1, 0.72, 0.1), Vector3(x, 0.36, z), wood_dark)
		var glass_cols := [Color(0.5, 0.85, 1.0), Color(0.6, 1.0, 0.75), Color(1.0, 0.6, 0.8)]
		for g in 3:
			var gm := _mat(glass_cols[g], 0.1, 0.2)
			gm.emission_enabled = true
			gm.emission = glass_cols[g]
			gm.emission_energy_multiplier = 0.4
			_cyl(cb, 0.06, 0.13, 0.3, Vector3(-0.45 + g * 0.42, 0.95, 0.05), gm)
		_box(cb, Vector3(0.35, 0.3, 0.35), Vector3(0.0, 1.08, -0.25), iron)
		pad_crafts.append(cb)

		# 제사장의 집 (네페르): 모래색 집 + 파란 지붕 + 금빛 문틀
		var sandstone := _mat(Color(0.86, 0.74, 0.52), 0.9)
		var lapis := _mat(Color(0.16, 0.3, 0.7), 0.5)
		var gold := _mat(Color(0.95, 0.75, 0.25), 0.3, 0.7)
		var ph := Node3D.new()
		pad.add_child(ph)
		if not _ai_model(ph, "res://assets/models/priest_ai.glb", 2.0, 0.0, Vector3(0, 0.12, 0)):   # 12/17 ComfyUI 3D
			_box(ph, Vector3(1.6, 1.1, 1.3), Vector3(0, 0.67, 0), sandstone)
			var roof := _cyl(ph, 0.0, 1.15, 0.7, Vector3(0, 1.57, 0), lapis)
			roof.rotation_degrees = Vector3(0, 45, 0)
			(roof.mesh as CylinderMesh).radial_segments = 4
			_box(ph, Vector3(0.5, 0.75, 0.06), Vector3(0, 0.5, 0.66), _mat(Color(0.2, 0.12, 0.08)))
			_box(ph, Vector3(0.66, 0.1, 0.08), Vector3(0, 0.92, 0.67), gold)
			for x in [-0.33, 0.33]:
				_box(ph, Vector3(0.08, 0.8, 0.08), Vector3(x, 0.5, 0.67), gold)
			_box(ph, Vector3(0.12, 0.5, 0.12), Vector3(0, 2.0, 0), gold)       # 꼭대기 장식
		ph.visible = false
		pad_priest.append(ph)

		# 사자 제단 (세크메트): 돌 단 + 붉은 천 + 금빛 사자 머리 + 불꽃 그릇 둘
		var ln := Node3D.new()
		pad.add_child(ln)
		if not _ai_model(ln, "res://assets/models/lion_ai.glb", 2.35, 90.0, Vector3(0, LION_TOP - LION_FOOT * 2.35, -0.1)):   # 12/17 ComfyUI 3D (금빛 사자상)
			_box(ln, Vector3(1.8, 0.4, 1.4), Vector3(0, 0.32, 0), stone)
			_box(ln, Vector3(1.3, 0.35, 1.0), Vector3(0, 0.7, 0), stone)
			_box(ln, Vector3(1.32, 0.05, 0.5), Vector3(0, 0.9, 0.3), _mat(Color(0.75, 0.12, 0.15), 0.8))
			var head := MeshInstance3D.new()
			var hm := SphereMesh.new()
			hm.radius = 0.38
			hm.height = 0.7
			hm.material = gold
			head.mesh = hm
			head.position = Vector3(0, 1.25, -0.1)
			ln.add_child(head)
			var mane := MeshInstance3D.new()
			var mm := TorusMesh.new()
			mm.inner_radius = 0.3
			mm.outer_radius = 0.55
			mm.material = _mat(Color(0.8, 0.45, 0.15), 0.8)
			mane.mesh = mm
			mane.position = Vector3(0, 1.25, -0.15)
			mane.rotation_degrees = Vector3(90, 0, 0)
			ln.add_child(mane)
			for x in [-0.75, 0.75]:
				_cyl(ln, 0.16, 0.1, 0.25, Vector3(x, 1.0, 0.45), gold)
				var flame_m := StandardMaterial3D.new()
				flame_m.albedo_color = Color(1, 0.55, 0.15)
				flame_m.emission_enabled = true
				flame_m.emission = Color(1, 0.45, 0.1)
				flame_m.emission_energy_multiplier = 2.0
				flame_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				_cyl(ln, 0.0, 0.12, 0.3, Vector3(x, 1.27, 0.45), flame_m)
		if ln.get_child_count() == 1:     # 사자상(AI 모델)만 있음 → 반듯한 돌 단·붉은 천·불꽃 그릇 (12/26 다시)
			var sand_a := _mat(Color(0.80, 0.64, 0.43), 0.95)
			var sand_b := _mat(Color(0.70, 0.54, 0.36), 0.95)
			var trim := _mat(Color(0.86, 0.58, 0.18), 0.7)
			var cloth := _mat(Color(0.68, 0.13, 0.13), 0.9)
			_box(ln, Vector3(1.5, 0.14, 1.62), Vector3(0, 0.19, 0), sand_b)
			_box(ln, Vector3(1.24, 0.12, 1.42), Vector3(0, 0.32, 0), sand_a)
			_box(ln, Vector3(0.96, 0.4, 1.16), Vector3(0, 0.57, 0), sand_b)
			_box(ln, Vector3(1.02, 0.05, 1.22), Vector3(0, 0.755, 0), trim)
			_box(ln, Vector3(1.10, 0.08, 1.30), Vector3(0, LION_TOP - 0.04, 0), sand_a)
			_box(ln, Vector3(0.5, 0.02, 1.32), Vector3(0, LION_TOP + 0.005, 0), cloth)
			_box(ln, Vector3(0.5, 0.42, 0.03), Vector3(0, LION_TOP - 0.2, 0.66), cloth)
			_box(ln, Vector3(0.5, 0.05, 0.036), Vector3(0, LION_TOP - 0.39, 0.66), trim)
			for x: float in [-0.74, 0.74]:
				_cyl(ln, 0.05, 0.08, 0.5, Vector3(x, 0.37, 0.62), sand_b)
				_cyl(ln, 0.17, 0.09, 0.13, Vector3(x, 0.68, 0.62), trim)
				Flame.fire(ln, Vector3(x, 0.72, 0.62), 0.42, 3)
		ln.visible = false
		pad_lion.append(ln)

		# 탐험대 숙소: 줄무늬 천막 + 장작 + 고양이 밥그릇 + 발바닥 깃발
		var lg := Node3D.new()
		pad.add_child(lg)
		var tent := Node3D.new()
		tent.position = Vector3(0, 0.12, -0.1)
		lg.add_child(tent)
		Tent.build(tent, Color(0.80, 0.30, 0.20), Color(0.96, 0.88, 0.70), Color(0.22, 0.33, 0.58))
		for k in 3:                                                                  # 장작 세 개
			var lp := Vector3(0.70, 0.19 + (0.13 if k == 2 else 0.0), 0.68 + (0.075 if k == 2 else 0.15 * k))
			Tent.pole(lg, lp - Vector3(0.2, 0, 0), lp + Vector3(0.2, 0, 0), 0.072, _mat(Color(0.45, 0.28, 0.15)))
			Tent.pole(lg, lp - Vector3(0.204, 0, 0), lp + Vector3(0.204, 0, 0), 0.05, _mat(Color(0.80, 0.60, 0.38)))
		_cyl(lg, 0.17, 0.12, 0.1, Vector3(-0.68, 0.17, 0.78), _mat(Color(0.30, 0.52, 0.62)))   # 밥그릇과 생선
		_cyl(lg, 0.14, 0.14, 0.02, Vector3(-0.68, 0.215, 0.78), _mat(Color(0.18, 0.30, 0.36)))
		var fish := _mat(Color(0.74, 0.80, 0.84), 0.6)
		_sph(lg, 0.07, 0.14, Vector3(-0.68, 0.25, 0.78), fish, Vector3(1.7, 0.7, 0.8))
		var fin := _cyl(lg, 0.0, 0.07, 0.1, Vector3(-0.83, 0.26, 0.78), fish)
		fin.rotation_degrees = Vector3(0, 0, -90)
		var flag := Vector3(0.0, 0.12 + Tent.H, -1.0)
		Tent.pole(lg, flag, flag + Vector3(0, 0.86, 0), 0.024, _mat(Color(0.42, 0.27, 0.15)))
		_box(lg, Vector3(0.6, 0.4, 0.03), flag + Vector3(0.31, 0.64, 0), _mat(Color(0.95, 0.56, 0.20)))
		var paw := _mat(Color(1.0, 0.95, 0.84))
		for d in [[0.31, 0.58, 0.085], [0.20, 0.68, 0.034], [0.275, 0.74, 0.036], [0.35, 0.74, 0.036], [0.42, 0.68, 0.034]]:
			var toe := _cyl(lg, d[2], d[2], 0.045, flag + Vector3(d[0], d[1], 0), paw)
			toe.rotation_degrees = Vector3(90, 0, 0)
		lg.visible = false
		pad_lodge.append(lg)
	_bake_all()


## 최적화(12/17): 건물마다 상자·원기둥 수십 개 → 재질별 한 덩어리 (그리기 호출 수백 개 줄임)
func _bake_all() -> void:
	# 부지의 건물 모양(빈 부지·연구 책상·용광로…)은 보였다 숨었다 하니 각각 따로 합치고, 부지 바닥 합칠 땐 빼 둠
	# (12/17 버그: 같이 합쳐서 새 게임인데 부지 다섯 곳에 용광로가 다 보였음)
	var skip: Array = sack_meshes.duplicate()
	for arr in [pad_empty, pad_research, pad_kilns, pad_crafts, pad_priest, pad_lion, pad_lodge]:
		for n in arr:
			MeshBaker.bake(n as Node3D, sack_meshes)
			skip.append(n)
	for k in roots:
		MeshBaker.bake(roots[k] as Node3D, skip)
	for arr in [pad_research, pad_kilns, pad_priest, pad_lion, pad_lodge]:
		for n in arr:
			MeshBaker.add_outline(n as Node3D)
	for k in ["workbench", "merchant", "sacks"]:
		if roots.has(k):
			MeshBaker.add_outline(roots[k] as Node3D)


## 건설 직후: 부지가 통 튀어 오르며 반짝
func flash_pad(i: int) -> void:
	var r: Node3D = roots.get("pad:%d" % i)
	if r == null:
		return
	r.scale = Vector3(1.0, 0.2, 1.0)
	var tw := r.create_tween()
	tw.tween_property(r, "scale", Vector3(1.15, 1.25, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "scale", Vector3.ONE, 0.2)


func pad_position(i: int) -> Vector3:
	return POS_PADS[i]


func _mark(on: bool) -> String:
	return ""


## 이름표 위 아이콘: 할 일이 있으면 통통 튀고 금빛
func _icon(key: String, icon_name: String, on: bool) -> void:
	var ic: Sprite3D = icons[key]
	# 상인 수레 = 돈 모양 (얼굴 대신, 12/14)
	ic.texture = UISkin.icon("coin" if icon_name == "merchant" else icon_name)
	# 커졌다 작아지는 깜빡임은 거슬려서 뺌 — 할 일이 있으면 조금 크고 진하게만 (12/14)
	ic.scale = Vector3.ONE * (1.15 if on else 1.0)
	ic.modulate = Color(1, 1, 1) if on else Color(1, 1, 1, 0.75)
	(labels[key] as Label3D).modulate = Color(1, 0.85, 0.35) if (on or key == hovered) else Color(1, 0.96, 0.85)
	_on[key] = on
	# 할 게 있으면 멀리서도 이름 옆에 "!" (어디로 가야 할지 월드에서 바로 보이게)
	var l: Label3D = labels[key]
	var base := l.text.trim_prefix("! ")
	if l.text == "!":
		base = String(l.get_meta("base", ""))
	l.set_meta("base", base)
	# 멀리서는 "!"만 (이름끼리 겹치지 않게), 가까이 오면 "! 이름"
	l.text = "" if base == "" else (("! " + base) if on else base)


func _can_build_any() -> bool:
	for type in GameState.BUILD_ORDER:
		if GameState.can_build(type):
			return true
	return false


var labels_visible := true
var _on := {}
var _near := {}

func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("workshop", _pt0)


func _process_body(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	for k in labels:
		# 아이콘은 늘, 이름은 가까이 있거나 마우스를 올렸을 때만 (멀리서 글자가 겹치지 않게)
		var near := cam != null and cam.global_position.distance_to((roots[k] as Node3D).global_position) < 16.0
		_near[k] = near
		# 이름표는 마우스를 올렸을 때만 (12/15 "글자가 꼭 필요한가? 깔끔하게")
		(labels[k] as Label3D).visible = labels_visible and k == hovered and (labels[k] as Label3D).text != ""
		(icons[k] as Sprite3D).visible = false     # 떠 있는 아이콘은 뺌 — 이름표만
	# 포대자루: 완성된 포대 수만큼 보임
	for i in sack_meshes.size():
		(sack_meshes[i] as Node3D).visible = i < GameState.sacks
	# 살 수 있는 업그레이드가 있으면 이름 옆에 (!) 표시
	(labels["sacks:0"] as Label3D).text = "포대자루  ×%d" % GameState.sacks
	_icon("sacks:0", "sack", GameState.any_affordable("sack"))
	_icon("workbench:0", "workbench", GameState.any_affordable("workbench"))
	_icon("merchant:0", "merchant", GameState.any_affordable("merchant") or GameState.sacks > 0)
	# 건설 부지
	var first_empty_done := false
	for i in POS_PADS.size():
		var k: Dictionary = GameState.pads[i]
		var type: String = k["type"]
		var working: bool = type == "kiln" and (k["craft"] as Array).size() > 0
		var crafting: bool = type == "craft" and (k["craft"] as Array).size() > 0
		(pad_empty[i] as Node3D).visible = type == ""
		(pad_research[i] as Node3D).visible = type == "research"
		(pad_kilns[i] as Node3D).visible = type == "kiln"
		(pad_crafts[i] as Node3D).visible = type == "craft"
		(pad_priest[i] as Node3D).visible = type == "priest"
		(pad_lion[i] as Node3D).visible = type == "lion"
		(pad_lodge[i] as Node3D).visible = type == "lodge"
		(pad_fire_mats[i] as StandardMaterial3D).emission_energy_multiplier = (1.8 + sin(_t * 12.0 + i) * 0.6) if working else 0.3
		var l: Label3D = labels["pad:%d" % i]
		var pk := "pad:%d" % i
		match type:
			"research": l.text = "연구 책상"
			"priest": l.text = "제사장의 집"
			"lion": l.text = "사자 제단"
			"lodge": l.text = "탐험대 숙소"
			"kiln": l.text = "용광로" + ("\n굽는 중…" if working else "")
			"craft": l.text = "공방" + ("\n만드는 중…" if crafting else "")
			_: l.text = "건설" if (not first_empty_done and _can_build_any()) else ""   # 빈 부지 이름표는 지을 수 있는 첫 칸에만 (겹침 방지)
		match type:
			"research": _icon(pk, "skill", GameState.skill_points > 0)
			"priest": _icon(pk, "nefer", false)
			"lion": _icon(pk, "sekhmet", false)
			"lodge": _icon(pk, "miu", false)
			"kiln": _icon(pk, "glass", GameState.any_affordable("kiln"))
			"craft": _icon(pk, "dessert", GameState.any_affordable("craft"))
			_:
				_icon(pk, "build", _can_build_any() and not first_empty_done)   # 빈 부지는 첫 칸에만 "!"
				first_empty_done = true
