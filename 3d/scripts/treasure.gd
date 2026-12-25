extends Node3D
## 모래산 속에 묻힌 보물상자
##   스테이지마다 몇 개가 산 속 여러 높이에 묻혀 있고, 위의 모래를 빨아 내려가면 드러남
##   드러난 상자 근처를 직접 빨아들이면 덜덜 떨리다가 '딸깍' 열림 → 등급별 보상 + 도감 물건
##   (고양이는 상자를 못 엶 — 직접 플레이 보상)

signal exposed(pos: Vector3)
signal opened(pos: Vector3, rarity: String)

const CHEST := "res://assets/models/chest.gltf"
const OPEN_TIME := 1.1            # 근처를 이만큼(초) 빨아야 열림
const RARITY_COLOR := {"common": Color(1.0, 0.95, 0.85), "rare": Color(0.45, 0.75, 1.0), "epic": Color(1.0, 0.78, 0.25)}

var field: SandField3D
var chests: Array = []            # {col, layer, rarity, state(0 묻힘/1 드러남/2 열림), node, light, prog, glint_cd}
var _check_cd := 0.0
var _t := 0.0


func setup(f: SandField3D, stage: int) -> void:
	field = f
	for c in chests:
		if c["node"]:
			(c["node"] as Node3D).queue_free()
	chests.clear()
	_stage = stage
	if _load(stage):
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var want := 0 if field.is_final else 3 + stage
	var tries := 0
	while chests.size() < want and tries < 400:
		tries += 1
		var i := rng.randi_range(0, field.top.size() - 1)
		var base := int(field.solid[i]) if i < field.solid.size() else 0
		if field.top[i] - base < 8:
			continue
		var nx := i % SandField3D.N - field.needle_col % SandField3D.N
		var nz := i / SandField3D.N - field.needle_col / SandField3D.N
		if field.needle_col >= 0 and abs(nx) + abs(nz) < 6:
			continue
		var too_close := false
		for c in chests:
			var dx: int = i % SandField3D.N - int(c["col"]) % SandField3D.N
			var dz: int = i / SandField3D.N - int(c["col"]) / SandField3D.N
			if abs(dx) + abs(dz) < 8:
				too_close = true
		if too_close:
			continue
		chests.append({"col": i, "layer": rng.randi_range(base + 2, field.top[i] - 3), "rarity": GameState.roll_chest(),
			"state": 0, "node": null, "light": null, "prog": 0.0, "glint_cd": 0.0})


# ── 저장 (산 저장과 함께 불림): 새로고침해도 상자 위치·연 상자 유지 ──
const SAVE_PATH := "user://treasure.save"
var _stage := 1

func save_state() -> void:
	if GameState.field_hold:
		return
	var arr := []
	for c in chests:
		arr.append({"col": c["col"], "layer": c["layer"], "rarity": c["rarity"], "opened": int(c["state"]) == 2})
	var f := FileAccess.open(GameState.file_path(SAVE_PATH), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"stage": _stage, "chests": arr}))
		f.close()


func _load(stage: int) -> bool:
	if not FileAccess.file_exists(GameState.file_path(SAVE_PATH)):
		return false
	var f := FileAccess.open(GameState.file_path(SAVE_PATH), FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY or int(d.get("stage", -1)) != stage:
		return false
	# 산이 새로 만들어졌으면(진행 0) 저장된 상자는 버림
	if field.sand_removed <= 0:
		return false
	for e in d.get("chests", []):
		chests.append({"col": int(e["col"]), "layer": int(e["layer"]), "rarity": String(e["rarity"]),
			"state": 2 if bool(e["opened"]) else 0, "node": null, "light": null, "prog": 0.0, "glint_cd": 0.0})
	return true


func _make_chest(c: Dictionary) -> void:
	var root := Node3D.new()
	if ResourceLoader.exists(CHEST):
		var m: Node3D = (load(CHEST) as PackedScene).instantiate()
		m.scale = Vector3.ONE * 1.5
		m.position = Vector3(0, -0.15, 0)
		root.add_child(m)
	else:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.9, 0.6, 0.6)
		mi.mesh = b
		root.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = RARITY_COLOR[c["rarity"]]
	l.light_energy = 1.6
	l.omni_range = 3.0
	l.position = Vector3(0, 0.8, 0)
	root.add_child(l)
	# 12/18: 멀리서도 '저기 상자!'가 보이게 하늘로 솟는 빛기둥 (봇·사람 모두 드러난 상자를 몰라 한참 둠)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.3
	cyl.height = 6.0
	cyl.radial_segments = 8
	cyl.rings = 1
	beam.mesh = cyl
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var col: Color = RARITY_COLOR[c["rarity"]]
	bm.albedo_color = Color(col.r, col.g, col.b, 0.55)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0, 3.2, 0)
	root.add_child(beam)
	root.rotation.y = randf() * TAU
	add_child(root)
	c["node"] = root
	c["light"] = l
	c["beam"] = beam


