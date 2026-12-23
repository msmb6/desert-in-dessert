extends Node
## 판매 기계 100번 붓기: 동전이 통 밖으로 새는지, 자원이 쌓이는지, 돈이 맞는지. 실행: bash 3d/tools/check/coins.sh [초당 프레임]
func _ready() -> void:
	var G = GameState
	G._skip_save = true
	var m = load("res://scripts/machine.gd").new()
	var eco = load("res://scripts/economy.gd").new()      # 화면에 안 넣으면 스스로 돌지 않음 → 모래는 아래에서 직접 흘림
	m.economy = eco
	add_child(m)
	G.levels["bin"] = 12
	G.levels["pour"] = 8
	var out := 0
	var coins := 0
	var worst := 0.0
	var wrong := 0
	var most := 0
	var objs := 0.0
	var mem := 0.0
	for n in 100 if OS.get_environment("POURS") == "" else int(OS.get_environment("POURS")):
		G.bin = G.bin_capacity()
		var want: float = G.bin * G.sand_price() * G.haggle_bonus()
		var m0: float = G.money
		m.open()
		var frames := 0
		while m.open_ and frames < 4000:
			frames += 1
			if eco.machine_pour and G.bin > 0.0:
				var d: float = minf(G.bin, G.pour_rate() * 0.72 * eco.machine_boost * get_process_delta_time())
				G.bin -= d
				eco.machine_out += d
			await get_tree().process_frame
			most = maxi(most, m._coins.size())
			for c in m._coins:
				if c.has("out") or c.get("bad", false): continue
				var p: Vector2 = c["pos"]
				if absf(p.x - m.CX) > m.TANK_HW + 6.0 or p.y > m.FLOOR_Y + 6.0:
					c["bad"] = true
					out += 1
					worst = maxf(worst, maxf(absf(p.x - m.CX) - m.TANK_HW, p.y - m.FLOOR_Y))
		coins += m._combo
		if absf((G.money - m0) - want) > want * 0.001: wrong += 1
		m.close()
		while m.visible: await get_tree().process_frame
		if n == 9:      # 처음 열 번은 그림·글꼴 같은 걸 불러오는 중
			objs = Performance.get_monitor(Performance.OBJECT_COUNT)
			mem = Performance.get_monitor(Performance.MEMORY_STATIC)
	var o2 := Performance.get_monitor(Performance.OBJECT_COUNT)
	print("결과 동전 %d개, 밖으로 나간 것 %d (최대 %.0fpx), 돈이 틀린 횟수 %d, 한 번에 최대 %d개, 객체 %+d, 메모리 %+.0fKB, 남은 물리 물체 %d" % [coins, out, worst, wrong, most, int(o2 - objs), (Performance.get_monitor(Performance.MEMORY_STATIC) - mem) / 1024.0, int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS))])
	eco.free()
	get_tree().quit(1 if out > 0 or wrong > 0 or o2 - objs > 20 else 0)
