class_name MeshBaker
extends RefCounted
## 가만히 있는 장식 메시들을 재질별로 한 덩어리로 합침 (그리기 호출 줄이기 — 12/17 최적화)
## 상자·원기둥 수십 개로 만든 건물이 메시 하나(재질 수만큼 면)로 바뀜. 재질은 그대로 공유하므로
## 재질 색·빛을 바꾸는 연출(마우스 올리면 금색 테두리, 용광로 불빛)은 그대로 동작.


## root 아래 MeshInstance3D를 합침. skip에 든 노드(와 그 아래)는 그대로 둠 (보였다 숨었다 하는 것들)
## same_look = true면 모양이 같은 재질(색·그림·투명 등)끼리도 하나로 묶음 — 모델 파일마다 재질이 따로라
## 장식 60개가 재질 100개 넘게 나뉘던 것 (12/18). 재질을 바꾸는 연출이 있는 곳(작업장)에선 쓰지 말 것
static func bake(root: Node3D, skip: Array = [], same_look := false) -> int:
	var groups := {}          # Material -> SurfaceTool
	var order: Array = []
	var done: Array = []
	_alias = {}
	_same = same_look
	_collect(root, root, Transform3D.IDENTITY, skip, groups, order, done, true)
	if done.size() < 2:
		return 0
	var am := ArrayMesh.new()
	for mat in order:
		var st: SurfaceTool = groups[mat]
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	for mi in done:
		var m: MeshInstance3D = mi
		m.get_parent().remove_child(m)
		m.queue_free()
	var out := MeshInstance3D.new()
	out.name = "Baked"
	out.mesh = am
	root.add_child(out)
	return done.size()


static func _collect(root: Node3D, n: Node, xf: Transform3D, skip: Array, groups: Dictionary, order: Array, done: Array, vis: bool) -> void:
	for c in n.get_children():
		if c in skip:
			continue
		if not (c is Node3D):
			continue
		var c3: Node3D = c
		var cxf := xf * c3.transform
		var cvis := vis and c3.visible
		if c is MeshInstance3D and cvis:
			var mi: MeshInstance3D = c
			if mi.mesh != null and mi.get_child_count() == 0:
				for s in mi.mesh.get_surface_count():
					var mat: Material = mi.material_override
					if mat == null:
						mat = mi.get_surface_override_material(s)
					if mat == null:
						mat = mi.mesh.surface_get_material(s)
					if mat == null and mi.mesh is PrimitiveMesh:
						mat = (mi.mesh as PrimitiveMesh).material
					if mat == null:
						mat = _default_mat()
					if _same:
						mat = _canon(mat)
					if not groups.has(mat):
						var st := SurfaceTool.new()
						st.begin(Mesh.PRIMITIVE_TRIANGLES)
						groups[mat] = st
						order.append(mat)
					(groups[mat] as SurfaceTool).append_from(mi.mesh, s, cxf)
				done.append(mi)
				continue
		_collect(root, c, cxf, skip, groups, order, done, cvis)


static var _def: StandardMaterial3D = null

static func _default_mat() -> StandardMaterial3D:
	if _def == null:
		_def = StandardMaterial3D.new()
	return _def


static var _alias := {}      # 모양 열쇠 -> 처음 본 재질
static var _same := false

static func _canon(mat: Material) -> Material:
	if not (mat is BaseMaterial3D):
		return mat
	var b: BaseMaterial3D = mat
	var tex := b.albedo_texture
	var key := "%s|%s|%s|%.2f|%.2f|%d|%d|%s|%s" % [b.albedo_color.to_html(), str(tex.get_rid()) if tex else "-",
		b.vertex_color_use_as_albedo, b.metallic, b.roughness, b.transparency, b.cull_mode,
		b.emission_enabled, b.emission.to_html() if b.emission_enabled else "-"]
	if not _alias.has(key):
		_alias[key] = mat
	return _alias[key]


## Kenney 모델(Food Kit·Nature Kit) 재질은 metallic 1이라 사막 하늘을 비춰 회색·거무스름하게 보였음 (12/21)
## → 금속 0 사본으로 바꿔 끼움 (같은 재질은 사본 하나를 같이 씀 — 합치기도 그대로 됨)
static var _mat_fix := {}

static func unmetal(n: Node) -> void:
	for c in n.get_children():
		unmetal(c)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			if m is BaseMaterial3D and (m as BaseMaterial3D).metallic > 0.5:
				if not _mat_fix.has(m):
					var d: BaseMaterial3D = m.duplicate()
					d.metallic = 0.0
					d.roughness = 0.8
					_mat_fix[m] = d
				mi.set_surface_override_material(k, _mat_fix[m])


## 외곽선 (12/23 사용자: 건물이 밋밋해서 눈에 안 띔). 같은 자리 꼭짓점의 법선을 평균 내어 부풀린 뒤 뒷면만 그림
## (그냥 재질 grow만 쓰면 상자 모서리마다 선이 끊어짐)
static var _outline_mat: ShaderMaterial = null

static func add_outline(n: Node) -> void:
	for c in n.get_children():
		if String(c.name) != "Outline":
			add_outline(c)
	if not (n is MeshInstance3D) or (n as MeshInstance3D).mesh == null or n.has_node("Outline"):
		return
	var src: Mesh = (n as MeshInstance3D).mesh
	var ids := {}
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var idx := PackedInt32Array()
	for s in src.get_surface_count():
		var own := (n as MeshInstance3D).get_active_material(s)
		if own and own.has_meta("no_outline"):      # 불꽃에는 검은 선을 안 두름 (12/26)
			continue
		var a := src.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_NORMAL] == null:
			continue
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var remap := PackedInt32Array()
		remap.resize(vs.size())
		for i in vs.size():
			var key := (vs[i] * 200.0).round()
			if not ids.has(key):
				ids[key] = pos.size()
				pos.append(vs[i])
				nor.append(Vector3.ZERO)
			remap[i] = ids[key]
			nor[remap[i]] += ns[i]
		if a[Mesh.ARRAY_INDEX] != null:
			for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
				idx.append(remap[i])
		else:
			for i in vs.size():
				idx.append(remap[i])
	if idx.is_empty():
		return
	for i in pos.size():
		nor[i] = nor[i].normalized()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if _outline_mat == null:
		# 뒷면만 부풀려 그리되 카메라에서 조금 뒤로 밀어서, 안쪽 주름·얇은 판에는 선이 안 생기고 바깥 윤곽만 남음
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, cull_front, skip_vertex_transform, shadows_disabled;\nuniform float w = 0.02;\nvoid vertex(){ vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * (NORMAL + vec3(0.0001))); v += n * max(w, length(v) * 0.0015); VERTEX = v + normalize(v) * 0.45; NORMAL = n; }\nvoid fragment(){ ALBEDO = vec3(0.05, 0.02, 0.01); }"
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = sh
	var o := MeshInstance3D.new()
	o.name = "Outline"
	o.mesh = am
	o.material_override = _outline_mat
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(o)
