extends Node3D
## 파트너 (임시 고양이) — 3D 공간에 늘 카메라를 보는 그림(Sprite3D)으로 표시
## ▶ 이미지 교체: assets/partner/partner.png 덮어쓰기 (투명 PNG 추천, 크기 자동 조절)

const PARTNER_TEXTURE := "res://assets/partner/partner.png"
const PARTNER_HEIGHT := 1.3   # 월드 단위 높이

var field: SandField3D
var sprite := Sprite3D.new()
var active := true
var target := Vector3.INF
var _retarget := 0.0
var _suck_timer := 0.0
var _t := 0.0
var _squish := 0.0
var _ground := 0.0


func _ready() -> void:
	if ResourceLoader.exists(PARTNER_TEXTURE):
		sprite.texture = load(PARTNER_TEXTURE)
	if sprite.texture:
		sprite.pixel_size = PARTNER_HEIGHT / float(sprite.texture.get_height())
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.position = Vector3(0, PARTNER_HEIGHT * 0.5, 0)
	add_child(sprite)


func mouth() -> Vector3:
	return global_position + Vector3(0, PARTNER_HEIGHT * 0.35, 0)


func _process(delta: float) -> void:
	if field == null:
		return
	_t += delta
	_retarget -= delta
	if _retarget <= 0.0 or target == Vector3.INF:
		_retarget = 0.5
		target = field.nearest_block(position)
	var goal: Vector3 = target if target != Vector3.INF else Vector3.ZERO
	var flat := Vector3(position.x, 0, position.z)
	var gflat := Vector3(goal.x, 0, goal.z)
	var moving := flat.distance_to(gflat) > GameState.partner_radius() * 0.5
	if moving:
		var dir := (gflat - flat).normalized()
		flat = flat.move_toward(gflat, GameState.partner_speed() * delta)
		if absf(dir.x) > 0.1:
			sprite.flip_h = dir.x > 0.0

	_ground = lerpf(_ground, field.surface_height(flat), clampf(delta * 10.0, 0.0, 1.0))
	position = Vector3(flat.x, _ground, flat.z)

	if active:
		_suck_timer -= delta
		if _suck_timer <= 0.0:
			_suck_timer = GameState.partner_interval()
			field.suck(position, GameState.partner_radius(), GameState.partner_damage(), GameState.sand_per_cell())
			_squish = 1.0

	_squish = maxf(0.0, _squish - delta * 6.0)
	var bob: float = absf(sin(_t * 10.0)) * 0.12 if moving else 0.0
	sprite.position = Vector3(0, PARTNER_HEIGHT * 0.5 + bob, 0)
	sprite.scale = Vector3(1.0 + _squish * 0.08, 1.0 - _squish * 0.08, 1.0)
