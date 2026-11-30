extends Node3D
## 3D 메인: 카메라·조명·모래밭·청소기·파트너·UI·컷신을 조립하고 게임 흐름을 관리합니다.

# 카메라 위치 (모래밭 중심 기준). 화면 오른쪽 업그레이드 패널을 피하려고 h_offset으로 살짝 밀어둠.
const CAM_POS := Vector3(0, 13.0, 10.5)
const CAM_LOOK := Vector3(0, 0, 0.9)
const CAM_FOV := 50.0
const CAM_H_OFFSET := 2.0

var camera := Camera3D.new()
var field := SandField3D.new()
var fx = preload("res://scripts/fx_3d.gd").new()
var vacuum = preload("res://scripts/vacuum.gd").new()
var partner = preload("res://scripts/partner_3d.gd").new()
var hud = preload("res://scripts/hud.gd").new()
var cutscene := Cutscene.new()

var input_blocked := false
var _pending_click := false
var _holding := false
var _suck_timer := 0.0
var _text_cd := 0.0
var _rate_window: Array = []
var _clock := 0.0


func _ready() -> void:
	_build_world()
	add_child(field)
	add_child(partner)
	partner.field = field
	add_child(vacuum)
	add_child(fx)
	add_child(hud)
	add_child(cutscene)

	field.absorbed.connect(_on_absorbed)
	field.sucked_from.connect(_on_sucked_from)
	field.block_hit.connect(_on_block_hit)
	field.needle_found.connect(_on_needle_found)
	field.pyramid_destroyed.connect(_on_pyramid_destroyed)
	field.progress_changed.connect(func(r): hud.set_progress(r, field.is_final))
	cutscene.finished.connect(_on_comic_finished)
	hud.reset_requested.connect(_on_reset_requested)
	start_stage()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.95, 0.76, 0.55)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.9, 0.78)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)

	camera.fov = CAM_FOV
	camera.h_offset = CAM_H_OFFSET
	add_child(camera)
	camera.look_at_from_position(CAM_POS, CAM_LOOK)

	# 바깥 사막 바닥
	var outer := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color(0.82, 0.66, 0.43)
	sand_mat.roughness = 1.0
	var grain := SandField3D.make_grain_texture()
	sand_mat.albedo_texture = grain
	sand_mat.uv1_triplanar = true
	sand_mat.uv1_scale = Vector3(2.5, 2.5, 2.5)
	plane.material = sand_mat
	outer.mesh = plane
	outer.position = Vector3(0, -0.02, 0)
	add_child(outer)

	# 파낸 자리(모래밭 바닥)
	var pit := MeshInstance3D.new()
	var pit_mesh := PlaneMesh.new()
	pit_mesh.size = Vector2(SandField3D.COLS, SandField3D.ROWS) * SandField3D.CELL
	var pit_mat := StandardMaterial3D.new()
	pit_mat.albedo_color = Color(0.42, 0.29, 0.19)
	pit_mat.albedo_texture = grain
	pit_mat.uv1_triplanar = true
	pit_mat.uv1_scale = Vector3(2.5, 2.5, 2.5)
	pit_mesh.material = pit_mat
	pit.mesh = pit_mesh
	pit.position = Vector3(0, 0.001, 0)
	add_child(pit)

	# 멀리 보이는 모래언덕
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 14:
		var dune := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		sp.material = sand_mat
		dune.mesh = sp
		var ang := rng.randf_range(-PI, 0.2)   # 화면 뒤쪽 위주
		var dist := rng.randf_range(17.0, 30.0)
		dune.position = Vector3(cos(ang) * dist, -0.3, sin(ang) * dist)
		dune.scale = Vector3(rng.randf_range(4, 9), rng.randf_range(0.8, 2.2), rng.randf_range(3, 6))
		add_child(dune)


# ── 스테이지 흐름 (2D 버전과 같음) ──────────────────────────────
func start_stage() -> void:
	fx.clear_needle()
	field.generate(GameState.stage)
	partner.position = Vector3(0, 0, 3)
	hud.refresh()
	_try_comic("stage_%d" % GameState.stage)


func _try_comic(id: String) -> bool:
	if Comics.has_comic(id) and not GameState.seen_comics.has(id):
		_set_blocked(true)
		cutscene.play(id)
		return true
	return false


func _on_comic_finished(id: String) -> void:
	if not GameState.seen_comics.has(id):
		GameState.seen_comics.append(id)
		GameState.save_game()
	if id == "ending":
		_show_victory()
	else:
		_set_blocked(false)


