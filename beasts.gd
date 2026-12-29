extends RefCounted
# Horse and buffalo: smooth lofted body, jointed legs and faces.
const Shapes = preload("res://shapes.gd")

# rings: [z, y, half width, half height], tail to nose.
static func loft(rings: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings:
		for i in 15:
			var a := i / 14.0 * TAU
			st.add_vertex(Vector3(cos(a) * r[2], r[1] + sin(a) * r[3], r[0]))
	for j in rings.size() - 1:
		for i in 14:
			var a := j * 15 + i
			for k in [a, a + 1, a + 15, a + 1, a + 16, a + 15]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()

static func build(body: Node3D, kind: String) -> Array:
	var horse := kind == "horse"
	var coat := Shapes.flat(Color("7a4420") if horse else Color("2e221a"), 0.85)
	var dark := Shapes.flat(Color("140d08"), 0.6)
	var rings: Array
	if horse:
		rings = [[-0.95, 1.25, 0.02, 0.02], [-0.85, 1.25, 0.24, 0.27], [-0.5, 1.22, 0.33, 0.37], [0.0, 1.15, 0.31, 0.34], [0.45, 1.22, 0.32, 0.4], [0.72, 1.42, 0.2, 0.34], [0.95, 1.75, 0.12, 0.22], [1.08, 1.98, 0.13, 0.17], [1.25, 1.93, 0.12, 0.14], [1.45, 1.78, 0.085, 0.09], [1.55, 1.72, 0.01, 0.01]]
	else:
		rings = [[-1.05, 1.15, 0.02, 0.02], [-0.95, 1.15, 0.3, 0.32], [-0.5, 1.15, 0.4, 0.43], [0.0, 1.18, 0.45, 0.5], [0.45, 1.38, 0.5, 0.68], [0.75, 1.32, 0.38, 0.5], [0.95, 1.18, 0.23, 0.3], [1.2, 1.2, 0.25, 0.27], [1.45, 1.02, 0.17, 0.18], [1.56, 0.96, 0.01, 0.01]]
	Shapes.put(body, loft(rings), coat, Vector3.ZERO)
	var eye := Vector3(0.12, 2.0, 1.22) if horse else Vector3(0.22, 1.3, 1.26)
	var nose := Vector3(0.05, 1.74, 1.52) if horse else Vector3(0.09, 0.99, 1.53)
	for s in [-1.0, 1.0]:
		Shapes.put(body, Shapes.lump(0.0), dark, Vector3(s * eye.x, eye.y, eye.z), Vector3.ONE * 0.035)
		Shapes.put(body, Shapes.lump(0.0), dark, Vector3(s * nose.x, nose.y, nose.z), Vector3.ONE * 0.025)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.06
		cone.height = 0.2
		Shapes.put(body, cone, coat, Vector3(s * 0.11, 2.17, 1.08) if horse else Vector3(s * 0.3, 1.45, 1.1)).rotation.z = -s * (0.25 if horse else 1.3)
		if not horse: # curved horns
			var seg = load("res://hands.gd")
			var horn := Shapes.flat(Color("cfc3a4"), 0.5)
			var pts := [Vector3(s * 0.18, 1.44, 1.16), Vector3(s * 0.42, 1.42, 1.16), Vector3(s * 0.55, 1.56, 1.18), Vector3(s * 0.52, 1.74, 1.24)]
			for i in 3:
				seg.seg(body, pts[i], pts[i + 1], 0.065 - i * 0.018, horn)
	for i in 14: # mane or shaggy shoulders, then tail
		var t := i / 13.0
		var at := Vector3(0, lerpf(1.55, 2.12, t), lerpf(0.55, 1.05, t)) if horse else Vector3(randf_range(-0.3, 0.3), randf_range(1.5, 1.95), randf_range(0.2, 0.8))
		Shapes.put(body, Shapes.lump(0.5), dark if horse else coat, at, Vector3(0.05, 0.14, 0.11) if horse else Vector3(0.2, 0.17, 0.2))
	for i in 6:
		Shapes.put(body, Shapes.lump(0.4), dark, Vector3(0, 1.32 - i * 0.14, -0.98 - sin(i * 0.5) * 0.12), Vector3(0.08, 0.14, 0.08))
	var legs: Array = []
	var thick := 1.0 if horse else 1.35
	for f in [[-1.0, 0.55], [1.0, 0.55], [-1.0, -0.65], [1.0, -0.65]]:
		var hip := Node3D.new()
		hip.position = Vector3(f[0] * 0.21 * thick, 1.05, f[1])
		body.add_child(hip)
		for part in [[0.11, 0.065, 0.55, -0.27], [0.065, 0.048, 0.5, -0.76]]:
			var c := CylinderMesh.new()
			c.top_radius = part[0] * thick
			c.bottom_radius = part[1] * thick
			c.height = part[2]
			Shapes.put(hip, c, coat, Vector3(0, part[3], 0))
		Shapes.put(hip, Shapes.lump(0.05), dark, Vector3(0, -1.0, 0.02), Vector3(0.08, 0.06, 0.1) * thick)
		legs.append(hip)
	return legs
