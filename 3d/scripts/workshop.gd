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
var sack_meshes: Array = []
var pad_empty: Array = []     # 빈 부지 표시
var pad_research: Array = []  # 연구 책상 모델
var pad_kilns: Array = []     # 용광로 모델
var pad_crafts: Array = []    # 공방 모델
var pad_priest: Array = []    # 제사장의 집 (네페르)
var pad_lion: Array = []      # 사자 제단 (세크메트)
var pad_fires: Array = []
var pad_fire_mats: Array = []
var _t := 0.0


func _mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	mi.mesh = b
	mi.position = pos
	parent.add_child(mi)
	return mi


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
		var rim := _mat(RIM_COLOR, 0.9)
		rim.emission_enabled = true
		rim.emission = Color.BLACK
		_box(model, Vector3(w, 0.1, d), Vector3(0, 0.05, 0), rim)
		_box(model, Vector3(w - 0.3, 0.14, d - 0.3), Vector3(0, 0.07, 0), _mat(Color(0.86, 0.78, 0.62), 0.95))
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

	# 작업대 (기본 설치)
	var wb := _station("workbench", 0, POS_WORKBENCH, Vector3(2.4, 2.0, 1.6), "작업대", 2.3)
	_box(wb, Vector3(2.0, 0.15, 1.0), Vector3(0, 0.9, 0), wood)
	for x in [-0.85, 0.85]:
		for z in [-0.4, 0.4]:
			_box(wb, Vector3(0.12, 0.85, 0.12), Vector3(x, 0.42, z), wood_dark)
	_box(wb, Vector3(0.55, 0.28, 0.32), Vector3(-0.4, 1.12, 0), _mat(Color(0.75, 0.2, 0.15), 0.5))
	_box(wb, Vector3(0.08, 0.5, 0.08), Vector3(0.5, 1.22, 0.1), _mat(Color(0.6, 0.6, 0.65), 0.3, 0.8))

	# 상인 수레 (기본 설치)
	var mc := _station("merchant", 0, POS_MERCHANT, Vector3(2.4, 2.4, 1.6), "상인 수레", 2.7)
	_box(mc, Vector3(1.8, 0.7, 1.1), Vector3(0, 0.75, 0), wood)
	for z in [-0.6, 0.6]:
		var w := _cyl(mc, 0.4, 0.4, 0.12, Vector3(0, 0.4, z), wood_dark)
		w.rotation_degrees = Vector3(90, 0, 0)
	for x in [-0.85, 0.85]:
		_box(mc, Vector3(0.08, 1.2, 0.08), Vector3(x, 1.6, 0.5), wood_dark)
	_box(mc, Vector3(2.0, 0.08, 1.3), Vector3(0, 2.2, 0.15), _mat(Color(0.85, 0.3, 0.25)))
	_box(mc, Vector3(0.5, 0.35, 0.4), Vector3(0.4, 1.28, -0.1), _mat(Color(0.7, 0.85, 0.95, 1.0), 0.2))

	# 포대자루 (기본 설치): 모래 통을 비워 봉투에 담고, 포대가 쌓임
	var sp := _station("sacks", 0, POS_SACKS, Vector3(2.0, 1.8, 1.6), "포대자루", 2.1)
	_box(sp, Vector3(1.6, 0.12, 1.2), Vector3(0, 0.06, 0), wood_dark)
	var burlap := _mat(Color(0.72, 0.6, 0.4), 1.0)
	var spots := [Vector3(-0.4, 0.4, -0.25), Vector3(0.4, 0.4, -0.25), Vector3(-0.4, 0.4, 0.3), Vector3(0.4, 0.4, 0.3),
		Vector3(0, 0.95, -0.25), Vector3(0, 0.95, 0.3), Vector3(-0.2, 1.45, 0.0), Vector3(0.25, 1.45, 0.05)]
	for p in spots:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.34
		sm.height = 0.62
		sm.material = burlap
		s.mesh = sm
		s.position = p
		s.scale = Vector3(1.0, 0.95, 0.85)
		s.visible = false
		sp.add_child(s)
		sack_meshes.append(s)
	# 건설 부지: 연구 책상 / 용광로 / 공방 모델을 미리 만들어 두고 지어진 것만 보이게
	var brick := _mat(Color(0.62, 0.36, 0.25), 0.95)
	for i in POS_PADS.size():
		var pad := _station("pad", i, POS_PADS[i], Vector3(2.4, 2.4, 2.4), "", 2.6)
		_cyl(pad, 1.05, 1.1, 0.12, Vector3(0, 0.06, 0), stone)
		# 빈 부지 표시 (말뚝 4개)
		var empty := Node3D.new()
		pad.add_child(empty)
		for a in 4:
			var ang := TAU * a / 4.0 + PI / 4.0
			_box(empty, Vector3(0.08, 0.5, 0.08), Vector3(cos(ang) * 0.85, 0.37, sin(ang) * 0.85), wood_dark)
		pad_empty.append(empty)

		# 연구 책상
		var rd := Node3D.new()
		pad.add_child(rd)
		_box(rd, Vector3(1.8, 0.12, 0.9), Vector3(0, 0.8, 0), wood_dark)
		for x in [-0.8, 0.8]:
			_box(rd, Vector3(0.12, 0.8, 0.8), Vector3(x, 0.4, 0), wood_dark)
		_box(rd, Vector3(0.5, 0.12, 0.38), Vector3(-0.35, 0.92, 0.05), _mat(Color(0.55, 0.15, 0.2)))
		_box(rd, Vector3(0.46, 0.04, 0.34), Vector3(-0.35, 0.99, 0.05), _mat(Color(0.95, 0.9, 0.78)))
		var scroll := _cyl(rd, 0.07, 0.07, 0.6, Vector3(0.35, 0.93, -0.1), _mat(Color(0.93, 0.85, 0.65)))
		scroll.rotation_degrees = Vector3(0, 0, 90)
		pad_research.append(rd)

		# 용광로: 벽돌 돔 + 굴뚝 + 불빛 나는 아궁이
		var kiln := Node3D.new()
		pad.add_child(kiln)
		var dome := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.85
		sph.height = 1.7
		sph.material = brick
		dome.mesh = sph
		dome.position = Vector3(0, 0.2, 0)
		dome.scale = Vector3(1.0, 0.9, 1.0)
		kiln.add_child(dome)
		_cyl(kiln, 0.18, 0.22, 0.9, Vector3(0.3, 1.25, -0.25), brick)      # 굴뚝
		var fire_mat := StandardMaterial3D.new()
		fire_mat.albedo_color = Color(1, 0.5, 0.15)
		fire_mat.emission_enabled = true
		fire_mat.emission = Color(1, 0.45, 0.1)
		fire_mat.emission_energy_multiplier = 0.4
		var mouth := _box(kiln, Vector3(0.55, 0.42, 0.12), Vector3(0, 0.45, 0.8), fire_mat)   # 아궁이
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
		ln.visible = false
		pad_lion.append(ln)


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
		(pad_fire_mats[i] as StandardMaterial3D).emission_energy_multiplier = (1.8 + sin(_t * 12.0 + i) * 0.6) if working else 0.3
		var l: Label3D = labels["pad:%d" % i]
		var pk := "pad:%d" % i
		match type:
			"research": l.text = "연구 책상"
			"priest": l.text = "제사장의 집"
			"lion": l.text = "사자 제단"
			"kiln": l.text = "용광로" + ("\n굽는 중…" if working else "")
			"craft": l.text = "공방" + ("\n만드는 중…" if crafting else "")
			_: l.text = "건설" if (not first_empty_done and _can_build_any()) else ""   # 빈 부지 이름표는 지을 수 있는 첫 칸에만 (겹침 방지)
		match type:
			"research": _icon(pk, "skill", GameState.skill_points > 0)
			"priest": _icon(pk, "nefer", false)
			"lion": _icon(pk, "sekhmet", false)
			"kiln": _icon(pk, "glass", GameState.any_affordable("kiln"))
			"craft": _icon(pk, "dessert", GameState.any_affordable("craft"))
			_:
				_icon(pk, "build", _can_build_any() and not first_empty_done)   # 빈 부지는 첫 칸에만 "!"
				first_empty_done = true
