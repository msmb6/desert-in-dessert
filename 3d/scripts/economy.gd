extends Node
## 모래 통 · 붓기 · 유리 가마 · 풀무 · 판매 처리
##
## 흡입한 모래는 collect()로 통에 들어가고, 통을 비우면(pour) 모래가
##   - 유리 가마가 있으면 → 가마 대기열 → 시간이 지나면 유리로 판매
##   - 가마가 없거나 대기열이 꽉 차면 → 그 자리에서 모래로 판매

signal bin_full_changed(full: bool)

var manual_pour := false        # 통을 마우스로 누르는 중
var key_pour := false           # E키
var bellows_held := false       # 풀무 버튼을 누르는 중
var key_bellows := false        # F키
var pouring := false            # 이번 프레임에 실제로 붓는 중인지 (연출용)
var auto_pouring := false
var temp := 0.0                 # 가마 온도 0~1 (풀무 스킬)
var overheat := 0.0             # 과열로 잠깐 멈춘 남은 시간
var slots: Array = []           # 각 칸: {"sand": 굽는 양, "t": 진행 0~1}
var _was_full := false

const TEMP_ZONE := Vector2(0.55, 0.82)   # 이 구간이면 굽는 속도 ×2


func fill_ratio() -> float:
	return clampf(GameState.bin / maxf(1.0, GameState.bin_capacity()), 0.0, 1.0)


func is_full() -> bool:
	return GameState.bin >= GameState.bin_capacity() - 0.001


func space() -> float:
	return maxf(0.0, GameState.bin_capacity() - GameState.bin)


## 흡입한 모래를 통에 담음. 실제로 담긴 양을 돌려줌 (넘친 만큼은 못 담음)
func collect(amount: float) -> float:
	var take := minf(amount, space())
	GameState.bin += take
	return take


func temp_zone() -> Vector2:
	return TEMP_ZONE


func temp_in_zone() -> bool:
	return GameState.has_skill("bellows") and temp >= TEMP_ZONE.x and temp <= TEMP_ZONE.y


func _process(delta: float) -> void:
	_update_pour(delta)
	_update_kiln(delta)
	var full := is_full()
	if full != _was_full:
		_was_full = full
		bin_full_changed.emit(full)


func _update_pour(delta: float) -> void:
	if GameState.has_skill("auto_pour"):
		if is_full():
			auto_pouring = true
		elif GameState.bin <= 0.0:
			auto_pouring = false
	else:
		auto_pouring = false

	var manual := manual_pour or key_pour
	pouring = (manual or auto_pouring) and GameState.bin > 0.0
	if not pouring:
		return
	# 무거울수록(가득 찰수록) 천천히 쏟아짐
	var rate := GameState.pour_rate() * (0.45 + 0.55 * (1.0 - fill_ratio()))
	if not manual:
		rate *= 0.5
	var amount := minf(GameState.bin, rate * delta)
	GameState.bin -= amount

	var mult: float = 1.3 if (manual and GameState.has_skill("pour_bonus")) else 1.0
	var to_kiln := 0.0
	if GameState.has_skill("kiln"):
		to_kiln = minf(amount, maxf(0.0, GameState.kiln_buffer_cap() - GameState.kiln_buffer))
		GameState.kiln_buffer += to_kiln
	var rest := amount - to_kiln
	if rest > 0.0:
		GameState.add_sales(rest * GameState.sand_price() * mult, "sand")


func _update_kiln(delta: float) -> void:
	if not GameState.has_skill("kiln"):
		return
	# 풀무: 누르면 온도↑, 놓으면↓. 너무 뜨거우면 잠깐 멈춤 (벌점 없음)
	if GameState.has_skill("bellows"):
		if overheat > 0.0:
			overheat -= delta
			temp = maxf(0.0, temp - 0.5 * delta)
		elif bellows_held or key_bellows:
			temp = minf(1.0, temp + 0.55 * delta)
			if temp >= 0.98:
				overheat = 2.0
		else:
			temp = maxf(0.0, temp - 0.3 * delta)

	while slots.size() < GameState.kiln_slots():
		slots.append({"sand": 0.0, "t": 0.0})
	var speed := 1.0 / GameState.kiln_time()
	if temp_in_zone():
		speed *= 2.0
	if overheat > 0.0:
		speed = 0.0
	for s in slots:
		if s["sand"] <= 0.0:
			# 빈 칸이면 대기열에서 한 번 분량을 가져옴
			var take := minf(GameState.kiln_buffer, GameState.kiln_batch())
			if take >= minf(GameState.kiln_batch(), 1.0) and take > 0.0:
				GameState.kiln_buffer -= take
				s["sand"] = take
				s["t"] = 0.0
			continue
		s["t"] = float(s["t"]) + speed * delta
		if s["t"] >= 1.0:
			GameState.add_sales(GameState.glass_value(s["sand"]), "glass")
			s["sand"] = 0.0
			s["t"] = 0.0
