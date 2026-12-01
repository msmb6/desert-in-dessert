extends Node3D
## 3D 효과: 빨려 들어가는 모래 알갱이, 튀는 벽돌 조각, 떠오르는 숫자, 찾은 바늘

const FONT := preload("res://assets/fonts/NotoSansKR-Bold-subset.otf")
const POOL := 900

var mm := MultiMesh.new()
var pos := PackedVector3Array()
var vel := PackedVector3Array()
var life := PackedFloat32Array()
var kind := PackedByteArray()      # 0 = 비활성, 1 = 빨려감, 2 = 파편 (3 = 축하 불꽃: 파편과 같지만 천천히 떨어짐)
var age := PackedFloat32Array()
var target_id := PackedByteArray() # 빨려가는 대상 (0 노즐, 1 파트너)
var cols := PackedColorArray()
var targets: Array = [Vector3.ZERO, Vector3.ZERO]
var _next := 0

var needle: Node3D
var _t := 0.0


func _ready() -> void:
	pos.resize(POOL)
	vel.resize(POOL)
	life.resize(POOL)
	age.resize(POOL)
	kind.resize(POOL)
	target_id.resize(POOL)
	cols.resize(POOL)
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	box.material = mat
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = POOL
	mm.mesh = box
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	for i in POOL:
		kind[i] = 0
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_build_needle()


func _alloc() -> int:
	var i := _next
	_next = (_next + 1) % POOL
	return i


func spawn_suck(from: Vector3, who: int, color: Color, count := 3) -> void:
	for k in count:
		var i := _alloc()
		pos[i] = from + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.1), randf_range(-0.2, 0.2))
		vel[i] = Vector3(randf_range(-0.6, 0.6), randf_range(0.8, 1.6), randf_range(-0.6, 0.6))   # 먼저 살짝 떠오름
		life[i] = 1.2
		age[i] = 0.0
		kind[i] = 1
		target_id[i] = who
		cols[i] = color.darkened(randf() * 0.2)


func spawn_debris(at: Vector3, color: Color, count: int) -> void:
	for k in count:
		var i := _alloc()
		pos[i] = at
		vel[i] = Vector3(randf_range(-2.5, 2.5), randf_range(2.0, 4.5), randf_range(-2.5, 2.5))
		life[i] = 0.9
		kind[i] = 2
		cols[i] = color.darkened(randf() * 0.3)


## 사방으로 터지는 축하 알갱이 (제단·반짝이·필살기)
func spawn_burst(at: Vector3, color: Color, count: int, speed := 5.0) -> void:
	for k in count:
		var i := _alloc()
		pos[i] = at
		var d := Vector3(randf_range(-1, 1), randf_range(0.6, 1.6), randf_range(-1, 1)).normalized()
		vel[i] = d * speed * randf_range(0.5, 1.0)
		life[i] = randf_range(0.9, 1.6)
		age[i] = 0.0
		kind[i] = 3
		cols[i] = color.lightened(randf() * 0.3)


func float_text(at: Vector3, text: String) -> void:
	var l := Label3D.new()
	l.font = FONT
	l.text = text
	l.font_size = 48
	l.outline_size = 12
	l.modulate = Color(1, 0.95, 0.6)
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.global_position = at + Vector3(0, 0.8, 0)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 0.9, 0), 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func _process(delta: float) -> void:
	_t += delta
	for i in POOL:
		if kind[i] == 0:
			continue
		life[i] -= delta
		var k := kind[i]
		age[i] += delta
		if k == 1:
			# 자석 흡입: 처음 0.12초는 둥실 떠오르고, 그다음 점점 빨라지며 흡입구로 빨려 들어감
			var tgt: Vector3 = targets[target_id[i]] if target_id[i] < targets.size() else targets[0]
			var to: Vector3 = tgt - pos[i]
			if to.length() < 0.18:
				life[i] = 0.0
			if age[i] < 0.12:
				vel[i] = vel[i] * (1.0 - delta * 3.0)
			else:
				var spd := 4.0 + (age[i] - 0.12) * 40.0
				vel[i] = vel[i].lerp(to.normalized() * spd, clampf(delta * 10.0, 0.0, 1.0))
		elif k == 3:
			vel[i] = vel[i] * (1.0 - delta * 1.5) + Vector3(0, -4.0 * delta, 0)
		else:
			vel[i] = vel[i] + Vector3(0, -12.0 * delta, 0)
		pos[i] = pos[i] + vel[i] * delta
		if life[i] <= 0.0 or (k == 2 and pos[i].y < -0.2):
			kind[i] = 0
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		var s := clampf(life[i] * 2.0, 0.2, 1.0) * (1.4 if k == 3 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s, s)), pos[i]))
		mm.set_instance_color(i, cols[i])
	if needle.visible:
		needle.rotation.y += delta * 1.5
		needle.position.y = 0.9 + sin(_t * 3.0) * 0.12


# ── 바늘 ──────────────────────────────────────────────────
func _build_needle() -> void:
	needle = Node3D.new()
	needle.visible = false
	add_child(needle)
	var rod := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0
	cyl.bottom_radius = 0.045
	cyl.height = 1.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.94, 0.98)
	mat.metallic = 0.9
	mat.roughness = 0.2
	mat.emission_enabled = true
	mat.emission = Color(1, 0.95, 0.6)
	mat.emission_energy_multiplier = 1.5
	cyl.material = mat
	rod.mesh = cyl
	rod.rotation_degrees = Vector3(0, 0, 35)
	needle.add_child(rod)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.9, 0.5)
	light.light_energy = 2.5
	light.omni_range = 3.0
	needle.add_child(light)


func show_needle(at: Vector3) -> void:
	needle.position = at
	needle.visible = true


func clear_needle() -> void:
	needle.visible = false
