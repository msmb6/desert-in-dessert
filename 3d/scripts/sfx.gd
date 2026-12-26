extends Node
## 효과음 (오토로드: Sfx) — 소리 파일 없이 시작할 때 코드로 합성해서 씀
##   pickup: 모래 알갱이 '딩' (연속으로 빨면 반음씩 올라감)
##   brick: 벽돌 깨짐 '쿵'   cash: 판매 '차랑'   chime: 반짝이·업적   altar: 제단 상승음
##   rumble: 대지진   suction: 흡입 바람 소리(반복)
## 진짜 효과음 파일이 생기면 res://assets/sfx/<이름>.wav 를 넣으면 그걸 씀
## Kenney(CC0) 효과음은 FILES 에 이름별로 묶어 둠 (여러 개면 무작위로 골라서 덜 지겹게)

const FILES := {
	"cash": ["chipsCollide1", "chipsCollide2", "chipsCollide3", "chipsCollide4"],
	"coins": ["handleCoins", "handleCoins2"],
	"brick": ["impactMining_000", "impactMining_001", "impactMining_002", "impactMining_003"],
	"build": ["impactWood_heavy_000", "impactWood_heavy_001"],
	"glass": ["impactGlass_light_000", "impactGlass_light_001"],
	"chest": ["metalLatch"],
	"creak": ["creak1"],
	"click": ["click_001", "click_002", "click_003"],
	"select": ["select_001"],
	"confirm": ["confirmation_001", "confirmation_002"],
	"open": ["open_001"],
	"close": ["close_001"],
	"error": ["error_001"],
	"drop": ["drop_001"],
	"soft": ["impactSoft_medium_000"],
	"jingle_clear": ["jingles_STEEL02"],
	"jingle_rare": ["jingles_STEEL10"],
	"jingle_ach": ["jingles_PIZZI10"],
	"jingle_build": ["jingles_PIZZI04"],
	"jingle_love": ["jingles_PIZZI06"],
	"jingle_end": ["jingles_PIZZI16"],
}
var variants := {}   # 이름 -> [AudioStream...]

const RATE := 22050
const VOICES := 10
# 판매 기계 동전은 한꺼번에 수십 개가 떨어져 10칸을 다 차지함 → 그 사이 업적·제단 소리가 뚝 끊김. 자주 나는 소리는 따로 4칸에서만 (12/23)
const BUSY := ["clink", "soft", "coins", "pickup", "drill", "dig", "blip", "click"]
const BUSY_VOICES := 4
const PICKUP_GAP := 0.07        # 딩 소리 최소 간격(초)
const COMBO_RESET := 1.0        # 이만큼 안 빨면 음높이 초기화
const ASCEND := [0, 2, 4, 7, 9, 12]          # 연속으로 빨면 이 순서로 올라감 (반음 단위, 5음계)
const TOP_LOOP := [12, 14, 16, 14, 12, 9]    # 꼭대기에서 맴도는 음

