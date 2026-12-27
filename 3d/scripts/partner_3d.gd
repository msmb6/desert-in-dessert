extends Node3D
## 파트너 고양이 — 3D 공간에 늘 카메라를 보는 그림(Sprite3D)으로 표시
## 스테이지를 깰 때마다 한 마리씩 늘어납니다.
## ▶ 이미지 교체 (투명 PNG 추천, 크기 자동 조절)
##   1번 고양이: assets/partner/partner.png
##   2번~5번:   assets/partner/partner2.png ~ partner5.png  (주황 미우 / 흰 고양이 / 검은 고양이 / 회색 줄무늬 / 삼색이 — 12/17 다시 그림)

const PARTNER_TEXTURE := "res://assets/partner/partner.png"
const PARTNER_TEXTURE_N := "res://assets/partner/partner%d.png"
const TINTS := [Color(1, 1, 1), Color(0.72, 0.74, 0.8), Color(1.0, 0.86, 0.7), Color(0.55, 0.5, 0.5), Color(1.0, 0.8, 0.85)]
const PARTNER_HEIGHT := 2.7   # 12/23: 고양이 귀 SD 캐릭터 5명으로 교체 (ComfyUI, 2등신이라 조금 키움)
# 예전:  # 월드 단위 높이 (12/17: 1.5는 산 전체를 보는 시점에서 점처럼 보여 키움)

var field: SandField3D
var index := 0   # 몇 번째 고양이인지 (main에서 add_child 전에 설정)
var sprite := Sprite3D.new()
var outline := Sprite3D.new()   # 모래에 가려도 보이는 윤곽선 (깊이 무시하고 항상 위에 그림)
const OUTLINE_COLOR := Color(1.0, 0.92, 0.55, 0.9)
const OUTLINE_RES := 128        # 윤곽선 계산용 해상도
const OUTLINE_WIDTH := 3        # 윤곽선 두께(픽셀, OUTLINE_RES 기준)
static var _outline_cache := {} # 그림 경로 -> 윤곽선 텍스처 (고양이마다 다시 계산하지 않게)
var active := true
var target := Vector3.INF
var _retarget := 0.0
var _suck_timer := 0.0
var _t := 0.0
var _squish := 0.0
var _ground := 0.0
var follow := Vector3.INF        # 플레이어가 지금 파는 곳 (안 파면 INF)
var happy := 0.0                 # 쓰다듬으면 잠깐 신나서 두 배로 빨아들임
var bubble: Label3D = null       # 말풍선 (미우만 씀)
var _bubble_left := 0.0
const FONT := preload("res://assets/fonts/NotoSansKR-Bold-subset.otf")


func _ready() -> void:
	_apply_costume()
	GameState.costume_changed.connect(_on_costume_changed)
	_suck_timer = randf() * 0.5   # 여러 마리가 동시에 빨지 않도록
	if sprite.texture:
		sprite.pixel_size = PARTNER_HEIGHT / float(sprite.texture.get_height())
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST   # 도트 그림이 뭉개지지 않게
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.position = Vector3(0, PARTNER_HEIGHT * 0.5, 0)
	add_child(sprite)
	_make_outline()
	_make_cart()


## 파트너 훈련 Lv4 '고양이 수레': 고양이 뒤에 작은 나무 수레가 따라다님 (업그레이드가 눈에 보이게)
var cart := Node3D.new()
func _make_cart() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.6, 0.4, 0.22)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.18, 0.3)
	bm.material = wood
	box.mesh = bm
	box.position = Vector3(0, 0.2, 0)
	cart.add_child(box)
	var sand := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.17
	sm.height = 0.16
	var sandm := StandardMaterial3D.new()
	sandm.albedo_color = Color(0.93, 0.78, 0.5)
	sm.material = sandm
	sand.mesh = sm
	sand.position = Vector3(0, 0.3, 0)
	cart.add_child(sand)
	var wm := CylinderMesh.new()
	wm.top_radius = 0.08
	wm.bottom_radius = 0.08
	wm.height = 0.04
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.3, 0.2, 0.12)
	wm.material = dark
	for sx in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		w.mesh = wm
		w.rotation = Vector3(0, 0, PI * 0.5)
		w.position = Vector3(0.0, 0.08, sx * 0.17)
		w.rotation = Vector3(PI * 0.5, 0, 0)
		cart.add_child(w)
	cart.visible = false
	add_child(cart)


