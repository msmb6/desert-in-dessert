extends Node3D
## 사막 꾸미기: 모래산 주변에 야자수·선인장·바위·옛 석상, 주인공의 야영지, 상인 옆 항아리
## 모델은 Kenney(CC0) — assets/models/CREDITS.txt
## 작업장(오른쪽 x≈18)과 건설 부지(앞쪽 z≈18)는 비워 둠

const M := "res://assets/models/%s"

# [모델, 위치, 크기, Y 회전(도)]
const PROPS := [
	# 야자수 (오아시스 느낌, 뒤쪽·왼쪽)
	["tree_palmTall.glb", Vector3(-21, 0, -19), 4.2, 20], ["tree_palmBend.glb", Vector3(-25, 0, -13), 4.0, 140],
	["tree_palmDetailedTall.glb", Vector3(-18.5, 0, -24), 4.4, 70], ["tree_palm.glb", Vector3(22, 0, -19), 4.0, 200],
	["tree_palmShort.glb", Vector3(25, 0, -12), 3.6, 310], ["tree_palmDetailedShort.glb", Vector3(-24, 0, 6), 3.8, 15],
	["tree_palmTall.glb", Vector3(-26, 0, 16), 4.3, 100], ["tree_palmBend.glb", Vector3(24, 0, 14), 3.8, 250],
	# 선인장
	["cactus_tall.glb", Vector3(-17.5, 0, -8), 3.4, 0], ["cactus_short.glb", Vector3(-18.5, 0, -6.5), 3.0, 60],
	["cactus_tall.glb", Vector3(22, 0, -13.5), 3.2, 90], ["cactus_short.glb", Vector3(-16.5, 0, 13), 3.0, 30],
	["cactus_tall.glb", Vector3(13, 0, 23), 3.6, 200], ["cactus_short.glb", Vector3(-11, 0, -21), 3.2, 120],
	["cactus_tall.glb", Vector3(7, 0, -26), 3.4, 45], ["cactus_short.glb", Vector3(29, 0, 3), 3.0, 160],
	["cactus_tall.glb", Vector3(-30, 0, -2), 3.6, 10], ["cactus_short.glb", Vector3(-4, 0, 27), 3.0, 80],
	# 바위
	["rock_largeA.glb", Vector3(-19, 0, -14), 3.0, 30], ["rock_largeB.glb", Vector3(26.5, 0, -4.5), 2.6, 120],
	["rock_largeC.glb", Vector3(-24, 0, -21), 2.4, 200], ["rock_smallA.glb", Vector3(-16, 0, -17), 3.0, 0],
	["rock_smallB.glb", Vector3(26.5, 0, 4.5), 3.0, 70], ["rock_smallC.glb", Vector3(-20, 0, 2), 3.0, 140],
	["rock_smallA.glb", Vector3(11, 0, -18), 2.6, 210], ["formation_rock.gltf", Vector3(-28, 0, -26), 5.0, 30],
	["formation_rock.gltf", Vector3(30, 0, -24), 4.5, 160],
	# 옛 신전의 흔적 (뒤쪽)
	["statue_head.glb", Vector3(0, 0, -27), 3.6, 0], ["statue_column.glb", Vector3(-5, 0, -24), 4.0, 0],
	["statue_columnDamaged.glb", Vector3(5, 0, -24), 4.0, 0], ["statue_column.glb", Vector3(-9, 0, -22), 3.6, 0],
	["statue_columnDamaged.glb", Vector3(9, 0, -22), 3.6, 40], ["statue_obelisk.glb", Vector3(-14, 0, -25), 4.5, 0],
	["statue_obelisk.glb", Vector3(14, 0, -25), 4.5, 0], ["statue_ring.glb", Vector3(-22, 0, -4), 3.0, 80],
	["statue_block.glb", Vector3(-6, 0, -26), 2.4, 20], ["statue_block.glb", Vector3(7, 0, -27), 2.0, 60],
	# 주인공의 야영지 (앞쪽 왼편 — 미우가 주인공을 깨운 곳)
	["campfire_stones.glb", Vector3(-12.5, 0, 21), 3.0, 0],
	["log_stack.glb", Vector3(-11, 0, 23.5), 2.6, 80], ["shovel.gltf", Vector3(-13.5, 0.05, 24.5), 2.4, 30],
	["bottle.gltf", Vector3(-14.4, 0, 20.4), 1.6, 0],
	# 상인 수레 옆 항아리·표지판
	["pot_large.glb", Vector3(20.6, 0, -1.6), 2.4, 0], ["pot_small.glb", Vector3(20.4, 0, 0.4), 2.4, 40],
	["pot_small.glb", Vector3(21.2, 0, -0.4), 2.0, 100], ["sign.glb", Vector3(-10.5, 0, 16.6), 3.0, 0],
	["grass_large.glb", Vector3(-17, 0, -12), 3.0, 0], ["grass_large.glb", Vector3(22, 0, 12), 3.0, 50],
	["grass_large.glb", Vector3(-23, 0, -17), 3.4, 20], ["grass_large.glb", Vector3(-24.5, 0, 12), 3.0, 90],
	# 모래에 반쯤 묻힌 난파선 (사막은 옛날 바다였다…) + 바위 무리
	["ship_wreck.gltf", Vector3(42, -0.6, 4), 3.2, 35], ["formationLarge_stone.gltf", Vector3(-34, 0, 29), 2.8, 120],
	["plant.gltf", Vector3(-22, 0, -21), 3.0, 0], ["plant.gltf", Vector3(23, 0, -16), 2.6, 90], ["plant.gltf", Vector3(-27, 0, 9), 2.8, 45],
]