var streams := {}
var _players: Array = []
var _voice := 0
var _busy_players: Array = []
var _busy_voice := 0
var _loop := AudioStreamPlayer.new()
var _loop_vol := 0.0
# 배경 음악: 두 플레이어로 크로스페이드
var _music: Array = []
var _music_cur := 0
var _music_name := ""
var _music_fade := [0.0, 0.0]
var _music_cache := {}
var music_duck := 1.0      # 컷신 등에서 잠깐 줄이기
var suction_on := false
var pour_on := false          # 판매 기계에 모래 붓는 중 (쏴아 — 반복 소리)
var pour_pitch := 1.0
var _sand := AudioStreamPlayer.new()
var _sand_vol := 0.0
var suction_pitch := 1.0
var _pick_cd := 0.0
var _pick_run := 0.0           # 쉬지 않고 빤 시간(초)
var _combo := 0
var _combo_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.mark("sfx 시작")
	streams["pickup"] = _tone([1318.5, 1975.5], 0.12, 0.004, 32.0, 0.0, [1.0, 0.35])
	streams["brick"] = _thud()
	streams["cash"] = _cash()
	streams["chime"] = _tone([880.0, 1318.5, 1760.0, 2637.0], 0.9, 0.005, 4.5, 0.0, [1.0, 0.6, 0.45, 0.2])
	streams["altar"] = _arp([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0, 2093.0], 0.09, 1.6)
	streams["rumble"] = _noise(1.0, 0.04, 2.5, 0.6)
	streams["pop"] = _tone([660.0, 990.0], 0.08, 0.002, 45.0, 0.15, [1.0, 0.4])
	streams["blip"] = _tone([520.0, 1040.0], 0.045, 0.002, 60.0, 0.0, [1.0, 0.25])   # 대사 글자 소리
	streams["suction"] = _suction_loop()
	streams["dig"] = _dig()
	streams["clink"] = _clink()
	streams["drill"] = _drill_buzz()
	GameState.mark("sfx 합성")
	for name in streams.keys():
		var path := "res://assets/sfx/%s.wav" % name
		if ResourceLoader.exists(path):
			streams[name] = load(path)
	for name in FILES:
		var list: Array = []
		for f in FILES[name]:
			var p := "res://assets/sfx/%s.ogg" % f
			if ResourceLoader.exists(p):
				list.append(load(p))
		if not list.is_empty():
			variants[name] = list
	for i in VOICES + BUSY_VOICES:
		var p := AudioStreamPlayer.new()
		# Godot 4.3 웹판은 "샘플" 재생을 할 때마다 객체 3개를 영영 안 버림 → 한 시간쯤 하면 게임이 멈춤 (12/23 원인 확인).
		# 자주 나는 효과음만 스트림 방식으로. 음악·흡입·모래 소리는 몇 번 안 켜지므로 끊김에 강한 샘플 그대로 둠
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(p)
		(_players if i < VOICES else _busy_players).append(p)
	_loop.stream = streams["suction"]
	_loop.volume_db = -80.0
	add_child(_loop)
	_sand.stream = _sand_loop()
	_sand.volume_db = -80.0
	add_child(_sand)
	GameState.settings_changed.connect(apply_volume)
	apply_volume()
	GameState.mark("sfx 끝")


## 배경 음악 (12/23 학습: 같은 곡을 네 번 연달아 들으면 질림. 1~3장 30분 내내 91초 곡 하나만 돌고 있었음)
## 한 곡을 두 번 듣고 → 바람 소리만 24초 → 같은 화음의 다른 편곡. [곡, 몇 번, 음량dB], 0번 = 계속
const PLAYLIST := {
	"desert": [["desert", 2, 0.0], ["wind", 1, -8.0], ["desert2", 2, 0.0], ["wind", 1, -8.0], ["desert3", 2, 0.0], ["wind", 1, -8.0]],
	"pyramid": [["pyramid", 2, 0.0], ["wind", 1, -8.0], ["pyramid2", 2, 0.0], ["wind", 1, -8.0]],
}
var _list_at := {}         # 목록 이름 -> [몇 번째 곡, 그 곡에서 지난 초]. 디저트 모드에 다녀와도 듣던 데서 이어짐
var _music_ms := 0
var _music_gain := [1.0, 1.0]
var _jingle_t := 0.0       # 중요한 소리가 난 뒤 남은 시간 — 그동안 음악을 살짝 낮춤
var _jingle_duck := 0.0

## 배경 음악 바꾸기 (desert / pyramid / dessert / dance / "" = 끄기). 같은 목록이면 그대로
func play_music(name: String) -> void:
	if name == _music_name:
		return
	_music_name = name
	_start_track()


func _track() -> Array:
	var list: Array = PLAYLIST.get(_music_name, [[_music_name, 0, 0.0]])
	return list[int(_list_at.get(_music_name, [0, 0.0])[0]) % list.size()]


