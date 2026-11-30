extends Node3D
## 구덩이 옆 작업장. 물건을 누르면 그 물건의 창이 열립니다.
##   연구 책상(스킬트리) / 작업대(업그레이드) / 상인 수레(판매) / 포대 더미(통 비우기)
##   설치 공간 ×4 (가마솥 또는 공방 설치)
## 모양은 임시(기본 도형)라서 나중에 모델로 바꾸면 됩니다.

signal clicked(kind: String, index: int)

const FONT := preload("res://assets/fonts/NotoSansKR-Bold-subset.otf")

# 위치: 모래산(가운데, 밑동 지름 약 29m) 오른쪽에 가게들, 앞쪽에 설치 공간
const POS_RESEARCH := Vector3(17.8, 0, -6.6)
const POS_WORKBENCH := Vector3(17.8, 0, -3.4)
const POS_MERCHANT := Vector3(17.8, 0, -0.2)
const POS_SACKS := Vector3(17.8, 0, 3.0)
const POS_PADS := [Vector3(-5.4, 0, 17.8), Vector3(-1.8, 0, 17.8), Vector3(1.8, 0, 17.8), Vector3(5.4, 0, 17.8)]

var stations: Array = []  # {kind, index, key, aabb} — 클릭 판정용 상자
var hovered := ""
var labels := {}          # "kind:index" -> Label3D
var roots := {}           # "kind:index" -> Node3D
var sack_meshes: Array = []
var pad_kilns: Array = []     # 가마솥 모델 (설치되면 보임)
var pad_crafts: Array = []    # 공방 모델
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
	l.font_size = 44
	l.outline_size = 14
	l.pixel_size = 0.009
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
	stations.append({"kind": kind, "index": index, "key": key,
		"aabb": AABB(pos + Vector3(-pick_size.x * 0.5, 0, -pick_size.z * 0.5), pick_size)})
	labels[key] = _label(root, label_text, label_y)
	roots[key] = root
	return root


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


