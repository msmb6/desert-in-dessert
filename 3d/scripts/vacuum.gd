extends Node3D
## 청소기 노즐. 마우스 위치를 따라다니고, 바닥에 흡입 범위 링을 표시합니다.

var head := MeshInstance3D.new()
var hose := MeshInstance3D.new()
var ring := MeshInstance3D.new()
var ring_mat := StandardMaterial3D.new()
var target := Vector3.ZERO
var ground_y := 0.0
var active := false
var weight := 0.0   # 모래 통이 찰수록 무거워져서 노즐이 굼뜨게 따라옴 (0~1)
var _t := 0.0
var body_mat := StandardMaterial3D.new()
var _tier := -1
const TIER_COLORS := [Color(0.2, 0.62, 0.66), Color(0.78, 0.45, 0.25), Color(0.82, 0.84, 0.88), Color(1.0, 0.8, 0.3)]   # 기본 → 구리 → 은 → 금
const RHYTHM_RING := [Color(1, 0.95, 0.7), Color(0.6, 0.9, 1.0), Color(0.75, 1.0, 0.5), Color(1.0, 0.6, 0.3)]


func _ready() -> void:
	body_mat.albedo_color = Color(0.2, 0.62, 0.66)
	body_mat.metallic = 0.4
	body_mat.roughness = 0.35

	var cone := CylinderMesh.new()
	cone.top_radius = 0.16
	cone.bottom_radius = 0.42
	cone.height = 0.45
	cone.material = body_mat
	head.mesh = cone
	head.position = Vector3(0, 0.225, 0)
	add_child(head)

	var mouth := MeshInstance3D.new()
	var mouth_mesh := CylinderMesh.new()
	mouth_mesh.top_radius = 0.43
	mouth_mesh.bottom_radius = 0.43
	mouth_mesh.height = 0.06
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.14)
	mouth_mesh.material = dark
	mouth.mesh = mouth_mesh
	mouth.position = Vector3(0, 0.03, 0)
	add_child(mouth)

	# 호스: 노즐 위에서 카메라 쪽 위로 뻗음
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.08
	pipe.bottom_radius = 0.08
	pipe.height = 5.0
	var hose_mat := StandardMaterial3D.new()
	hose_mat.albedo_color = Color(0.85, 0.35, 0.25)
	hose_mat.roughness = 0.6
	pipe.material = hose_mat
	hose.mesh = pipe
	hose.rotation_degrees = Vector3(0, 0, -28)   # 오른쪽 위로 기울임
	hose.position = Vector3(0, 0.45, 0) + Vector3(0, 2.5, 0).rotated(Vector3.BACK, deg_to_rad(-28))
	add_child(hose)

	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	torus.rings = 48
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1, 0.95, 0.7, 0.5)
	ring_mat.no_depth_test = true
	torus.material = ring_mat
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)


func tip() -> Vector3:
	return global_position + Vector3(0, 0.25, 0)


func _process(delta: float) -> void:
	_t += delta
	var hover: float = 0.35 if active else 0.6
	var goal := Vector3(target.x, ground_y + hover, target.z)
	position = position.lerp(goal, clampf(delta * (18.0 - 11.0 * weight), 0.0, 1.0))
	var r := GameState.suction_radius()
	ring.scale = Vector3(r, 1.0, r)
	ring.global_position = Vector3(position.x, ground_y + 0.03, position.z)
	ring.rotation.y = _t * (3.0 if active else 0.5)
	var rc: Color = RHYTHM_RING[GameState.rhythm_tier()]
	if GameState.frenzy_left > 0.0:
		rc = Color.from_hsv(fmod(_t * 0.5, 1.0), 0.6, 1.0)
	ring_mat.albedo_color = Color(rc.r, rc.g, rc.b, 0.85 if active else 0.4)
	head.position.x = sin(_t * 70.0) * 0.015 if active else 0.0
	# 업그레이드가 눈에 보이게: 흡입구 레벨만큼 노즐이 커지고, 레벨 합에 따라 색이 구리·은·금으로
	var lv := GameState.level("radius") + GameState.level("speed")
	var tier := 3 if lv >= 30 else (2 if lv >= 18 else (1 if lv >= 8 else 0))
	if tier != _tier:
		_tier = tier
		body_mat.albedo_color = TIER_COLORS[tier]
		body_mat.metallic = 0.4 + 0.15 * tier
		body_mat.roughness = 0.35 - 0.07 * tier
	var s := 1.0 + 0.035 * GameState.level("radius")
	head.scale = Vector3(s, s, s)