func _start_track() -> void:
	if _music.is_empty():
		for k in 2:
			var p := AudioStreamPlayer.new()
			add_child(p)
			p.volume_db = -80.0
			_music.append(p)
	_music_cur = 1 - _music_cur
	var pl: AudioStreamPlayer = _music[_music_cur]
	if _music_name == "":
		return
	var tr := _track()
	var name: String = tr[0]
	var path := "res://assets/music/bgm_%s.ogg" % name
	if not _music_cache.has(name):
		if not ResourceLoader.exists(path):
			return
		var st = load(path)
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		_music_cache[name] = st
	if not _list_at.has(_music_name):
		_list_at[_music_name] = [0, 0.0]
	pl.stream = _music_cache[name]
	_music_fade[_music_cur] = 0.0
	_music_gain[_music_cur] = db_to_linear(float(tr[2]))
	pl.volume_db = -80.0
	pl.play(fmod(float(_list_at[_music_name][1]), maxf(1.0, pl.stream.get_length())))
	_music_ms = Time.get_ticks_msec()


func _update_music(delta: float) -> void:
	if _music.is_empty():
		return
	# 듣던 자리 (게임 배속·숨긴 창과 상관없이 실제 시간으로)
	var now := Time.get_ticks_msec()
	if _music_name != "" and _list_at.has(_music_name):
		var at: Array = _list_at[_music_name]
		at[1] = float(at[1]) + (now - _music_ms) / 1000.0
		var tr := _track()
		if int(tr[1]) > 0 and _music_cache.has(tr[0]) and float(at[1]) >= (_music_cache[tr[0]] as AudioStream).get_length() * int(tr[1]) - 2.0:
			at[0] = (int(at[0]) + 1) % (PLAYLIST[_music_name] as Array).size()
			at[1] = 0.0
			_start_track()
	_music_ms = now
	_jingle_t = maxf(0.0, _jingle_t - delta)
	_jingle_duck = move_toward(_jingle_duck, 1.0 if _jingle_t > 0.0 else 0.0, delta * (6.0 if _jingle_t > 0.0 else 1.2))
	var mv := clampf(float(GameState.settings.get("music", 0.5)), 0.0, 1.0) * music_duck * (1.0 - 0.5 * _jingle_duck)
	for k in 2:
		var pl: AudioStreamPlayer = _music[k]
		var want := 1.0 if (k == _music_cur and _music_name != "") else 0.0
		_music_fade[k] = move_toward(float(_music_fade[k]), want, delta / 2.0)
		var v: float = float(_music_fade[k]) * mv * 0.55 * float(_music_gain[k])
		if v <= 0.001:
			if pl.playing and want == 0.0:
				pl.stop()
			pl.volume_db = -80.0
		else:
			pl.volume_db = linear_to_db(v)


func apply_volume() -> void:
	var v := clampf(float(GameState.settings.get("volume", 0.7)), 0.0, 1.0)
	AudioServer.set_bus_mute(0, v <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))


## 효과음 크기 (환경설정 '효과음'): 음악은 그대로 두고 효과음만 줄임
func _sfx_vol() -> float:
	return clampf(float(GameState.settings.get("sfx", 1.0)), 0.0, 1.0)


var counts := {}      # 시험용: 소리별 난 횟수
const LOUD := ["altar", "chest", "chime", "rumble", "build", "glass"]      # jingle_* 말고도 큰 소리
var _loud_at := -9999      # 마지막 큰 소리가 난 때(ms)와 그때 겹친 수
var _loud_n := 0

