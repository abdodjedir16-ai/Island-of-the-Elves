extends RefCounted
# Irregular rocks and splinters, curved tent, and animal faces.
static func flat(c: Color, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func put(p: Node3D, mesh: Mesh, mat: Material, pos: Vector3, sc := Vector3.ONE) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = mat
	o.position = pos
	o.scale = sc
	p.add_child(o)
	return o

# A noisy sphere of radius 1: no straight edges, different every time.
static func lump(rough := 0.35) -> ArrayMesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 11
	s.rings = 7
	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.9
	var arr := s.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in arr[Mesh.ARRAY_INDEX]:
		st.add_vertex(v[k] * (1.0 + noise.get_noise_3dv(v[k]) * rough * 2.0))
	st.index()
	st.generate_normals()
	return st.commit()

static func splinter(size: float) -> ArrayMesh:
	var pts := [Vector3(0, 0, -2.2), Vector3(0.5, 0, 0.2), Vector3(-0.4, 0.15, 0), Vector3(0.1, -0.25, 0.5), Vector3(-0.1, 0.05, 1.6)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [[0, 1, 2], [0, 3, 1], [0, 2, 3], [4, 2, 1], [4, 1, 3], [4, 3, 2]]:
		for k in f:
			st.add_vertex(pts[k] * size)
	st.generate_normals()
	return st.commit()

static func campfire(n: Node3D):
	for i in 14:
		var a := i * TAU / 14.0 + randf_range(-0.1, 0.1)
		var c := Color("6d6a64").darkened(randf() * 0.35)
		var o := put(n, lump(), flat(c), Vector3(cos(a) * 0.62, 0.07, sin(a) * 0.62), Vector3(randf_range(0.11, 0.17), randf_range(0.08, 0.12), randf_range(0.1, 0.15)))
		o.rotation.y = randf() * TAU

static func arch(u: float, z: float) -> Vector3:
	var sag := 1.0 - 0.09 * absf(sin((z + 1.4) / 1.4 * PI)) + 0.012 * sin(u * 17.0 + z * 5.0)
	return Vector3(u * 1.35, (1.0 - pow(absf(u), 2.4)) * 1.55 * sag, z)

static func tent(n: Node3D):
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var a := i / 8.0 - 1.0
		var b := (i + 1) / 8.0 - 1.0
		for j in 12:
			var z := -1.4 + j * 2.8 / 12.0
			var y := z + 2.8 / 12.0
			for p in [arch(a, z), arch(b, z), arch(a, y), arch(b, z), arch(b, y), arch(a, y)]:
				st.add_vertex(p)
		# back wall, and front flaps that leave an opening
		for z in [-1.4, 1.4]:
			if z < 0.0 or absf(a + b) > 0.8:
				for p in [Vector3(arch(a, z).x, 0, z), arch(a, z), arch(b, z), Vector3(arch(a, z).x, 0, z), arch(b, z), Vector3(arch(b, z).x, 0, z)]:
					st.add_vertex(p)
	st.index()
	st.generate_normals()
	var cloth := flat(Color("9a8456"))
	var weave := NoiseTexture2D.new()
	weave.noise = FastNoiseLite.new()
	weave.noise.frequency = 0.25
	weave.as_normal_map = true
	cloth.normal_enabled = true
	cloth.normal_texture = weave
	cloth.uv1_triplanar = true
	put(n, st.commit(), cloth, Vector3.ZERO)
	var pole := flat(Color("3a2a1a"))
	var seg = load("res://hands.gd")
	for z in [-1.4, 0.0, 1.4]:
		for i in 12:
			seg.seg(n, arch(i / 6.0 - 1.0, z) * 1.01, arch((i + 1) / 6.0 - 1.0, z) * 1.01, 0.025, pole)
	var bed := CapsuleMesh.new()
	bed.radius = 0.3
	bed.height = 2.1
	put(n, bed, flat(Color("7a2f28")), Vector3(-0.35, 0.08, -0.15), Vector3(1.2, 1, 0.35)).rotation.x = PI / 2
	put(n, lump(0.08), flat(Color("d8d0bc")), Vector3(-0.35, 0.17, -1.0), Vector3(0.28, 0.09, 0.18))
	load("res://sleep.gd").mark(n, Vector3(-0.35, 0.1, -0.15), 2.6)

static func face(body: Node3D, kind: String):
	# [eye x, eye y, eye z, nose y, nose z, ear y, ear z]
	var f: Array = {"deer": [0.075, 1.78, 1.05, 1.62, 1.235, 2.0, 0.88], "wolf": [0.062, 1.17, 1.12, 1.04, 1.275, 1.37, 0.98], "rabbit": [0.13, 1.92, 1.02, 1.77, 1.27, 2.2, 0.85]}[kind]
	var dark := flat(Color("0c0806"), 0.15)
	for s in [-1.0, 1.0]:
		put(body, lump(0.0), flat(Color("e0a52a"), 0.3), Vector3(s * f[0], f[1], f[2]), Vector3.ONE * 0.018)
		put(body, lump(0.0), dark, Vector3(s * (f[0] + 0.009), f[1], f[2] + 0.008), Vector3.ONE * 0.01)
		put(body, lump(0.0), dark, Vector3(s * 0.025, f[3], f[4] + 0.02), Vector3.ONE * 0.012)
		var ear := CylinderMesh.new()
		ear.top_radius = 0.0
		ear.bottom_radius = 0.07
		ear.height = 0.42 if kind == "rabbit" else 0.17
		put(body, ear, flat(Color("8a6a52")), Vector3(s * 0.12, f[5], f[6]), Vector3(1, 1, 0.45)).rotation.z = -s * 0.3
	put(body, lump(0.05), dark, Vector3(0, f[3], f[4]), Vector3(0.05, 0.035, 0.035))
	put(body, lump(0.0), flat(Color("3a1614")), Vector3(0, f[3] - 0.08, f[4] - 0.07), Vector3(0.065, 0.012, 0.07))

static func mane(body: Node3D):
	for i in 40:
		var a := randf() * TAU
		var o := put(body, lump(0.5), flat(Color("6a3c14").darkened(randf() * 0.3)), Vector3(cos(a) * randf_range(0.18, 0.28), 1.12 + sin(a) * 0.27, randf_range(0.65, 0.95)), Vector3(0.1, 0.16, 0.09))
		o.rotation.z = a - PI / 2
