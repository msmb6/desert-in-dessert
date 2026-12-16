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
const HOSE_SEGS := 28
var hose_mat := StandardMaterial3D.new()
var _hose_segs: Array = []
var _hose_bands: Array = []
var tool := "vacuum"              # vacuum / shovel
var nozzle_offsets: Array = []     # 쌍둥이·세 갈래 노즐: 본 노즐 말고 추가로 빨아들이는 곳 (XZ 오프셋, 월드)
var _extra: Array = []             # [링, 작은 노즐] 쌍
var shovel := Node3D.new()
var drill := Node3D.new()
var _fins := Node3D.new()        # 구리 단계부터: 노즐 옆 날개
var _lamp := MeshInstance3D.new() # 은 단계부터: 노즐 위 빛나는 등
var _lamp_mat := StandardMaterial3D.new()
var _mouth := MeshInstance3D.new()
var _swing := 0.0
var _last_lv := -1
var _pop := 0.0          # 업그레이드를 산 순간 노즐이 '뿅' 커졌다 돌아옴
const SHOW_HOSE := true    # 호스는 화면 밖(오른쪽 아래)이 아니라 '포대자루'로 이어짐 (12/14 사용자 제안)
var hose_end := Vector3.INF   # main이 포대자루 위치를 넣어 줌
var hose_clear := 0.0          # 산 꼭대기 높이 (호스가 산을 뚫지 않게)
const SIZE := 1.5   # 카메라가 멀어서 노즐이 점처럼 보였음 → 크게 (12/14)
const TIER_COLORS := [Color(0.3, 0.75, 0.72), Color(0.78, 0.45, 0.25), Color(0.82, 0.84, 0.88), Color(1.0, 0.8, 0.3)]   # 기본 → 구리 → 은 → 금
const RHYTHM_RING := [Color(1, 0.95, 0.7), Color(0.6, 0.9, 1.0), Color(0.75, 1.0, 0.5), Color(1.0, 0.6, 0.3)]