## 복장: 고양이별 복장 그림(outfits/<id>_<번호>.png) → 공용 그림(outfits/<id>.png) → 없으면 고양이 그림에 복장 색을 살짝
func _apply_costume() -> void:
	var outfit := GameState.costume_image("cat")
	var own := PARTNER_TEXTURE_N % (index + 1)
	var base_tint := Color(1, 1, 1)
	# 고양이마다 따로 그린 복장 그림: assets/partner/outfits/<복장id>_<번호>.png (번호 1~4)
	# 12/17: 고양이 다섯 마리를 같은 그림체로 다시 그림 (ComfyUI arca-dot) → 복장 그림도 다섯 마리 각각
	var per_cat := "res://assets/partner/outfits/%s_%d.png" % [GameState.equipped.get("cat", ""), index % 5 + 1]
	if ResourceLoader.exists(per_cat):
		sprite.texture = load(per_cat)
		sprite.modulate = Color(1, 1, 1)
		return
	if outfit != "":
		sprite.texture = load(outfit)
	elif index > 0 and ResourceLoader.exists(own):
		sprite.texture = load(own)
	elif ResourceLoader.exists(PARTNER_TEXTURE):
		sprite.texture = load(PARTNER_TEXTURE)
		base_tint = TINTS[index % TINTS.size()]
	# 복장 그림이 없으면 색만 살짝 (진짜 도트 그림이라 색을 세게 곱하면 어색함)
	sprite.modulate = base_tint * Color(1, 1, 1).lerp(GameState.costume_tint("cat"), 0.45)


func _on_costume_changed(target: String) -> void:
	if target != "cat":
		return
	var old := sprite.texture
	_apply_costume()
	if sprite.texture != old and is_inside_tree():
		sprite.pixel_size = PARTNER_HEIGHT / float(sprite.texture.get_height())
		outline.queue_free()
		outline = Sprite3D.new()
		_make_outline()


## 그림의 투명도(알파)를 두껍게 부풀린 뒤 원래 모양을 빼서 테두리만 남김
func _make_outline() -> void:
	if sprite.texture == null:
		return
	var key := sprite.texture.resource_path
	if not _outline_cache.has(key):
		var img := sprite.texture.get_image()
		if img == null:
			return
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var w := OUTLINE_RES
		var h := maxi(8, int(round(OUTLINE_RES * float(img.get_height()) / float(img.get_width()))))
		img.resize(w, h, Image.INTERPOLATE_BILINEAR)
		var src := img.get_data()
		var a := PackedByteArray()
		a.resize(w * h)
		for i in w * h:
			a[i] = src[i * 4 + 3]
		# 가로 → 세로 두 번에 나눠 최댓값 부풀리기 (빠름)
		var tmp := PackedByteArray()
		tmp.resize(w * h)
		for y in h:
			for x in w:
				var m := 0
				for k in range(-OUTLINE_WIDTH, OUTLINE_WIDTH + 1):
					var xx := x + k
					if xx >= 0 and xx < w:
						m = maxi(m, a[y * w + xx])
				tmp[y * w + x] = m
		var out := PackedByteArray()
		out.resize(w * h * 4)
		for y in h:
			for x in w:
				var m := 0
				for k in range(-OUTLINE_WIDTH, OUTLINE_WIDTH + 1):
					var yy := y + k
					if yy >= 0 and yy < h:
						m = maxi(m, tmp[yy * w + x])
				var edge := clampi(m - a[y * w + x], 0, 255)   # 부풀린 모양 - 원래 모양 = 테두리
				var o := (y * w + x) * 4
				out[o] = 255
				out[o + 1] = 255
				out[o + 2] = 255
				out[o + 3] = edge
		var oimg := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out)
		_outline_cache[key] = ImageTexture.create_from_image(oimg)
	outline.texture = _outline_cache[key]
	outline.pixel_size = sprite.pixel_size * float(sprite.texture.get_width()) / float(OUTLINE_RES)
	outline.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	outline.shaded = false
	outline.no_depth_test = true          # 모래 뒤에 있어도 보임
	outline.modulate = OUTLINE_COLOR
	outline.flip_h = sprite.flip_h
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outline.render_priority = 10
	add_child(outline)


## 머리 위에 말풍선 띄우기
var emote: Sprite3D = null

func say(text: String, secs := 3.5, emote_name := "") -> void:
	if emote == null:
		emote = Sprite3D.new()
		emote.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		emote.no_depth_test = true
		emote.render_priority = 11
		emote.pixel_size = 0.00045
		emote.fixed_size = true
		add_child(emote)
	var ep := "res://assets/emotes/emote_%s.png" % emote_name
	emote.visible = emote_name != "" and ResourceLoader.exists(ep)
	if emote.visible:
		emote.texture = load(ep)
	if bubble == null:
		bubble = Label3D.new()
		bubble.font = FONT
		bubble.font_size = 26
		bubble.pixel_size = 0.0011
		bubble.fixed_size = true
		bubble.outline_size = 9
		bubble.modulate = Color(1, 1, 1)
		bubble.outline_modulate = Color(0.25, 0.15, 0.08)
		bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bubble.no_depth_test = true
		bubble.render_priority = 10
		bubble.width = 380
		bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		bubble.offset = Vector2(0, 92)   # 감정 아이콘 위로
		bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(bubble)
	bubble.text = text
	bubble.set_meta("box", FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, bubble.width, bubble.font_size))      # 화면 창에 안 가리게 비킬 때 씀 (main._fit_bubbles)
	bubble.visible = true
	_bubble_left = maxf(secs, UISkin.read_sec(text))      # 긴 말은 읽을 시간만큼 (자동 작업 121)
	_squish = 1.0


