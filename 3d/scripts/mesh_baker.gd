class_name MeshBaker
extends RefCounted
## 가만히 있는 장식 메시들을 재질별로 한 덩어리로 합침 (그리기 호출 줄이기 — 12/17 최적화)
## 상자·원기둥 수십 개로 만든 건물이 메시 하나(재질 수만큼 면)로 바뀜. 재질은 그대로 공유하므로
## 재질 색·빛을 바꾸는 연출(마우스 올리면 금색 테두리, 용광로 불빛)은 그대로 동작.


## root 아래 MeshInstance3D를 합침. skip에 든 노드(와 그 아래)는 그대로 둠 (보였다 숨었다 하는 것들)
static func bake(root: Node3D, skip: Array = []) -> int:
	var groups := {}          # Material -> SurfaceTool
	var order: Array = []
	var done: Array = []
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
