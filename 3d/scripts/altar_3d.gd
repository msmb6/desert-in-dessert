extends Node3D
## 모래산 밑바닥(정중앙)에 묻혀 있는 제단. 스테이지마다 모양이 다름.
##   1: 둥근 석단   2: 네모 계단 제단   3: 네 기둥 제단   4: 피라미드 제단 (피라미드 속)
## 바늘을 찾으면(마지막 스테이지는 피라미드를 다 빨아들이면) 금빛으로 깨어나고 위에 바늘이 둥둥 뜸.

const STONE := Color(0.6, 0.53, 0.43)
const GOLD := Color(1.0, 0.8, 0.35)

var shape := 1
var top_y := 0.8                # 제단 윗면 높이 (바늘이 뜨는 기준)
var active := false
var _mats: Array = []           # 깨어날 때 금빛으로 바뀔 재질들
var _glow := 0.0                # 0 → 1
var _t := 0.0
var needle := Node3D.new()
var _needle_mat := StandardMaterial3D.new()
var light := OmniLight3D.new()
var ring := MeshInstance3D.new()


func _ready() -> void:
	_build_needle()
	light.light_color = GOLD
	light.light_energy = 0.0
	light.omni_range = 6.0
	add_child(light)


func _stone_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = STONE
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission = GOLD
	m.emission_energy_multiplier = 0.0
	_mats.append(m)
	return m


func _box(size: Vector3, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = _stone_mat()
	mi.mesh = b
	mi.position = pos
	add_child(mi)


func _cyl(top_r: float, bot_r: float, h: float, pos: Vector3, segs := 24) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = h
	c.radial_segments = segs
	c.material = _stone_mat()
	mi.mesh = c
	mi.position = pos
	add_child(mi)


## 스테이지에 맞는 모양으로 다시 만듦 (잠든 상태)
func build(stage: int) -> void:
	for c in get_children():
		if c != needle and c != light:
			c.queue_free()
	_mats.clear()
	shape = stage
	active = false
	_glow = 0.0
	_hint = 0.0
	needle.visible = false
	light.light_energy = 0.0
	match stage:
		1:   # 둥근 석단
			_cyl(1.0, 1.1, 0.35, Vector3(0, 0.175, 0))
			_cyl(0.7, 0.8, 0.35, Vector3(0, 0.525, 0))
			_cyl(0.45, 0.45, 0.12, Vector3(0, 0.76, 0))
			top_y = 0.82
		2:   # 네모 계단 제단
			_box(Vector3(2.0, 0.28, 2.0), Vector3(0, 0.14, 0))
			_box(Vector3(1.45, 0.28, 1.45), Vector3(0, 0.42, 0))
			_box(Vector3(0.9, 0.28, 0.9), Vector3(0, 0.7, 0))
			top_y = 0.84
		3:   # 네 기둥 제단
			_box(Vector3(2.0, 0.25, 2.0), Vector3(0, 0.125, 0))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_box(Vector3(0.28, 1.3, 0.28), Vector3(sx * 0.75, 0.9, sz * 0.75))
					_box(Vector3(0.38, 0.12, 0.38), Vector3(sx * 0.75, 1.6, sz * 0.75))
			_cyl(0.35, 0.45, 0.6, Vector3(0, 0.55, 0), 8)
			top_y = 0.85
		_:   # 피라미드 제단
			_box(Vector3(2.2, 0.2, 2.2), Vector3(0, 0.1, 0))
			_cyl(0.0, 1.0, 1.2, Vector3(0, 0.8, 0), 4)
			top_y = 1.4
	# 깨어나면 바닥에 빛나는 고리
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.25
	tm.outer_radius = 1.4
	var rm := StandardMaterial3D.new()
	rm.albedo_color = GOLD
	rm.emission_enabled = true
	rm.emission = GOLD
	rm.emission_energy_multiplier = 3.0
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.material = rm
	ring.mesh = tm
	ring.position = Vector3(0, 0.05, 0)
	ring.visible = false
	add_child(ring)


## 바늘을 올리고 금빛으로 깨어남. from = 바늘을 찾은 자리 (거기서 제단 위로 날아감)
func activate(from: Vector3) -> void:
	active = true
	needle.visible = true
	needle.global_position = from + Vector3(0, 0.3, 0)
	ring.visible = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(needle, "position", Vector3(0, top_y + 0.9, 0), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_glow", 1.0, 1.8).set_delay(0.6)


## 바늘이 가까워졌을 때: 잠든 제단이 희미하게 빛나며 떨림 (0~1)
func hint(strength: float) -> void:
	if active:
		return
	_hint = maxf(_hint, strength)


var _hint := 0.0


func _build_needle() -> void:
	needle.visible = false
	add_child(needle)
	var rod := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0
	cyl.bottom_radius = 0.05
	cyl.height = 1.1
	_needle_mat.albedo_color = Color(0.95, 0.95, 1.0)
	_needle_mat.metallic = 0.9
	_needle_mat.roughness = 0.2
	_needle_mat.emission_enabled = true
	_needle_mat.emission = Color(1, 0.95, 0.6)
	_needle_mat.emission_energy_multiplier = 2.0
	cyl.material = _needle_mat
	rod.mesh = cyl
	needle.add_child(rod)
	var nl := OmniLight3D.new()
	nl.light_color = Color(1, 0.92, 0.6)
	nl.light_energy = 1.5
	nl.omni_range = 2.5
	needle.add_child(nl)


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("altar_3d", _pt0)


func _process_body(delta: float) -> void:
	_t += delta
	if not active:
		_hint = maxf(0.0, _hint - delta * 0.3)
		for m in _mats:
			(m as StandardMaterial3D).emission_energy_multiplier = _hint * (0.6 + 0.4 * sin(_t * 6.0))
		light.light_energy = _hint * 1.5
		light.position = Vector3(0, top_y, 0)
		position.x = sin(_t * 40.0) * 0.02 * _hint
		return
	position.x = 0.0
	# 금빛으로 물들기
	for m in _mats:
		var mat: StandardMaterial3D = m
		mat.albedo_color = STONE.lerp(GOLD, _glow * 0.7)
		mat.emission_energy_multiplier = _glow * (1.2 + sin(_t * 2.5) * 0.3)
	light.position = Vector3(0, top_y + 0.5, 0)
	light.light_energy = _glow * (3.0 + sin(_t * 2.5) * 0.5)
	var rmat: StandardMaterial3D = (ring.mesh as TorusMesh).material
	rmat.albedo_color.a = _glow * (0.6 + 0.3 * sin(_t * 3.0))
	ring.scale = Vector3.ONE * (1.0 + 0.05 * sin(_t * 2.0))
	# 바늘: 둥둥 떠서 천천히 돎
	needle.rotation.y += delta * 1.2
	if _glow > 0.3:
		needle.position.y = top_y + 0.9 + sin(_t * 2.0) * 0.15