## 매 프레임: 드러났는지 확인, 드러난 상자는 모래 표면을 따라 내려감.
## suck_at = 지금 직접 빨고 있는 지점 (안 빨면 null), radius = 흡입 반경
func tick(delta: float, suck_at, radius: float, fx) -> void:
	if field == null:
		return
	_t += delta
	_check_cd -= delta
	for c in chests:
		var st: int = c["state"]
		var p := field.col_pos(c["col"])
		if st == 0:
			if _check_cd <= 0.0:
				var left: int = field.top[c["col"]] - int(c["layer"])
				if left <= 0:
					c["state"] = 1
					_make_chest(c)
					p.y = field.surface_height(p)
					(c["node"] as Node3D).position = p
					exposed.emit(p)
				elif left <= 4:
					# 거의 드러날 때: 모래 틈으로 반짝
					c["glint_cd"] = float(c["glint_cd"]) - 0.25
					if float(c["glint_cd"]) <= 0.0:
						c["glint_cd"] = 1.0
						p.y = field.surface_height(p)
						fx.spawn_burst(p + Vector3(0, 0.1, 0), RARITY_COLOR[c["rarity"]], 2, 1.5)
		elif st == 1:
			var n: Node3D = c["node"]
			var gy := field.surface_height(p)
			n.position.y = lerpf(n.position.y, gy, clampf(delta * 6.0, 0.0, 1.0))
			var near := false
			if suck_at != null:
				var a: Vector3 = suck_at
				near = Vector2(a.x - p.x, a.z - p.z).length() < radius + 0.8
			if near:
				c["prog"] = float(c["prog"]) + delta
				var k: float = c["prog"] / OPEN_TIME
				n.position.x = p.x + sin(_t * 50.0) * 0.06 * k
				n.position.z = p.z + cos(_t * 43.0) * 0.06 * k
				if int(c["prog"] * 8.0) != int((c["prog"] - delta) * 8.0):
					Sfx.play("creak", 0.8 + k * 0.6, -10.0)
				if c["prog"] >= OPEN_TIME:
					c["state"] = 2
					opened.emit(Vector3(p.x, n.position.y, p.z), c["rarity"])
					n.queue_free()
					c["node"] = null
			else:
				c["prog"] = maxf(0.0, float(c["prog"]) - delta * 0.5)
				n.position.x = p.x
				n.position.z = p.z
			if c["light"]:
				(c["light"] as OmniLight3D).light_energy = 1.3 + sin(_t * 3.0) * 0.4
			if c.has("beam") and is_instance_valid(c["beam"]):
				(c["beam"] as MeshInstance3D).scale = Vector3(1.0 + 0.15 * sin(_t * 4.0), 1.0, 1.0 + 0.15 * sin(_t * 4.0))
	if _check_cd <= 0.0:
		_check_cd = 0.25


func remaining() -> int:
	var n := 0
	for c in chests:
		if c["state"] < 2:
			n += 1
	return n


func exposed_count() -> int:
	var n := 0
	for c in chests:
		if c["state"] == 1:
			n += 1
	return n