func _ready() -> void:
	var wood := _mat(Color(0.55, 0.36, 0.2))
	var wood_dark := _mat(Color(0.4, 0.25, 0.14))

	# 연구 책상
	var rd := _station("research", 0, POS_RESEARCH, Vector3(2.2, 2.0, 1.6), "연구 책상\n스킬트리", 2.2)
	_box(rd, Vector3(1.8, 0.12, 0.9), Vector3(0, 0.8, 0), wood_dark)
	for x in [-0.8, 0.8]:
		_box(rd, Vector3(0.12, 0.8, 0.8), Vector3(x, 0.4, 0), wood_dark)
	_box(rd, Vector3(0.5, 0.12, 0.38), Vector3(-0.35, 0.92, 0.05), _mat(Color(0.55, 0.15, 0.2)))      # 책
	_box(rd, Vector3(0.46, 0.04, 0.34), Vector3(-0.35, 0.99, 0.05), _mat(Color(0.95, 0.9, 0.78)))
	var scroll := _cyl(rd, 0.07, 0.07, 0.6, Vector3(0.35, 0.93, -0.1), _mat(Color(0.93, 0.85, 0.65)))
	scroll.rotation_degrees = Vector3(0, 0, 90)
	var candle := _cyl(rd, 0.05, 0.05, 0.25, Vector3(0.6, 0.98, 0.25), _mat(Color(0.98, 0.95, 0.85)))
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1, 0.8, 0.3)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1, 0.7, 0.2)
	flame_mat.emission_energy_multiplier = 3.0
	_box(candle, Vector3(0.05, 0.08, 0.05), Vector3(0, 0.17, 0), flame_mat)

	# 작업대
	var wb := _station("workbench", 0, POS_WORKBENCH, Vector3(2.4, 2.0, 1.6), "작업대\n업그레이드", 2.3)
	_box(wb, Vector3(2.0, 0.15, 1.0), Vector3(0, 0.9, 0), wood)
	for x in [-0.85, 0.85]:
		for z in [-0.4, 0.4]:
			_box(wb, Vector3(0.12, 0.85, 0.12), Vector3(x, 0.42, z), wood_dark)
	_box(wb, Vector3(0.55, 0.28, 0.32), Vector3(-0.4, 1.12, 0), _mat(Color(0.75, 0.2, 0.15), 0.5))
	_box(wb, Vector3(0.08, 0.5, 0.08), Vector3(0.5, 1.22, 0.1), _mat(Color(0.6, 0.6, 0.65), 0.3, 0.8))

	# 상인 수레
	var mc := _station("merchant", 0, POS_MERCHANT, Vector3(2.4, 2.4, 1.6), "상인 수레\n판매", 2.7)
	_box(mc, Vector3(1.8, 0.7, 1.1), Vector3(0, 0.75, 0), wood)
	for z in [-0.6, 0.6]:
		var w := _cyl(mc, 0.4, 0.4, 0.12, Vector3(0, 0.4, z), wood_dark)
		w.rotation_degrees = Vector3(90, 0, 0)
	for x in [-0.85, 0.85]:
		_box(mc, Vector3(0.08, 1.2, 0.08), Vector3(x, 1.6, 0.5), wood_dark)
	_box(mc, Vector3(2.0, 0.08, 1.3), Vector3(0, 2.2, 0.15), _mat(Color(0.85, 0.3, 0.25)))
	_box(mc, Vector3(0.5, 0.35, 0.4), Vector3(0.4, 1.28, -0.1), _mat(Color(0.7, 0.85, 0.95, 1.0), 0.2))   # 유리 상자

	# 포대 더미
	var sp := _station("sacks", 0, POS_SACKS, Vector3(2.0, 1.8, 1.6), "포대 더미\n통 비우기", 2.1)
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

	# 설치 공간 + 가마솥
	var stone := _mat(Color(0.55, 0.52, 0.48), 0.95)
	var iron := _mat(Color(0.18, 0.17, 0.17), 0.4, 0.7)
	for i in POS_PADS.size():
		var pad := _station("pad", i, POS_PADS[i], Vector3(2.2, 2.0, 2.2), "", 2.2)
		_cyl(pad, 0.95, 1.0, 0.12, Vector3(0, 0.06, 0), stone)
		var kiln := Node3D.new()
		pad.add_child(kiln)
		for a in 3:
			var ang := TAU * a / 3.0
			_box(kiln, Vector3(0.1, 0.5, 0.1), Vector3(cos(ang) * 0.5, 0.35, sin(ang) * 0.5), iron)
		_cyl(kiln, 0.78, 0.55, 0.85, Vector3(0, 0.95, 0), iron)
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.72
		tm.outer_radius = 0.86
		tm.material = iron
		rim.mesh = tm
		rim.position = Vector3(0, 1.38, 0)
		kiln.add_child(rim)
		var fire_mat := StandardMaterial3D.new()
		fire_mat.albedo_color = Color(1, 0.5, 0.15)
		fire_mat.emission_enabled = true
		fire_mat.emission = Color(1, 0.45, 0.1)
		fire_mat.emission_energy_multiplier = 2.0
		var fire := _box(kiln, Vector3(0.6, 0.2, 0.6), Vector3(0, 0.25, 0), fire_mat)
		pad_kilns.append(kiln)
		pad_fires.append(fire)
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
		_box(cb, Vector3(0.35, 0.3, 0.35), Vector3(0.0, 1.08, -0.25), iron)   # 작은 화로
		pad_crafts.append(cb)


func _process(delta: float) -> void:
	_t += delta
	# 포대 더미: 가득 찬 포대 수만큼 보임
	for i in sack_meshes.size():
		(sack_meshes[i] as Node3D).visible = i < GameState.sacks
	(labels["sacks:0"] as Label3D).text = "포대 더미 (%d)\n통 비우기" % GameState.sacks
	# 설치 공간 / 가마솥
	for i in POS_PADS.size():
		var k: Dictionary = GameState.pads[i]
		var type: String = k["type"]
		var working: bool = type == "kiln" and (k["slots"] as Array).size() > 0
		var crafting: bool = type == "craft" and (k["craft"] as Array).size() > 0
		(pad_kilns[i] as Node3D).visible = type == "kiln"
		(pad_crafts[i] as Node3D).visible = type == "craft"
		(pad_fires[i] as Node3D).visible = working
		if working:
			(pad_fire_mats[i] as StandardMaterial3D).emission_energy_multiplier = 1.6 + sin(_t * 12.0 + i) * 0.6
		var l: Label3D = labels["pad:%d" % i]
		match type:
			"kiln": l.text = "가마솥%s" % (" (굽는 중)" if working else "")
			"craft": l.text = "공방%s" % (" (만드는 중)" if crafting else "")
			_: l.text = "설치 공간 %d" % (i + 1)
