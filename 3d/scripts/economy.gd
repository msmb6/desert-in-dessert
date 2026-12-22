extends Node
## 모래 통 → 봉투·포대, 용광로, 풀무 처리
##
## - 흡입한 모래는 collect()로 모래 통에 들어감 (통 용량 제한)
## - [포대자루] 창에서 "비우기"를 누르고 있으면 통의 모래가 봉투에 담김 (무거울수록 천천히)
##   봉투 5개가 차면 포대 1개가 됨
## - [용광로]에 포대를 재고로 채워 두면, 하나씩 녹아 유리가 됨 → [상인 수레]에서 판매

signal bin_full_changed(full: bool)

var manual_pour := false        # 포대자루 창의 "비우기" 버튼을 누르고 있는 중
var key_pour := false           # E키 (포대자루 창이 열려 있을 때만)
var bin_pour := false           # 화면 왼쪽 아래 모래 통을 누르고 있는 중
var bellows_held := false       # 용광로 창의 풀무 버튼
var key_bellows := false        # F키
# 판매 기계 (machine.gd): 통의 모래를 기계에 붓는 중
var machine_pour := false
var machine_boost := 1.0
var machine_auto := false       # 자동 배출로 뜬 작은 기계 (직접보다 조금 느리고 꾹꾹 담기 보너스 없음)
var away := false               # 디저트 모드 등 기계를 볼 수 없는 화면 (이때만 조용히 포대로 비움)
var machine_sack := false       # true면 돈 대신 포대로
var machine_out := 0.0          # 기계가 가져갈 모래 (돈으로 바뀜)
var _mach_sand := 0.0

var pouring := false            # 이번 프레임에 실제로 붓는 중인지 (연출용)
var auto_pouring := false
var machine_empty := false
var _press_poured := 0.0      # 이번에 누르고 있는 동안 비운 양

func press_limit_hit() -> bool:
	return _press_poured >= GameState.bin_capacity()
var temp := 0.0                 # 용광로 온도 0~1 (풀무 스킬, 모든 용광로 공용)
var overheat := 0.0             # 과열로 잠깐 멈춘 남은 시간
var _was_full := false

const TEMP_ZONE := Vector2(0.55, 0.82)   # 이 구간이면 굽는 속도 ×2


func fill_ratio() -> float:
	return clampf(GameState.bin / maxf(1.0, GameState.bin_capacity()), 0.0, 1.0)


func is_full() -> bool:
	return GameState.bin >= GameState.bin_capacity() - 0.001


## 흡입한 모래를 통에 담음. 실제로 담긴 양을 돌려줌 (넘친 만큼은 못 담음)
func collect(amount: float) -> float:
	var take := minf(amount, maxf(0.0, GameState.bin_capacity() - GameState.bin))
	GameState.bin += take
	return take


## 풀무 타이밍: grade 2 = 노란 칸(가운데), 1 = 초록 칸, 0 = 빗나감
var bellows_left := 0.0
var bellows_mult := 1.0
var bellows_wait := 0.0

func bellows_hit(grade: int) -> float:
	var sk := GameState.has_skill("bellows")      # 스킬 '풀무' = 보너스가 더 크고 길게
	if grade <= 0:
		bellows_wait = 4.0
		return 1.0
	bellows_mult = ([1.0, 2.0, 3.0] if not sk else [1.0, 2.5, 4.0])[grade]
	bellows_left = 45.0 if sk else 30.0
	bellows_wait = 0.0
	GameState.add_stat("bellows", 1)
	return bellows_mult


func temp_zone() -> Vector2:
	return TEMP_ZONE


func temp_in_zone() -> bool:
	return false     # 온도 방식은 없앰 (풀무 타이밍으로)


func pad_working(pad: int) -> bool:
	var k: Dictionary = GameState.pads[pad]
	match String(k["type"]):
		"kiln": return (k["craft"] as Array).size() > 0
		"craft": return (k["craft"] as Array).size() > 0
	return false


## 공방에 공예품 주문 (유리를 바로 사용). 성공하면 true
func order_craft(pad: int, id: String) -> bool:
	var k: Dictionary = GameState.pads[pad]
	var need := int(GameState.CRAFTS[id]["glass"])
	if k["type"] != "craft" or GameState.glass < need or (k["craft"] as Array).size() >= 10:
		return false
	GameState.glass -= need
	(k["craft"] as Array).append(id)
	return true


## 용광로에 선물 굽기 주문 (포대를 바로 사용 — 유리 단계는 없앰, 12/14). 성공하면 true
func order_gift(pad: int, id: String) -> bool:
	var k: Dictionary = GameState.pads[pad]
	var need := int(GameState.CRAFTS[id].get("sacks", 3))
	if k["type"] != "kiln" or GameState.sacks < need or (k["craft"] as Array).size() >= 10:
		return false
	GameState.sacks -= need
	(k["craft"] as Array).append(id)
	k["last"] = id
	return true


## 용광로 재고 (대기 중인 포대 + 지금 녹고 있는 포대)
func kiln_stock(pad: int) -> int:
	var k: Dictionary = GameState.pads[pad]
	return int(k["queue"]) + (k["slots"] as Array).size()


## 포대를 용광로 재고에 채워 넣기 (최대 KILN_STOCK)
func feed_kiln(pad: int, n: int) -> int:
	var k: Dictionary = GameState.pads[pad]
	n = mini(mini(n, GameState.sacks), GameState.KILN_STOCK - kiln_stock(pad))
	if k["type"] != "kiln" or n <= 0:
		return 0
	GameState.sacks -= n
	k["queue"] = int(k["queue"]) + n
	return n


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("economy", _pt0)


