extends Node3D
## 엔딩 개그: "사막(desert)은 사실 디저트(dessert)였다!"
##   클리어하면 하늘에서 케이크·도넛·아이스크림이 쏟아져 사막에 박힘 (rain)
##   한 번 클리어한 뒤에는 사막 곳곳에 디저트가 그대로 놓여 있음 (scatter)
## 모델: Kenney Food Kit (CC0) — assets/food

const FOODS := ["cake", "cakeBirthday", "cupcake", "donut", "donutChocolate", "donutSprinkles", "iceCreamCone",
	"lollypop", "sundae", "muffin", "cookieChocolate", "croissant", "popsicle", "waffle", "pancakes", "pie", "candyBar", "chocolate"]
const PATH := "res://assets/food/%s.glb"
const INNER := 15.5      # 모래산(밭) 안쪽은 비움
const OUTER := 34.0

var _drops: Array = []   # {node, vy, ground, spin}
var _rng := RandomNumberGenerator.new()


func _random_spot() -> Vector3:
	for k in 30:
		var p := Vector3(_rng.randf_range(-OUTER, OUTER), 0, _rng.randf_range(-OUTER, OUTER))
		if absf(p.x) < INNER and absf(p.z) < INNER:
			continue
		if p.x > 15.0 and absf(p.z) < 8.0:      # 작업장
			continue
		if p.z > 15.0 and absf(p.x) < 14.0:     # 건설 부지
			continue
		return p
	return Vector3(OUTER, 0, OUTER)


func _make(name: String, scale: float) -> Node3D:
	var path: String = PATH % name
	if not ResourceLoader.exists(path):
		return null
	var n: Node3D = (load(path) as PackedScene).instantiate()
	MeshBaker.unmetal(n)   # Kenney 재질은 metallic 1이라 회색 돌덩이처럼 보였음 (12/21)
	n.scale = Vector3.ONE * scale
	n.rotation.y = _rng.randf() * TAU
	add_child(n)
	return n


## 클리어 후 상시 배치
func scatter(count := 26) -> void:
	_rng.seed = 777
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_drops.clear()
	for k in count:
		var n := _make(FOODS[k % FOODS.size()], _rng.randf_range(4.0, 7.5))
		if n:
			n.position = _random_spot()
	# 최적화(12/21): 클리어 뒤 2회차부터 디저트 26개가 따로따로라 그리기 호출이 ~660 → ~1080 → 한 덩어리
	MeshBaker.bake(self, [], true)


var _old: Array = []        # 지난 회차에 쏟아졌던 것
var _settle := false

## 다 떨어지면: 지난 회차 것은 치우고 이번 것만 한 덩어리로
## (12/23: 회차마다 70개씩 쌓이기만 해서 7회차엔 그리기 호출이 660 → 4500이었음)
func _settle_down() -> void:
	_settle = false
	for c in _old:
		if is_instance_valid(c):
			remove_child(c)
			c.queue_free()
	_old = []
	MeshBaker.bake(self, [], true)


## 하늘에서 쏟아짐
func rain(count := 60) -> void:
	_rng.randomize()
	_old = get_children()
	_settle = true
	for k in count:
		var n := _make(FOODS[_rng.randi() % FOODS.size()], _rng.randf_range(4.0, 8.0))
		if n == null:
			continue
		var p := _random_spot()
		p.y = 25.0 + _rng.randf_range(0.0, 30.0)
		n.position = p
		_drops.append({"node": n, "vy": 0.0, "spin": _rng.randf_range(-3.0, 3.0), "bounce": 1})


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("dessert_world", _pt0)


func _process_body(delta: float) -> void:
	if _settle and _drops.is_empty():
		_settle_down()
	var fx = get_parent().get("fx")
	for i in range(_drops.size() - 1, -1, -1):
		var d: Dictionary = _drops[i]
		var n: Node3D = d["node"]
		if not is_instance_valid(n):
			_drops.remove_at(i)
			continue
		d["vy"] = float(d["vy"]) - 30.0 * delta
		n.position.y += float(d["vy"]) * delta
		n.rotation.y += float(d["spin"]) * delta
		if n.position.y <= 0.0:
			n.position.y = 0.0
			if int(d["bounce"]) > 0:
				d["bounce"] = 0
				d["vy"] = -float(d["vy"]) * 0.3
				if fx:
					fx.spawn_puff(n.position + Vector3(0, 0.2, 0), Color(1.0, 0.9, 0.95), 2, 1.4)
					fx.spawn_spark(n.position + Vector3(0, 0.5, 0), Color(1.0, 0.7, 0.85), 4, 3.0)
				if _rng.randf() < 0.25:
					Sfx.play("soft", _rng.randf_range(0.9, 1.3), -8.0)
			else:
				_drops.remove_at(i)