var campfire_light := OmniLight3D.new()
var probe: Array = []        # 시험용: [이름, 노드] (구운 뒤엔 AABB만 남김)
var probe_info: Array = []
var _t := 0.0


func _ready() -> void:
	for p in PROPS:
		var path: String = M % p[0]
		if not ResourceLoader.exists(path):
			continue
		var scene: PackedScene = load(path)
		var inst: Node3D = scene.instantiate()
		inst.position = p[1]
		inst.scale = Vector3.ONE * float(p[2])
		inst.rotation_degrees.y = float(p[3])
		_tone(inst, OWN.get(p[0], {}))
		add_child(inst)
		# 일부 모델(formation_rock·ship_wreck 등)은 원점에서 멀리 떨어진 곳에 메시가 있어서, 돌리면 엉뚱한 곳에 섬
		# → formation_rock 하나가 모래밭 앞(-7, 11)에 서서 '모래 기둥'처럼 보였음 (12/18). 메시 가운데를 지정 위치로 맞춤
		var bb0 := _aabb_of(inst)
		if bb0.size != Vector3.ZERO:
			var cc := bb0.get_center()
			inst.position += Vector3(p[1].x - cc.x, 0.0, p[1].z - cc.z)
		probe.append([p[0], inst])
	# 모닥불 불빛 (깜빡임)
	campfire_light.position = Vector3(-12.5, 0.8, 21)
	campfire_light.light_color = Color(1.0, 0.5, 0.18)      # 노란빛이 바닥을 레몬색으로 태우던 것 → 주황, 조금 약하게 (12/26)
	campfire_light.light_energy = 0.8
	campfire_light.omni_range = 5.0
	add_child(campfire_light)
	_campfire(Vector3(-12.5, 0, 21))
	var tent := Node3D.new()      # 주인공의 천막 (입구가 모닥불 쪽)
	tent.position = Vector3(-16.0, 0, 22.0)
	tent.rotation_degrees.y = 72.0
	tent.scale = Vector3.ONE * 1.75
	add_child(tent)
	Tent.build(tent, Color(0.24, 0.42, 0.52), Color(0.94, 0.86, 0.70), Color(0.62, 0.24, 0.18))
	for e in probe:
		var bb := _aabb_of(e[1] as Node3D)
		probe_info.append([e[0], snappedf(bb.get_center().x, 0.1), snappedf(bb.get_center().z, 0.1), snappedf(bb.size.y, 0.1)])
	probe.clear()
	MeshBaker.bake(self, [], true)   # 최적화(12/17): 야자수·선인장·바위 수십 개 → 재질별 한 덩어리
	for c in get_children():       # 외곽선 (12/23 사용자: 3D 모델들이 눈에 잘 안 띔)
		if c is MeshInstance3D:
			MeshBaker.add_outline(c)


