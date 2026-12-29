extends RefCounted
# Undergrowth clustered around the trees: ferns, bushes, flowers and fallen logs.
const Nature = preload("res://nature.gd")

static func plant(kind: int, color: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == 0: # fern: arching fronds
		for f in 9:
			var a := f * TAU / 9.0 + randf() * 0.4
			var out := Vector3(cos(a), 0, sin(a))
			for i in 4:
				var t := (i + 1) / 4.0
				Nature.card(st, out * t * 0.75 + Vector3.UP * sin(t * 2.5) * 0.5, 0.42 - t * 0.2, Vector3.UP)
	elif kind == 1: # bush
		for i in 45:
			var d := Vector3(randfn(0, 1), absf(randfn(0, 1)), randfn(0, 1)).normalized()
			Nature.card(st, d * Vector3(0.8, 0.9, 0.8) * randf_range(0.4, 1.0), 0.55, (d + Vector3.UP).normalized())
	else: # flowers
		for i in 14:
			Nature.card(st, Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 0.5), randf_range(-0.6, 0.6)), 0.16, Vector3.UP)
	st.set_material(Nature.leaf_mat(Color(color)))
	return st.commit()

static func around(m, trees: Array, count: int) -> Array:
	var out: Array = []
	for i in count:
		var p: Vector3 = trees[randi() % trees.size()]
		var a := randf() * TAU
		p += Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 5.0)
		p.y = m.h(p.x, p.z)
		if p.y > 1.2:
			out.append(p)
	return out

static func add(m):
	Nature.scatter(m, plant(0, "3f7a26"), around(m, m.trees, 7000), 0.6, 1.3, 42.0)
	Nature.scatter(m, plant(1, "2c5a22"), around(m, m.trees, 3500), 0.5, 1.4, 55.0)
	for c in ["e8e4c8", "d8b32a", "8a5ac8"]:
		Nature.scatter(m, plant(2, c), around(m, m.trees, 500), 0.7, 1.1, 32.0)
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.2
	log_mesh.bottom_radius = 0.27
	log_mesh.height = 2.8
	log_mesh.radial_segments = 9
	log_mesh.material = Nature.wood_mat(Color("4a3a28"))
	var st := SurfaceTool.new()
	st.append_from(log_mesh, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.2, 0)))
	st.set_material(log_mesh.material)
	Nature.scatter(m, st.commit(), around(m, m.trees, 600), 0.7, 1.2, 60.0)

static func oak() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var part := CylinderMesh.new()
	part.top_radius = 0.22
	part.bottom_radius = 0.48
	part.height = 3.4
	part.radial_segments = 10
	st.append_from(part, 0, Transform3D(Basis(), Vector3(0, 1.6, 0)))
	for i in 5:
		var b := Basis(Vector3.UP, i * TAU / 5.0) * Basis(Vector3.RIGHT, 0.75)
		var limb := CylinderMesh.new()
		limb.top_radius = 0.05
		limb.bottom_radius = 0.17
		limb.height = 2.6
		limb.radial_segments = 6
		st.append_from(limb, 0, Transform3D(b, Vector3(0, 3.0, 0) + b.y * 1.2))
	st.set_material(Nature.wood_mat(Color("4a382a")))
	var mesh := st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 150:
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		Nature.card(st, Vector3(0, 4.7, 0) + d * Vector3(2.9, 1.7, 2.9) * randf_range(0.45, 1.0), 1.15, (d + Vector3.UP * 0.5).normalized())
	st.set_material(Nature.leaf_mat(Color("3c6420")))
	return st.commit(mesh)

static func forest_extra(m):
	var spots: Array = m.forest(1300, 16.0)
	m.trees.append_array(spots)
	Nature.scatter(m, oak(), spots, 0.75, 1.25, 110.0)

# kind 0 birch, 1 palm, 2 dead tree
static func special(kind: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.1
	trunk.bottom_radius = 0.24
	trunk.height = 5.4
	trunk.radial_segments = 9
	st.append_from(trunk, 0, Transform3D(Basis(), Vector3(0, 2.6, 0)))
	if kind == 2:
		for i in 7:
			var b := Basis(Vector3.UP, i * 2.3) * Basis(Vector3.RIGHT, randf_range(0.6, 1.2))
			var limb := CylinderMesh.new()
			limb.top_radius = 0.01
			limb.bottom_radius = 0.08
			limb.height = 1.8
			limb.radial_segments = 5
			st.append_from(limb, 0, Transform3D(b, Vector3(0, 2.4 + i * 0.4, 0) + b.y * 0.8))
	st.set_material(Nature.wood_mat(Color(["d8d4c8", "8a6a44", "6a6258"][kind])))
	var mesh := st.commit()
	if kind == 2:
		return mesh
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind == 0:
		for i in 90:
			var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
			Nature.card(st, Vector3(0, 4.8, 0) + d * Vector3(1.4, 2.0, 1.4) * randf_range(0.4, 1.0), 0.85, (d + Vector3.UP * 0.4).normalized())
	else:
		for f in 10:
			var a := f * TAU / 10.0
			for i in 6:
				var t := (i + 1) / 6.0
				Nature.card(st, Vector3(cos(a) * t * 2.6, 5.3 + sin(t * 2.6) * 0.9 - t * 0.5, sin(a) * t * 2.6), 1.05 - t * 0.5, Vector3.UP)
	st.set_material(Nature.leaf_mat(Color(["8ab830", "3f7a28"][kind])))
	return st.commit(mesh)

static func more_trees(m):
	var groups := [m.forest(700, 14.0), m.forest(2500, 4.0).filter(func(p): return p.y < 4.0), m.forest(300, 24.0)]
	for kind in 3:
		m.trees.append_array(groups[kind])
		Nature.scatter(m, special(kind), groups[kind], 0.7, 1.15, 100.0)

# Dense groves: pines in the north, autumn woods in the south, mixed elsewhere.
static func groves(m):
	var north: Array = []
	var south: Array = []
	var mixed: Array = []
	for centre in m.forest(60, 16.0):
		for i in 55:
			var p: Vector3 = centre + Vector3(randfn(0, 1), 0, randfn(0, 1)) * 11.0
			p.y = m.h(p.x, p.z)
			if p.y > 2.0 and p.y < 24.0 and Vector2(p.x, p.z).length() > 30.0:
				(north if p.z < -200.0 else (south if p.z > 200.0 else mixed)).append(p)
	for set_of in [[north, Nature.tree(true)], [south, Nature.tree(false, "c8641c")], [mixed, oak()]]:
		m.trees.append_array(set_of[0])
		if not set_of[0].is_empty():
			Nature.scatter(m, set_of[1], set_of[0], 0.6, 1.2, 110.0)
