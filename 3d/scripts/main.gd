extends Node3D
## 3D 메인: 카메라·조명·모래밭·청소기·고양이·UI·컷신을 조립하고 게임 흐름을 관리합니다.
##
## 조작: 왼쪽 버튼 누르고 있기 = 흡입 / 마우스 휠 = 확대·축소 / 오른쪽 버튼 드래그 = 회전 / WASD = 카메라 이동

const CAM_PITCH := deg_to_rad(34.0)   # 플레이 중 내려다보는 각도 (낮을수록 산이 높아 보임)
const CAM_DIST_MIN := 5.0
const CAM_DIST_MAX := 70.0
const CAM_DIST_START := 34.0          # 시작 시점: 산 전체(꼭대기·제단 표시)와 밑동 부지가 한 화면에 (19는 산이 벽처럼 화면을 막았음)
const INTRO_TIME := 5.0               # 스테이지 시작 때 모래산을 한 바퀴 보여주는 시간(초). 클릭·키로 건너뛰기
const CAM_FOV := 50.0
const CAM_PAN_LIMIT := 32.0            # WASD로 움직일 수 있는 범위

var camera := Camera3D.new()
var cam_dist := CAM_DIST_START
var cam_yaw := 0.0
var cam_target := Vector3.ZERO
var cam_pitch := CAM_PITCH
var _intro_t := -1.0          # 0 이상이면 시작 연출 중
var _intro_pending := false   # 만화가 끝나면 시작 연출을 보여줄지

var field := SandField3D.new()
var fx = preload("res://scripts/fx_3d.gd").new()
var vacuum = preload("res://scripts/vacuum.gd").new()
const PartnerScript := preload("res://scripts/partner_3d.gd")
var partners: Array = []
var decor_node: Node3D = null
var hud = preload("res://scripts/hud.gd").new()
var economy = preload("res://scripts/economy.gd").new()
var workshop = preload("res://scripts/workshop.gd").new()
var dessert = preload("res://scripts/dessert.gd").new()
var cutscene := Cutscene.new()

var input_blocked := false
var _pending_click := false
var _holding := false
var _suck_timer := 0.0
var _text_cd := 0.0
var _text_acc := 0.0
var _my_hit := Vector3(999, 0, 999)     # 내가 마지막으로 판 곳 (고양이가 캔 것과 구분)
var _rate_window: Array = []
var _clock := 0.0
# 화면 흔들림: 충격마다 trauma를 쌓고 시간이 지나면 줄어듦. 흔들림 세기 = trauma² (작은 충격은 살짝, 큰 충격만 크게)
var trauma := 0.0
var _shake_noise := FastNoiseLite.new()
const SHAKE_MAX_OFFSET := 0.7
const SHAKE_DECAY := 1.4
var _milestone := 0     # 이번 스테이지에서 지난 10% 마일스톤 (0~9)
var _hint_cd := 0.0
var _goal_cd := 0.0
var _cash_cd := 0.0
var _brick_sfx_cd := 0.0
var _brick_nag := 0   # 청소기로 벽돌을 붙잡고 있는 횟수 → 드릴 안내
var menu = preload("res://scripts/menu.gd").new()
var gallery := Gallery.new()
var _gallery_replay := false     # 갤러리에서 다시 보는 중 (끝나도 진행·보상 없음)
var altar = preload("res://scripts/altar_3d.gd").new()   # 모래산 밑바닥 정중앙의 제단
var sun := DirectionalLight3D.new()
var _title := true     # 타이틀 화면 중 (뒤에서 산이 천천히 돌아감)
# 반짝이: 가끔 모래산 표면에 나타나는 보너스. 근처를 빨아들이면 획득
var sparkle: Node3D = null
var treasure = preload("res://scripts/treasure.gd").new()
var dessert_world = preload("res://scripts/dessert_world.gd").new()
var _miu_said := {}        # 한 번만 하는 대사 기록 (이번 실행 동안)
var _miu_cd := 0.0         # 대사 사이 최소 간격
var _miu_idle := 45.0      # 혼잣말 타이머
var _was_full := false
var _field_save_t := 10.0
var _chest_hit = null      # 지난 프레임에 직접 빨던 지점 (보물상자 열기용)
var _dry_t := 0.0          # 살 수 있는 게 없던 시간
var _full_n := 0           # 통이 가득 찬 횟수 (미우 잔소리 줄이기)
var _sparkle_life := 0.0
const SPARKLE_LIFE := 40.0


## 테스트용(?trial 주소에서만): 브라우저 콘솔에서 ddHold(true)를 부르면 산을 빙빙 돌며 계속 흡입
var _test_hold := false
var _test_t := 0.0
var _test_aim := 1.0
var _test_cb: JavaScriptObject

## 시험용: 시험 서버(tools/local_web/run.py)가 window.ddFast를 넣어 주면 3D만 거칠게, 그림자는 코앞만 그려서 시험을 빨리 끝냄 (?debug·?trial에서만 — 자동 작업 142)
func _fast_if_asked() -> void:
	if not ((GameState.debug or GameState.trial) and OS.has_feature("web")):
		return
	var tk := int(JavaScriptBridge.eval("window.ddTicks||0", true))      # 물리 계산을 드물게 → 화면이 물리보다 빠른 컴퓨터(물리 없이 지나가는 프레임)를 흉내 냄. 160번 오류가 이때만 났음 (자동 작업 176)
	if tk > 0:
		Engine.physics_ticks_per_second = tk
	if bool(JavaScriptBridge.eval("!!window.ddFast", true)):
		get_viewport().scaling_3d_scale = 0.25
		sun.directional_shadow_max_distance = 0.5
		RenderingServer.directional_shadow_atlas_set_size(256, true)


func _setup_test_hook() -> void:
	if not ((GameState.trial or GameState.debug) and OS.has_feature("web")):
		return
	_test_cb = JavaScriptBridge.create_callback(_on_test_hold)
	JavaScriptBridge.get_interface("window").ddHold = _test_cb
	_test_cb2 = JavaScriptBridge.create_callback(_on_test_info)
	JavaScriptBridge.get_interface("window").ddInfo = _test_cb2
	_test_cb3 = JavaScriptBridge.create_callback(func(a: Array) -> void:
		GameState.base_time_scale = float(a[0])    # 슬로모션 뒤에도 배속 유지 (12/18)
		Engine.time_scale = float(a[0]))
	JavaScriptBridge.get_interface("window").ddSpeed = _test_cb3
	_test_cb4 = JavaScriptBridge.create_callback(_on_test_do)
	JavaScriptBridge.get_interface("window").ddDo = _test_cb4


func _prof_read() -> Dictionary:
	var d := {}
	var n := maxi(1, GameState.prof_frames)
	for k in GameState.prof:
		d[k] = snappedf(float(GameState.prof[k]) / float(n) / 1000.0, 0.01)   # 프레임당 ms
	GameState.prof.clear()
	GameState.prof_frames = 0
	return d


## 시험용: 자식 노드별 MeshInstance3D 개수 (그리기 호출 어디서 나오는지)
func _mesh_counts() -> Dictionary:
	var d := {}
	for c in get_children():
		var n := _count_mi(c)
		if n > 0:
			var sc: Script = c.get_script()
			d[String(c.name) + ("(" + sc.resource_path.get_file() + ")" if sc != null else "")] = n
	return d


## 시험용: n번째 고양이 둘레 9×9칸 높이 (층)
func _cat_grid(n: int) -> Array:
	if partners.size() <= n:
		return []
	var cp: Vector3 = (partners[n] as Node3D).global_position
	var ci := field.index_at(cp)
	var N := SandField3D.N
	var rows: Array = []
	for dz in range(-4, 5):
		var row := PackedInt32Array()
		for dx in range(-4, 5):
			var x := ci % N + dx
			var z := ci / N + dz
			row.append(field.top[z * N + x] if x >= 0 and z >= 0 and x < N and z < N else -1)
		rows.append(row)
	return [snappedf(cp.x, 0.1), snappedf(cp.z, 0.1), rows]


## 시험용: 이웃보다 4층 넘게 높은 칸들 (위치·높이·바닥 단단한 층·종류)
func _spire_info() -> Array:
	var out: Array = []
	var N := SandField3D.N
	for i in N * N:
		var x := i % N
		var z := i / N
		if x == 0 or z == 0 or x == N - 1 or z == N - 1:
			continue
		var t: int = field.top[i]
		var lo := mini(mini(field.top[i - 1], field.top[i + 1]), mini(field.top[i - N], field.top[i + N]))
		var pp := field.col_pos(i)
		if (t - lo >= 3 or (t >= 6 and maxf(absf(pp.x), absf(pp.z)) > 10.0)) and out.size() < 16:
			var p := field.col_pos(i)
			out.append([snappedf(p.x, 0.1), snappedf(p.z, 0.1), t, lo, field.solid[i], field.top_type(i), field.diggable(i)])
	return out


## 시험용: 모래밭 안에 서 있는 키 큰(2.5m+) 물체 — 정체 모를 기둥 찾기 (12/18)
func _big_meshes() -> Array:
	var out: Array = []
	_find_big(self, out)
	return out


func _find_big(n: Node, out: Array) -> void:
	if n is GeometryInstance3D and (n as Node3D).is_visible_in_tree():
		var g := n as GeometryInstance3D
		var bb: AABB = g.global_transform * g.get_aabb()
		var c := bb.get_center()
		if bb.size.y > 1.8 and absf(c.x) < 22.0 and absf(c.z) < 22.0 and not (n.get_parent() == field):
			out.append([str(n.get_path()).right(80), snappedf(c.x, 0.1), snappedf(c.z, 0.1), snappedf(bb.size.y, 0.1)])
	for ch in n.get_children():
		_find_big(ch, out)


func _count_mi(n: Node) -> int:
	var k := 1 if n is MeshInstance3D or n is MultiMeshInstance3D or n is GPUParticles3D or n is CPUParticles3D else 0
	for c in n.get_children():
		k += _count_mi(c)
	return k


var _test_cb2: JavaScriptObject
var _test_cb3: JavaScriptObject
var _test_cb4: JavaScriptObject

## ddDo("sell") / ddDo("pour") / ddDo("buy:radius") / ddDo("build:research") / ddDo("skill:compress") — 보통 규칙 그대로
func _on_test_do(args: Array) -> void:
	var a := String(args[0])
	var p := a.split(":")
	match p[0]:
		"sell": GameState.sell_sacks(GameState.sacks)
		"order":
			for i in GameState.orders.size():
				if GameState.fill_order(i):
					break
		"machine":     # 통을 누른 것과 같음 (이미 열려 있으면 그대로)
			if not hud.machine.open_:
				hud.bin_view.clicked.emit()
		"mode": hud.machine._set_mode(p[1])     # ddDo("mode:sack") 판매 기계를 돈/포대로
		"bellows": hud._on_bellows()
		"event":     # 새 이벤트 하나 보기 (보통 규칙: 열린 것만)
			for who in ["네페르", "세크메트", "레일라", "함께", "고양이"]:
				var eid := GameState.first_new_event(who)
				if eid != "":
					play_event(eid)
					break
		"claim": hud._claim_all()              # 업적 보상 모두 받기 (업적 창의 단추와 같음)
		"costume": GameState.buy_costume(p[1])  # 옷장에서 진주로 옷 사기
		"deal": GameState.buy_deal()           # 레일라의 진주 (산마다 하나)
		"snack": GameState.buy_snack()         # 고양이 간식 사기
		"pet":                                  # n번째 고양이 쓰다듬기 (화면에서 누른 것과 같음)
			if partners.size() > int(p[1]) and not input_blocked:
				_pet(partners[int(p[1])])
		"pick": hud.machine.pick(p[1])         # 기계의 '돈으로/포대로' 단추
		"aim": _test_aim = float(p[1])          # 시험 봇이 도는 넓이 (1 = 산 전체, 0.2 = 가운데)
		"banner": hud.show_banner(p[1])        # 시험용: 안내 띠 하나 띄우기
		"goods": GameState.buy_goods(p[1])     # ddDo("goods:vacuum") 상점 상품 사기
		"next":      # 무한 모드에서 다음 모래산 부르기
			if GameState.resting:
				_new_game_plus()
		"pyrend":    # 디버그만: 피라미드를 한꺼번에 무너뜨림 → 엔딩
			if GameState.debug:
				field.debug_crumble_all()
		"late":      # 디버그만: 무한 모드 후반 ("late:10" = 10회차, 다 사고 숫자가 아주 큰 상태)
			if GameState.debug:
				for k in GameState.UPGRADES:
					GameState.levels[k] = int(GameState.UPGRADES[k]["max"])
				for k in GameState.SKILLS:
					if not GameState.skills.has(k):
						GameState.skills.append(k)
				for g in GameState.GOODS:
					if not GameState.goods.has(g["id"]):
						GameState.goods.append(g["id"])
				GameState.loop = int(p[1])
				GameState.game_cleared = true
				GameState.drill_unlocked = true
				GameState.money = 8.8888e15
				GameState.total_sales = 9.99e16
				GameState.sacks = 88888888
				GameState.pearls = 8888
				GameState.skill_points = 88
				GameState.crafts["flower"] = 888
				for k in ["sand", "sacks", "bricks", "orders", "talks", "gifts", "needles", "chests"]:
					GameState.set_stat(k, 8.8888e13 if k == "sand" else 88888.0)
				GameState.upgrades_changed.emit()
				GameState.money_changed.emit(GameState.money)
				hud.refresh()
				debug_go_stage(1)
		"rest":      # 디버그만: 엔딩 뒤 쉬는 사막으로
			if GameState.debug:
				_enter_rest()
		"start":     # 시험용: 첫 화면에서 시작
			if _title:
				menu._on_start()
		"first":     # 팝업 첫 버튼 (클리어 창에서 다음 회차로)
			if hud.popup_open():
				for c in hud.popup_buttons.get_children():
					if not c.is_queued_for_deletion():
						c.pressed.emit()
						break
		"ok":
			if hud.popup_open():
				var last: Button = null
				for c in hud.popup_buttons.get_children():
					if not c.is_queued_for_deletion():
						last = c
				if last:
					last.pressed.emit()
		"tip": hud.show_tip_card("스킬트리가 열렸어요", "스킬 포인트로 영구 능력을 배워요. (K)", "스킬트리 열기", "skill")
		"pour": hud.bin_view._draining = true
		"tool": set_tool(p[1])
		"dig":     # 화면 가운데 산비탈을 삽/청소기로 한 번 (테스트)
			var at := Vector3(0.0, 0.0, 2.0)
			if tool == "shovel":
				_shovel_dig(at)
			else:
				_vacuum_suck(at)
		"stage": debug_go_stage(int(p[1]))
		"talk":    # ddDo("talk:nefer") 디저트를 열고 대화 한 번 (부탁 시험용)
			_open_heroine(p[1])
			dessert._on_talk()
		"bake":    # ddDo("bake:flower") 용광로에 선물 굽기 주문
			for i in GameState.PADS:
				if GameState.pads[i]["type"] == "kiln":
					economy.order_gift(i, p[1])
					break
		"cam":     # ddDo("cam:18.5:0:7:60") 시험용 카메라 (x, z, 거리, 돌림°)
			_follow = false
			_intro_t = -1.0
			cam_target = Vector3(float(p[1]), 1.5, float(p[2]))
			cam_dist = float(p[3])
			cam_yaw = deg_to_rad(float(p[4]))
		"photo":     # 디버그만: 화면 글자·고양이를 숨겨 건물 그림 찍기
			hud.visible = p.size() > 1 and p[1] == "off"
			for l in find_children("*", "Label3D", true, false) + find_children("*", "Sprite3D", true, false):
				(l as Node3D).visible = hud.visible
			for c in partners:
				(c as Node3D).visible = hud.visible
			get_tree().call_group("debug_ui", "set", "visible", hud.visible)
		"catcam":  # ddDo("catcam:0:6") 시험용: n번째 고양이를 가까이서 (거리)
			if partners.size() > int(p[1]):
				var cp: Vector3 = (partners[int(p[1])] as Node3D).global_position
				_follow = false
				_intro_t = -1.0
				cam_target = cp + Vector3(0, 1.0, 0)
				cam_dist = float(p[2]) if p.size() > 2 else 6.0
		"hide":  # ddDo("hide:k") 시험용: k번째 자식 보이기/숨기기 (정체 모를 물체 찾기)
			var hk := int(p[1])
			if hk < get_child_count() and get_child(hk) is Node3D:
				(get_child(hk) as Node3D).visible = not (get_child(hk) as Node3D).visible
		"close":
			dessert.close()
			gallery.close()
		"win":     # 디버그만: ddDo("win:merchant") / ddDo("win:build:0") 창 열기
			if GameState.debug:
				hud.open_window(p[1], int(p[2]) if p.size() > 2 else 0)
		"closewin": hud.close_window()
		"sp":        # 디버그만: 스킬 포인트 정하기, "sp:0:gift"면 미우 선물도 받은 것으로
			if GameState.debug:
				GameState.skill_points = int(p[1])
				if p.size() > 2:
					GameState.set_stat("q_ult_gift", 1)
		"fillbin":   # 디버그만: 통 가득
			if GameState.debug:
				GameState.bin = GameState.bin_capacity()
		"comic":   # 디버그만: 장면 하나를 갤러리처럼 재생 ("comic:ev_all_1")
			if GameState.debug:
				gallery.play_requested.emit(p[1])
		"photo1":  # 디버그만: 무한 모드로 치고 산 하나 끝낸 뒤의 사진 받기
			if GameState.debug:
				GameState.loop = maxi(GameState.loop, 2)
				if p.size() > 1:      # "photo1:1"이면 제단을 찾은 것부터 전부
					_on_needle_found(Vector3(0.0, 0.5, 0.0))
				else:
					_photo_then(func(): _set_blocked(false))
		"needle":  # 시험용: 이 산의 제단을 찾은 것으로 (?trial·?debug에서만 불림)
			if not input_blocked:
				_on_needle_found(Vector3(0.0, 0.5, 0.0))
		"reset": _on_reset_requested()     # '처음부터 다시?' 창 (메뉴에서 누른 것과 같음)
		"hearts":  # 디버그만: 호감도·주문·고양이를 채우고 엔딩 본 것으로 (새 이야기 조건 확인)
			if GameState.debug:
				GameState.game_cleared = true
				GameState.affection_level = int(p[1])
				GameState.sek_affection_level = int(p[1])
				GameState.stats["orders"] = 14
				for i in 5:
					GameState.cat_bond[i] = 15
		"gal0":    # 디버그만: 갤러리를 그대로 열기 ("gal0:1"이면 엔딩 본 것으로)
			if GameState.debug:
				GameState.game_cleared = p.size() > 1
				gallery.open("네페르")
		"gal":     # 디버그만: 장면을 모두 본 것으로 치고 갤러리 열기 (ddDo("gal:세크메트"))
			if GameState.debug:
				for e in Gallery.all_ids():
					if not GameState.gallery.has(e):
						GameState.gallery.append(e)
				gallery.open(p[1] if p.size() > 1 else "")
		"allgoods":
			if GameState.debug:
				for g in GameState.GOODS:
					if not GameState.goods.has(g["id"]):
						GameState.goods.append(g["id"])
				GameState.upgrades_changed.emit()
		"tree": hud.toggle_tree()
		"bless":      # 디버그만: 축복 받기 ddDo("bless:nefer:3")
			if GameState.debug:
				GameState.bless(p[1], int(p[2]) if p.size() > 2 else 1)
		"petcat":     # 디버그만: ddDo("petcat:0:15") 고양이 ♥ 정하고 한 번 쓰다듬기
			if GameState.debug:
				GameState.cat_bond[int(p[1])] = int(p[2])
				var cp2: Vector3 = (partners[int(p[1])] as Node3D).global_position + Vector3(0, PartnerScript.PARTNER_HEIGHT * 0.5, 0)
				_try_pet(camera.unproject_position(cp2))
		"gauge":     # 디버그만: 필살기 게이지 가득
			if GameState.debug:
				GameState.ult_gauge = 1.0
				GameState.ult_changed.emit()
		"say":     # 디버그만: ddDo("say:0:할 말") 고양이가 말하기
			if GameState.debug:
				partners[int(p[1])].say(p[2])
		"ach": hud.toggle_achievements()
		"imp":      # 저장 코드 불러오기 시험: 창의 칸에 넣고 버튼을 누른 것과 같음
			menu._w["code"].text = ":".join(p.slice(1))
			menu._import()
			JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(menu._w["code_msg"].text), true)
		"exp": JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(GameState.export_save()), true)
		"camscan":     # 시험용: 바라보는 곳·방향·거리마다 카메라가 모래 속에 들어가는지 [본 수, 고치기 전 속, 고친 뒤 속]
			var keep := [cam_target, cam_yaw, cam_dist]
			var cnt := [0, 0, 0]
			for tx in range(-12, 13, 3):
				for tz in range(-12, 13, 3):
					for d in [5.0, 6.5, 12.0, 20.0, 34.0]:
						for y in 8:
							cam_target = Vector3(tx, 0, tz)
							cam_target.y = field.surface_height(cam_target) + 1.0
							cam_yaw = TAU * y / 8.0
							cam_dist = d
							cnt[0] += 1
							for w in 2:
								var pt: float = cam_pitch if w == 0 or not has_method("_clear_pitch") else call("_clear_pitch")
								var at := cam_target + Vector3(sin(cam_yaw) * cos(pt), sin(pt), cos(cam_yaw) * cos(pt)) * cam_dist
								if field.contains(at) and field.surface_height(at) + 0.2 > at.y:
									cnt[1 + w] += 1
			cam_target = keep[0]
			cam_yaw = keep[1]
			cam_dist = keep[2]
			JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(cnt), true)
		"sparkle":     # 디버그만: 반짝이를 바로 나오게 (take = 바로 줍기)
			if GameState.debug:
				if sparkle == null:
					_spawn_sparkle()
				if p.size() > 1 and sparkle:
					_try_collect_sparkle(sparkle.position)
		"chest":       # 디버그만: 안 연 보물상자 하나를 연 것으로
			if GameState.debug:
				for c3 in treasure.chests:
					if int(c3["state"]) < 2:
						c3["state"] = 2
						if c3["node"]:
							(c3["node"] as Node3D).queue_free()
							c3["node"] = null
						treasure.opened.emit(field.col_pos(int(c3["col"])), c3["rarity"])
						break
		"questto":     # 디버그만: 이 부탁이 지금 할 일이 되게 (앞의 것은 다 한 것으로) ddDo("questto:s1_gift")
			if GameState.debug:
				_quest_to(p[1])
		"guideinfo":   # 시험용: 할 일 카드가 무엇을 가리키는지, 그 단추가 보이는지
			var go := []
			for b in hud.guide_sugg_btns:
				if (b as Control).is_visible_in_tree():
					var bc: Vector2 = get_viewport().get_screen_transform() * (b as Control).get_global_rect().get_center()
					go.append([(b as Button).text, bc.x, bc.y])
			JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify({"title": hud.guide_title.text, "text": hud.guide_text.text, "target": hud.guide_target, "bar": hud.guide_bar.value if hud.guide_bar.visible else -1.0, "go": go,
				"dock": hud.dock_rows.filter(func(r): return (r["row"] as Control).is_visible_in_tree()).map(func(r): return r["key"]), "hot": hud.hot_btns.keys().filter(func(k): return (hud.hot_btns[k] as Control).is_visible_in_tree()),
				"ids": QUESTS.keys().map(func(k): return QUESTS[k].map(func(q): return [k, q["id"], q["text"], q["kind"], q.get("key", ""), q.get("target", "")]))}), true)
		"dockinfo":    # 시험용: 오른쪽 칸 줄마다 [이름, 효과 글, 못 사는지]
			JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(hud.dock_rows.filter(func(r): return String(r["key"]) != "").map(func(r): return [r["key"], (r["eff"] as Label).text, (r["btn"] as Button).disabled, GameState.upgrade_cost(String(r["key"]))])), true)
		"badges":      # 시험용: 지금 빨간 느낌표가 붙은 아래 단추들
			JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(hud.hot_btns.keys().filter(func(k): return (hud.hot_btns[k] as Control).is_visible_in_tree() and hud._hotbar_attention(k))), true)
		"notes":       # 시험용: 알림 기록 [뜬 때, 종류, 글, 실제로 보인 시간, 읽는 데 필요한 시간]
			JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(hud.note_log.map(func(r): return r.slice(0, 5))), true)
		"note":        # 디버그만: 알림 띄우기 ddDo("note:띠:글") ddDo("note:알림:제목:글") ddDo("note:카드:제목:글")
			if GameState.debug:
				match p[1]:
					"띠": hud.show_banner(p[2])
					"알림": hud.show_toast("ach", p[2], p[3])
					"카드": hud.show_item_card(null, p[2], p[3], Color.WHITE)
		"fmt": JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(Array(p.slice(1)).map(func(x): return [GameState.fmt(float(x)), GameState.comma(float(x))])), true)      # 시험용: 숫자 표기 ddDo("fmt:999996:1234567")
		"scrolls":     # 보이는 스크롤 목록들 [가운데 x, y (화면 픽셀), 내려간 만큼, 넘치는 픽셀] (휠·터치패드 시험)
			var out := []
			for q in find_children("*", "ScrollContainer", true, false):
				if (q as Control).is_visible_in_tree() and (q as ScrollContainer).get_v_scroll_bar().max_value > (q as Control).size.y + 1.0:
					var c2: Vector2 = get_viewport().get_screen_transform() * ((q as Control).get_global_rect().get_center())
					out.append([c2.x, c2.y, (q as ScrollContainer).scroll_vertical, (q as ScrollContainer).get_v_scroll_bar().max_value - (q as Control).size.y])
			JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(out), true)
		"uiaudit":     # 시험용: 보이는 글·단추의 글씨 크기, 색, 자리, 잘림 (창마다 재서 작은 글씨·낮은 대비·잘린 글을 찾음)
			JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(_ui_audit()), true)
		"achlist": JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify([GameState.achieved, GameState.claimed, GameState.stats]), true)     # 딴 업적·기록 (업적을 다 딸 수 있는지 확인용)
		"codetext": JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(menu._w["code"].text), true)     # 저장 코드 칸의 글 (붙여 넣기 시험)
		"codemsg": JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(menu._w["code_msg"].text), true)      # 저장 코드 칸 밑의 안내
		"ptlog": JavaScriptBridge.eval("window.ddOut=%s" % JSON.stringify(get_node("Playtest").report() if has_node("Playtest") else "없음"), true)
		"pause": menu.open_pause()
		"help": hud.show_help()
		"bgmskip":   # 시험용: 지금 곡의 끝 몇 초 앞으로
			var la: Array = Sfx._list_at.get(Sfx._music_name, [0, 0.0])
			la[1] = 9999.0
		"mus":     # 시험용 음악 크기
			GameState.settings["music"] = float(p[1])
		"set": menu._open_settings("pause" if not _title else "title")
		"credits": menu._open_credits()
		"clothes": hud._on_shop_clothes()
		"devents": dessert._toggle_events()
		"dgifts": dessert._toggle_gifts()
		"ddress": dessert._toggle_dress_menu()
		"achtab":
			if not hud.ach_root.visible:
				hud.toggle_achievements()
			hud._set_ach_tab(p[1])
		"loopcard":   # 회차 규칙 창 모양 확인용 (ddDo("loopcard:gold"))
			var rk: String = p[1] if p.size() > 1 and GameState.LOOP_RULES.has(p[1]) else "sparkle"
			hud.show_picture_popup("이번 바람: " + String(GameState.LOOP_RULES[rk][0]), "res://assets/comics/loop_%s.png" % rk, GameState.LOOP_RULES[rk][1], "좋아!", func(): pass)
		"welcome": hud.show_welcome(5 * 3600.0, 123456.0, func(): pass)   # 다녀오셨어요 창 모양 확인용 (돈은 안 줌)
		"pyrsand":   # 디버그만: 피라미드 위 모래만 걷기
			if GameState.debug and field.is_final:
				field.debug_strip_sand()
		"pyrwin":  # ddDo("pyrwin") 디버그만: 피라미드 위 모래 걷고 한꺼번에 무너뜨려 엔딩 흐름 시험
			if GameState.debug and field.is_final:
				field.debug_crumble_all()
		"ultnow":   # ddDo("ultnow:ult_quake") 디버그만: 그 필살기를 장착하고 게이지를 채워 바로 씀
			if GameState.debug:
				GameState.equipped_ult = p[1]
				GameState.ult_gauge = 1.0
				GameState.ult_changed.emit()
				_use_ult()
		"ult": _use_ult()
		"skip":    # 만화 건너뛰기
			if cutscene.visible:
				cutscene._finish()
		"give":    # ddDo("give:flower") 지금 히로인에게 선물
			dessert._on_gift(p[1])
		"lv":      # ddDo("lv:radius:0") 레벨 바로 정하기 (디버그만)
			if GameState.debug:
				GameState.levels[p[1]] = int(p[2])
				GameState.upgrades_changed.emit()
		"digc":    # 제단 바로 위를 지금 도구로 한 번 (파고들기 테스트)
			var at := field.col_pos(field.needle_col)
			var gap := GameState.suction_interval()
			if tool == "shovel":
				_shovel_dig(at)
				gap = GameState.shovel_cooldown()
			elif tool == "drill":
				_drill(at)
				gap = 0.12
			else:
				_vacuum_suck(at)
			for f in int(gap * 60.0):   # 60fps에서 다음 한 번까지 흘러내림을 그대로 돌려 봄 (창이 숨겨져 프레임이 적어도 정확하게)
				field._process(1.0 / 60.0)
		"buy": GameState.buy(p[1])
		"skill": GameState.buy_skill(p[1])
		"build":
			for i in GameState.PADS:
				if String(GameState.pads[i]["type"]) == "":
					if GameState.build(i, p[1]):
						hud.built.emit(i)      # 단추로 지은 것과 같게 (첫 만남 만화)
					break


