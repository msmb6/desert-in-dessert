extends Node2D
## 파트너 (지금은 임시 고양이)
## 자동으로 가까운 모래를 찾아가 빨아들입니다 = 오토 클리커 역할.
##
## ▶ 파트너 이미지 바꾸는 법
##   assets/partner/partner.png 파일을 원하는 이미지로 덮어쓰면 끝.
##   크기는 상관없고 PARTNER_HEIGHT 높이로 자동 맞춰집니다. (배경 투명 PNG 추천)

const PARTNER_TEXTURE := "res://assets/partner/partner.png"
const PARTNER_HEIGHT := 64.0
const PARTNER_NAME := "냥이"   # 만화 대사 등에 쓰는 임시 이름

var field: SandField
var fx: Node2D
var sprite := Sprite2D.new()
var target := Vector2.INF
var _retarget := 0.0
var _suck_timer := 0.0
var _t := 0.0
var _moving := false
var _squish := 0.0
var active := true   # 컷신/팝업 중엔 main이 false로 바꿈


func _ready() -> void:
	if ResourceLoader.exists(PARTNER_TEXTURE):
		sprite.texture = load(PARTNER_TEXTURE)
	if sprite.texture:
		var s := PARTNER_HEIGHT / float(sprite.texture.get_height())
		sprite.scale = Vector2(s, s)
		sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.45)   # 발이 위치 기준점에 오도록
	add_child(sprite)


func _process(delta: float) -> void:
	if field == null:
		return
	_t += delta
	_retarget -= delta
	if _retarget <= 0.0 or target == Vector2.INF:
		_retarget = 0.5
		target = field.nearest_block(position)

	var goal: Vector2 = target if target != Vector2.INF else field.field_size() * 0.5
	var dist := position.distance_to(goal)
	_moving = dist > GameState.partner_radius() * 0.5
	if _moving:
		var dir := (goal - position).normalized()
		position = position.move_toward(goal, GameState.partner_speed() * delta)
		if absf(dir.x) > 0.1:
			sprite.flip_h = dir.x > 0.0   # 원본 고양이가 왼쪽을 보도록 그려졌다고 가정

	if active:
		_suck_timer -= delta
		if _suck_timer <= 0.0:
			_suck_timer = GameState.partner_interval()
			field.suck(position, GameState.partner_radius(), GameState.partner_damage(), GameState.sand_per_cell())
			_squish = 1.0

	_squish = maxf(0.0, _squish - delta * 6.0)
	var bob: float = absf(sin(_t * 10.0)) * 4.0 if _moving else 0.0
	sprite.position = Vector2(0, -bob + _squish * 2.0)
	sprite.rotation = sin(_t * 10.0) * 0.06 if _moving else 0.0
	queue_redraw()


func _draw() -> void:
	# 그림자 + 흡입 범위
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(Vector2.ZERO, GameState.partner_radius(), 0.0, TAU, 40, Color(1, 0.8, 0.5, 0.25 + _squish * 0.4), 2.0, true)