func play(name: String, pitch := 1.0, vol_db := 0.0) -> void:
	var sv := _sfx_vol()
	if sv <= 0.001:
		return
	var st: AudioStream = null
	if variants.has(name):
		var list: Array = variants[name]
		st = list[randi() % list.size()]
	elif streams.has(name):
		st = streams[name]
	if st == null:
		return
	# 축하 소리 여럿이 한꺼번에 나면 최고점이 -0.1dB까지 올라 찢어질 뻔했음 → 0.5초 안에 뒤따르는 큰 소리는 작게, 그동안 동전·딩 소리도 조금 작게 (자동 작업 138)
	var now := Time.get_ticks_msec()
	if name.begins_with("jingle") or name in LOUD:
		vol_db -= minf(14.0, 7.0 * _loud_n) if now - _loud_at < 500 else 0.0
		_loud_n = _loud_n + 1 if now - _loud_at < 500 else 1
		_loud_at = now
	elif now - _loud_at < 500:
		vol_db -= 4.0
	if name.begins_with("jingle") or name == "altar":      # 큰 순간엔 음악이 잠깐 비켜 줌
		_jingle_t = 1.4
	var p: AudioStreamPlayer
	if name in BUSY:
		p = _busy_players[_busy_voice]
		_busy_voice = (_busy_voice + 1) % BUSY_VOICES
	else:
		p = _players[_voice]
		_voice = (_voice + 1) % VOICES
	p.stream = st
	counts[name] = int(counts.get(name, 0)) + 1
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.volume_db = vol_db + linear_to_db(sv)
	p.play()


## 모래를 빨아들일 때마다 호출. 짧은 간격으로 연속되면 음이 반음씩 올라감
func pickup(boost := 0.0) -> void:
	if _pick_cd > 0.0:
		return
	# 계속 빨면 점점 작고 드물게, 잠깐 멈추면 처음 크기로 (듣는 피로 줄이기 — 자동 작업 27)
	var tired := clampf((_pick_run - 6.0) / 24.0, 0.0, 1.0)
	_pick_cd = lerpf(PICKUP_GAP, 0.16, tired)
	_combo = _combo + 1 if _combo_t > 0.0 else 0
	_combo_t = COMBO_RESET
	# 5음계로 한 칸씩 올라가다가, 꼭대기에서는 높은 음들을 오르내리며 맴돎 (계속 같은 음이면 지루하니까)
	var semis: int = ASCEND[_combo] if _combo < ASCEND.size() else TOP_LOOP[(_combo - ASCEND.size()) % TOP_LOOP.size()]
	play("pickup", pow(2.0, (semis + boost) / 12.0) * randf_range(0.99, 1.01), -9.0 - 7.0 * tired)


var _drill_at := -9999
var _drill_run := 0.0

## 드릴: 1분에 350번쯤 나는 소리라, 빨아들이는 딩 소리처럼 오래 이어지면 점점 작게, 멈추면 처음 크기로 (자동 작업 137)
func drill() -> void:
	var gap := (Time.get_ticks_msec() - _drill_at) / 1000.0
	_drill_at = Time.get_ticks_msec()
	_drill_run = _drill_run + gap if gap < 0.8 else maxf(0.0, _drill_run - gap * 6.0)
	play("drill", randf_range(0.95, 1.05), -8.0 - 6.0 * clampf((_drill_run - 6.0) / 24.0, 0.0, 1.0))


func _process(delta: float) -> void:
	var _pt0 := Time.get_ticks_usec()   # 시험용 프레임 시간 측정 (12/17)
	_process_body(delta)
	GameState.prof_add("sfx", _pt0)