func _set_blocked(b: bool) -> void:
	input_blocked = b
	partner.active = not b
	_holding = false
	_pending_click = false


func _on_needle_found(at: Vector3) -> void:
	_set_blocked(true)
	fx.show_needle(at)
	var bonus := GameState.needle_bonus()
	GameState.add_sand(bonus)
	GameState.save_game()
	hud.show_popup("바늘 조각 발견!",
		"스테이지 %d 클리어\n보너스 모래 +%s" % [GameState.stage, GameState.fmt(bonus)],
		[["다음 스테이지 ▶", _next_stage]])


func _next_stage() -> void:
	GameState.stage = mini(GameState.stage + 1, GameState.MAX_STAGE)
	GameState.save_game()
	_set_blocked(false)
	start_stage()


func _on_pyramid_destroyed() -> void:
	_set_blocked(true)
	GameState.game_cleared = true
	GameState.seen_comics.erase("ending")
	GameState.save_game()
	if not _try_comic("ending"):
		_show_victory()


func _show_victory() -> void:
	_set_blocked(true)
	hud.show_popup("클리어!",
		"피라미드를 무너뜨리고 바늘을 모두 찾았다!\n총 흡수한 모래: %s" % GameState.fmt(GameState.total_sand),
		[["처음부터 (강화 유지)", _new_game_plus], ["계속 파기", _replay_final]])


func _new_game_plus() -> void:
	GameState.stage = 1
	GameState.save_game()
	_set_blocked(false)
	start_stage()


func _replay_final() -> void:
	_set_blocked(false)
	start_stage()


func _on_reset_requested() -> void:
	if input_blocked:
		return
	_set_blocked(true)
	hud.show_popup("처음부터 다시?", "모든 진행도와 업그레이드가 사라져요.",
		[["초기화", _do_reset], ["취소", _cancel_reset]])


func _do_reset() -> void:
	GameState.reset_all()
	_set_blocked(false)
	start_stage()


func _cancel_reset() -> void:
	_set_blocked(false)


# ── 흡입 이벤트 ─────────────────────────────────────────────
func _on_absorbed(amount: float, at: Vector3) -> void:
	GameState.add_sand(amount)
	_rate_window.append([_clock, amount])
	if _text_cd <= 0.0:
		_text_cd = 0.12
		fx.float_text(at, "+" + GameState.fmt(amount))


func _on_sucked_from(points: PackedVector3Array) -> void:
	# 노즐에 가까우면 노즐로, 아니면 파트너에게 빨려감
	var to_vac: Vector3 = vacuum.global_position
	for p in points:
		var who: int = 0 if Vector2(p.x - to_vac.x, p.z - to_vac.z).length() < GameState.suction_radius() + 0.6 and _holding else 1
		fx.spawn_suck(p, who, SandField3D.SAND_LIGHT, 2)


func _on_block_hit(at: Vector3, broken: bool, color: Color) -> void:
	fx.spawn_debris(at, color, 8 if broken else 1)


# ── 입력 ──────────────────────────────────────────────────
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and not input_blocked:
			_holding = true
			_pending_click = true   # 아주 짧은 클릭도 한 번은 흡입되게
		elif not e.pressed:
			_holding = false


func _mouse_ground() -> Variant:
	var mp := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	return Plane(Vector3.UP, 0.25).intersects_ray(from, dir)


func _process(delta: float) -> void:
	_clock += delta
	_text_cd -= delta
	var hit = _mouse_ground()
	var in_field := hit != null and field.contains(hit) and not input_blocked
	if in_field:
		vacuum.target = hit
		vacuum.ground_y = field.surface_height(hit)

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _pending_click:
		_holding = false
	var sucking: bool = in_field and (_holding or _pending_click)
	vacuum.active = sucking
	if sucking:
		_suck_timer -= delta
		if _suck_timer <= 0.0 or _pending_click:
			_suck_timer = GameState.suction_interval()
			field.suck(Vector3(hit.x, 0, hit.z), GameState.suction_radius(), GameState.drill_damage(), GameState.sand_per_cell())
	else:
		_suck_timer = 0.0
	_pending_click = false

	fx.targets[0] = vacuum.tip()
	fx.targets[1] = partner.mouth()

	while _rate_window.size() > 0 and _clock - float(_rate_window[0][0]) > 5.0:
		_rate_window.pop_front()
	var sum := 0.0
	for e in _rate_window:
		sum += float(e[1])
	hud.set_rate(sum / 5.0)