## ddInfo() → window.ddOut 에 현재 상태 JSON
func _on_test_info(_args: Array) -> void:
	var lv := {}
	for id in GameState.UPGRADES.keys():
		lv[id] = GameState.level(id)
	var d := {"money": GameState.money, "sales": GameState.total_sales, "bin": GameState.bin, "cap": GameState.bin_capacity(),
		"sacks": GameState.sacks, "glass": GameState.glass, "stage": GameState.stage, "sp": GameState.skill_points,
		"play": GameState.stat("playtime"), "lv": lv, "guide": hud.guide_text.text if hud.guide_text else "",
		"peak": field.max_surface(), "altar_left": field.top[field.needle_col] if field.needle_col >= 0 else -1, "tips": GameState.tips_seen, "tip_t": _tip_t, "tipcard": hud.tip_card != null and is_instance_valid(hud.tip_card),
		"tipvis": hud.tip_card.visible if hud.tip_card != null and is_instance_valid(hud.tip_card) else false,
		"mi": _mesh_counts(),
		"big": _big_meshes(),
		"spire": _spire_info(),
		"catgrid": _cat_grid(1),
		"decor": decor_node.get("probe_info") if decor_node else [],
		"kids": get_children().map(func(c: Node) -> String:
			var sc: Script = c.get_script()
			return String(c.name) + (":" + sc.resource_path.get_file() if sc != null else "") + ("" if not (c is Node3D) else (":on" if (c as Node3D).visible else ":off"))),
		"prof": _prof_read(),
		"st": {"bricks": GameState.stat("bricks"), "q_s3_drill": GameState.stat("q_s3_drill"), "needles": GameState.stat("needles"), "talks": GameState.stat("talks"), "sand": GameState.stat("sand"), "orders": GameState.stat("orders"), "ults": GameState.stat("ults"), "chests": GameState.stat("chests"), "sparkles": GameState.stat("sparkles"), "topics": GameState.topics},
		"perf": [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0],
		"mbusy": hud.machine._busy, "mwin": [hud.machine.open_, hud.machine.auto, hud.machine.z_index], "tbar": hud.tool_bar.visible, "hudv": {"할 일": hud.guide_panel.is_visible_in_tree(), "업그레이드": hud.dock.is_visible_in_tree(), "하단 바": hud.hotbar.is_visible_in_tree(), "모래 통": hud.bin_view.is_visible_in_tree(), "도구": hud.tool_bar.is_visible_in_tree() or not (GameState.has_vacuum() or GameState.drill_unlocked), "안 멈춤": not get_tree().paused, "손 뗌": not _holding or _suck_lock}, "say": partners.filter(func(c): return c.bubble != null and c.bubble.visible).map(func(c): return [c.bubble.text, c.bubble.get_meta("ui", [])]), "prog": field.progress(), "bless": [GameState.blessing, GameState.blessing_left(), GameState.blessing_power], "rate": hud.income_rate, "sackv": GameState.sack_value(), "mpref": [GameState.mach_pref, hud.machine.mode], "price": GameState.sand_price(), "catoff": partners.filter(func(c): return c.visible).map(func(c): return snappedf(c.global_position.y - field.surface_height(c.global_position), 0.01)), "trauma": trauma, "spk": GameState.sparkle_cd if sparkle == null else -1.0, "chests": treasure.remaining(), "unpaid": hud.machine.unpaid() if hud.machine.has_method("unpaid") else 0.0, "tool": tool, "mach": hud.machine.open_, "bgm": Sfx.music_info(), "crafts": GameState.crafts, "writes": GameState.save_writes, "wins": _open_wins(), "intro": _intro_t, "hov": str(get_viewport().gui_get_hovered_control().get_path()) if get_viewport().gui_get_hovered_control() else "", "talkn": GameState.stat("talks"), "stuck": get("_stuck_cd"), "snd": Sfx.counts, "photos": GameState.photo_count(), "cam": [cam_dist, cam_yaw, cam_target.x, cam_target.z, _follow], "mini": field.mini_pile, "lock": _suck_lock, "set": GameState.settings, "gal": GameState.gallery, "pearls": GameState.pearls, "cats": GameState.cat_bond, "catchat": GameState.cat_chat, "owned": GameState.owned_costumes, "achn": GameState.achieved.size(), "applied": [sun.shadow_enabled, DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, Engine.max_fps, GameState.notation], "boot": GameState.boot_marks, "idle": _idle_t, "blocked": input_blocked, "poptitle": hud.popup_title.text, "aff": [GameState.affection, GameState.affection_level, GameState.sek_affection, GameState.sek_affection_level], "gifts": GameState.stat("gifts"), "evs": GameState.events_seen, "pads": GameState.pads.map(func(k): return [k["type"], (k.get("craft", []) as Array).size()]), "newev": GameState.new_event_count("네페르") + GameState.new_event_count("세크메트"), "objs": Performance.get_monitor(Performance.OBJECT_COUNT), "orph": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), "vmem": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED), "loop": GameState.loop, "ult": [GameState.equipped_ult, GameState.ult_active, GameState.ult_gauge, _tool_before_storm], "pyr": [field.pyr_left, field.pyr_total, field.pyr_top, field.pyr_cover_left(), field.diggable_stone_count()] if field.is_final else []}
	JavaScriptBridge.get_interface("window").ddOut = JSON.stringify(d)


## 시험용: 지금 열려 있는 창 이름들
func _open_wins() -> Array:
	var o := []
	if cutscene.visible: o.append("만화")
	if hud.popup_open(): o.append("팝업")
	if hud.window.visible: o.append("창:" + hud.window_kind)
	if hud.tree_root.visible: o.append("스킬")
	if hud.ach_root.visible: o.append("업적")
	if hud.machine.open_: o.append("기계")
	if gallery.visible: o.append("갤러리")
	if dessert.visible: o.append("디저트" + ("+선물" if dessert.gift_panel.visible else "") + ("+이벤트" if dessert.event_scroll.visible else ""))
	if menu.visible: o.append("메뉴:" + ("설정" if menu.settings_box.visible else ("출처" if menu.credits_box.visible else menu.mode)))
	return o


func _on_test_hold(args: Array) -> void:
	_test_hold = bool(args[0]) if args.size() > 0 else not _test_hold


## 첫 화면이 실제로 그려진 뒤 웹의 불러오는 그림을 치움 (web/shell.html)
func _tell_web_ready() -> void:
	if not OS.has_feature("web"):
		return
	for k in 4:
		await get_tree().process_frame
	JavaScriptBridge.eval("window.ddIsReady = true; if (window.ddReady) window.ddReady();", true)


## 마우스를 올리면 뜨는 설명 글상자 모양 (예전엔 assets/ui/theme.tres를 프로젝트 설정에 뒀는데, 엔진이 그림보다 먼저 읽어 콘솔에 경고가 떴음)
func _tooltip_theme() -> void:
	var th := ThemeDB.get_default_theme()
	var sb := StyleBoxTexture.new()
	sb.texture = UISkin.tex("card")
	sb.set_texture_margin_all(10.0)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 8.0
	th.set_stylebox("panel", "TooltipPanel", sb)
	th.set_color("font_color", "TooltipLabel", Color(1, 0.95, 0.85))
	th.set_font_size("font_size", "TooltipLabel", 14)


func _ready() -> void:
	GameState.mark("main 시작")
	_tooltip_theme()
	_setup_test_hook()
	_tell_web_ready.call_deferred()
	_build_world()
	_fast_if_asked()
	GameState.mark("세계")
	add_child(field)
	add_child(altar)
	add_child(vacuum)
	add_child(fx)
	add_child(economy)
	add_child(workshop)
	GameState.mark("밭·작업장")
	add_child(menu)   # hud보다 먼저 넣어야 ESC가 hud(창 닫기) → 메뉴 순서로 전달됨
	add_child(hud)
	GameState.mark("hud")
	hud.economy = economy
	if GameState.playtest:
		var pt = load("res://scripts/playtest.gd").new()
		pt.name = "Playtest"
		pt.hud = hud
		add_child(pt)
	workshop.clicked.connect(hud.open_window)
	add_child(dessert)
	hud.dessert_requested.connect(_toggle_dessert)
	hud.heroine_requested.connect(_open_heroine)
	dessert.closed.connect(func(): hud.dessert_open = false)
	dessert.event_requested.connect(play_event)
	hud.follow_toggled.connect(_toggle_follow)
	hud.home_view_requested.connect(_go_home_view)
	hud.suck_lock_toggled.connect(_toggle_suck_lock)
	hud.machine.handoff.connect(func() -> void:
		if not input_blocked and not dessert.visible and not hud.popup_open():
			_holding = true
			_pending_click = true)
	hud.event_requested.connect(play_event)
	add_child(cutscene)
	GameState.mark("디저트")
	GameState.sold.connect(_on_sold)

	field.absorbed.connect(_on_absorbed)
	field.sucked_from.connect(_on_sucked_from)
	field.block_hit.connect(_on_block_hit)
	field.block_bounced.connect(_on_block_bounced)
	field.needle_found.connect(_on_needle_found)
	field.altar_sealed.connect(_on_altar_sealed)
	field.pyramid_destroyed.connect(_on_pyramid_destroyed)
	field.crumbled.connect(func():
		add_trauma(0.6)
		Sfx.play("brick", 0.6, 0.0)
		hud.show_banner("남은 피라미드가 와르르 무너진다!"))
	field.progress_changed.connect(_on_progress)
	field.brick_reached.connect(_on_brick_reached)
	field.sand_slid.connect(func(p): fx.spawn_debris(p + Vector3(0, 0.2, 0), SandField3D.SAND_LIGHT, 3))
	cutscene.finished.connect(_on_comic_finished)
	hud.reset_requested.connect(_on_reset_requested)
	hud.menu_requested.connect(_on_menu_button)
	menu.reset_requested.connect(_on_reset_requested)
	menu.help_requested.connect(hud.show_help)
	gallery.cutscene = cutscene
	add_child(gallery)
	GameState.mark("갤러리")
	gallery.play_requested.connect(func(id: String):
		_gallery_replay = true
		cutscene.layer = 40
		cutscene.play(id))
	menu.gallery_requested.connect(gallery.open)
	hud.gallery_requested.connect(gallery.open)
	hud.next_mountain_requested.connect(_new_game_plus)
	hud.ult_requested.connect(_use_ult)
	_set_hose_end.call_deferred()
	tool = "vacuum" if GameState.has_vacuum() else "shovel"
	vacuum.tool = tool
	GameState.milestone_reached.connect(_on_milestone)
	hud.tool_requested.connect(set_tool)
	hud.built.connect(_on_built)
	menu.start_game.connect(_on_title_start)
	GameState.came_back.connect(_on_came_back)
	_apply_settings()
	GameState.settings_changed.connect(func():
		_may_full = true
		_apply_settings())
	# 타이틀 화면부터: 뒤에서 모래산이 천천히 돌고, 게임 시작을 누르면 진행
	if GameState.debug:
		var dp = load("res://scripts/debug_panel.gd").new()
		dp.main = self
		add_child(dp)
	_title = true
	hud.visible = false
	_set_blocked(true)
	# 제단 보상을 받고 '계속'을 누르기 전에 창을 닫았으면 → 다음 산으로 넘어간 상태로 이어서 (같은 산을 다시 파지 않게)
	if GameState.stage < GameState.MAX_STAGE and GameState.stat("needle_paid_%d_%d" % [GameState.stage, GameState.loop]) > 0.0:
		GameState.stage += 1
		GameState.save_game()
	start_stage()
	GameState.mark("산")
	menu.show_title()
	GameState.mark("끝")