func _ready() -> void:
	body_mat.albedo_color = Color(0.3, 0.75, 0.72)
	body_mat.metallic = 0.4
	body_mat.roughness = 0.35

	# 노즐 머리 (12/14 새 디자인: 원뿔 → 동글동글한 장난감 같은 돔 + 고무 범퍼 + 크림색 띠 + 크롬 목)
	var cone := SphereMesh.new()      # (이름은 그대로: 추가 노즐도 같은 모양)
	cone.radius = 0.42
	cone.height = 0.56
	cone.radial_segments = 24
	cone.rings = 12
	cone.material = body_mat
	head.mesh = cone
	head.position = Vector3(0, 0.22, 0)
	add_child(head)
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.16, 0.14, 0.15)
	rubber.roughness = 0.9
	var bumper := MeshInstance3D.new()
	var bt := TorusMesh.new()
	bt.inner_radius = 0.36
	bt.outer_radius = 0.5
	bt.rings = 24
	bt.ring_segments = 8
	bt.material = rubber
	bumper.mesh = bt
	bumper.position = Vector3(0, -0.15, 0)
	bumper.scale = Vector3(1, 0.7, 1)
	head.add_child(bumper)
	var cream := StandardMaterial3D.new()
	cream.albedo_color = Color(1.0, 0.95, 0.85)
	cream.roughness = 0.5
	var stripe := MeshInstance3D.new()
	var st := TorusMesh.new()
	st.inner_radius = 0.385
	st.outer_radius = 0.43
	st.rings = 24
	st.ring_segments = 6
	st.material = cream
	stripe.mesh = st
	stripe.position = Vector3(0, 0.04, 0)
	head.add_child(stripe)
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.85, 0.87, 0.9)
	chrome.metallic = 0.9
	chrome.roughness = 0.2
	var neck := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.09
	nm.bottom_radius = 0.12
	nm.height = 0.26
	nm.material = chrome
	neck.mesh = nm
	neck.position = Vector3(0, 0.33, 0)
	head.add_child(neck)
	var collar := MeshInstance3D.new()
	var cl := TorusMesh.new()
	cl.inner_radius = 0.08
	cl.outer_radius = 0.135
	cl.material = cream
	collar.mesh = cl
	collar.position = Vector3(0, 0.46, 0)
	head.add_child(collar)

	var mouth := _mouth
	var mouth_mesh := CylinderMesh.new()
	mouth_mesh.top_radius = 0.4
	mouth_mesh.bottom_radius = 0.4
	mouth_mesh.height = 0.06
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.14)
	mouth_mesh.material = dark
	mouth.mesh = mouth_mesh
	mouth.position = Vector3(0, 0.03, 0)
	add_child(mouth)

	# 호스: 노즐에서 화면 오른쪽 아래(플레이어 손 쪽)로 축 늘어진 주름관. 마디 여러 개로 곡선을 만듦
	hose_mat.albedo_color = Color(0.32, 0.33, 0.38)   # 진회색 주름관 (몸통 색이 돋보이게)
	hose_mat.roughness = 0.6
	var seg_mesh := CylinderMesh.new()
	seg_mesh.top_radius = 0.055
	seg_mesh.bottom_radius = 0.055
	seg_mesh.height = 1.0
	seg_mesh.radial_segments = 10
	seg_mesh.rings = 1
	seg_mesh.material = hose_mat
	var ring_mesh := TorusMesh.new()   # 주름 띠
	ring_mesh.inner_radius = 0.05
	ring_mesh.outer_radius = 0.075
	ring_mesh.rings = 10
	ring_mesh.ring_segments = 6
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.2, 0.2, 0.24)
	ring_mesh.material = band
	# 최적화(12/17): 마디 28개 + 띠 28개 = 메시 56개 → 멀티메시 2개 (그리기 호출 56 → 2)
	for pair in [[seg_mesh, true], [ring_mesh, false]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		mm.instance_count = HOSE_SEGS
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.top_level = true
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if pair[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 200, 400))   # 인스턴스가 움직여도 잘리지 않게
		add_child(mmi)
		(_hose_segs if pair[1] else _hose_bands).append(mmi)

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
	# 추가 노즐 2개 (레벨 단계에서 켜짐): 바닥 링 + 작은 노즐
	for k in 2:
		var r2 := MeshInstance3D.new()
		r2.mesh = torus
		r2.top_level = true
		r2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r2.visible = false
		add_child(r2)
		var h2 := MeshInstance3D.new()
		h2.mesh = cone
		h2.top_level = true
		h2.visible = false
		add_child(h2)
		_extra.append([r2, h2])
	# 삽: 나무 자루 + 쇠 날
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.36, 0.2)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.7, 0.72, 0.76)
	iron.metallic = 0.7
	iron.roughness = 0.3
	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.04
	hm.bottom_radius = 0.04
	hm.height = 1.3
	hm.material = wood
	handle.mesh = hm
	handle.position = Vector3(0, 0.95, 0)
	shovel.add_child(handle)
	var grip := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.3, 0.06, 0.06)
	gm.material = wood
	grip.mesh = gm
	grip.position = Vector3(0, 1.6, 0)
	shovel.add_child(grip)
	var blade := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.36, 0.42, 0.04)
	bm.material = iron
	blade.mesh = bm
	blade.position = Vector3(0, 0.2, 0)
	shovel.add_child(blade)
	shovel.visible = false
	shovel.scale = Vector3.ONE * 1.6       # 카메라가 멀어서 크게
	add_child(shovel)
	# 드릴: 노란 몸통 + 회색 나선 날
	var yel := StandardMaterial3D.new()
	yel.albedo_color = Color(0.95, 0.75, 0.2)
	var body := MeshInstance3D.new()
	var dbm := BoxMesh.new()
	dbm.size = Vector3(0.3, 0.45, 0.3)
	dbm.material = yel
	body.mesh = dbm
	body.position = Vector3(0, 0.95, 0)
	drill.add_child(body)
	var bit := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.0
	cm.height = 0.7
	cm.material = iron
	bit.mesh = cm
	bit.position = Vector3(0, 0.38, 0)
	drill.add_child(bit)
	drill.visible = false
	drill.scale = Vector3.ONE * 1.5
	add_child(drill)
	# 청소기 단계 장식 (업그레이드가 모양으로 보이게)
	var fin_mesh := CapsuleMesh.new()      # 구리 단계: 양옆 동그란 공기 구멍 (귀처럼)
	fin_mesh.radius = 0.1
	fin_mesh.height = 0.3
	var fin_mat := StandardMaterial3D.new()
	fin_mat.albedo_color = Color(1.0, 0.95, 0.85)
	fin_mesh.material = fin_mat
	for sx in [-1.0, 1.0]:
		var f := MeshInstance3D.new()
		f.mesh = fin_mesh
		f.position = Vector3(sx * 0.42, 0.02, 0)
		f.rotation = Vector3(0, 0, sx * 0.35)
		_fins.add_child(f)
	_fins.visible = false
	head.add_child(_fins)
	var lm := SphereMesh.new()
	lm.radius = 0.09
	lm.height = 0.18
	_lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_mat.albedo_color = Color(0.6, 1.0, 1.0)
	lm.material = _lamp_mat
	_lamp.mesh = lm
	_lamp.position = Vector3(0, 0.56, 0)
	_lamp.visible = false
	head.add_child(_lamp)


