extends Node2D
## 메인 씬: 모래밭 / 파트너 / 효과 / UI / 컷신을 조립하고 게임 흐름을 관리합니다.

const FIELD_POS := Vector2(20, 80)

var field := SandField.new()
var fx = preload("res://scripts/fx.gd").new()
var partner = preload("res://scripts/partner.gd").new()
var hud = preload("res://scripts/hud.gd").new()
var cutscene := Cutscene.new()

var input_blocked := false
var _suck_timer := 0.0
var _pending_click := false
var _rate_window: Array = []   # [시간, 양]
var _clock := 0.0


func _ready() -> void:
	field.position = FIELD_POS
	add_child(field)
	partner.field = field
	field.add_child(partner)
	field.add_child(fx)
	add_child(hud)
	add_child(cutscene)

	field.absorbed.connect(_on_absorbed)
	field.block_hit.connect(_on_block_hit)
	field.needle_found.connect(_on_needle_found)
	field.pyramid_destroyed.connect(_on_pyramid_destroyed)
	field.progress_changed.connect(func(r): hud.set_progress(r, field.is_final))
	cutscene.finished.connect(_on_comic_finished)
	hud.reset_requested.connect(_on_reset_requested)

	start_stage()


# ── 스테이지 흐름 ───────────────────────────────────────────
func start_stage() -> void:
	fx.clear_needle()
	field.generate(GameState.stage)
	partner.position = field.field_size() * 0.5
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


func _on_needle_found(at: Vector2) -> void:
	_set_blocked(true)
	fx.show_needle(at)
	var bonus := GameState.needle_bonus()
	GameState.add_sand(bonus)
	GameState.save_game()
	hud.show_popup(
		"바늘 조각 발견!",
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
	GameState.save_game()
	# 엔딩은 볼 때마다 재생
	GameState.seen_comics.erase("ending")
	if not _try_comic("ending"):
		_show_victory()


func _show_victory() -> void:
	_set_blocked(true)
	hud.show_popup(
		"클리어!",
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
func _on_absorbed(amount: float, at: Vector2) -> void:
	GameState.add_sand(amount)
	_rate_window.append([_clock, amount])
	fx.float_text(at + Vector2(0, -20), "+" + GameState.fmt(amount))
	for k in mini(6, int(amount / maxf(0.001, GameState.sand_per_cell())) + 2):
		var off := Vector2.from_angle(randf() * TAU) * randf_range(12.0, 40.0)
		fx.spawn_suck(at + off, at, SandField.SAND_LIGHT.darkened(randf() * 0.2))


func _on_block_hit(at: Vector2, broken: bool, color: Color) -> void:
	fx.spawn_debris(at, color, 6 if broken else 1)


# ── 입력 ── 아주 짧은 클릭도 한 번은 흡입되도록
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and not input_blocked:
		_pending_click = true


# ── 매 프레임 ──────────────────────────────────────────────
func _process(delta: float) -> void:
	_clock += delta
	var lp := field.get_local_mouse_position()
	var in_field := field.contains_local(lp) and not input_blocked
	var pressing := in_field and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _pending_click)

	fx.cursor_visible = in_field
	fx.cursor_pos = lp
	fx.cursor_radius = GameState.suction_radius()
	fx.cursor_active = pressing

	if pressing:
		_suck_timer -= delta
		if _suck_timer <= 0.0 or _pending_click:
			_suck_timer = GameState.suction_interval()
			field.suck(lp, GameState.suction_radius(), GameState.drill_damage(), GameState.sand_per_cell())
	else:
		_suck_timer = 0.0   # 누르는 즉시 한 번 흡입
	_pending_click = false

	# 최근 5초 평균 초당 획득량
	while _rate_window.size() > 0 and _clock - float(_rate_window[0][0]) > 5.0:
		_rate_window.pop_front()
	var sum := 0.0
	for e in _rate_window:
		sum += float(e[1])
	hud.set_rate(sum / 5.0)