func _on_title_start() -> void:
	_may_full = true
	_apply_settings()
	_title = false
	hud.visible = true
	_set_blocked(false)
	var off := GameState.take_offline()
	if not off.is_empty() and float(off["secs"]) >= 300.0:   # 5분 미만이면 조용히 정산만
		_set_blocked(true)
		hud.show_welcome(float(off["secs"]), float(off["money"]), _after_offline)
		return
	_continue_start()


## 다른 탭을 보다 돌아옴: 껐다 켠 것과 같은 보상. 뭔가 하던 중이면 창으로 끊지 않고 조용히 받음 (82)
func _on_came_back() -> void:
	if _title:
		return      # 첫 화면이면 '게임 시작'을 누를 때 받음
	var busy: bool = input_blocked or hud.popup_open() or dessert.visible or gallery.visible or cutscene.visible or menu.is_open() \
			or hud.window.visible or hud.tree_open() or _intro_t >= 0.0
	var off := GameState.take_offline()
	if off.is_empty():
		return
	if busy or float(off["secs"]) < 300.0:
		hud.show_banner("자리 비운 동안 고양이들이 일했어요  돈 +%s" % GameState.fmt(float(off["money"])))
		return
	_set_blocked(true)
	hud.show_welcome(float(off["secs"]), float(off["money"]), func(): _set_blocked(false))


func _after_offline() -> void:
	_set_blocked(false)
	_continue_start()


var _may_full := not OS.has_feature("web")     # 웹은 클릭한 뒤에만 전체 화면이 됨 → 새로고침 뒤엔 '게임 시작'에서

func _apply_settings() -> void:
	sun.shadow_enabled = bool(GameState.settings.get("shadows", true))
	var want_full := bool(GameState.settings.get("fullscreen", false))
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if want_full != is_full and _may_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if want_full else DisplayServer.WINDOW_MODE_WINDOWED)
	hud.refresh()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Backdrop.HAZE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.9, 0.78)
	env.ambient_light_energy = 0.22
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	env.tonemap_white = 1.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS   # 최적화(12/17): 4단 그림자는 물체마다 그림자를 4번 더 그림
	add_child(sun)

	camera.fov = CAM_FOV
	add_child(camera)

	add_child(Backdrop.new())      # 사막 바닥·모래언덕·지평선·하늘
	# 야자수·선인장·바위·옛 석상·야영지 (Kenney CC0 모델)
	decor_node = preload("res://scripts/decor.gd").new()
	add_child(decor_node)
	add_child(treasure)
	var cover := func() -> bool: return cutscene.visible or gallery.visible or menu.visible
	hud.covered = cover
	dessert.covered = cover
	add_child(dessert_world)
	if GameState.game_cleared:
		dessert_world.scatter()
	treasure.exposed.connect(_on_chest_exposed)
	treasure.opened.connect(_on_chest_opened)


# ── 카메라 ────────────────────────────────────────────────
## 시작 시점: 산 앞쪽 밑동, 고양이들이 있는 곳을 가까이서 (산을 올려다보는 방향)
func _start_view() -> Dictionary:
	# 뒤 스테이지 산은 더 높아서(1스테이지 약 13m) 같은 거리면 꼭대기·제단 표시가 위로 잘림 → 높이만큼 뒤로
	var k := clampf(field.max_surface() / 13.2, 1.0, 1.5)
	# 바라보는 점 높이를 처음부터 그 자리 모래 높이로 (안 그러면 시작 직후 카메라가 혼자 스르륵 올라가며 확대돼 보임)
	var t := Vector3(0.0, 0.0, SandField3D.half() * 0.61)      # 0.55면 지은 건물 아래쪽이 하단 바에 가렸음 (자동 작업 42)
	t.y = (field.surface_height(t) if field.contains(t) else 0.0) + 1.0
	return {"target": t, "yaw": 0.0, "dist": CAM_DIST_START * k, "pitch": CAM_PITCH}


func _begin_intro() -> void:
	_intro_pending = false
	hud.show_banner(("무한 모드" if GameState.resting else ("무한 모드  %d번째 산" % GameState.endless_no() if GameState.loop > 1 else "스테이지 %d" % GameState.stage)) + _join_line)
	_join_line = ""
	if bool(GameState.settings.get("intro", true)):
		_intro_t = 0.0
	else:
		_end_intro()


func _end_intro() -> void:
	_intro_t = -1.0
	var v := _start_view()
	cam_target = v["target"]
	cam_yaw = v["yaw"]
	cam_dist = v["dist"]
	cam_pitch = v["pitch"]


## 시작 연출: 높은 곳에서 산을 한 바퀴 돌아 보여준 뒤, 밑동의 고양이들 쪽으로 내려와 확대
func _update_intro(delta: float) -> void:
	_intro_t += delta / INTRO_TIME
	if _intro_t >= 1.0:
		_end_intro()
		return
	var t := _intro_t
	var v := _start_view()
	var peak_y := field.max_surface()
	var orbit := clampf(t / 0.7, 0.0, 1.0)                       # 앞 70%: 한 바퀴 돌기
	var land := smoothstep(0.55, 1.0, t)                         # 뒤쪽: 밑으로 내려오며 확대
	var yaw := lerpf(-TAU * 0.85, 0.0, 1.0 - pow(1.0 - orbit, 2.0))
	var high_target := Vector3(0.0, peak_y * 0.5, 0.0)
	cam_target = high_target.lerp(v["target"], land)
	cam_yaw = lerpf(yaw, v["yaw"], land)
	cam_dist = lerpf(peak_y * 2.6 + 22.0, v["dist"], land)
	cam_pitch = lerpf(deg_to_rad(32.0), v["pitch"], land)
	_place_camera()


var _cam_lift := 0.0      # 모래벽에 막혀 더 위에서 내려다보는 각도

## 바라보는 점에서 이 각도로 뒤로 물러난 자리
func _cam_at(pitch: float, k := 1.0) -> Vector3:
	return cam_target + Vector3(sin(cam_yaw) * cos(pitch), sin(pitch), cos(cam_yaw) * cos(pitch)) * cam_dist * k


## 카메라가 모래 속에 들어가지 않고 앞도 트이는 가장 낮은 각도 (가까이서 구덩이나 비탈 쪽을 보면 갈색만 보이던 것 — 자동 작업 133)
func _clear_pitch() -> float:
	var pitch := cam_pitch
	while pitch < deg_to_rad(82.0):
		var ok := true
		for k in [0.45, 0.6, 0.75, 0.9, 1.0]:
			var at := _cam_at(pitch, k)
			if field.contains(at) and field.surface_height(at) + 0.5 > at.y:
				ok = false
				break
		if ok:
			break
		pitch += deg_to_rad(3.0)
	return pitch


func _place_camera() -> void:
	var want := _clear_pitch() - cam_pitch
	_cam_lift = lerpf(_cam_lift, want, clampf(get_process_delta_time() * (14.0 if want > _cam_lift else 3.0), 0.0, 1.0))
	camera.position = _cam_at(cam_pitch + _cam_lift)
	camera.look_at(cam_target, Vector3.UP)


func _update_camera(delta: float) -> void:
	if _title:
		# 타이틀 뒤 배경: 산 주위를 천천히 돎
		cam_yaw += delta * 0.12
		cam_target = Vector3(0.0, field.max_surface() * 0.45, 0.0)
		cam_dist = field.max_surface() * 2.4 + 18.0
		cam_pitch = deg_to_rad(24.0)
		_place_camera()
		return
	if _intro_t >= 0.0:
		_update_intro(delta)
		return
	# WASD / 방향키: 보는 방향 기준으로 카메라 이동
	var move := Vector2.ZERO
	if not input_blocked and not dessert.visible and not Input.is_key_pressed(KEY_CTRL) and not Input.is_key_pressed(KEY_META):
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1.0
	if move != Vector2.ZERO:
		_stop_home()
		var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
		var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		var v := (right * move.x - fwd * move.y).normalized() * cam_dist * 0.7 * delta
		cam_target.x = clampf(cam_target.x + v.x, -CAM_PAN_LIMIT, CAM_PAN_LIMIT)
		cam_target.z = clampf(cam_target.z + v.z, -CAM_PAN_LIMIT, CAM_PAN_LIMIT)
	# V: 청소기 따라가기 (가까이서 보는 시점)
	if _follow:
		if move != Vector2.ZERO:
			_toggle_follow()
		else:
			cam_target.x = lerpf(cam_target.x, vacuum.global_position.x, clampf(delta * 3.0, 0.0, 1.0))
			cam_target.z = lerpf(cam_target.z, vacuum.global_position.z, clampf(delta * 3.0, 0.0, 1.0))
			cam_dist = lerpf(cam_dist, 6.5, clampf(delta * 2.0, 0.0, 1.0))
	# 카메라 중심 높이 = 보고 있는 곳의 모래 표면 (밑동에서는 낮게, 산 위로 옮기면 따라 올라감)
	var ground: float = field.surface_height(cam_target) if field.contains(cam_target) else 0.0
	cam_target.y = lerpf(cam_target.y, ground + 1.0, clampf(delta * 2.0, 0.0, 1.0))
	_place_camera()
	_apply_shake(delta)


## Space: 마우스를 누르고 있지 않아도 커서 자리에서 계속 흡입 (손목이 아프다는 방치형 불만 — 누르고 있기 대신 켜고 끄기)
var _suck_lock := false

func _toggle_suck_lock() -> void:
	_suck_lock = not _suck_lock
	if _suck_lock and not GameState.tips_seen.has("spacelock"):      # 한 번이라도 써 봤으면 나중에 안내 카드가 다시 뜨지 않게 (자동 작업 235)
		GameState.tips_seen.append("spacelock")
	hud.suck_lock = _suck_lock
	hud.show_banner("손 떼고 계속: 켜짐  (Space로 끄기)" if _suck_lock else "손 떼고 계속: 꺼짐")


## 처음 시점으로 0.5초에 걸쳐 돌아감 (돌리고 끌다가 산과 작업장을 놓쳤을 때: 가장자리의 '제단 보기' 또는 Home — 자동 작업 187)
var _home_tw: Tween

func _go_home_view() -> void:
	if _title or _intro_t >= 0.0 or input_blocked or dessert.visible:
		return
	if _follow:
		_toggle_follow()
	_stop_home()
	cam_yaw = wrapf(cam_yaw, -PI, PI)      # 여러 바퀴 돌았어도 가까운 쪽으로
	var v := _start_view()
	_home_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for k in ["target", "yaw", "dist", "pitch"]:
		_home_tw.tween_property(self, "cam_" + k, v[k], 0.5)


## 돌아가는 중에 직접 움직이면 그쪽이 먼저
func _stop_home() -> void:
	if _home_tw and _home_tw.is_valid():
		_home_tw.kill()


var _follow := false
var _follow_prev_dist := 13.0

func _toggle_follow() -> void:
	_follow = not _follow
	if _follow:
		_follow_prev_dist = cam_dist
		hud.show_banner("따라가기 시점  (V 또는 이동키로 해제)")
	else:
		cam_dist = maxf(cam_dist, _follow_prev_dist)


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## 노이즈로 부드럽게 흔들기 (매 프레임 무작위로 튀지 않게)
func _apply_shake(delta: float) -> void:
	if trauma <= 0.0:
		return
	trauma = maxf(0.0, trauma - SHAKE_DECAY * delta)
	if not bool(GameState.settings.get("shake", true)):
		return
	var amt := trauma * trauma
	var t := Time.get_ticks_msec() * 0.06
	var off := Vector3(_shake_noise.get_noise_2d(t, 0.0), _shake_noise.get_noise_2d(0.0, t), _shake_noise.get_noise_2d(t, t)) * SHAKE_MAX_OFFSET * amt
	camera.position += off
	camera.rotate_object_local(Vector3.BACK, _shake_noise.get_noise_2d(t * 0.7, 99.0) * 0.04 * amt)


# ── 도구: 청소기 / 삽 ─────────────────────────────────────
var tool := "shovel"     # 12/15: 삽으로 시작 (청소기는 2장에서 삼)
var _turbo_n := 0

func set_tool(t: String) -> void:
	if t == "shovel" and not GameState.shovel_unlocked:
		return
	if t == "vacuum" and not GameState.has_vacuum():
		if GameState.stage >= 2:
			hud.show_banner("청소기는 레일라 상점에서 살 수 있어요")
		return
	if t == "drill" and not GameState.drill_unlocked:
		return
	if t != "vacuum" and GameState.ult_active == "ult_storm":
		hud.show_banner("모래 폭풍 중엔 청소기만!")   # 필살기는 청소기에만 걸림
		return
	if t == tool:
		return
	tool = t
	vacuum.tool = t
	Sfx.play("select", 1.2 if t == "shovel" else 1.0, -6.0)
	hud.set_tool(t)


## 청소기 한 번: 본 노즐 + (쌍둥이·세 갈래 노즐) + n번마다 터보(크게 휘몰아 흡입)
func _vacuum_suck(hit: Vector3) -> void:
	_my_hit = hit
	var r := GameState.suction_radius()
	var mult := GameState.player_sand_mult()
	var turbo := false
	var te := GameState.turbo_every()
	if te > 0:
		_turbo_n += 1
		if _turbo_n >= te:
			_turbo_n = 0
			turbo = true
	field.suck(hit, r * (1.8 if turbo else 1.0), 0.0, mult)
	var offs: Array = []
	var n := GameState.nozzle_count()
	if n > 1:
		var right := camera.global_transform.basis.x
		right.y = 0.0
		right = right.normalized() * r * 1.9
		offs = [right] if n == 2 else [right, -right]
		for o in offs:
			field.suck(hit + o, r * 0.75, 0.0, mult)   # 곁 노즐은 조금 작게
	vacuum.nozzle_offsets = offs
	if turbo:
		fx.spawn_puff(Vector3(hit.x, field.surface_height(hit) + 0.2, hit.z), SandField3D.SAND_LIGHT, 6, r * 1.8)
		Sfx.play("soft", 1.4, -6.0)
		add_trauma(0.06)


## 삽 한 번: 좁고 깊게 (청소기보다 모래 값은 적게, 벽돌엔 강하게)
func _shovel_dig(hit: Vector3) -> void:
	_my_hit = hit
	vacuum.swing()
	GameState.add_stat("shovel_digs", 1)
	var rad := 0.55 if GameState.shovel_wide() else 0.3
	# 1장(청소기 없음)은 삽이 주 도구라 제값, 청소기를 산 뒤엔 '길 내기' 도구라 적게
	# 시험(12/15): 삽 제값이면 1장 삽(초당 121)이 2장 청소기(58)보다 셌음 → 청소기를 사면 확 빨라지게
	# 재시험: 1장 삽 0.6(초당 ~30) → 2장 청소기 흡입구 1.0m(초당 ~110, 3배+) — 청소기를 산 뒤 삽은 길 내기용 0.3
	var val := (0.6 if not GameState.has_vacuum() else 0.3) * (1.5 if GameState.level("shovel") >= 6 else 1.0) * GameState.player_sand_mult()
	for k in GameState.shovel_hits():
		field.suck(hit, rad, 0.0, val)   # 벽돌은 드릴 몫
	fx.spawn_debris(Vector3(hit.x, field.surface_height(hit) + 0.2, hit.z), SandField3D.SAND_LIGHT, 8)
	Sfx.play("dig", randf_range(0.9, 1.1), -1.0)
	add_trauma(0.1)


## 드릴 한 번: 벽돌·피라미드 돌에 아주 강하고, 모래는 거의 못 얻음 (빠르게 연달아)
var _drill_sand_nag := 0

func _drill(hit: Vector3) -> void:
	_my_hit = hit
	vacuum.swing()
	field.suck(hit, 0.55 + 0.05 * minf(10.0, GameState.level("drill")), GameState.drill_damage() * 2.0, 0.15)     # 12/23: 벽돌은 드릴로만 깨지니 조금 넓게
	if randf() < 0.4:
		fx.spawn_debris(Vector3(hit.x, field.surface_height(hit) + 0.15, hit.z), Color(0.7, 0.45, 0.3), 2)
	Sfx.drill()
	if randf() < 0.25:
		Sfx.play("brick", randf_range(1.2, 1.4), -10.0)
	add_trauma(0.03)
	# 12/18: 벽돌은 산 가운데 깊이 묻혀 있는데 드릴로 모래를 긁고만 있으면 거의 안 파짐 → 한 번 알려 줌
	var ci := field.index_at(hit)
	if ci >= 0 and field.top_type(ci) == SandField3D.SAND:
		_drill_sand_nag += 1
		if _drill_sand_nag == 30:
			miu_say("drill_sand", "드릴은 모래엔 약하다냥! 모래는 청소기(Z)로 파고, " + ("하얀 피라미드 돌" if field.is_final else "빨간 벽돌") + "이 보이면 드릴이다냥!", true)


func _on_milestone(key: String, lv: int, title: String, desc: String) -> void:
	var icon: String = {"radius": "tool_vacuum", "speed": "ult", "partner": "cat", "shovel": "tool_shovel", "pour": "sack"}.get(key, "arrow_up")
	hud.show_item_card(UISkin.icon(icon), "Lv.%d  %s!" % [lv, title], desc, Color(1.0, 0.85, 0.35))
	Sfx.play("jingle_build", 1.0, -2.0)
	add_trauma(0.2)
	miu_say("ms_%s_%d" % [key, lv], "우와, %s! 뭔가 달라졌다냥!" % UISkin.josa(title, "이다냥", "다냥"), true)


## 1스테이지 모래산을 조금 치우면 미우가 삽을 가져옴 (새 도구 = 하는 방식이 바뀌는 업그레이드)
func _check_shovel_unlock() -> void:
	# (함수 이름은 그대로) 12/15: 삽으로 시작 → 2장에서 청소기를 사면 카드 + 청소기로 바꿈
	if GameState.has_vacuum() and GameState.stat("vacuum_card") <= 0.0:
		GameState.add_stat("vacuum_card", 1)
		GameState.save_game()
		set_tool("vacuum")
		hud.show_item_card(UISkin.icon("tool_vacuum"), "새 도구: 청소기!", "Z = 청소기 (넓게, 돈이 잘 벌림) · X = 삽 (좁고 깊게)", Color(1.0, 0.85, 0.35))
		hud.close_window()
		miu_say("vacuum", "우와 청소기다냥! 이제 모래가 쑥쑥 빨려 들어간다냥!", true)
		Sfx.play("jingle_rare", 1.0, -2.0)
	if tool == "vacuum" and not GameState.has_vacuum():
		set_tool("shovel")
	if GameState.drill_unlocked and GameState.stage >= 3 and GameState.stat("drill_card") <= 0.0:
		GameState.add_stat("drill_card", 1)
		GameState.save_game()
		hud.close_window()
		hud.show_item_card(UISkin.icon("tool_drill"), "새 도구: 드릴!", "벽돌·돌 = 드릴 (C) · 모래 = 청소기 (Z)", Color(1.0, 0.85, 0.35))
		miu_say("drill_new", "드릴이다냥! 벽돌이 나오면 C키로 바꿔 드르륵이다냥!", true)
		Sfx.play("jingle_rare", 1.0, -2.0)
		hud.set_tool(tool)


## 청소기 호스 끝 = 포대자루 (모래가 그리로 간다는 게 보이게)
func _set_hose_end() -> void:
	vacuum.hose_end = workshop.to_global(workshop.POS_SACKS + Vector3(0, 2.6, -0.95))   # 포대자루 뒤 깔때기 입구


## 아주 짧게 시간을 멈춤 (큰 순간에만). 되돌리는 타이머는 게임 속도와 상관없이 실제 시간으로
func hit_stop(duration: float, slow := 0.05) -> void:
	Engine.time_scale = slow * GameState.base_time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = GameState.base_time_scale


# ── 고양이 ────────────────────────────────────────────────
func _spawn_cats() -> void:
	for c in partners:
		c.queue_free()
	partners.clear()
	var n := GameState.cat_count()
	for k in n:
		var cat = PartnerScript.new()
		cat.index = k
		cat.field = field
		add_child(cat)
		# 산 밑 바닥(앞쪽, 작업장 방향)에서 시작
		var ang := PI * 0.25 + PI * 0.5 * (float(k) + 0.5) / float(n)
		var rad := SandField3D.half() + 0.8
		cat.position = Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
		cat.active = not input_blocked
		partners.append(cat)