func tip() -> Vector3:
	return global_position + Vector3(0, 0.25, 0)


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("vacuum", _pt0)


func _process_body(delta: float) -> void:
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
	var tier := 3 if lv >= 15 else (2 if lv >= 10 else (1 if lv >= 5 else 0))   # 느려진 밸런스에 맞춰 (구리·은·금이 실제로 보이게)
	_fins.visible = tier >= 1
	_lamp.visible = tier >= 2
	if _lamp.visible:
		var glow := 0.75 + 0.25 * sin(_t * (8.0 if active else 2.0))
		_lamp_mat.albedo_color = (Color(1.0, 0.9, 0.4) if tier >= 3 else Color(0.6, 1.0, 1.0)) * glow
	if tier != _tier:
		_tier = tier
		body_mat.albedo_color = TIER_COLORS[tier]
		body_mat.metallic = 0.4 + 0.15 * tier
		body_mat.roughness = 0.35 - 0.07 * tier
	var lv_now := GameState.level("radius") + GameState.level("speed") + GameState.level("shovel")
	if _last_lv >= 0 and lv_now > _last_lv:
		_pop = 1.0
	_last_lv = lv_now
	_pop = maxf(0.0, _pop - delta * 2.5)
	var popk := sin(_pop * PI) * 0.45
	var s := SIZE * (1.0 + 0.035 * GameState.level("radius")) * (1.0 + popk)
	head.scale = Vector3(s, s, s)
	head.position.y = 0.22 * s
	_mouth.scale = Vector3(s, 1.0, s)
	if _pop > 0.0:
		ring_mat.albedo_color = Color(1.0, 0.9, 0.4, 0.95)
		ring.scale = ring.scale * (1.0 + popk * 1.5)
	shovel.scale = Vector3.ONE * 1.6 * (1.0 + popk)
	# 도구: 삽이면 노즐·호스 대신 삽, 링은 작게
	var is_shovel := tool == "shovel" or tool == "drill"   # 청소기 노즐·호스를 숨기는 도구
	drill.visible = tool == "drill"
	if tool == "drill":
		drill.rotation.y += delta * (30.0 if active else 4.0)
		drill.position = Vector3(sin(_t * 80.0) * 0.02 if active else 0.0, 0.0, 0.0)
	head.visible = not is_shovel
	for m in _hose_segs + _hose_bands:
		(m as Node3D).visible = SHOW_HOSE and not is_shovel
	_mouth.visible = not is_shovel
	shovel.visible = tool == "shovel"
	if is_shovel:
		ring.scale = Vector3(0.35 if not GameState.shovel_wide() else 0.6, 1.0, 0.35 if not GameState.shovel_wide() else 0.6)
		_swing = maxf(0.0, _swing - delta * 3.5)
		# 내려찍었다가 돌아옴
		var k := sin(_swing * PI)
		shovel.rotation = Vector3(-0.35 - 0.9 * k, 0.0, 0.25)
		shovel.position = Vector3(0.15, 0.1 + 0.5 * (1.0 - k), 0.25)
	# 추가 노즐
	for k in _extra.size():
		var on := not is_shovel and k < nozzle_offsets.size()
		var r2: MeshInstance3D = _extra[k][0]
		var h2: MeshInstance3D = _extra[k][1]
		r2.visible = on
		h2.visible = on
		if on:
			var off: Vector3 = nozzle_offsets[k]
			var p := Vector3(position.x + off.x, ground_y + 0.03, position.z + off.z)
			r2.global_position = p
			r2.scale = Vector3(r * 0.75, 1.0, r * 0.75)
			r2.rotation.y = -ring.rotation.y
			h2.global_position = p + Vector3(0, 0.3 + (sin(_t * 60.0 + k) * 0.01 if active else 0.0), 0)
			h2.scale = Vector3(0.6, 0.6, 0.6) * s
	if not is_shovel:
		if SHOW_HOSE:
			_update_hose()