func _process_body(delta: float) -> void:
	_pick_cd -= delta
	_pick_run = _pick_run + delta if _combo_t > 0.0 else maxf(0.0, _pick_run - delta * 6.0)
	_update_music(delta)
	_combo_t -= delta
	if _combo_t <= 0.0:
		_combo = 0
	# 흡입 바람 소리: 켜고 끌 때 부드럽게
	_loop_vol = move_toward(_loop_vol, 1.0 if suction_on else 0.0, delta * (6.0 if suction_on else 3.0))
	if _loop_vol > 0.001:
		if not _loop.playing:
			_loop.play()
		_loop.volume_db = linear_to_db(_loop_vol * maxf(0.0001, _sfx_vol())) - 14.0
		_loop.pitch_scale = lerpf(_loop.pitch_scale, suction_pitch, clampf(delta * 4.0, 0.0, 1.0))
	elif _loop.playing:
		_loop.stop()
	_sand_vol = move_toward(_sand_vol, 1.0 if pour_on else 0.0, delta * (7.0 if pour_on else 4.0))
	if _sand_vol > 0.001:
		if not _sand.playing:
			_sand.play()
		_sand.volume_db = linear_to_db(_sand_vol * maxf(0.0001, _sfx_vol())) - 5.0
		_sand.pitch_scale = lerpf(_sand.pitch_scale, pour_pitch, clampf(delta * 5.0, 0.0, 1.0))
	elif _sand.playing:
		_sand.stop()


# ── 합성 ──────────────────────────────────────────────────
func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


## 사인파 여러 개 + 빠른 시작 + 지수 감쇠 (noise = 섞을 잡음 비율)
func _tone(freqs: Array, dur: float, attack: float, decay: float, noise: float, amps: Array) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := minf(1.0, t / attack) * exp(-t * decay)
		var v := 0.0
		for k in freqs.size():
			v += sin(TAU * float(freqs[k]) * t) * float(amps[k])
		v += randf_range(-1.0, 1.0) * noise
		s[i] = v * env * 0.45
	return _wav(s)


func _thud() -> AudioStreamWAV:
	var n := int(RATE * 0.22)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(140.0, 55.0, minf(1.0, t / 0.12))   # 음이 뚝 떨어지며 묵직하게
		phase += TAU * f / RATE
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.25)
		var crack := lp * exp(-t * 60.0) * 0.9             # 처음 '착' 하는 부서짐
		s[i] = (sin(phase) * exp(-t * 14.0) + crack) * 0.6
	return _wav(s)


## 모래 붓는 소리(반복): 높은 '쏴아' 잡음 + 알갱이가 부딪히는 '사르르'
func _sand_loop() -> AudioStreamWAV:
	var n := int(RATE * 1.2)
	var fade := int(RATE * 0.12)
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var lo := 0.0
	var mid := 0.0
	var grain := 0.0
	for i in n + fade:
		var w := randf_range(-1.0, 1.0)
		lo = lerpf(lo, w, 0.12)
		mid = lerpf(mid, w - lo, 0.55)          # 낮은 웅웅거림을 뺀 바람 같은 소리
		if randf() < 0.012:
			grain = randf_range(0.5, 1.0)
		grain *= 0.965
		raw[i] = mid * 0.34 + randf_range(-1.0, 1.0) * grain * 0.16
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:       # 끝과 처음을 겹쳐서 이음매가 안 들리게
		var v := raw[i]
		if i < fade:
			var k := float(i) / fade
			v = raw[i] * k + raw[n + i] * (1.0 - k)
		s[i] = v
	return _wav(s, true)


## 동전 한 닢이 떨어지는 '짤랑' (맑은 쇳소리 + 살짝 늦은 두 번째 울림)
func _clink() -> AudioStreamWAV:
	var n := int(RATE * 0.34)
	var s := PackedFloat32Array()
	s.resize(n)
	# 귀가 가장 예민한 2~6kHz에 몰려 있어 수십 개가 떨어지면 따가웠음 → 아래로 한 칸 내리고 맨 위 배음은 거의 뺌 (자동 작업 25: 2~6kHz 95% → 53%, 음량 차 0.6dB)
	var fr := [1760.0, 2637.0, 3951.0, 5587.0]
	var am := [0.42, 0.5, 0.2, 0.05]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in fr.size():
			v += sin(TAU * float(fr[k]) * t) * float(am[k]) * exp(-t * (13.0 + 6.0 * k))
			var t2 := t - 0.055
			if t2 > 0.0:
				v += sin(TAU * float(fr[k]) * 1.122 * t2) * float(am[k]) * 0.55 * exp(-t2 * (15.0 + 6.0 * k))
		s[i] = v * 0.42
	return _wav(s)