# ── 스테이지 흐름 ───────────────────────────────────────────
func start_stage() -> void:
	fx.clear_needle()
	field.generate(GameState.stage)
	var resumed: bool = field.load_state()   # 새로고침 전에 파던 산이 있으면 이어서
	field.gate_open = _gate_now()      # 첫 프레임부터 맞게. 늘 '열림'으로 시작해서, 제단에 먼저 닿은 채 껐다 켜면 부탁이 남았는데도 다음 산으로 넘어갔음 (자동 작업 214)
	if GameState.resting and not resumed:      # 쉬던 사막 저장이 없으면 새 피라미드가 서므로 쉬는 상태를 풂
		GameState.resting = false
	GameState.stage_sand_total = float(field.sand_total)   # 보상 기준 (산 값의 %)
	if resumed and field.progress() > 0.01 and not GameState.resting:
		hud.show_banner("이어서 진행  (%d%%)" % int(field.progress() * 100.0))
	altar.build(GameState.stage)
	treasure.setup(field, GameState.stage)
	# 산 하나에 걸린 시간 기록용 (다시 불러와도 처음 시작한 시점 유지)
	var sf := GameState.stage + GameState.loop * 10
	if int(GameState.stat("stage_start_for")) != sf:
		GameState.stats["stage_start_for"] = sf
		GameState.stats["stage_start"] = GameState.stat("playtime")
	_end_intro()
	_spawn_cats()
	hud.refresh()
	_intro_pending = true
	_milestone = mini(int(field.progress() * 10.0), 9)   # 이어서 하면 이미 지난 10% 보너스를 다시 주지 않게 (새로고침마다 돈이 생기던 것)
	_clear_sparkle()
	if _title:
		return   # 타이틀에서 '게임 시작'을 누르면 이어서
	_continue_start()


var _late_clear := false      # 지난번에 못 본 클리어 만화를 보는 중 (끝나도 산을 넘기지 않음)

func _continue_start() -> void:
	if GameState.stage == 1 and GameState.loop <= 1 and _try_comic("intro"):
		return
	# 엔딩을 다 보기 전에 창을 닫았으면 엔딩부터 이어서 (자동 작업 73)
	if GameState.stat("q_end_pending") > 0.0:
		if GameState.resting:
			if not _try_comic("ending" if GameState.loop <= 1 else "ending_" + GameState.loop_rule()):
				_show_victory()
			return
		GameState.stats.erase("q_end_pending")      # 무너진 산의 저장이 없으면 예전처럼 산부터
	# 앞 산을 깨고 그 산의 만화를 보기 전에 창을 닫았으면 여기서 보여 줌 — 영영 못 보고 넘어가던 것 (자동 작업 72)
	if GameState.stage > 1 and GameState.stat("needle_paid_%d_%d" % [GameState.stage - 1, GameState.loop]) > 0.0:
		_late_clear = true
		if _try_comic("clear_%d" % (GameState.stage - 1)):
			return
		_late_clear = false
	# 건물을 지은 순간 한 번만 나오는 첫 만남 — 보던 중에 끄면 영영 못 봤음 (80)
	if (GameState.has_building("priest") and _try_comic("nefer_meet")) or (GameState.has_building("lion") and _try_comic("dessert_unlock")):
		return
	if field.is_final and not GameState.resting and _try_comic("pyramid"):
		return
	_begin_intro()


func _on_progress(r: float) -> void:
	if field.is_final:
		hud.set_progress(r, "피라미드")
	elif field.needle_col >= 0 and not field.needle_done:
		# 오른쪽 위도 할 일 카드와 같은 말로: "제단까지 n층" (산 치운 % 는 툴팁으로)
		var left := int(field.top[field.needle_col])
		var depth_r := 1.0 - float(left) / maxf(1.0, float(field.depth_max))
		hud.set_progress(depth_r, "제단까지 %d층" % left, "모래산을 %d%% 치웠어요 — 10%%마다 히로인과 나눌 새 화제" % int(r * 100.0))
	else:
		hud.set_progress(r, "모래산 치움")


## 디저트 모드 열기/닫기 (2스테이지부터). 디저트 모드 동안에도 사막의 고양이·가마솥·공방은 계속 돌아감
## 디버그 패널(?debug)에서 부름: 스테이지 바로 이동
func debug_go_stage(s: int) -> void:
	if dessert.visible:
		dessert.close()
	hud.close_window()
	hud.tree_root.visible = false
	GameState.stage = clampi(s, 1, GameState.MAX_STAGE)
	GameState.resting = false
	GameState.stats.erase("needle_paid_%d_%d" % [GameState.stage, GameState.loop])   # 다시 와도 제단 보상·다음 산 넘김이 꼬이지 않게
	GameState.save_game()
	SandField3D.clear_save()   # 디버그 이동은 늘 새 산으로
	_set_blocked(false)
	start_stage()


## 디버그: 스테이지와 상관없이 디저트 화면을 열고 히로인 고르기
func debug_open_dessert(who: String) -> void:
	if hud.popup_open():
		return
	dessert.who = who
	if not dessert.visible:
		hud.close_window()
		hud.tree_root.visible = false
		hud.dessert_open = true
		dessert.open()
	else:
		dessert._set_who(who)


func _toggle_dessert() -> void:
	if dessert.visible:
		dessert.close()
		return
	if input_blocked or not GameState.dessert_unlocked() or hud.popup_open():
		return
	hud.close_window()
	hud.tree_root.visible = false
	hud.dessert_open = true
	dessert.open()


func _open_heroine(who: String) -> void:
	if dessert.visible or input_blocked or hud.popup_open():
		return
	hud.close_window()
	hud.tree_root.visible = false
	hud.dessert_open = true
	dessert.open(who)


func _on_brick_reached() -> void:
	if not GameState.drill_unlocked:
		miu_say("brick", "냥! 딱딱한 벽돌이다냥. 레일라 상점에서 드릴을 사 오자냥!", true)
		return
	hud.show_banner("벽돌 층에 도달했다!")
	if GameState.loop <= 1:
		miu_say("brick", "냥! 딱딱해… 벽돌이다냥. 드릴(C)로 깨면 금방이다냥!", true)


func _try_comic(id: String) -> bool:
	if Comics.has_comic(id) and not GameState.seen_comics.has(id):
		_set_blocked(true)
		cutscene.play(id)
		return true
	return false


## 캐릭터 이벤트 재생 (본 것도 다시 볼 수 있음)
func play_event(id: String) -> void:
	if not Comics.has_comic(id) or input_blocked:
		return
	hud.close_window()
	_set_blocked(true)
	cutscene.play(id)


var _event_cd := 0.0
var _events_announced := {}

func _check_new_events(delta: float) -> void:
	_event_cd -= delta
	if _event_cd > 0.0:
		return
	_event_cd = 1.0
	var fresh: Array = []
	for e in GameState.EVENTS:
		var id: String = e["id"]
		if _events_announced.has(id) or GameState.events_seen.has(id) or not GameState.event_unlocked(e):
			continue
		_events_announced[id] = true
		if not GameState.events_announced.has(id):   # 전에 이미 알려 줬으면 단축바 빨간 점으로만 보임
			GameState.events_announced.append(id)
			fresh.append(e)
	if fresh.is_empty():
		return
	GameState.save_game()
	Sfx.play("jingle_love", 1.0, -4.0)
	if fresh.size() >= 2:      # 한꺼번에 여러 개가 열리면 알림이 줄줄이 뜨지 않게 하나로 (12/23, 두 개부터 — 자동 작업 124)
		hud.show_toast("heart", "새 이야기 %d개!" % fresh.size(), "디저트 모드와 갤러리에서 볼 수 있어요")
		return
	for e in fresh:
		var where: String = {"레일라": "레일라 상점", "고양이": "갤러리 — 고양이들"}.get(e["who"], "디저트 모드")
		var ico: String = {"네페르": "nefer", "세크메트": "sekhmet", "레일라": "leila", "고양이": "cat_%d" % (int(e["need"].get("cat", 0)) + 1)}.get(e["who"], "nefer")
		hud.show_toast(ico, "새 이벤트!", "%s — '%s'  (%s)" % [e["who"], e["title"], where])


func _on_comic_finished(id: String) -> void:
	if _gallery_replay:
		_gallery_replay = false
		cutscene.layer = 20
		if id.begins_with("ev_") and not GameState.events_seen.has(id):      # 갤러리에서 처음 본 새 이야기
			if not GameState.gallery.has(id):
				GameState.gallery.append(id)
			GameState.finish_event(id)
			hud.refresh()
		gallery.refresh()
		return
	if not GameState.gallery.has(id):
		GameState.gallery.append(id)
	if id.begins_with("ev_"):
		_set_blocked(false)
		if GameState.finish_event(id):
			hud.show_banner("이벤트 감상 보상: 사막 진주 +1", "", true)
			Sfx.play("chime", 1.2, -3.0)
		hud.refresh()
		return
	if not GameState.seen_comics.has(id):
		GameState.seen_comics.append(id)
		GameState.save_game()
	if id == "ending" or id.begins_with("ending_"):
		_show_victory()
	elif id.begins_with("clear_") and _late_clear:
		_late_clear = false
		_set_blocked(false)
		_continue_start()
	elif id.begins_with("clear_"):
		_advance_stage()
	else:
		_set_blocked(false)
		if _intro_pending:
			_begin_intro()


func _set_blocked(b: bool) -> void:
	input_blocked = b
	if b:
		hud.machine.close()
	hud.input_blocked = b      # 만화·연출 중엔 단축키(3=상인 등)로 창이 뒤에서 열리지 않게
	for c in partners:
		c.active = not b
	_holding = false
	_pending_click = false


## 바늘 발견 → 스테이지 끝 → 만화 → 다음 스테이지(고양이 +1)
## 바늘 발견 → 바늘이 제단 위로 떠오르고 제단이 금빛으로 깨어남 → 보상 팝업 → 만화 → 다음 스테이지
func _on_altar_sealed(_at: Vector3) -> void:
	var q := _current_quest()
	hud.show_item_card(UISkin.icon("needle"), "제단을 찾았어요!", "미우의 부탁을 다 들어주면 깨어나요" + ("  (남은 부탁: %s)" % String(q["text"]) if not q.is_empty() else ""), Color(1.0, 0.85, 0.4))
	miu_say("sealed", "제단이 잠들어 있다냥… 내 부탁을 먼저 들어주면 깨어날 거다냥!", true)


func _on_needle_found(at: Vector3) -> void:
	if not await _back_from_dessert():
		return
	_set_blocked(true)
	if field.mini_pile:
		# 연습 더미 끝 → 진짜 1장 모래산 (스테이지는 그대로)
		GameState.add_stat("tut_pile_done", 1)
		altar.activate(at)
		Sfx.play("jingle_clear", 1.0, -2.0)
		fx.spawn_burst(at + Vector3(0, 0.4, 0), Color(1.0, 0.82, 0.3), 50, 6.0)
		var reward := GameState.sand_price() * GameState.sack_size() * 3.0
		GameState.add_money(reward)
		GameState.save_game()
		await get_tree().create_timer(1.2).timeout
		hud.show_popup("연습 끝!", "작은 제단이 깨어났어요.  돈 +%s\n이제 진짜 모래산이에요. 한가운데 밑바닥의 제단을 찾아요!" % GameState.fmt(reward),
			[["시작 ▶", func():
				_set_blocked(false)
				SandField3D.clear_save()
				start_stage()]])
		return
	await _altar_awaken(at)
	# 보상 팝업에서 '계속'을 누르기 전에 새로고침하면 보상을 또 받던 것 → 이 산의 보상은 한 번만
	var paid_key := "needle_paid_%d_%d" % [GameState.stage, GameState.loop]
	var bonus := 0.0
	var sp := 0
	if GameState.stat(paid_key) <= 0.0:
		GameState.add_stat(paid_key, 1)
		GameState.add_stat("needles", 1)
		bonus = GameState.needle_bonus()
		GameState.add_money(bonus)
		sp = GameState.needle_skill_points()
		hud.quiet_sp = true      # 아래 창에 같은 말이 나옴
		GameState.give_skill_points(sp)
		hud.quiet_sp = false
	GameState.save_game()
	hud.show_popup("제단이 깨어났다!",
		("%d번째 산 클리어!" % GameState.endless_no() if GameState.loop > 1 else "스테이지 %d 클리어!" % GameState.stage) + "\n돈 +%s" % GameState.fmt(bonus) + ("     스킬 포인트 +%d" % sp if sp > 0 else ""),
		[["계속 ▶", _after_needle_popup]])
	if bonus > 0.0:
		hud.coin_fly(get_viewport().get_visible_rect().size * 0.5, 16)   # 클리어 창 위로 바로 (다음 만화가 덮기 전에)


## 디저트·갤러리를 보는 동안 고양이가 산을 끝내면 클리어 창이 그 화면 뒤에 숨고 이벤트도 안 열렸음 (자동 작업 71)
## → 하던 건 그대로 하게 두고, 돌아가는 단추에 알려 준 뒤 사막으로 오면 시작. 그 사이 다른 산이 됐으면 false
func _back_from_dessert() -> bool:
	var key := [GameState.stage, GameState.loop]
	if dessert.visible:
		Sfx.play("chime", 1.0, -3.0)
		dessert.set_altar_ready(true)
	while dessert.visible or gallery.visible or cutscene.visible:
		await get_tree().create_timer(0.15).timeout
	dessert.set_altar_ready(false)
	return key == [GameState.stage, GameState.loop]


## 무한 모드: 산을 하나 끝낼 때마다 여행 사진 한 장 (12/23). 다 모았으면 그냥 넘어감
func _photo_then(next: Callable) -> void:
	var id := GameState.next_photo()
	if GameState.loop <= 1 or id == "":
		next.call()
		return
	GameState.gallery.append(id)
	GameState.save_game()
	var n := GameState.photo_count()
	var p: Dictionary = Comics.DATA[id][0]
	Sfx.play("chime", 1.0, -3.0)
	hud.show_picture_popup("여행 사진  %d / %d" % [n, GameState.PHOTOS.size()], p["image"], "「%s」\n%s: %s" % [GameState.PHOTOS[int(id.trim_prefix("ph_")) - 1], p["speaker"], p["text"]], "사진첩에 넣기", next)


func _after_needle_popup() -> void:
	_photo_then(_after_photo)


func _after_photo() -> void:
	if not _try_comic("clear_%d" % GameState.stage):
		_advance_stage()


var _join_line := ""

func _advance_stage() -> void:
	var before := GameState.cat_count()
	GameState.stage = mini(GameState.stage + 1, GameState.MAX_STAGE)
	GameState.save_game()
	_set_blocked(false)
	if GameState.cat_count() > before:
		_join_line = "   새 대원 %s 합류!" % GameState.CAT_NAMES[GameState.cat_count() - 1]      # '스테이지 2'와 한 띠에 (자동 작업 124)
	start_stage()
	if GameState.loop <= 1:
		hud.show_item_card(UISkin.icon("arrow_up"), "장비 한계 풀림!", ("이번 산에선 업그레이드를 Lv%d까지" % GameState.level_cap("radius")) if GameState.stage < GameState.MAX_STAGE else "마지막 산! 이제 업그레이드 한계가 없어요", Color(0.6, 0.85, 1.0))
	hud.refresh()   # (디저트는 히로인 건물을 지으면 열림 — 12/15)


## 카메라를 제단 쪽으로 돌리고 깨어나는 연출을 보여줌 (약 3초)
func _altar_awaken(from: Vector3) -> void:
	_intro_t = -1.0
	var key := "stage_time_%d" % GameState.stage
	var took := GameState.stat("playtime") - GameState.stat("stage_start")
	var best_key := "stage_best_%d" % GameState.stage
	var best := GameState.stat(best_key) if GameState.stat(best_key) > 0.0 else GameState.stat(key)
	if GameState.stat(key) <= 0.0:
		GameState.stats[key] = took
	if took > 1.0 and (best <= 0.0 or took < best):
		GameState.stats[best_key] = took
	# 12/17 도파민: 회차를 돌수록 '지난번보다 빨라졌다'가 보이게 (예전엔 첫 기록만 한 번 보여 줌)
	if best > 0.0 and took > 1.0 and took < best:
		hud.show_banner("이번 산 %s  — 최고 기록! (%s 단축)" % [GameState.fmt_time(took), GameState.fmt_time(best - took)])
	elif took > 1.0:
		hud.show_banner("이번 산에 걸린 시간  %s" % GameState.fmt_time(took), "", true)
	_clear_sparkle()
	altar.activate(from)
	Sfx.suction_on = false
	Sfx.play("altar", 1.0, -2.0)
	add_trauma(0.65)
	fx.spawn_burst(from + Vector3(0, 0.4, 0), Color(1.0, 0.82, 0.3), 70, 7.0)
	_slowmo(1.4, 0.35)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "cam_target", Vector3(0.0, 1.2, 0.0), 1.2).set_trans(Tween.TRANS_SINE)
	# 위에서 구멍 안을 내려다보게 (낮은 각도면 카메라가 남은 모래벽 속에 들어가 화면이 갈색으로만 보였음)
	tw.tween_property(self, "cam_dist", 16.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "cam_pitch", deg_to_rad(64.0), 1.2)
	await get_tree().create_timer(1.6).timeout
	Sfx.play("jingle_clear", 1.0, -2.0)
	await get_tree().create_timer(1.4).timeout


## 잠깐 슬로모션 (실제 시간 기준으로 되돌림)
func _slowmo(real_secs: float, scale: float) -> void:
	Engine.time_scale = scale * GameState.base_time_scale
	await get_tree().create_timer(real_secs, true, false, true).timeout
	for k in 4:   # 0.4초에 걸쳐 원래 속도로 (실제 시간 기준)
		Engine.time_scale = lerpf(scale, 1.0, float(k + 1) / 4.0) * GameState.base_time_scale
		await get_tree().create_timer(0.1, true, false, true).timeout
	Engine.time_scale = GameState.base_time_scale


func _on_pyramid_destroyed() -> void:
	if not await _back_from_dessert():
		return
	_set_blocked(true)
	await _altar_awaken(Vector3(0.0, 0.5, 0.0))
	GameState.add_stat("needles", 1)
	GameState.game_cleared = true
	GameState.set_stat("cleared", 1)
	var eid := "ending" if GameState.loop <= 1 else "ending_" + GameState.loop_rule()
	GameState.seen_comics.erase(eid)
	# 무너진 피라미드를 바로 저장 — 엔딩을 보다가 끄면 피라미드가 다시 서 있어 또 무너뜨려야 했음 (자동 작업 73)
	GameState.stats["q_end_pending"] = 1
	GameState.resting = true
	GameState.save_game()
	field.save_state()
	if not _try_comic(eid):
		_show_victory()


func _show_victory() -> void:
	Sfx.play("jingle_end", 1.0, 0.0)
	_set_blocked(true)
	# 사막이 사실 디저트였다! — 하늘에서 디저트가 쏟아짐
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "cam_target", Vector3(0.0, 1.0, 0.0), 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "cam_dist", 48.0, 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "cam_pitch", deg_to_rad(34.0), 1.5)
	dessert_world.rain(70)
	hud.show_banner("…어라? 하늘에서 디저트가?!")
	await get_tree().create_timer(4.5).timeout
	# 12/21 도파민: 회차마다 '이번엔 얼마나 빨랐나'가 보이게
	var took := GameState.stat("playtime") - GameState.stat("loop_start")
	var best := GameState.stat("loop_best")
	var tline := "걸린 시간: %s" % GameState.fmt_time(took)
	if best > 0.0 and took < best:
		tline += "  — 최고 기록! (%s 단축)" % GameState.fmt_time(best - took)
	elif best > 0.0:
		tline += "  (최고 %s)" % GameState.fmt_time(best)
	if took > 1.0 and (best <= 0.0 or took < best):
		GameState.stats["loop_best"] = took
	hud.show_popup("클리어!",
		("피라미드를 무너뜨리고 바늘을 완성했다!" if GameState.loop <= 1 else "피라미드를 또 하나 무너뜨렸다!") + "\n%s\n지금까지 모은 모래: %s" % [tline, GameState.fmt(GameState.stat("sand"))] + ("\n\n이야기는 여기까지예요.\n더 놀고 싶다면 무한 모드로!" if GameState.loop <= 1 else ""),
		[["무한 모드로 계속 ▶", func():
			GameState.stats.erase("q_end_pending")
			_photo_then(_enter_rest.bind(GameState.loop <= 1))]])