func swing() -> void:
	_swing = 1.0


## 노즐 위 → 카메라 오른쪽 아래(화면 밖)까지 2차 베지어 + 처짐
func _update_hose() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _hose_segs.is_empty():
		return
	var a := global_position + Vector3(0, 0.68 * head.scale.y, 0)
	var b: Vector3
	var c: Vector3
	if hose_end != Vector3.INF:
		# 노즐 → 포대자루: 산을 넘어가게 위로 둥글게
		b = hose_end
		var mid := (a + b) * 0.5
		c = mid + Vector3(0, 2.0 + a.distance_to(b) * 0.35, 0)
		c.y = maxf(c.y, maxf(a.y, b.y) + 2.0)
		c.y = maxf(c.y, 2.0 * (hose_clear + 1.0) - (a.y + b.y) * 0.5)   # 곡선 꼭대기가 산보다 높게
	else:
		var cb := cam.global_transform.basis
		b = cam.global_position + cb.x * 2.2 - cb.y * 1.8 - cb.z * 1.0
		var mid2 := (a + b) * 0.5
		var sag := 0.6 + a.distance_to(b) * 0.08
		c = Vector3(mid2.x, minf(a.y, b.y) - sag + 1.2, mid2.z)
		c.y = maxf(c.y, a.y + 0.4)
	var prev := a
	for k in HOSE_SEGS:
		var t := float(k + 1) / HOSE_SEGS
		var p := a.lerp(c, t).lerp(c.lerp(b, t), t)
		p += Vector3(sin(_t * 3.0 + k) * 0.02, 0, 0) if active else Vector3.ZERO
		var d := p - prev
		var seg_len := d.length()
		if seg_len < 0.001:
			continue
		var y := d / seg_len
		var x := y.cross(Vector3.UP)
		if x.length() < 0.01:
			x = Vector3.RIGHT
		x = x.normalized()
		var z := x.cross(y).normalized()
		(_hose_segs[0] as MultiMeshInstance3D).multimesh.set_instance_transform(k, Transform3D(Basis(x, y * seg_len, z), (prev + p) * 0.5))
		(_hose_bands[0] as MultiMeshInstance3D).multimesh.set_instance_transform(k, Transform3D(Basis(x, y, z), p))
		prev = p