## 삽: 모래에 '푹' 꽂히는 소리 (낮은 쿵 + 서걱이는 잡음)
func _dig() -> AudioStreamWAV:
	var n := int(RATE * 0.2)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += TAU * lerpf(110.0, 60.0, minf(1.0, t / 0.08)) / RATE
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.35)
		var scrape := lp * minf(1.0, t / 0.01) * exp(-t * 16.0) * 1.6
		s[i] = (sin(phase) * exp(-t * 22.0) * 0.7 + scrape) * 0.5
	return _wav(s)


## 드릴: 짧은 '드르륵' (톱니파 + 덜컥거림)
func _drill_buzz() -> AudioStreamWAV:
	var n := int(RATE * 0.14)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var saw := fmod(t * 190.0, 1.0) * 2.0 - 1.0
		var rattle := 0.6 + 0.4 * signf(sin(TAU * 38.0 * t))
		var env := minf(1.0, t / 0.008) * minf(1.0, (0.14 - t) / 0.03)
		s[i] = (saw * 0.5 + randf_range(-1.0, 1.0) * 0.25) * rattle * env * 0.35
	return _wav(s)


func _cash() -> AudioStreamWAV:
	var n := int(RATE * 0.45)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := sin(TAU * 1567.98 * t) * exp(-t * 12.0)
		if t > 0.06:
			var u := t - 0.06
			v += sin(TAU * 2093.0 * u) * exp(-u * 9.0) + sin(TAU * 3136.0 * u) * exp(-u * 14.0) * 0.4
		v += randf_range(-1.0, 1.0) * exp(-t * 30.0) * 0.25    # 동전 짤랑
		s[i] = v * 0.32
	return _wav(s)


## 올라가는 음 계단 (제단이 깨어날 때)
func _arp(notes: Array, step: float, tail: float) -> AudioStreamWAV:
	var n := int(RATE * (step * notes.size() + tail))
	var s := PackedFloat32Array()
	s.resize(n)
	for k in notes.size():
		var start := int(RATE * step * k)
		var f: float = notes[k]
		for i in range(start, n):
			var t := float(i - start) / RATE
			var env := minf(1.0, t / 0.005) * exp(-t * 3.2)
			s[i] += (sin(TAU * f * t) + sin(TAU * f * 2.0 * t) * 0.25) * env * 0.16
	return _wav(s)


func _noise(dur: float, cutoff: float, decay: float, gain: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, randf_range(-1.0, 1.0), cutoff)
		s[i] = lp * 6.0 * minf(1.0, t / 0.05) * exp(-t * decay) * gain
	return _wav(s)


## 흡입 바람: 저역 통과한 잡음 + 낮은 웅웅거림. 앞뒤를 겹쳐서 이음새 없이 반복
func _suction_loop() -> AudioStreamWAV:
	var n := RATE   # 1초
	var raw := PackedFloat32Array()
	raw.resize(n * 2)
	var lp := 0.0
	var lp2 := 0.0
	for i in n * 2:
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.18)
		lp2 = lerpf(lp2, lp, 0.3)
		raw[i] = lp2 * 2.2
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var a := float(i) / n
		var t := float(i) / RATE
		var hum := sin(TAU * 110.0 * t) * 0.12 + sin(TAU * 220.0 * t) * 0.05
		s[i] = (raw[i] * a + raw[i + n] * (1.0 - a)) * 0.5 + hum   # 크로스페이드
	return _wav(s, true)


## 시험용: 지금 어떤 곡의 몇 초인지
func music_info() -> Array:
	return [_music_name, _track()[0], _list_at.get(_music_name, [0, 0.0]), _music.map(func(p): return [p.playing, snappedf(p.volume_db, 0.1)])]