## 엔딩 뒤: 디저트가 쏟아진 사막 그대로 계속 (12/23 사용자). 산은 준비되면 '다음 모래산 부르기'로
func _enter_rest(first := false) -> void:
	GameState.resting = true
	GameState.save_game()
	field.save_state()
	_set_blocked(false)
	_end_intro()
	if first:
		_spawn_cats()
		hud.show_banner("무한 모드 시작!  끝은 없어요")
		hud.show_banner("새 대원 %s 합류!  이제 다섯이 함께해요" % GameState.CAT_NAMES[4])
	hud.refresh()


func _new_game_plus() -> void:
	if input_blocked:      # 엔딩·사진 창이 떠 있을 땐 안 됨 (한 바퀴를 통째로 건너뛰던 길 막음 — 78)
		return
	hud.close_window()
	GameState.resting = false
	GameState.stage = 1
	GameState.loop += 1
	GameState.stats["loop_start"] = GameState.stat("playtime")
	GameState.set_stat("loop", GameState.loop)
	GameState.save_game()
	SandField3D.clear_save()
	_set_blocked(false)
	start_stage()
	var my_loop := GameState.loop
	await get_tree().create_timer(3.5).timeout   # '스테이지 1' 배너·업적 알림과 한꺼번에 겹치지 않게
	# 그 사이 다른 창을 열었으면 닫을 때까지 기다림 — '처음부터 다시?' 창을 덮어쓰면 조작이 영영 막혔음 (자동 작업 69)
	while input_blocked or hud.popup_open() or hud.window.visible or dessert.visible or hud.tree_open() or menu.is_open() or gallery.visible:
		await get_tree().create_timer(0.5).timeout
	if GameState.loop != my_loop:
		return
	var r: Array = GameState.LOOP_RULES[GameState.loop_rule()]
	# 12/18 도파민: 작은 카드 대신 그림 한 장으로 '이번 회차는 이게 다르다'를 크게 보여 줌
	hud.show_picture_popup("이번 바람: %s" % r[0], "res://assets/comics/loop_%s.png" % GameState.loop_rule(), r[1], "좋아!", func(): pass)


func _on_menu_button() -> void:
	if not _title and not input_blocked:
		menu.open_pause()


func _on_reset_requested() -> void:
	if input_blocked:
		return
	_set_blocked(true)
	hud.show_popup("처음부터 다시?", "모든 진행도와 업그레이드가 사라져요.\n(본 이야기는 갤러리에 남아요)",
		[["초기화", _do_reset], ["취소", _cancel_reset]])


func _do_reset() -> void:
	SandField3D.clear_save()
	GameState.reset_all()
	GameState.save_now()      # 바로 새로고침해도 초기화된 채로 (자동 작업 68)
	_events_announced = {}
	_miu_said = {}
	_tool_before_storm = ""
	_suck_lock = false
	hud.suck_lock = false
	set_tool("shovel")
	_set_blocked(false)
	start_stage()


func _cancel_reset() -> void:
	_set_blocked(false)


# ── 흡입 이벤트 ─────────────────────────────────────────────
func _on_absorbed(amount: float, at: Vector3) -> void:
	# 흡입한 모래는 모래 통으로. 통이 꽉 차서 못 담은 만큼은 다시 뱉어냄
	var took: float = economy.collect(amount)
	GameState.add_stat("sand", took)
	hud.bin_view.add_grains(int(ceil(took)))
	if took < amount:
		fx.spawn_debris(at + Vector3(0, 0.3, 0), SandField3D.SAND_LIGHT, 4)
	if took <= 0.0:
		return
	# 숫자는 내가 판 곳에만. 고양이가 캘 때도 떠서 얼굴을 가렸고, 멀리서는 점처럼 작아 못 읽었음 (12/23)
	if Vector2(at.x - _my_hit.x, at.z - _my_hit.z).length() > 0.6:
		return
	_text_acc += took
	if _text_cd <= 0.0:
		_text_cd = 0.35   # 숫자가 겹치지 않게 모아서 표시
		fx.float_text(at, "+" + GameState.fmt(_text_acc), clampf(cam_dist / 9.0, 0.8, 4.0))
		_text_acc = 0.0


func _on_sold(amount: float, _kind: String) -> void:
	_rate_window.append([_clock, amount])
	if not _miu_said.has("sold") and GameState.stage == 1 and GameState.loop <= 1 and GameState.total_sales < 200.0:      # 새로고침할 때마다 처음인 척하지 않게
		miu_say("sold", "모래가 돈이 됐다냥!", true)
	if _cash_cd <= 0.0 and _kind != "machine":     # 기계는 동전 소리를 따로 냄
		_cash_cd = 0.12
		Sfx.play("cash", randf_range(0.97, 1.05), -5.0)


func _on_sucked_from(points: PackedVector3Array) -> void:
	# 알갱이는 가장 가까운 흡입구(청소기 or 고양이)로 빨려감
	for p in points:
		var who := 0
		var best := INF
		if _holding:
			best = Vector2(p.x - vacuum.global_position.x, p.z - vacuum.global_position.z).length() - 0.5
		for k in partners.size():
			var c: Node3D = partners[k]
			var d := Vector2(p.x - c.global_position.x, p.z - c.global_position.z).length()
			if d < best:
				best = d
				who = k + 1
		fx.spawn_suck(p, who, SandField3D.SAND_LIGHT, 3 if who == 0 else 2)


func _on_block_hit(at: Vector3, broken: bool, color: Color) -> void:
	fx.spawn_debris(at, color, 8 if broken else 1)
	if broken and color == SandField3D.BRICK_COLOR:
		GameState.add_stat("bricks", 1)
	elif broken and field.is_final:
		GameState.add_stat("pyr_blocks", 1)
	if broken:
		# 내 청소기가 깬 것만 흔들림·소리 크게 (고양이가 깬 건 작게)
		var mine := _holding and Vector2(at.x - vacuum.global_position.x, at.z - vacuum.global_position.z).length() < GameState.suction_radius() + 1.0
		if _brick_sfx_cd <= 0.0:
			_brick_sfx_cd = 0.06
			Sfx.play("brick", randf_range(0.9, 1.1), -3.0 if mine else -12.0)
		if mine:
			add_trauma(0.12)


## 청소기·삽이 벽돌·돌에 닿음: 안 깨지고 '팅' — 왜 안 파지는지 바로 알게 (12/23)
var _bounce_cd := 0.0
func _on_block_bounced(at: Vector3) -> void:
	if not _holding or tool == "drill" or _clock < _bounce_cd \
			or Vector2(at.x - vacuum.global_position.x, at.z - vacuum.global_position.z).length() > GameState.suction_radius() + 1.0:
		return
	_bounce_cd = _clock + 0.35
	fx.spawn_debris(at + Vector3(0, 0.15, 0), Color(1.0, 0.85, 0.5), 3)
	Sfx.play("brick", randf_range(1.7, 1.9), -13.0)
	_brick_nag += 1
	if _brick_nag % 60 == 6:
		var ci := field.index_at(at)
		var what := "피라미드 돌은" if ci >= 0 and field.top_type(ci) == SandField3D.STONE else "벽돌은"
		if GameState.drill_unlocked:
			miu_say("", what + " 청소기로 안 된다냥! 드릴(C)로 깨라냥!", true)
		else:
			miu_say("", what + " 너무 딱딱하다냥. 레일라 상점에서 드릴을 사 오자냥!", true)


func _on_built(pad: int) -> void:
	var t: String = GameState.pads[pad]["type"]
	if t == "priest":
		hud.refresh()
		_try_comic("nefer_meet")     # 네페르 첫 만남 만화
	elif t == "lion":
		hud.refresh()
		_try_comic("dessert_unlock")    # 세크메트 첫 등장 만화
	workshop.flash_pad(pad)
	fx.spawn_burst(workshop.pad_position(pad) + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.45), 40, 5.0)
	add_trauma(0.25)


## 제단이 깨어나도 되는지: 이 산의 부탁을 다 들어줬을 때. 모래가 다 떨어지면 남은 부탁을 못 끝낼 수 있어 그냥 깨움 (12/22)
func _gate_now() -> bool:
	return field.mini_pile or GameState.debug or _current_quest().is_empty() or field.progress() >= 0.97


# ── 다음 목표 / 마일스톤 / 제단 예고 ──────────────────────────
func _update_goal_and_hint(delta: float) -> void:
	_goal_cd -= delta
	_hint_cd -= delta
	if _goal_cd <= 0.0:
		_goal_cd = 0.25
		vacuum.hose_clear = field.max_surface()     # 호스가 산을 넘어가게 (0.25초마다)
		field.gate_open = _gate_now()
		field.check_needle()
		_check_shovel_unlock()
		hud.set_goal(_goal_text())
		_update_guide()
	# 마지막 산에서도 10%마다 새 이야깃거리 (12/23: 14분 동안 하나도 안 생겼음)
	if field.is_final and not input_blocked and int(field.progress() * 10.0) > _milestone:
		_milestone = int(field.progress() * 10.0)
		GameState.add_topics()
	# 10%마다 마일스톤: 배너 + 소리 + 작은 보너스
	if not field.is_final and not input_blocked:
		var m := int(field.progress() * 10.0)
		if m > _milestone and m < 10:
			_milestone = m
			GameState.add_topics()
			# 12/22: 10%마다 포대 6개 값을 주던 돈은 뺌 (산마다 54포대 = 1장 판매의 3분의 1이 공짜였음). 연출만
			hud.show_banner("모래산 %d%% 치움!" % (m * 10), "", true)
			if m == 5:
				miu_say("half%d" % GameState.stage, "벌써 반이나 치웠다냥! " + ("바늘 냄새가 난다냥…" if GameState.loop <= 1 else "우리 이제 선수다냥!"), true)
			Sfx.play("chime", 1.0 + m * 0.05, -4.0)
	# 바늘이 가까워지면 모래 틈으로 금빛이 새어 나옴
	if _hint_cd <= 0.0 and not field.is_final and field.needle_col >= 0 and not field.needle_done:
		_hint_cd = 0.35
		var left := field.top[field.needle_col]
		if left <= 10:
			miu_say("near%d" % GameState.stage, "반짝반짝! 제단 쪽에서 금빛이 새어 나온다냥!", true)
			var strength := 1.0 - float(left) / 10.0
			var p := field.col_pos(field.needle_col)
			p.y = field.surface_height(p)
			fx.spawn_burst(p + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)), Color(1.0, 0.85, 0.35), 1 + int(strength * 4.0), 2.0 + strength * 2.0)
			altar.hint(strength)


var _altar_marker: Label3D = null

## 제단 위치 표시: 산 한가운데 꼭대기 위에 "▼ 제단 n층 아래" (어디를 파야 할지 월드에서 바로)
func _update_altar_marker(on: bool) -> void:
	if _altar_marker == null:
		_altar_marker = Label3D.new()
		_altar_marker.font = preload("res://assets/fonts/Galmuri11-Bold-subset.ttf")
		_altar_marker.font_size = 30
		_altar_marker.outline_size = 10
		_altar_marker.pixel_size = 0.0012
		_altar_marker.fixed_size = true
		_altar_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_altar_marker.no_depth_test = true
		_altar_marker.modulate = Color(1.0, 0.98, 0.92)      # 노란 글씨가 노란 모래에 묻혔음 → 흰색 (12/26)
		_altar_marker.outline_modulate = Color(0.25, 0.1, 0.02, 0.95)
		add_child(_altar_marker)
	var show: bool = on and not field.is_final and field.needle_col >= 0 and not field.needle_done and not dessert.visible
	_altar_marker.visible = show
	if not show:
		hud.set_edge_hint(Vector2.ZERO, "")
		return
	var p := field.to_global(field.col_pos(field.needle_col))
	var left := int(field.top[field.needle_col])
	# 12/22 사용자: 화살표가 좀 더 위에 — 멀리서 볼수록 높이 띄워 모래·고양이·말풍선과 안 겹치게.
	# 가까이 보다가 화면 위로 나가면 보이는 높이까지만 내림
	var vh := get_viewport().get_visible_rect().size.y
	var bob := 0.12 * sin(_clock * 3.0)
	for lift: float in [1.6 + cam_dist * 0.15, 1.6 + cam_dist * 0.07, 1.6]:
		_altar_marker.position = p + Vector3(0, lift + bob, 0)
		if not camera.is_position_behind(_altar_marker.global_position) and camera.unproject_position(_altar_marker.global_position).y > vh * 0.12:
			break
	# 첫 산에서는 무슨 숫자인지 말로 (그다음부터는 짧게). 알림 리본이 떠 있는 동안은 겹치지 않게 숨김 (자동 작업 41)
	_altar_marker.text = (("▼ 제단까지 %d층" if GameState.stage == 1 and GameState.loop <= 1 else "▼ %d층") % left) if left > 0 else "▼ 제단!"
	# 화면 밖이면 가장자리에 방향 표시
	var vs := get_viewport().get_visible_rect().size
	var behind := camera.is_position_behind(_altar_marker.global_position)
	var sp := camera.unproject_position(_altar_marker.global_position) * (Vector2(1280, 720) / vs)
	if behind:
		sp = Vector2(1280.0 - sp.x, -100.0)
	var inside := not behind and Rect2(Vector2(0, 20), Vector2(1280, 680)).has_point(sp)
	# 위쪽 알림·창이 덮은 자리면 숨김 (41번에서 숨기게 했지만 아래 줄이 다시 켜서 비쳐 보였음 — 자동 작업 90, 92, 233)
	_altar_marker.visible = inside and not hud.machine.covering() and not hud.notice_over(sp) and not hud.window.visible and not hud.tree_open() and not hud.popup_open()      # 화면 안이면 월드 글자, 밖이면 가장자리 화살표 — 둘이 동시에 뜨지 않게
	if inside:
		hud.set_edge_hint(Vector2.ZERO, "")
	else:
		var c := Vector2(640, 380)
		var d := (sp - c)
		var t := minf(absf(560.0 / maxf(absf(d.x), 0.01)), absf(290.0 / maxf(absf(d.y), 0.01)))
		var ep := c + d * minf(t, 1.0)
		var arrow := "▲" if absf(d.y) * 1.9 > absf(d.x) and d.y < 0 else ("▼" if absf(d.y) * 1.9 > absf(d.x) else ("◀" if d.x < 0 else "▶"))
		hud.set_edge_hint(ep, "%s 제단 보기" % arrow)

var _idle_t := 0.0        # 마지막으로 빨아들인 뒤 지난 시간 (막힌 사람에게만 화살표)
var _step_t := 0.0
var _last_step := -1

# ── 할 일 카드: 처음 몇 단계는 하나씩 알려 주고, 그다음엔 제단까지 남은 층 ──
const GUIDE_STEPS := 4     # 연구 책상은 2장 부탁으로 옮김 (12/14)

# ── 새 기능 안내 카드: 기능이 열리는 순간 한 번만 (점진적 공개) ──
func _feature_tips() -> Array:
	var G := GameState
	return [
		["orders", G.orders.size() > 0 and ((G.total_sales > 0.0 and G.total_upgrade_levels() >= 1) or G.total_sales >= 500.0),
			"주문 게시판", "모아서 납품하면 더 비싸게 사 줘요.", "merchant", "주문 보러 가기"],
		["research", false,     # 12/23: 바로 위 할 일 카드(스킬 하나 배우기)와 같은 말이 동시에 떠서 뺌
			"스킬트리가 열렸어요", "포인트로 능력을 하나 배워 보세요.", "skill", "스킬트리 열기"],
		["help", G.has_building("research") and G.skills.size() > 0,
			"막히면 언제든", "F1 또는 ESC 메뉴의 '도움말'.", "help", "도움말 보기"],
		["bricks", G.drill_unlocked,     # 예전엔 stage>=3이면 '이미 써 봄'으로 처리돼 한 번도 안 떴음 (12/18)
			"벽돌 층", "벽돌은 드릴(C)로만 깨져요.", "workbench", "업그레이드 보기"],
		["kiln", false,     # 12/23: 바로 위 할 일 카드(용광로 짓기 부탁)와 같은 말이라 뺌
			"용광로를 지을 수 있어요", "포대로 히로인 선물을 구워요.", "build", "건설 열기"],
		["craft", false,
			"공방을 지을 수 있어요", "유리로 공예품을 만들어요. (팔거나 선물)", "build", "건설 열기"],
		["spacelock", G.has_building("research") and G.stat("playtime") > 240.0,
			"손 떼고 계속하기", "Space = 마우스를 떼도 계속 파고 빨아요 (다시 누르면 끔)", "none", "알겠어요"],
		["quicksell", G.total_sales > 0.0 and G.has_building("research") and G.sacks >= 5,
			"바로 팔기", "위쪽 포대 숫자를 누르면 바로 팔려요.", "none", "알겠어요"],
		["catbond", (G.stage >= 2 or G.loop > 1) and G.stat("pets") < 3.0,
			"고양이와 친해지기", "고양이를 누르면 ♥가 올라요. 산을 치울 때마다 다시!", "none", "알겠어요"],
		["autosell", G.auto_sell_unlocked(),
			"자동 판매 계약", "켜 두면 레일라가 포대를 알아서 팔아 줘요.", "merchant", "상점 열기"],
	]


var _tip_t := 20.0     # 시작하고 20초 뒤부터, 한 장 보이면 45초 쉬고 (연달아 뜨지 않게)

func _tip_already_used(id: String) -> bool:
	var G := GameState
	match id:
		"orders": return int(G.stats.get("orders", 0)) > 0
		"kiln": return G.kiln_count() > 0
		"craft": return G.building_count("craft") > 0
		"autosell": return G.auto_sell
		"spacelock": return _suck_lock
		"haggle": return G.stat("haggles") > 0.0
		"research": return G.stage >= 3 or G.skills.size() > 0   # 12/18: 1장 부탁으로 이미 스킬을 배웠는데 2장에서 "스킬트리가 열렸어요"가 뜸
		"bricks": return G.stat("bricks") >= 60.0
	return false

func _check_feature_tips(delta: float) -> void:
	_tip_t -= delta
	if _tip_t > 0.0:
		return
	_tip_t = 1.0
	if hud.popup_open() or hud.window.visible or hud.tree_open() or hud.dessert_open or hud.guide_tutorial or _title \
			or (hud.tip_card != null and is_instance_valid(hud.tip_card)):
		return
	for t in _feature_tips():
		if bool(t[1]) and not GameState.tips_seen.has(t[0]):
			if _tip_already_used(String(t[0])):
				GameState.tips_seen.append(t[0])     # 이미 써 본 기능은 안내 안 함
				continue
			GameState.tips_seen.append(t[0])
			GameState.save_game()
			_tip_t = 70.0   # 안내 카드끼리 간격 (연달아 뜨면 잔소리)
			var target: String = t[4]
			hud.show_tip_card(String(t[2]), String(t[3]), String(t[5]), target)
			return


var _dsc := 999      # 드러난 피라미드 돌 수 (1초마다)
var _dsc_cd := 0