## 모닥불: 맞대어 세운 장작 다섯 개 + 숯 + 불꽃 (둘레의 돌은 campfire_stones 모델)
func _campfire(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.38, 0.22, 0.12)
	wood.roughness = 0.95
	var coal := StandardMaterial3D.new()
	coal.albedo_color = Color(0.12, 0.08, 0.07)
	coal.roughness = 1.0
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.07
	log_mesh.bottom_radius = 0.09
	log_mesh.height = 1.0
	log_mesh.radial_segments = 7
	log_mesh.rings = 1
	log_mesh.material = wood
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var l := MeshInstance3D.new()
		l.mesh = log_mesh
		var out := Vector3(cos(a), 0, sin(a))
		l.position = out * 0.26 + Vector3(0, 0.34, 0)
		l.basis = Basis(out.cross(Vector3.UP).normalized(), deg_to_rad(40.0))      # 위쪽 끝이 가운데로 모이게
		root.add_child(l)
	var bed := CylinderMesh.new()
	bed.top_radius = 0.34
	bed.bottom_radius = 0.42
	bed.height = 0.1
	bed.radial_segments = 9
	bed.rings = 1
	bed.material = coal
	var b := MeshInstance3D.new()
	b.mesh = bed
	b.position.y = 0.05
	root.add_child(b)
	Flame.fire(root, Vector3(0, 0.1, 0), 1.15, 4)


## 모델 재질이 금속 1이라 해를 등진 면이 새까맸음 → 금속 0 + 색을 진하게(그냥 0이면 석상이 하얗고 야자수가 민트색), 석상은 사암색
## 재질 이름이 같으면 사본 하나를 같이 씀 (합치기가 그대로 되게)
const TONES := {
	"leafsGreen": Color(0.16, 0.42, 0.24), "grass": Color(0.36, 0.48, 0.22), "foliage": Color(0.18, 0.42, 0.26),
	"woodBark": Color(0.48, 0.30, 0.17), "woodBarkDark": Color(0.38, 0.23, 0.13), "wood": Color(0.55, 0.35, 0.20), "woodDark": Color(0.40, 0.25, 0.14), "woodInner": Color(0.76, 0.58, 0.38),
	"leaves": Color(0.30, 0.47, 0.29), "sand": Color(0.76, 0.60, 0.42), "iron": Color(0.33, 0.31, 0.31), "window": Color(0.40, 0.47, 0.50), "textile": Color(0.78, 0.68, 0.53),
	"stone": Color(0.72, 0.60, 0.44), "stoneDark": Color(0.56, 0.45, 0.32), "dirt": Color(0.66, 0.46, 0.29), "colorRed": Color(0.66, 0.16, 0.14),
}
## 파일마다 다르게 줄 색 (삽날은 쇠, 바위의 "wood"는 사암)
const OWN := {"shovel.gltf": {"stone": Color(0.50, 0.54, 0.58)}, "formation_rock.gltf": {"wood": Color(0.72, 0.52, 0.35)}}
static var _toned := {}

func _tone(n: Node, own := {}) -> void:
	for c in n.get_children():
		_tone(c, own)
	if not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null:
		return
	var mi := n as MeshInstance3D
	for k in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(k)
		if not (m is BaseMaterial3D) or (m as BaseMaterial3D).metallic < 0.2:      # 난파선·바위·삽(0.25)도 햇빛에 하얗게 날아가던 것 (12/26)
			continue
		if not _toned.has(m):
			var d: BaseMaterial3D = m.duplicate()
			d.albedo_color = own.get(String(m.resource_name), TONES.get(String(m.resource_name), Color(d.albedo_color.srgb_to_linear() * 0.95, 1.0)))
			d.metallic = 0.0
			d.roughness = 0.9
			_toned[m] = d
		mi.set_surface_override_material(k, _toned[m])


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("decor", _pt0)


func _process_body(delta: float) -> void:
	_t += delta
	campfire_light.light_energy = 0.75 + sin(_t * 9.0) * 0.12 + sin(_t * 23.0) * 0.08


## 시험용: 노드 아래 메시들의 월드 AABB
func _aabb_of(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D
		var bb: AABB = m.global_transform * m.get_aabb()
		if first:
			out = bb
			first = false
		else:
			out = out.merge(bb)
	return out
