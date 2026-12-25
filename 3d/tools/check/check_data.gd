extends Node
## 게임 데이터 검사: 빠진 그림·끊어진 연결·글꼴에 없는 글자를 찾음. 실행은 bash 3d/tools/check/run.sh
var bad := 0
var warn := 0

func no(msg: String) -> void:
	bad += 1
	print("[문제] ", msg)

func maybe(msg: String) -> void:
	warn += 1
	print("[참고] ", msg)

func ids(list: Array, name: String) -> Array:
	var out := []
	for e in list:
		if out.has(e["id"]): no("%s: id 중복 %s" % [name, e["id"]])
		out.append(e["id"])
	return out


func _ready() -> void:
	var G = GameState
	var src := {}
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			src[f] = FileAccess.get_file_as_string("res://scripts/" + f)
	var all := "\n".join(src.values())

	# 만화
	for id in Comics.DATA:
		var ps: Array = Comics.DATA[id]
		if ps.is_empty(): no("만화 %s: 컷 없음" % id)
		for i in ps.size():
			if not ResourceLoader.exists(ps[i]["image"]): no("만화 %s %d컷: 그림 없음 %s" % [id, i + 1, ps[i]["image"]])
			if String(ps[i]["text"]).strip_edges() == "": no("만화 %s %d컷: 글 없음" % [id, i + 1])
			if not ps[i].has("speaker"): no("만화 %s %d컷: speaker 없음" % [id, i + 1])
	var pics := []
	for id in Comics.DATA:
		for q in Comics.DATA[id]: pics.append(String(q["image"]).get_file().get_basename())
	for k in Comics.KEEP:
		if not pics.has(k) and not all.contains("/%s.png" % k): maybe("KEEP %s: 쓰는 만화가 없음" % k)
	for t in Comics.AFTER:
		if all.count('"%s"' % t) < 2: no("엔딩 뒤 대사의 원래 글이 없어짐: %s" % String(t).left(30))

	# 이벤트·이야기·사진
	var ev := ids(G.EVENTS, "EVENTS")
	for e in G.EVENTS:
		if not Comics.has_comic(e["id"]): no("이벤트 %s: 만화 없음" % e["id"])
		if e["need"].has("costume") and not G.COSTUMES.has(e["need"]["costume"]): no("이벤트 %s: 없는 옷 %s" % [e["id"], e["need"]["costume"]])
		if int(e["need"].get("affection", 0)) >= G.AFFECTION_LEVELS.size() or int(e["need"].get("affection_sek", 0)) >= G.AFFECTION_LEVELS.size(): no("이벤트 %s: 닿을 수 없는 하트" % e["id"])
	var gal = load("res://scripts/gallery.gd")
	for s in gal.STORY:
		if not Comics.has_comic(s[0]): no("갤러리 %s: 만화 없음" % s[0])
	for i in G.PHOTOS.size():
		if not Comics.has_comic("ph_%d" % (i + 1)): no("사진 ph_%d 만화 없음" % (i + 1))
	var known: Array = ev + gal.STORY.map(func(s): return s[0])
	for id in Comics.DATA:
		if not known.has(id) and not String(id).begins_with("ph_") and not all.contains('"%s"' % id.rstrip("0123456789")) and all.count('"%s"' % id) < 2: maybe("만화 %s: 부르는 곳을 못 찾음" % id)

	# 업적
	ids(G.ACHIEVEMENTS, "ACHIEVEMENTS")
	var icons: Dictionary = load("res://scripts/hud.gd").ACH_ICON
	for a in G.ACHIEVEMENTS:
		if not all.contains('add_stat("%s"' % a["stat"]) and not all.contains('set_stat("%s"' % a["stat"]): no("업적 %s: 아무도 안 올리는 기록 %s" % [a["id"], a["stat"]])
		if not icons.has(a["stat"]): no("업적 %s: 아이콘 없음 (%s)" % [a["id"], a["stat"]])
		if a["reward"].has("costume") and not G.COSTUMES.has(a["reward"]["costume"]): no("업적 %s: 없는 옷" % a["id"])

	# 선물·도감·옷·건물·스킬·상점
	for c in G.CRAFTS:
		if G.CRAFTS[c]["kind"] == "gift" and not ResourceLoader.exists("res://assets/ui/craft/%s.png" % c): no("선물 %s: 그림 없음" % c)
	for d in ids(G.DEX, "DEX"):
		if not ResourceLoader.exists("res://assets/ui/dex/%s.png" % d): no("도감 %s: 그림 없음" % d)
	for c in G.COSTUMES:
		if not G.COSTUME_ORDER.has(c): no("옷 %s: 순서표에 없음" % c)
		G.equipped[G.COSTUMES[c]["target"]] = c
		var im: String = G.costume_image(G.COSTUMES[c]["target"])
		if G.COSTUMES[c]["target"] == "cat" and c != "cat_default":      # 고양이마다 한 장씩
			for i in 5:
				if not ResourceLoader.exists("res://assets/partner/outfits/%s_%d.png" % [c, i + 1]): no("옷 %s: %d번 고양이 그림 없음" % [c, i + 1])
		elif not String(c).ends_with("_default") and (im == "" or not ResourceLoader.exists(im)): no("옷 %s: 그림 없음 %s" % [c, im])
	for b in G.BUILD_ORDER:
		if not G.BUILDINGS.has(b): no("건물 %s 없음" % b)
	for g in G.GOODS:
		if String(g["id"]).begins_with("bp_") and not G.BUILDINGS.has(String(g["id"]).trim_prefix("bp_")): no("상점 %s: 없는 건물" % g["id"])
		if g["gate"] != "" and all.count(String(g["gate"]).trim_prefix("q_")) < 2: no("상점 %s: 없는 과제 %s" % [g["id"], g["gate"]])
	for s in G.SKILLS:
		for r in G.SKILLS[s]["req"]:
			if not G.SKILLS.has(r): no("스킬 %s: 없는 앞 스킬 %s" % [s, r])
	for u in G.UPGRADE_ORDER:
		if not G.UPGRADES.has(u): no("업그레이드 %s 없음" % u)

	# 방금 한 말을 또 하지 않는지 (자동 작업 135·136)
	for n in range(1, 13):
		var words := range(n).map(func(k): return "말%d" % k)
		var said := []
		for k in 300:
			said.append(G.fresh_pick(words, "검사%d" % n))
			var near := mini(5, n - 1)
			if said.slice(maxi(0, said.size() - 1 - near), said.size() - 1).has(said[-1]): no("말 고르기: %d개 중에서 최근 %d마디 안에 되풀이" % [n, near])
		if n > 1 and words.any(func(w): return not said.has(w)): no("말 고르기: %d개 중 안 나오는 말" % n)

	# 코드에 적힌 그림·소리 경로
	var re := RegEx.create_from_string('"(res://[^"%]+\\.[a-z0-9]+)"')
	for f in src:
		for m in re.search_all(src[f]):
			if not ResourceLoader.exists(m.get_string(1)) and not FileAccess.file_exists(m.get_string(1)): no("%s: 없는 파일 %s" % [f, m.get_string(1)])

	# 글꼴에 없는 글자 (네모로 보임)
	var fonts := {}
	for f in DirAccess.get_files_at("res://assets/fonts"):
		if f.ends_with(".ttf") or f.ends_with(".otf"): fonts[f] = load("res://assets/fonts/" + f)
	var lit := RegEx.create_from_string('"((?:[^"\\\\]|\\\\.)*)"')
	var miss := {}
	for f in src:
		for line in String(src[f]).split("\n"):
			if line.strip_edges().begins_with("#"): continue
			for m in lit.search_all(line):
				for ch in m.get_string(1):
					if ch.unicode_at(0) < 128: continue
					for fn in fonts:
						if not fonts[fn].has_char(ch.unicode_at(0)):
							var k := "%s  %s" % [ch, fn]
							miss[k] = (miss.get(k, []) as Array) + ([f] if not (miss.get(k, []) as Array).has(f) else [])
	for k in miss:
		no("글꼴에 없는 글자 %s ← %s" % [k, ", ".join(miss[k])])

	print("검사 끝: 문제 %d, 참고 %d (만화 %d, 이벤트 %d, 업적 %d)" % [bad, warn, Comics.DATA.size(), G.EVENTS.size(), G.ACHIEVEMENTS.size()])
	get_tree().quit(1 if bad else 0)