func _update_guide() -> void:
	_check_feature_tips(0.25)
	var G := GameState
	hud.dock_allowed = G.total_sales > 0.0 or G.stage >= 2
	var tut_on := bool(G.settings.get("tutorial", true)) and G.stage < 2 and G.loop <= 1
	# 통이 가득 차면 무엇보다 먼저 알려 줌
	# (단, 통 비우기를 이미 배운 튜토리얼 3~5단계에선 단계 안내를 덮지 않음 — 모래 통 안에 "가득 참!"이 따로 보임)
	var learning := tut_on and G.run_stat("sacks") >= 1.0 and G.total_upgrade_levels() < 1
	# 익숙해진 뒤(포대 5개 이상)엔 할 일 카드를 덮지 않음 — 통 안의 '가득! 누르기'로 충분 (부탁이 자꾸 가려졌음, 12/15)
	if economy.is_full() and not economy.pouring and not learning and G.run_stat("sacks") < 5.0 and not G.resting:
		_update_altar_marker(not tut_on or G.total_upgrade_levels() >= 1)
		if G.run_stat("sacks") < 10.0:     # 화살표는 처음 몇 번만 (익숙해지면 잔소리)
			hud.set_pointer_target("bin")
		else:
			hud.set_pointer(Vector2.ZERO, "")
		hud.set_guide("미우: 할 일", "모래 통이 가득! 눌러서 기계에 부으세요.", -1.0, "bin", G.run_stat("sacks") < 3.0 or (tut_on and G.total_upgrade_levels() < 1), "sack")
		return
	var step := 0
	var text := ""
	var prog := -1.0
	var target := ""
	if not tut_on:
		pass
	elif G.run_stat("sand") < 300.0:
		step = 1
		text = "누른 채로 모래산을 삽으로 파기!"
		prog = G.run_stat("sand") / 300.0
	elif G.run_stat("sacks") < 1.0 and G.total_sales <= 0.0:
		step = 2
		text = "모래 통을 눌러 기계에 붓기"
		prog = G.sack_fill / maxf(1.0, G.sack_size())
		target = "bin"
	elif G.total_sales <= 0.0:
		step = 3
		text = "상점에서 포대 팔기"
		target = "merchant"
	elif G.total_upgrade_levels() < 1:
		step = 4
		var cost4 := G.upgrade_cost("shovel")
		prog = G.money / maxf(1.0, cost4)
		# 돈이 모자란데 '사기'라고만 하고 못 누르는 단추를 화살표로 가리켰음 (통이 가득해도) → 지금 할 일 하나씩 (자동 작업 168)
		if G.can_buy("shovel") or G.can_buy("bin") or G.can_buy("pour"):
			text = "오른쪽에서 업그레이드 하나 사기"
			target = "dock:shovel" if G.can_buy("shovel") else ("dock:bin" if G.can_buy("bin") else "dock:pour")
		elif economy.is_full():
			text = "통이 가득! 눌러서 기계에 붓기"
			target = "bin"
		elif G.sacks > 0 and G.sacks * G.sack_value() >= cost4 - G.money:
			text = "상점에서 포대 팔기"
			target = "merchant"
		else:
			text = "모래 팔아 돈 모으기  (%s / %s)" % [G.fmt(G.money), G.fmt(cost4)]
	elif false:      # (예전 5단계 '연구 책상' — 2장 미우의 부탁으로)
		step = 5
		var cost := G.build_cost("research")
		var have := 0.0
		var need := 0.0
		for m in cost:
			need += float(cost[m])
			have += minf(float(cost[m]), G.material_have(m))
		text = "건설에서 '연구 책상' 짓기"
		prog = have / maxf(1.0, need)
		target = "build"
	if step != _last_step:
		if step == 0 and _last_step > 0:
			_tip_t = maxf(_tip_t, 15.0)    # 튜토리얼 끝난 순간엔 다른 알림이 많으니 안내 카드는 조금 뒤에
		_last_step = step
		_step_t = 0.0
	_step_t += 0.25
	if step > 0:
		_update_altar_marker(false)
		hud.set_guide("할 일 %d / %d" % [step, GUIDE_STEPS], text, prog, target, true, ["mouse", "sack", "merchant", "arrow_up", "build"][step - 1])
		# 막힌 사람에게만 화살표 (글보다 그림: 몇 초 동안 못 하고 있으면 누를 곳을 가리킴)
		if ((step == 1 and _idle_t > 3.0) or (step == 4 and target == "" and _idle_t > 6.0 and not hud.machine.covering())) and _miu_cd <= 2.2:      # 미우 말풍선(3.5초)이 떠 있는 동안은 산 가운데에서 겹치지 않게 (자동 작업 236)
			var p := field.to_global(field.col_pos((36 + 14) * 72 + 36))   # 카메라 쪽 산비탈 (N = 72)
			if not camera.is_position_behind(p):
				# 3D 화면 좌표 → HUD(1280×720) 좌표, 화면 안으로
				var vs := get_viewport().get_visible_rect().size
				var sp := camera.unproject_position(p) * (Vector2(1280, 720) / vs)
				sp = sp.clamp(Vector2(200, 200), Vector2(1080, 560))
				# 할 일 카드(왼쪽 위) 글자 위에 겹쳐 "...삽으로여기를 누른 채로..."처럼 보이던 것 (12/18)
				if sp.x < 680.0 and sp.y < 290.0:
					sp.y = 290.0
				hud.set_pointer(sp, "여기를 누른 채로 문지르기!")
			else:
				hud.set_pointer(Vector2.ZERO, "")
		elif step >= 2 and (_step_t > 5.0 or hud.window.visible):
			hud.set_pointer_target(target)
		else:
			hud.set_pointer(Vector2.ZERO, "")
		return
	hud.set_pointer(Vector2.ZERO, "")
	if G.resting:
		_update_altar_marker(false)
		hud.set_guide("무한 모드", "디저트 모드도 꾸미기도 마음껏!\n준비되면 다음 모래산으로", -1.0, "", false, "heart")
		return
	# 튜토리얼 끝: 미우의 부탁(그 장의 새 기능 익히기) → 다 하면 큰 목표
	_update_altar_marker(true)
	var q := _current_quest()
	G.quest_sacks = 0
	if not q.is_empty() and String(q["id"]) == "s3_order":
		G.quest_sacks = G.cheapest_order()
	elif not q.is_empty() and String(q["id"]) == "s1_gift" and G.has_building("kiln"):
		G.quest_sacks = 3
	hud.guide_skill = "ult_storm" if String(q.get("kind", "")) == "ult" else ""
	if not q.is_empty():
		var qs: Array = _quests_for(G.stage)
		var qp := _quest_progress(q)
		# 필살기 배우기 부탁인데 포인트를 다른 스킬에 다 써 버렸으면 다음 포인트(판매 7만)까지 막힘 → 미우가 필살기 값만큼 줌 (12/16 봇)
		if String(q["kind"]) == "ult" and qp < 1.0 and G.stat("q_ult_gift") == 0.0:
			var need := int(G.SKILLS["ult_storm"]["cost"]) - G.skill_points
			if need > 0:
				G.set_stat("q_ult_gift", 1)
				G.give_skill_points(need)
				miu_say("ult_gift", "포인트가 모자라냥? 미우가 몰래 모아 둔 걸 주겠다냥! 필살기를 배워 보라냥.", true)
		elif String(q["kind"]) == "ult" and qp < 1.0 and G.skill_points < int(G.SKILLS["ult_storm"]["cost"]) and not G.has_skill("ult_storm"):
			# 받은 포인트까지 다른 스킬에 써 버리면 산을 97% 치울 때까지 막혔음 → 이번엔 필살기를 직접 가르쳐 줌 (12/23 봇)
			G.skill_points = int(G.SKILLS["ult_storm"]["cost"])
			G.buy_skill("ult_storm")
			miu_say("ult_teach", "또 다 썼냥?! 할 수 없다냥, 미우가 직접 가르쳐 주겠다냥! '모래 폭풍'이다냥!", true)
		if qp >= 1.0:
			_complete_quest(q)
			return
		var qtext := String(q["text"])
		# 설계도가 없으면 먼저 상점으로 (12/23). 돈이 모자라면 막대가 모은 만큼 참
		var qtarget := String(q.get("target", ""))
		var gid := _quest_goods(q)
		if gid != "":
			var gi := G.goods_item(gid)
			qtext = "상점에서 '%s' 사기" % String(gi["name"])
			qtarget = "merchant"
			qp = 0.95 * minf(1.0, G.money / float(gi["cost"]))
		elif String(q["kind"]) == "build" or (String(q["id"]) == "s1_gift" and not G.has_building("kiln")):      # 포대가 몇 개 필요한지 (창을 열어 봐야만 알 수 있었음 — 자동 작업 40)
			if String(q["id"]) == "s1_gift":      # 용광로만 '짓고 선물 1개 굽기'라 몇 개 필요한지 안 나왔음 (자동 작업 171)
				qtext = "건설에서 '용광로' 짓기"
			var nb := int(G.build_cost("kiln" if String(q["id"]) == "s1_gift" else String(q["key"])).get("bundle", 0))
			if nb > 0 and G.sacks < nb:
				qtext += "\n포대 %d개 필요  (%s)" % [nb, "통을 부으면 담겨요" if G.sacks == 0 and G.stat("builds") < 1.0 else "지금 %d개" % G.sacks]      # 포대를 처음 쓸 때는 어디서 나는지부터 (자동 작업 171)
				qp = 0.95 * float(G.sacks) / float(nb)
		elif String(q["id"]) == "s1_gift" and G.has_building("kiln"):      # 용광로를 지은 뒤에도 '건설 열기'를 가리켰음 (자동 작업 130)
			qtarget = "kiln"
			var kp: Dictionary = G.pads[G.first_pad("kiln")]
			if not (kp["craft"] as Array).is_empty():
				qtext = "선물이 구워지는 중이에요"
				qp = 0.95 * float(kp["ct"])
			else:
				qtext = "용광로에서 선물 1개 굽기"
				if G.sacks < G.quest_sacks:
					qtext += "\n포대 %d개 필요  (지금 %d개)" % [G.quest_sacks, G.sacks]
					qp = 0.95 * float(G.sacks) / float(G.quest_sacks)
		elif String(q["kind"]) == "stat" and int(q["n"]) > 1 and qp > 0.0:      # 몇 개 했는지 (막대만으론 모름 — 자동 작업 50)
			qtext += "  (%d / %d)" % [int(roundf(qp * float(q["n"]))), int(q["n"])]
		elif String(q["id"]) == "s3_drill" and qp <= 0.0:      # 벽돌은 모래 밑에 묻혀 있어 처음엔 안 보임 (자동 작업 51)
			qtext += "\n가운데 모래를 파 내려가면 벽돌이 나와요"
		if String(q["kind"]) == "progress":
			qtext += "  (지금 %d%%)" % int(field.progress() * 100.0)   # 막대만으론 얼마 남았는지 감이 안 옴
		if String(q.get("key", "")) == "ults" and G.equipped_ult != "" and G.ult_active == "":      # 게이지가 덜 찼는데 '써 보기'라고만 해서 1분 반을 헤맴 (자동 작업 130)
			qtext += "\n지금 R키를 누르세요!" if G.ult_gauge >= 1.0 else "\n모래를 파면 게이지가 차요  (%d%%)" % int(G.ult_gauge * 100.0)
			qp = minf(0.97, qp + 0.95 * G.ult_gauge / float(q["n"]))
		if String(q["key"] if q.has("key") else "") == "orders":
			# 12/22 봇: 나오는 대로 팔면 포대가 안 모여 이 부탁에 11분 묶임 → 몇 개 모아야 하는지 보여 줌
			var need_s := G.cheapest_order()
			if need_s > 0:
				qtext = "포대를 %d개 모아 레일라 주문 납품  (%d / %d)" % [need_s, mini(G.sacks, need_s), need_s]
				qp = 0.95 * minf(1.0, float(G.sacks) / float(need_s))
		hud.set_guide("%s  ·  미우의 부탁 %d / %d" % [_stage_title(), qs.find(q) + 1, qs.size()], qtext, qp, qtarget, false, String(q["icon"]))
		return
	if field.is_final and field.pyr_cover_left() > 0 and field.progress() < 0.05:   # 12/18: 가장자리 돌 몇 개만 깨져도 "무너뜨리기 0%"로 바뀌어 피라미드가 안 보이는데 무너뜨리라고 함
		# 피라미드가 모래에 묻혀 있는 동안은 0%에 멈춰 보여서 막힌 줄 앎 → 덮은 모래부터 안내 (12/16 봇 플레이)
		var cov := field.pyr_cover_left()
		hud.set_guide(_stage_title(), "피라미드 꼭대기까지 모래 %d층 걷어 내기" % cov, clampf(1.0 - float(cov) / float(field.pyr_cover_full()), 0.0, 1.0), "", false, "needle")
	elif field.is_final:
		# 12/21 봇 플레이: 80%를 넘기면 남은 돌 대부분이 흘러내린 모래 밑에 묻혀 평평한 모래밭만 보임 → 할 일을 알려 줌
		var hint := ""
		if field.progress() > 0.5:
			_dsc_cd -= 1
			if _dsc_cd <= 0:     # 밭 전체를 훑으니 안내 갱신 4번에 한 번(1초)만
				_dsc_cd = 4
				_dsc = field.diggable_stone_count()
		if field.progress() > 0.5 and field.pyr_left > 0 and _dsc < 40:
			hint = "\n남은 돌은 모래 밑에 — 모래를 걷어 내요"
		hud.set_guide(_stage_title(), "피라미드 무너뜨리기  %d%%" % int(field.progress() * 100.0) + hint, field.progress(), "", false, "build")
	elif field.needle_col >= 0 and not field.needle_done:
		# 가운데를 벽돌이 막고 있는데 카드에는 '파서'뿐이라, 청소기로 문지르며 17분 걸린 판이 있었음 (봇) → 드릴이 아닌 도구를 들고 있으면 한 줄 (자동 작업 207)
		_brick_hint = GameState.drill_unlocked and tool != "drill" and field.brick_near(field.needle_col, 3) > (0.15 if _brick_hint else 0.35)
		hud.set_guide(_stage_title(), "가운데를 파서 제단까지!" + ("\n벽돌은 드릴(C)로 깨요" if _brick_hint else _next_teaser()), 1.0 - float(field.top[field.needle_col]) / maxf(1.0, float(field.depth_max)), "", false, "needle")   # 오른쪽 위 '제단까지 n층' 막대와 같은 값
	else:
		hud.set_guide(_stage_title(), "제단에 바늘을 올렸어요!", 1.0, "", false)


## ── 미우의 부탁: 장(산)마다 새 기능을 하나씩 손에 익히게 하는 짧은 목표 사슬 ──
## (12/14 "돈이 넘쳐 기능이 두두두 열려 뭐가 뭔지 모름 → 재미있는 유도선이 필요")
## kind: level(업그레이드 레벨) / progress(산 치운 비율) / cap(아무 업그레이드나 한계까지) / stat(통계) / build / skill / ult
const QUESTS := {
	1: [
		{"id": "s1_shovel_lv", "text": "업그레이드 2번 하기", "icon": "arrow_up", "kind": "upg_sum", "n": 2},
		{"id": "s1_research", "text": "건설에서 '연구 책상' 짓기", "icon": "build", "kind": "build", "key": "research", "target": "build"},
		{"id": "s1_skill", "text": "스킬 하나 배우기 (K)", "icon": "skill", "kind": "skill", "target": "skill"},
		# 12/23 사용자: 청소기는 2장이 아니라 1장 중간에
		{"id": "s1_vacuum", "text": "레일라 상점에서 '청소기' 사기", "icon": "tool_vacuum", "kind": "goods", "key": "vacuum", "target": "merchant"},
		{"id": "s1_priest", "text": "건설에서 '제사장의 집' 짓기", "icon": "build", "kind": "build", "key": "priest", "target": "build"},
		{"id": "s1_talk", "text": "디저트(Q)에서 네페르와 대화하기", "icon": "heart", "kind": "stat", "key": "talks", "n": 1, "target": "dessert"},
		{"id": "s1_gift", "text": "용광로를 짓고 선물 1개 굽기", "icon": "dessert", "kind": "stat", "key": "crafts", "n": 1, "target": "build"},
		# 12/15 자동 시험: 45%는 1장 후반이 25~30분 늘어져 제단(34%)보다 바깥을 억지로 밀게 됨 → 28% (자동 작업 242)
		{"id": "s1_clear", "text": "모래산을 28% 치우기", "icon": "sand", "kind": "progress", "n": 0.28},
		{"id": "s1_cap", "text": "업그레이드 하나를 Lv3까지", "icon": "arrow_up", "kind": "any_lv", "n": 3},
	],
	2: [
		{"id": "s2_partner", "text": "'파트너 훈련' 하나 사기", "icon": "cat", "kind": "level", "key": "partner", "n": 1, "target": "dock:partner"},
		{"id": "s2_lion", "text": "건설에서 '사자 제단' 짓기", "icon": "build", "kind": "build", "key": "lion", "target": "build"},
		{"id": "s2_ult", "text": "스킬트리에서 필살기 배우기", "icon": "ult", "kind": "ult", "target": "skill"},
		{"id": "s2_use", "text": "필살기(R) 써 보기", "icon": "ult", "kind": "stat", "key": "ults", "n": 1},
		{"id": "s2_clear", "text": "모래산을 55% 치우기", "icon": "sand", "kind": "progress", "n": 0.55},
		{"id": "s2_cap", "text": "흡입구 크기를 Lv4까지 (쌍둥이 노즐)", "icon": "tool_vacuum", "kind": "level", "key": "radius", "n": 4, "target": "dock:radius"},   # 12/22 상승률 ↑ → 시뮬 2장 끝 Lv4
	],
	3: [
		{"id": "s3_buy", "text": "레일라 상점에서 '드릴' 사기", "icon": "tool_drill", "kind": "goods", "key": "drill", "target": "merchant"},
		{"id": "s3_drill", "text": "가운데 벽돌을 드릴(C)로 40개 부수기", "icon": "tool_drill", "kind": "stat", "key": "bricks", "n": 40},
		{"id": "s3_lodge", "text": "건설에서 '탐험대 숙소' 짓기", "icon": "cat", "kind": "build", "key": "lodge", "target": "build"},
		{"id": "s3_clear", "text": "모래산을 55% 치우기", "icon": "sand", "kind": "progress", "n": 0.55},
		# 12/18: '흡입 속도 Lv7'(4만)은 수입 +175/초 무렵이라 몇 분씩 기다리기만 하는 부탁이었음 → 직접 하는 부탁으로.
		# (보물상자는 안 됨: 부탁을 다 해야 제단이 깨어나는데 상자는 위치·남은 개수가 운이라 막힐 수 있음 — 봇이 실제로 막힘)
		{"id": "s3_order", "text": "레일라 주문 1개 납품하기", "icon": "merchant", "kind": "stat", "key": "orders", "n": 1, "target": "merchant"},
	],
	# 12/18 도파민: 마지막 산은 부탁이 없어 '무너뜨리기 n%'만 길게 이어졌음 → 피라미드 꼭대기가 드러난 뒤 짧은 부탁 3개 ("open")
	4: [
		{"id": "s4_blocks", "text": "피라미드 돌 300개 부수기", "icon": "tool_drill", "kind": "stat", "key": "pyr_blocks", "n": 300, "need": "open"},
		{"id": "s4_ult", "text": "필살기(R) 2번 쓰기", "icon": "ult", "kind": "stat", "key": "ults", "n": 2, "need": "open"},
		{"id": "s4_bricks", "text": "둘레 유적 벽돌 100개 부수기", "icon": "tool_drill", "kind": "stat", "key": "bricks", "n": 100, "need": "open"},
	],
}

## 다음 산에서 열리는 것 미리 보여 주기 (기대감 — 12/15 다른 인크리멘탈 비교)
const NEXT_TEASER := {1: "고양이 파트너 · 필살기 · 세크메트", 2: "드릴 · 벽돌 층", 3: "피라미드"}

func _next_teaser() -> String:
	if GameState.loop > 1 or not NEXT_TEASER.has(GameState.stage):
		return ""
	return "\n다음 산에서: " + String(NEXT_TEASER[GameState.stage])


func _quests_for(st: int) -> Array:
	if GameState.loop > 1:
		return []
	return QUESTS.get(st, [])

func _current_quest() -> Dictionary:
	for q in _quests_for(GameState.stage):
		if GameState.stat("q_" + String(q["id"])) <= 0.0:
			if String(q.get("need", "")) == "open" and field.is_final and field.pyr_cover_left() > 0 and field.progress() < 0.05:
				return {}     # 피라미드가 아직 모래 속이면 '모래 n층 걷어 내기' 안내가 먼저
			# 횟수 부탁은 부탁을 받은 뒤부터 셈 (12/17: 1·2장에서 이미 깬 벽돌 467개 때문에 '벽돌 40개 부수기'가 3장 시작하자마자 끝났음)
			if String(q["kind"]) == "stat" and not GameState.stats.has("q_b_" + String(q["id"])):
				GameState.stats["q_b_" + String(q["id"])] = GameState.stat(String(q["key"]))
			return q
	return {}

var _brick_hint := false

func _quest_progress(q: Dictionary) -> float:
	var G := GameState
	match String(q["kind"]):
		"level": return float(G.level(String(q["key"]))) / float(q["n"])
		"upg_sum": return float(G.total_upgrade_levels()) / float(q["n"])
		"any_lv":
			var best_lv := 0.0
			for k in G.UPGRADES:
				if k != "vacuum" and G.upgrade_visible(k):
					best_lv = maxf(best_lv, float(G.level(k)) / float(q["n"]))
			return best_lv
		"progress": return field.progress() / float(q["n"])
		"cap":
			for k in G.UPGRADES:
				if G.upgrade_visible(k) and G.level(k) >= G.level_cap(k):
					return 1.0
			var best := 0.0
			for k in G.UPGRADES:
				if G.upgrade_visible(k):
					best = maxf(best, float(G.level(k)) / float(G.level_cap(k)))
			return best
		"stat": return (G.stat(String(q["key"])) - G.stat("q_b_" + String(q["id"]))) / float(q["n"])
		"build": return 1.0 if G.has_building(String(q["key"])) else 0.0
		"goods": return 1.0 if G.goods_owned(String(q["key"])) else 0.0
		"skill": return 1.0 if G.skills.size() > 0 else 0.0
		"ult": return 1.0 if G.equipped_ult != "" else 0.0
	return 0.0