func _process_body(delta: float) -> void:
	_update_pour(delta)
	_update_kilns(delta)
	_update_crafts(delta)
	var full := is_full()
	if full != _was_full:
		_was_full = full
		bin_full_changed.emit(full)


## 12/23 사용자: 강화하고 나면 동전 기계가 안 나옴 → 통을 몰래 비우던 기능(기본 자동 배출)을 없애고 모래는 늘 기계를 거침.
## '자동 배출' 스킬 = 통이 차면 작은 기계가 저절로 떠서 부음 (hud가 이 값을 보고 엶)
func wants_auto_machine() -> bool:
	return GameState.has_skill("auto_pour") and GameState.bin > 0.0 and (is_full() or (GameState.level("pour") >= 8 and fill_ratio() >= 0.5))


## 기계가 붓는 속도 배수
func machine_speed() -> float:
	return (1.3 if GameState.level("pour") >= 4 else 1.0) * (0.75 if machine_auto else 1.0)


func _update_pour(delta: float) -> void:
	if GameState.has_skill("auto_pour") and away:
		if is_full():
			auto_pouring = true
		elif GameState.bin <= 0.0:
			auto_pouring = false
	else:
		auto_pouring = false

	# 누르고 있는 동안 계속 빨아들여도 한 번 누를 때 통 하나 분량까지만 비움 (12/15)
	var held := manual_pour or key_pour or bin_pour or machine_pour
	if not held:
		_press_poured = 0.0
	var manual := held and (machine_pour or _press_poured < GameState.bin_capacity())      # 기계는 통이 빌 때까지 (12/23 사용자: 중간에 멈춤)
	pouring = (manual or auto_pouring) and GameState.bin > 0.0
	if not pouring:
		return
	# 무거울수록(가득 찰수록) 천천히 쏟아짐
	var rate := GameState.pour_rate() * (0.45 + 0.55 * (1.0 - fill_ratio()))
	if not manual:
		rate *= 0.65
	if machine_pour:
		rate *= machine_boost * machine_speed()
	var amount := minf(GameState.bin, rate * delta)
	GameState.bin -= amount
	if machine_pour and GameState.bin <= 0.0:
		machine_empty = true      # 바로 다음 순간 새 모래가 들어와도 '한 번 비웠음'을 기계가 알게
	if manual:
		_press_poured += amount
	var packed: float = amount * (1.3 if (manual and GameState.has_skill("press_pack") and not (machine_pour and machine_auto)) else 1.0)
	if machine_pour and not machine_sack:
		machine_out += packed
		_mach_sand += packed          # '포대 만들기' 업적은 기계로 팔아도 같이 셈
		var ms := GameState.sack_size()
		if _mach_sand >= ms:
			GameState.add_stat("sacks", floorf(_mach_sand / ms))
			_mach_sand = fmod(_mach_sand, ms)
		return
	GameState.sack_fill += packed
	var size := GameState.sack_size()
	while GameState.sack_fill >= size:
		GameState.sack_fill -= size
		GameState.sacks += 1
		GameState.add_stat("sacks", 1)
		Sfx.play("soft", randf_range(0.9, 1.1), -8.0)


func _update_kilns(delta: float) -> void:
	if GameState.kiln_count() == 0:
		return
	# 풀무: 바늘을 초록·노란 칸에서 멈추면(Space) 잠깐 굽는 속도 ↑ (12/14 — 예전 '누르고 있기 온도' 대신)
	bellows_left = maxf(0.0, bellows_left - delta)
	bellows_wait = maxf(0.0, bellows_wait - delta)
	var mult := (bellows_mult if bellows_left > 0.0 else 1.0) * (1.6 if GameState.has_skill("big_kiln") else 1.0)
	for pad in GameState.PADS:
		var k: Dictionary = GameState.pads[pad]
		if k["type"] != "kiln":
			continue
		# 예전 세이브: 유리를 굽던 포대는 돌려줌
		var old_n := int(k["queue"]) + (k["slots"] as Array).size()
		if old_n > 0:
			GameState.sacks += old_n
			k["queue"] = 0
			(k["slots"] as Array).clear()
		var q: Array = k["craft"]
		# 자동 굽기 스킬: 비면 마지막 선물을 다시
		if q.is_empty() and GameState.has_skill("auto_feed") and String(k.get("last", "")) != "":
			order_gift(pad, String(k["last"]))
		if q.is_empty():
			continue
		var id: String = q[0]
		k["ct"] = float(k["ct"]) + delta * mult / GameState.craft_time(id)
		if float(k["ct"]) >= 1.0:
			k["ct"] = 0.0
			q.pop_front()
			GameState.crafts[id] = int(GameState.crafts.get(id, 0)) + 1
			GameState.add_stat("crafts", 1)
			Sfx.play("glass", randf_range(0.95, 1.1), -6.0)


func _update_crafts(delta: float) -> void:
	for pad in GameState.PADS:
		var k: Dictionary = GameState.pads[pad]
		if k["type"] != "craft":
			continue
		var q: Array = k["craft"]
		if q.is_empty():
			continue
		var id: String = q[0]
		k["ct"] = float(k["ct"]) + delta / GameState.craft_time(id)
		if k["ct"] >= 1.0:
			k["ct"] = 0.0
			q.pop_front()
			GameState.crafts[id] = int(GameState.crafts.get(id, 0)) + 1
			GameState.add_stat("crafts", 1)