func mouth() -> Vector3:
	return global_position + Vector3(0, PARTNER_HEIGHT * 0.35, 0)


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("partner_3d", _pt0)


func _process_body(delta: float) -> void:
	if field == null:
		return
	_t += delta
	_retarget -= delta
	if _retarget <= 0.0 or target == Vector3.INF:
		_retarget = 0.5
		# 친해지면(♥2) 내가 파고 있는 곳으로 와서 같이 팜 — 고양이마다 조금씩 떨어져서
		var from := position
		if follow != Vector3.INF and GameState.cat_level(index) >= 2:
			from = follow + Vector3(cos(index * 1.26), 0, sin(index * 1.26)) * 1.8
		target = field.nearest_block(from)
	# 팔 모래가 없으면(무한 모드에서 쉴 때) 각자 흩어져 어슬렁 — 한가운데 한 점에 겹쳐 서던 것 (12/23)
	var goal: Vector3 = target
	if goal == Vector3.INF:
		var wa := _t * 0.05 * (1.0 if index % 2 == 0 else -1.0) + index * TAU / 5.0
		goal = Vector3(cos(wa), 0, sin(wa)) * (3.6 + sin(_t * 0.11 + index * 2.0) * 1.4)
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

	# 고양이 파트너가 모래를 파는 건 2장부터 (1장 미우는 길잡이만 — 12/15)
	if active and (GameState.stage >= 2 or GameState.loop > 1):
		_suck_timer -= delta
		var digs := 0
		while _suck_timer <= 0.0 and digs < 4:      # 느린 화면에서도 같은 속도로 (자동 작업 58)
			digs += 1
			_suck_timer += GameState.partner_interval() / GameState.cat_share() * (0.5 if happy > 0.0 else 1.0)
			field.suck(position, GameState.partner_radius(), GameState.partner_damage(), GameState.partner_value())
			_squish = 1.0
		_suck_timer = maxf(0.0, _suck_timer)

	_squish = maxf(0.0, _squish - delta * 6.0)
	happy = maxf(0.0, happy - delta)
	if bubble and bubble.visible:
		_bubble_left -= delta
		var pop: float = clampf((3.5 - _bubble_left) * 8.0, 0.0, 1.0) if _bubble_left > 3.0 else 1.0
		bubble.position = Vector3(0, PARTNER_HEIGHT + 0.1, 0)
		bubble.scale = Vector3.ONE * (0.6 + 0.4 * pop)
		bubble.modulate.a = clampf(_bubble_left * 2.0, 0.0, 1.0)
		bubble.outline_modulate.a = bubble.modulate.a
		if emote and emote.visible:
			emote.position = bubble.position
			emote.offset = Vector2(0, 60 + absf(sin(_t * 6.0)) * 14.0)
			emote.modulate.a = bubble.modulate.a
			emote.scale = bubble.scale
		if _bubble_left <= 0.0:
			bubble.visible = false
			if emote:
				emote.visible = false
	cart.visible = GameState.level("partner") >= 4
	if cart.visible:
		cart.position = Vector3(0.8 if sprite.flip_h else -0.8, 0.0, 0.1)
		cart.rotation.z = sin(_t * 12.0) * 0.06 if moving else 0.0
	# 12/17 고양이 움직임 다듬기: 걸을 땐 통통 뛰듯, 서 있을 땐 숨쉬듯, 팔 때는 눌렸다 튀어 오름
	var ph := _t * 10.0 + float(index) * 1.3
	var bob: float = absf(sin(ph)) * 0.22 if moving else 0.0
	var breathe: float = 0.0 if moving else sin(_t * 2.6 + float(index)) * 0.025
	var hop: float = maxf(0.0, sin(_squish * PI)) * 0.25   # 파는 순간 살짝 뜀
	var land: float = (1.0 - absf(sin(ph))) * 0.07 if moving else 0.0   # 발이 닿을 때 살짝 눌림
	var sq: float = _squish * 0.14 + land
	sprite.position = Vector3(0, PARTNER_HEIGHT * 0.5 * (1.0 - sq + breathe) + bob + hop, 0)
	sprite.scale = Vector3(1.0 + sq - breathe * 0.5, 1.0 - sq + breathe, 1.0)
	outline.position = sprite.position
	outline.scale = sprite.scale
	outline.flip_h = sprite.flip_h