## 시험용(디버그만): 앞의 부탁은 다 한 것으로, 이 부탁은 아직인 것으로
func _quest_to(id: String) -> void:
	var G := GameState
	var past := true
	G.total_sales = maxf(G.total_sales, 100.0)      # 처음 안내(할 일 1~4)는 마친 것으로
	G.levels["shovel"] = maxi(1, G.level("shovel"))
	for k in ["sand", "sacks"]:
		G.stats[k] = maxf(G.stat(k), G.stat("q_from_" + k) + 1000.0)
	for st in QUESTS:
		for q in QUESTS[st]:
			if q["id"] == id:
				past = false
			var k := String(q.get("key", ""))
			G.stats.erase("q_" + String(q["id"]))
			G.stats.erase("q_b_" + String(q["id"]))
			if not past:
				continue
			G.stats["q_" + String(q["id"])] = 1.0
			match String(q["kind"]):
				"level": G.levels[k] = maxi(G.level(k), int(q["n"]))
				"upg_sum": G.levels["shovel"] = maxi(G.level("shovel"), int(q["n"]))
				"any_lv": G.levels["shovel"] = maxi(G.level("shovel"), int(q["n"]))
				"goods":
					if k == "vacuum":
						G.levels["vacuum"] = maxi(1, G.level("vacuum"))
					else:
						G.drill_unlocked = true
				"build":
					if not G.has_building(k):
						G.goods.append("bp_" + k)
						G.pads[G.first_empty_pad()]["type"] = k
				"skill":
					if not G.has_skill("compress"):
						G.skills.append("compress")
				"ult":
					if not G.has_skill("ult_storm"):
						G.skills.append("ult_storm")
					G.equip_ult("ult_storm")
	G.upgrades_changed.emit()
	hud.refresh()


## 이 부탁을 하려면 상점에서 먼저 사야 하는 것 (없으면 "")
func _quest_goods(q: Dictionary) -> String:
	var G := GameState
	var gid := ""
	if String(q["kind"]) == "goods":
		gid = String(q["key"])
	elif String(q["kind"]) == "build" and not G.build_unlocked(String(q["key"])):
		gid = "bp_" + String(q["key"])
	elif String(q["id"]) == "s1_gift" and not G.build_unlocked("kiln"):
		gid = "bp_kiln"
	return gid if gid != "" and not G.goods_item(gid).is_empty() else ""


func _complete_quest(q: Dictionary) -> void:
	var G := GameState
	G.add_stat("q_" + String(q["id"]), 1)
	var reward := G.stage_value() * 0.008   # 12/22: 포대 4개 값 → 이 산 값의 0.8% (부탁은 길잡이라 보상은 작게)
	G.add_money(reward)
	var nxt := _current_quest()
	var done_line := "이제 피라미드를 끝까지 무너뜨려요!" if field.is_final else "이제 산 가운데를 파서 제단까지! (제단을 깨우면 장비 한계가 풀려요)"
	if field.needle_col >= 0 and field.top[field.needle_col] <= 0:      # 제단을 먼저 찾아 둔 채 마지막 부탁을 끝냄 → 더 팔 것이 없음 (자동 작업 147)
		done_line = "찾아 둔 제단이 깨어나요!"
	var line := done_line
	if not nxt.is_empty():      # 설계도부터 사야 하면 그렇게 — 할 일 카드는 '상점에서 설계도 사기'인데 이 카드만 '건설에서 짓기'라고 했음 (자동 작업 179)
		var first := _quest_goods(nxt)
		line = "다음 부탁: " + ("상점에서 '%s' 사기" % String(G.goods_item(first)["name"]) if first != "" else String(nxt["text"]))
	hud.show_quest_card(UISkin.icon(String(q["icon"])), reward, line)
	hud.coin_fly(Vector2(160, 190), 8)
	Sfx.play("jingle_build", 1.1, -3.0)
	miu_say("", GameState.fresh_pick(["고맙다냥! 역시 믿음직하다냥!", "잘했다냥! 다음 것도 부탁한다냥~", "최고다냥! 상으로 돈 좀 챙겨 줬다냥!"], "quest"), true)
	G.save_game()


## 할 일 카드 머리글: 위쪽 스테이지 칸을 빼고 여기로 (12/14)
func _stage_title() -> String:
	if GameState.loop > 1:
		return "무한 모드  ·  %d번째 산" % GameState.endless_no()
	return "스테이지 %d / %d" % [GameState.stage, GameState.MAX_STAGE]


## 청소기가 있는지 (1장은 삽뿐이라 '빨아들여요' 문구가 어긋남, 12/18)
func _has_vac() -> bool:
	return GameState.level("vacuum") >= 1


func _goal_text() -> String:
	var parts: Array = []     # 제단·피라미드는 할 일 카드 본문에 있으니 여기선 곁가지 목표만
	if treasure.exposed_count() > 0:
		parts.append("드러난 보물상자를 %s 여세요!" % ("빨아서" if _has_vac() else "파서"))

	return "다음 목표:  " + "   ·   ".join(PackedStringArray(parts)) if parts.size() > 0 else ""


# ── 반짝이 (가끔 나타나는 보너스) ─────────────────────────────
func _update_sparkle(delta: float) -> void:
	if input_blocked or dessert.visible:
		return
	# 12/23 사용자: 너무 자주 나옴 → 드물게(3~5분), 대신 하나하나 크게. 대기 구간 3배 가속도 뺌
	var can := GameState.any_affordable("workbench") or GameState.any_affordable("merchant") or GameState.any_affordable("sack")
	_dry_t = 0.0 if can else _dry_t + delta
	if sparkle == null:
		GameState.sparkle_cd -= delta
		if GameState.sparkle_cd <= 0.0:
			_spawn_sparkle()
		return
	_sparkle_life -= delta
	var p := sparkle.position
	p.y = field.surface_height(p) + 0.45 + sin(_clock * 3.0) * 0.12   # 모래가 빨려 내려가면 같이 내려감
	sparkle.position = p
	sparkle.rotate_y(delta * 2.0)
	var fade := clampf(_sparkle_life / 3.0, 0.0, 1.0)
	sparkle.scale = Vector3.ONE * (0.85 + 0.15 * sin(_clock * 6.0)) * fade
	if _sparkle_life <= 0.0:
		_clear_sparkle()


func _next_sparkle() -> void:
	GameState.sparkle_cd = randf_range(180.0, 300.0) * (0.5 if GameState.loop_rule() == "sparkle" else 1.0)


func _spawn_sparkle() -> void:
	_next_sparkle()
	var h := SandField3D.half() * 0.9
	for k in 40:
		var p := Vector3(randf_range(-h, h), 0.0, randf_range(-h, h))
		if field.surface_height(p) > 0.6:
			sparkle = Node3D.new()
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.75, 1.0, 1.0)
			mat.emission_enabled = true
			mat.emission = Color(0.6, 0.95, 1.0)
			mat.emission_energy_multiplier = 3.0
			mat.no_depth_test = true          # 모래 뒤에 있어도 보이게
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			# 반짝이 = 빛나는 수정 (Kenney 모델, 없으면 기본 도형)
			var crystal_path := "res://assets/models/detail_crystal.glb"
			if ResourceLoader.exists(crystal_path):
				var c: Node3D = (load(crystal_path) as PackedScene).instantiate()
				c.scale = Vector3.ONE * 2.2
				c.position.y = -0.35
				_override_material(c, mat)
				sparkle.add_child(c)
			else:
				var mi := MeshInstance3D.new()
				var m := PrismMesh.new()
				m.size = Vector3(0.45, 0.6, 0.12)
				mi.mesh = m
				mi.material_override = mat
				sparkle.add_child(mi)
			var light := OmniLight3D.new()
			light.light_color = Color(0.6, 0.95, 1.0)
			light.light_energy = 2.0
			light.omni_range = 3.0
			sparkle.add_child(light)
			sparkle.position = Vector3(p.x, field.surface_height(p) + 0.45, p.z)
			add_child(sparkle)
			_sparkle_life = SPARKLE_LIFE
			GameState.sparkle_cd = 10.0      # 떠 있을 때 새로고침하면 곧 다시 나오게. 없어질 때 _next_sparkle이 다음 때를 정함
			hud.show_banner("반짝이 등장!  근처를 %s" % ("빨아들여요" if _has_vac() else "파 보세요"), "sparkle")
			Sfx.play("chime", 1.5, -6.0)
			return


func _override_material(n: Node, mat: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = mat
	for c in n.get_children():
		_override_material(c, mat)


func _clear_sparkle() -> void:
	if sparkle:
		sparkle.queue_free()
		_next_sparkle()
	sparkle = null


func _try_collect_sparkle(at: Vector3) -> void:
	if sparkle == null:
		return
	var d := Vector2(at.x - sparkle.position.x, at.z - sparkle.position.z).length()
	var reach := GameState.suction_radius() + 0.7 if tool == "vacuum" else 1.3
	if d > reach:
		return
	var pos := sparkle.position
	_clear_sparkle()
	fx.spawn_burst(pos, Color(0.7, 1.0, 1.0), 30, 5.0)
	Sfx.play("chime", 1.0, -3.0)
	add_trauma(0.2)
	GameState.add_stat("sparkles", 1)
	var roll := randi() % 4
	if roll == 3:
		GameState.frenzy_left = GameState.FRENZY_TIME
		hud.show_banner("반짝이!  모래 광풍 — %d초 동안 모래 ×3" % int(GameState.FRENZY_TIME), "sparkle")
	elif roll == 1 and GameState.equipped_ult != "" and GameState.ult_active == "" and GameState.ult_gauge < 1.0:
		GameState.ult_gauge = minf(1.0, GameState.ult_gauge + 1.0)
		GameState.ult_changed.emit()
		hud.show_banner("반짝이!  필살기 게이지 가득!", "sparkle")
	elif roll == 2:
		GameState.pearls += 2
		GameState.pearls_changed.emit()
		hud.show_banner("반짝이!  사막 진주 +2", "sparkle")
	else:
		var sum := 0.0
		for e in _rate_window:
			sum += float(e[1])
		var gain := maxf(GameState.stage_value() * 0.015, sum / 5.0 * 60.0)   # 12/22: 판매 30초치 → 12초치 (또는 산 값의 0.5%)
		GameState.add_money(gain)
		hud.show_banner("반짝이!  돈 +%s" % GameState.fmt(gain), "sparkle")


# ── 미우의 말풍선 ────────────────────────────────────────
## [대사, 조건] — 지금 게임 상태에 맞는 것만 (12/17: 삽만 있는데 '빨면', 고양이가 안 파는 1장에 '쓰다듬으면 두 배로 힘낸다' 같은 어긋남)
const MIU_IDLE := [
	["냐아… 모래가 끝이 없다냥.", ""],
	["바늘은 분명 맨 아래 제단 근처에 있다냥.", "before_end"],
	["쉬지 않고 계속하면 점점 세진다냥!", ""],
	["가끔 반짝이가 나타난다냥. 놓치지 마라냥!", ""],
	["모래 통이 차면 왼쪽 아래 통을 눌러 기계에 부으라냥. 짤랑짤랑이다냥!", ""],
	["모래산 속엔 옛날 보물도 묻혀 있다냥…", ""],
	["배고프다냥. 사막 말고 디저트였으면 좋겠다냥.", "before_end"],
	["모래 한 입만… 킁킁, 역시 설탕이다냥!", "after_end"],
	["이 산 밑엔 또 어떤 제단이 있을까냥?", "after_end"],
	["깊이 팔수록 모래가 단단하다냥. 업그레이드를 잊지 말라냥!", ""],
	["V키를 누르면 도구를 가까이서 따라간다냥.", ""],
	["네페르는 어디 있을까냥… 머물 집이 있으면 찾아올 텐데냥.", "no_nefer"],
	["건설 부지에 건물을 지으면 일이 편해진다냥.", "build"],
	["필살기 게이지가 차면 R키다냥!", "ult"],
	["나를 눌러서 쓰다듬어 주면 두 배로 힘낸다냥!", "cats"],
	["레일라 언니 주문 게시판! 모아서 납품하면 조금 더 쳐 준다냥.", "orders"],
	["네페르한테 들러서 얘기하면 축복을 걸어 준다냥!", "nefer"],
	["디저트 모드엔 세크메트 언니도 있다냥. 춤 구경 가자냥!", "sekhmet"],
	["상인 레일라 언니는 귀가 나보다 크다냥…", ""],
	["삽으로는 좁고 깊게, 청소기로는 넓게다냥!", "vacuum"],
]


func _miu_idle_line() -> String:
	var G := GameState
	var ok: Array = []
	for e in MIU_IDLE:
		var c := String(e[1])
		var good: bool = true
		match c:
			"no_nefer": good = not G.heroine_unlocked("nefer")
			"build": good = G.build_unlocked("research") or G.has_building("research")
			"ult": good = G.equipped_ult != ""
			"cats": good = G.stage >= 2 or G.loop > 1
			"orders": good = G.orders.size() > 0
			"nefer": good = G.heroine_unlocked("nefer")
			"sekhmet": good = G.heroine_unlocked("sekhmet")
			"vacuum": good = G.has_vacuum()
			"before_end": good = not (G.game_cleared or G.loop > 1)
			"after_end": good = G.game_cleared or G.loop > 1
		if good:
			ok.append(String(e[0]))
	return String(GameState.fresh_pick(ok, "miu"))      # 최근 다섯 마디는 빼고 (자동 작업 135)


## key가 있으면 그 대사는 한 번만. force가 아니면 간격(cd) 중엔 무시
func miu_say(key: String, text: String, force := false, emote := "") -> void:
	if partners.is_empty() or _title or input_blocked:
		return
	if key != "" and _miu_said.has(key):
		return
	if not force and _miu_cd > 0.0:
		return
	if key != "":
		_miu_said[key] = true
	_miu_cd = 6.0
	_miu_idle = randf_range(55.0, 95.0)
	if emote == "":
		emote = _guess_emote(text)
	partners[0].say(text, 3.5, emote)
	Sfx.play("pop", 1.5, -8.0)


## 대사 분위기로 감정 아이콘 고르기
func _guess_emote(t: String) -> String:
	if "전설" in t or "우와" in t: return "stars"
	if "보물" in t or "상자" in t or "반짝" in t: return "exclamations"
	if "돈" in t: return "cash"
	if "꽉" in t or "딱딱" in t or "흔들" in t: return "alert"
	if "배고" in t or "디저트" in t: return "hearts"
	if "네페르" in t: return "heart"
	if "…" in t: return "question"
	if "!" in t: return "exclamation"
	return "music"


var _stuck_cd := 0.0

func _update_miu(delta: float) -> void:
	_miu_cd -= delta
	_miu_idle -= delta
	var full: bool = economy.is_full()
	if full and not _was_full:
		_full_n += 1
		if _full_n <= 3 or _full_n % 10 == 0:     # 처음 몇 번만 (뒤로 갈수록 자주 차서 잔소리가 됨 — 12/17)
			miu_say("", "통이 꽉 찼다냥!", true)    # 자세한 건 할 일 카드·화살표가 알려 줌 (말풍선은 짧게)
	_was_full = full
	# 90초 동안 안 파고 멈춰 있으면 할 일을 한 번 짚어 줌 (창을 보고 있거나 화살표 안내가 떠 있을 땐 겹치지 않게 — 자동 작업 236)
	_stuck_cd -= delta
	if _idle_t > 90.0 and _stuck_cd <= 0.0 and not input_blocked and not hud.window.visible and not dessert.visible and hud.guide_text.text != "" and not hud.pointer.visible:
		_stuck_cd = 300.0
		miu_say("", "막혔냥? 지금 할 일은 이거다냥!\n" + hud.guide_text.text, true, "question")
	elif _miu_idle <= 0.0:
		miu_say("", _miu_idle_line())


# ── 보물상자 ──────────────────────────────────────────────
func _on_chest_exposed(pos: Vector3) -> void:
	Sfx.play("chest", 1.0, -2.0)
	fx.spawn_burst(pos + Vector3(0, 0.3, 0), Color(1.0, 0.9, 0.6), 18, 4.0)
	add_trauma(0.15)
	hud.show_banner("보물상자 등장!  근처를 %s" % ("빨아들여요" if _has_vac() else "파 보세요"))
	miu_say("chest_seen", "상자다냥! 그 근처를 %s 열릴 거다냥!" % ("꾹 빨아들이면" if _has_vac() else "푹푹 파면"), true)


func _on_chest_opened(pos: Vector3, rarity: String) -> void:
	var res: Dictionary = GameState.open_chest(rarity)
	var col: Color = treasure.RARITY_COLOR[rarity]
	fx.spawn_burst(pos + Vector3(0, 0.4, 0), col, 30 if rarity == "common" else 60, 6.0)
	Sfx.play("coins", 1.0, -2.0)
	if rarity == "common":
		Sfx.play("chime", 1.2, -4.0)
		add_trauma(0.25)
	else:
		Sfx.play("jingle_rare", 1.0, -1.0)
		add_trauma(0.45)
		hit_stop(0.08)
		if rarity == "epic":
			_slowmo(0.8, 0.4)
			miu_say("", "우와아… 전설 보물이다냥!! " + ("네페르한테 자랑하자냥!" if GameState.heroine_unlocked("nefer") else "도감에 꼭 넣어 두자냥!"), true)
		else:
			miu_say("", "파란빛… 희귀한 거다냥!", true)
	var item: Dictionary = res["item"]
	# 그림 카드: [희귀] 이름 / 보상 한 줄
	var line := ("NEW! 도감 +3%   " if res["new"] else "") + "돈 +%s" % GameState.fmt(float(res["money"]))
	if int(res["sacks"]) > 0:
		line += "  포대 +%d" % int(res["sacks"])
	if int(res["pearls"]) > 0:
		line += "  진주 +%d" % int(res["pearls"])
	hud.drop_banner("보물상자 등장")
	hud.show_item_card(hud.dex_tex(String(item["id"])), "%s %s" % [GameState.RARITY_NAME[rarity], item["name"]], line,
			{"common": Color(1, 0.95, 0.85), "rare": Color(0.55, 0.8, 1.0), "epic": Color(1.0, 0.8, 0.3)}[rarity])
	hud.refresh()


# ── 필살기 ────────────────────────────────────────────────
var _tool_before_storm := ""

func _use_ult() -> void:
	if input_blocked or dessert.visible or hud.popup_open():
		return
	var id := GameState.use_ult()
	if id == "":
		return
	if id == "ult_storm":
		if tool != "vacuum":
			_tool_before_storm = tool   # 12/21: 드릴로 벽돌을 깨다 폭풍을 쓰면 끝난 뒤 다시 드릴로
		set_tool("vacuum")     # 모래 폭풍은 청소기 흡입구·속도에 걸림 → 쓰는 동안 청소기로 고정
	hud.show_banner("필살기!  %s" % GameState.SKILLS[id]["name"])
	miu_say("ult_" + id, {"ult_storm": "모래 폭풍이다냥! 다 빨아들여라냥!", "ult_cats": "고양이 총출동이다냥! 냥냥냥!", "ult_quake": "땅이 흔들린다냥!! 모래가 와르르!"}.get(id, "필살기다냥!"), true)
	if id == "ult_quake":
		add_trauma(0.95)
		Sfx.play("rumble", 0.8, 0.0)
		hit_stop(0.12)
		field.quake()
	elif id == "ult_cats":
		for c in partners:
			fx.spawn_burst(c.global_position + Vector3(0, 0.5, 0), Color(1, 0.85, 0.5), 14, 4.0)
		Sfx.play("chime", 0.8, -3.0)
	else:
		Sfx.play("chime", 1.2, -3.0)
		add_trauma(0.3)


# ── 입력 ──────────────────────────────────────────────────
## Ctrl·Cmd와 같이 누른 글쇠는 게임 단축키로 치지 않음 (글 칸에서 복사·붙여 넣기 할 때만 넘김 — 자동 작업 106)
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and (e.ctrl_pressed or e.meta_pressed) and not get_viewport().gui_get_focus_owner() is LineEdit:
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if _title:
		return
	# 시작 연출 중에는 클릭·키 한 번으로 건너뛰기
	if _intro_t >= 0.0:
		if not ((e is InputEventMouseButton or e is InputEventKey) and e.is_pressed()):
			return
		# 끝 무렵엔 화면이 이미 멈춘 것처럼 보임 → 건너뛰기만 하고 사라지던 클릭을 그대로 쓰게 (용광로를 눌러도 안 열리던 것 — 자동 작업 67)
		var settled := _intro_t > 0.8
		_end_intro()
		var tool_key: bool = e is InputEventKey and (e as InputEventKey).keycode in [KEY_Z, KEY_X, KEY_C]      # 도구를 고른 글쇠까지 '연출 건너뛰기'로만 쓰이고 사라지지 않게 (자동 작업 208)
		if not settled and not tool_key:
			if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_holding = true      # 누른 채로 있으면 바로 파기 시작 (떼면 멈춤)
			get_viewport().set_input_as_handled()
			return
	if e is InputEventKey and e.pressed and not e.echo and not input_blocked and not dessert.visible:
		if (e as InputEventKey).keycode == KEY_Z:
			set_tool("vacuum")
		elif (e as InputEventKey).keycode == KEY_X:
			set_tool("shovel")
		elif (e as InputEventKey).keycode == KEY_C:
			set_tool("drill")
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and not input_blocked and not hud.tree_open() and not dessert.visible and _cat_at(mb.position) != null:
				_pet_wait = 0.22      # 짧게 누르면 쓰다듬기, 누르고 있으면 파기 (12/23: 친해진 고양이가 파는 곳에 붙어서 파기가 막힐 수 있음)
				_pet_pos = mb.position
				return
			if not mb.pressed and _pet_wait > 0.0:
				_pet_wait = 0.0
				if mb.position.distance_to(_pet_pos) < 14.0:
					_try_pet(_pet_pos)
				return
			if mb.pressed and not input_blocked and not hud.tree_open() and not dessert.visible \
					and workshop.click(camera.project_ray_origin(mb.position), camera.project_ray_normal(mb.position)):
				return   # 작업장 물건을 눌렀으면 흡입하지 않음
			if mb.pressed and not input_blocked:
				_holding = true
				_pending_click = true   # 아주 짧은 클릭도 한 번은 흡입되게
			elif not mb.pressed:
				_holding = false
		elif mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and get_viewport().gui_get_hovered_control() != null:
			pass      # 창 위에서 굴린 휠은 창에만 (뒤의 시점이 같이 움직이던 것 — 자동 작업 70)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_stop_home()
			cam_dist = clampf(cam_dist * 0.9, CAM_DIST_MIN, CAM_DIST_MAX)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_stop_home()
			cam_dist = clampf(cam_dist * 1.1, CAM_DIST_MIN, CAM_DIST_MAX)
	elif e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_stop_home()
			cam_yaw -= mm.relative.x * 0.006 * float(GameState.settings.get("cam_sens", 1.0))
	elif e is InputEventMagnifyGesture:
		_stop_home()
		cam_dist = clampf(cam_dist / (e as InputEventMagnifyGesture).factor, CAM_DIST_MIN, CAM_DIST_MAX)


## 고양이 쓰다듬기: 화면에서 고양이를 누르면 하트 + 8초 동안 두 배로 빨아들임
const PET_LINES := ["냐앙~", "골골골…", "거기 좋다냥!", "더 쓰다듬어라냥!", "힘이 난다냥!", "그르릉~"]
## 친해지면(♥1) 나오는 고양이별 대사
const CAT_LINES := [
	["너를 깨운 건 내 평생 제일 잘한 일이다냥!", "목걸이 뒤에 네 이름도 새겨 달라고 할 거다냥.", "내 배에서 꼬르륵 소리 난 거 아니다냥!"],
	["포대 위가… 제일 푹신하다냥… 음냐.", "모래 냄새, 졸리고 좋다냥.", "딱 5분만 자고 팔게냥…"],
	["…왔냐. 기다린 건 아니다냥.", "밤엔 저 언덕에서 별이 잘 보인다냥. …궁금하면 데려가 준다냥.", "말 안 해도 손발이 맞는다냥."],
	["기계 소리만 들어도 어디가 아픈지 안다냥.", "드릴 날은 내가 매일 닦아 둔다냥.", "이 나사, 어디서 빠진 거지냥…?"],
	["반죽엔 모래 말고 설탕이다냥! …어라, 비슷하게 생겼다냥.", "다음 간식은 내가 구워 준다냥!", "카라멜은 이름이지 간식이 아니다냥!"],
]

func _on_cat_level(i: int, lv: int) -> void:
	var who: String = GameState.CAT_NAMES[i]
	Sfx.play("jingle_love", 1.1, -4.0)
	match lv:
		1: hud.show_toast("cat_%d" % (i + 1), "%s ♥♡♡" % who, "조금 친해졌어요. 속마음을 말해 줘요")
		2: hud.show_toast("cat_%d" % (i + 1), "%s ♥♥♡" % who, "이제 내가 파는 곳으로 와서 같이 파요")
		3:
			hud.show_toast("cat_%d" % (i + 1), "%s ♥♥♥" % who, "%s의 이야기가 열렸어요" % who)
			await get_tree().create_timer(1.6).timeout
			while input_blocked or hud.popup_open() or hud.window.visible or dessert.visible or hud.tree_open() or menu.is_open():
				await get_tree().create_timer(0.5).timeout
			hud.machine.close()
			_try_comic("cat_%d" % (i + 1))


var _pet_wait := 0.0
var _pet_pos := Vector2.ZERO

## 누른 자리에서 가장 가까운 고양이 (없으면 null)
func _cat_at(screen: Vector2) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for c in partners:
		var head: Vector3 = c.global_position + Vector3(0, PartnerScript.PARTNER_HEIGHT * 0.5, 0)     # 몸 가운데 (12/23: SD 캐릭터로 커진 뒤 발치만 눌리던 것)
		if camera.is_position_behind(head):
			continue
		var d := camera.unproject_position(head).distance_to(screen)
		if d < clampf(900.0 / maxf(1.0, camera.global_position.distance_to(head)), 24.0, 110.0) and d < best_d:
			best_d = d
			best = c
	return best


func _try_pet(screen: Vector2) -> bool:
	var c = _cat_at(screen)
	if c == null:
		return false
	_pet(c)
	return true


func _pet(c: Node3D) -> void:
	var head: Vector3 = c.global_position + Vector3(0, PartnerScript.PARTNER_HEIGHT * 0.5, 0)
	c.happy = 8.0
	c._squish = 1.0
	var i: int = c.index
	var pr := GameState.pet_cat(i)
	var lines: Array = PET_LINES if int(pr["level"]) < 1 else CAT_LINES[i]
	var line := "간식이다냥!! 냠냠" if pr["ate"] else String(GameState.fresh_pick(lines, "pet%d" % i))
	c.say("%s\n%s %s%s" % [line, GameState.CAT_NAMES[i], GameState.cat_hearts(i), GameState.cat_progress(i)], 2.6, "hearts")
	if pr["up"]:
		_on_cat_level(i, int(pr["level"]))
	fx.spawn_spark(head + Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.7), 8, 2.5)
	Sfx.play("pop", randf_range(1.3, 1.6), -4.0)
	GameState.add_stat("pets", 1)


## 마우스가 가리키는 지형 지점 (광선을 조금씩 전진시키며 지형과 만나는 곳 찾기)
func _mouse_ground() -> Variant:
	var mp := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	var top_y := field.max_surface() + 0.3
	if dir.y >= 0.0 and from.y > top_y:
		return null   # 산보다 높은 곳에서 위를 봄
	var p: Vector3 = from
	if from.y > top_y:
		# 카메라가 산보다 높으면 산 꼭대기 높이부터 훑기 시작 (빠름)
		var start = Plane(Vector3.UP, top_y).intersects_ray(from, dir)
		if start == null:
			return null
		p = start
	# 카메라가 산보다 낮으면(밑동에서 올려다보는 시점) 카메라 위치부터 훑음
	var step := dir * 0.1
	for k in 900:
		var ground: float = field.surface_height(p) if field.contains(p) else 0.0
		if p.y <= ground:
			return p
		if dir.y >= 0.0 and p.y > top_y:
			return null   # 산 위로 빠져나감
		p += step
	return null


var _rest_topic_t := 0.0

func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	# 무한 모드에서 쉬는 동안엔 산을 안 파도 새 이야기가 생김 — 못 끝낸 디저트 모드를 마저 할 수 있게 (12/23 사용자)
	if GameState.resting and not _title:
		_rest_topic_t += delta
		if _rest_topic_t >= 30.0:
			_rest_topic_t = 0.0
			GameState.add_topics()
			if dessert.visible:      # 화면에 떠 있는 '새 이야기 n'도 바로 맞춤
				dessert._refresh_talk_btn()
	_process_body(delta)
	_fit_bubbles()
	_fit_name()
	GameState.prof_add("main", _pt0)


## 고양이 말이 할 일 카드나 오른쪽 상점 뒤로 들어가 '벽돌은 청소기로 안…'까지만 보이던 것 → 가리지 않는 자리로 옆걸음 (자동 작업 201)
func _fit_bubbles() -> void:
	for c in partners:
		var b: Label3D = c.bubble
		if b == null or not b.visible or not b.has_meta("box") or camera.is_position_behind(b.global_position):
			continue
		var at := camera.unproject_position(b.global_position) * (Vector2(1280, 720) / get_viewport().get_visible_rect().size)
		var k := b.pixel_size * 360.0 / tan(deg_to_rad(camera.fov * 0.5))      # 글자 그림 1칸 = 화면 k칸 (멀어도 크기가 같은 글자)
		var box: Vector2 = b.get_meta("box")
		var sp := hud.clear_span(at.y - (b.offset.y + box.y) * k, at.y - b.offset.y * k)
		var half := (box.x * 0.5 + 9.0) * k
		var x := at.x
		if sp.y - sp.x >= half * 2.0:      # 자리가 글보다 좁으면(큰 창이 열렸을 때) 그대로 둠
			x = clampf(x, sp.x + half, sp.y - half)
		b.offset.x = (x - at.x) / k
		b.set_meta("ui", [x - half, x + half, at.y - (b.offset.y + box.y) * k, at.y - b.offset.y * k, sp.x, sp.y])      # 시험용


## 앞줄 건물에 마우스를 올리면 뜨는 이름이 하단 바 뒤로 반쯤 들어가던 것 → 바 위로 올림 (자동 작업 202)
func _fit_name() -> void:
	if workshop.hovered == "":
		return
	var l: Label3D = workshop.labels[workshop.hovered]
	if not l.visible or camera.is_position_behind(l.global_position):
		return
	var at := camera.unproject_position(l.global_position) * (Vector2(1280, 720) / get_viewport().get_visible_rect().size)
	var k := l.pixel_size * 360.0 / tan(deg_to_rad(camera.fov * 0.5))
	var box: Vector2 = l.font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size) + Vector2(16, 10)
	var bar := (hud.hotbar.get_parent() as Control).get_global_rect()
	var bottom := 714.0
	if (hud.hotbar.get_parent() as Control).is_visible_in_tree() and at.x + box.x * 0.5 * k > bar.position.x and at.x - box.x * 0.5 * k < bar.end.x:
		bottom = bar.position.y - 2.0
	l.offset.y = -28.0 + maxf(0.0, at.y + (28.0 + box.y * 0.5) * k - bottom) / k


func _process_body(delta: float) -> void:
	GameState.prof_frames += 1
	_clock += delta
	var hit_for_chest = _chest_hit
	_text_cd -= delta
	_cash_cd -= delta
	_brick_sfx_cd -= delta
	GameState.tick_ult(delta)
	if _tool_before_storm != "" and GameState.ult_active != "ult_storm":   # 폭풍이 끝나면 쓰던 도구로
		var back := _tool_before_storm
		_tool_before_storm = ""
		set_tool(back)
	GameState.tick_orders(delta)
	GameState.tick_auto_sell(delta)
	workshop.labels_visible = not _title and _intro_t < 0.0
	Sfx.play_music(("dance" if dessert.who == "sekhmet" else "dessert") if dessert.visible else ("pyramid" if field.is_final else "desert"))
	if not _title:
		GameState.add_stat("playtime", delta)
		_update_sparkle(delta)
		_update_goal_and_hint(delta)
		treasure.tick(delta, hit_for_chest, GameState.suction_radius(), fx)
		_update_miu(delta)
		_field_save_t -= delta
		if _field_save_t <= 0.0:
			_field_save_t = 10.0
			field.save_state()
			treasure.save_state()
		_check_new_events(delta)
	_update_camera(delta)
	var mp := get_viewport().get_mouse_position()
	var world_free: bool = not input_blocked and not hud.window.visible and not hud.tree_open() and not hud.popup_open() and not dessert.visible and not hud.machine.covering() and not menu.is_open()      # 창·팝업 뒤로 3D 건물 호버가 비치지 않게 (자동 작업 244)
	workshop.set_hover(camera.project_ray_origin(mp), camera.project_ray_normal(mp), world_free)
	var hit = _mouse_ground()
	if _test_hold:
		_test_t += delta
		var r := 1.0 + (field.half() * 0.8 * _test_aim - 1.0) * (0.5 + 0.5 * sin(_test_t * 0.37))   # 시험 봇: 산 전체를 훑게
		hit = Vector3(cos(_test_t * 1.3) * r, 0.0, sin(_test_t * 1.3) * r)
	var in_field: bool = hit != null and field.contains(hit) and not input_blocked and not hud.tree_open() and not dessert.visible and _intro_t < 0.0
	var full: bool = economy.is_full()
	# E = 포대자루 창에서 통 비우기, F = 용광로 창에서 풀무질
	economy.key_pour = Input.is_key_pressed(KEY_E) and not input_blocked and hud.window_kind == "sacks"
	economy.key_bellows = Input.is_key_pressed(KEY_F) and not input_blocked and hud.window_kind == "kiln"
	vacuum.weight = economy.fill_ratio()
	for c in partners:
		c.active = not input_blocked and not full   # 통이 가득 차면 고양이도 쉼
	if in_field:
		vacuum.target = hit
		vacuum.ground_y = field.surface_height(hit)

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _pending_click:
		_holding = false
	if _test_hold or _suck_lock:
		_holding = true
	if _pet_wait > 0.0:
		_pet_wait -= delta / maxf(Engine.time_scale, 0.01)
		if _pet_wait <= 0.0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_holding = true
	var sucking: bool = in_field and (_holding or _pending_click)
	for c in partners:
		c.follow = _my_hit if (sucking or _suck_lock) and _my_hit.x < 900.0 else Vector3.INF
	_idle_t = 0.0 if sucking else _idle_t + delta
	vacuum.active = sucking
	_chest_hit = hit if sucking and not full else null
	var dug := false
	if sucking:
		_suck_timer -= delta
		# 남은 시간을 다음 번으로 넘기고, 한 프레임이 길면 그만큼 여러 번 — 화면이 느린 컴퓨터일수록 덜 파이던 것 (초당 20장이면 11~40% 손해, 자동 작업 58)
		var digs := 0
		while _suck_timer <= 0.0 and digs < 4 and not input_blocked:
			digs += 1
			dug = true
			full = economy.is_full()
			var iv: float = GameState.shovel_cooldown() if tool == "shovel" else (0.12 if tool == "drill" else GameState.suction_interval())
			_suck_timer = minf(_suck_timer + iv, iv)
			if full:
				fx.spawn_debris(vacuum.tip(), SandField3D.SAND_LIGHT, 3)   # 통이 가득 차서 헛돌며 뱉음
			elif tool == "shovel":
				_shovel_dig(hit)
			elif tool == "drill":
				_drill(hit)
			else:
				_vacuum_suck(hit)
				if randf() < 0.3:
					fx.spawn_puff(Vector3(hit.x, field.surface_height(hit) + 0.1, hit.z), SandField3D.SAND_LIGHT, 1, 0.4 + GameState.suction_radius() * 0.4)
				Sfx.pickup(GameState.rhythm_tier() * 2.0)
			if not full:
				_try_collect_sparkle(hit)   # 보석은 삽·드릴로도 (12/16 — 청소기로만 주워졌음)
		_suck_timer = maxf(0.0, _suck_timer)
		if not full:
			GameState.charge_ult(delta)   # 직접 흡입하는 동안 필살기 게이지가 참
	else:
		_suck_timer = maxf(0.0, _suck_timer - delta)      # 뗐다고 0으로 되돌리면 연타가 누르고 있기보다 몇 배 빨리 파짐 (삽은 초당 2.4번인데 누른 횟수만큼 파였음 — 자동 작업 178)
	GameState.tick_rhythm(delta, sucking and not full)
	Sfx.suction_on = sucking and not full and tool == "vacuum"
	Sfx.suction_pitch = 0.9 + 0.04 * GameState.level("speed") + 0.15 * GameState.rhythm_tier()
	if dug or not in_field or input_blocked:      # 짧게 눌러도 한 번은 꼭 파임 — 아직 도구가 쉬는 중이면 끝나자마자
		_pending_click = false

	fx.targets.resize(partners.size() + 1)
	fx.targets[0] = vacuum.tip()
	for k in partners.size():
		fx.targets[k + 1] = partners[k].mouth()

	while _rate_window.size() > 0 and _clock - float(_rate_window[0][0]) > 5.0:
		_rate_window.pop_front()
	var sum := 0.0
	for e in _rate_window:
		sum += float(e[1])
	hud.set_rate(sum / 5.0)


## 탭을 떠날 때 파던 산·보물상자도 바로 저장 (10초 주기를 기다리지 않음)
func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if _title:
			return
		if field and is_instance_valid(field) and _intro_t < 0.0:
			field.save_state()
		if treasure and is_instance_valid(treasure):
			treasure.save_state()

## 시험용: 화면에 보이는 글과 단추를 모두 모음 (화면 픽셀 기준)
func _ui_audit() -> Array:
	var out := []
	var xf := get_viewport().get_screen_transform()
	var sc := xf.get_scale().x
	for q in get_tree().root.find_children("*", "Control", true, false):
		var c := q as Control
		if not c.is_visible_in_tree() or c.size.x < 1.0 or c.size.y < 1.0:
			continue
		var txt := ""
		var cut := false
		var fs := 0
		var col := Color.WHITE
		if c is Label:
			txt = (c as Label).text
			fs = (c as Label).get_theme_font_size("font_size")
			if (c as Label).label_settings:
				fs = (c as Label).label_settings.font_size
				col = (c as Label).label_settings.font_color
			else:
				col = c.get_theme_color("font_color")
			var wrap := (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF
			cut = (c as Label).get_visible_line_count() < (c as Label).get_line_count() or (not wrap and (c as Label).get_theme_font("font").get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > c.size.x + 1.0 and not "\n" in txt)
		elif c is Button:
			txt = (c as Button).text
			fs = c.get_theme_font_size("font_size")
			col = c.get_theme_color("font_disabled_color" if (c as Button).disabled else "font_color")
			cut = txt != "" and c.get_theme_font("font").get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > c.size.x
		elif c is RichTextLabel:
			txt = (c as RichTextLabel).get_parsed_text()
			fs = c.get_theme_font_size("normal_font_size")
			col = c.get_theme_color("default_color")
			cut = (c as RichTextLabel).get_content_height() > c.size.y + 2.0 and not (c as RichTextLabel).scroll_active
		var hit := c.mouse_filter == Control.MOUSE_FILTER_STOP and (c is BaseButton or c.gui_input.get_connections().size() > 0)
		if txt == "" and not hit and c.tooltip_text == "":
			continue
		var r := c.get_global_rect()
		var a := xf * r.position
		var clip := false          # 스크롤 목록 밖으로 나간 것은 빼기
		var par := c.get_parent()
		var alpha := c.modulate.a * c.self_modulate.a
		while par:
			if par is Control:
				alpha *= (par as Control).modulate.a
				if (par is ScrollContainer or (par as Control).clip_contents) and not (par as Control).get_global_rect().grow(1.0).encloses(r):
					clip = true
			par = par.get_parent()
		out.append({"t": c.get_class(), "p": str(c.get_path()).right(70), "s": txt.left(80), "fs": fs * sc * c.get_global_transform().get_scale().x, "c": [col.r, col.g, col.b, col.a * alpha], "r": [a.x, a.y, r.size.x * sc, r.size.y * sc], "cut": cut, "hit": hit, "off": (c as BaseButton).disabled if c is BaseButton else false, "clip": clip, "tip": c.tooltip_text.left(120)})
	return out
