extends RefCounted

static func noise_tex(freq: float, normal = false) -> NoiseTexture2D:
	var t = NoiseTexture2D.new()
	var n = FastNoiseLite.new()
	n.frequency = freq
	t.noise = n
	t.seamless = true
	t.as_normal_map = normal
	t.bump_strength = 6.0
	return t

static func leaf_mat(base: Color) -> ShaderMaterial:
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(base, 0.0))
	for i in 34:
		var c := Vector2(randf_range(24, 104), randf_range(24, 104))
		var ang := randf() * TAU
		var color := base.lightened(randf() * 0.3).darkened(randf() * 0.25)
		for x in range(-22, 23):
			var half := 8.5 * (1.0 - pow(x / 22.0, 2.0)) * (1.0 - x / 70.0)
			for y in range(-int(half), int(half) + 1):
				var q := c + Vector2(x, y).rotated(ang)
				var shade := color.lightened(0.3) if y == 0 else (color if y > 0 else color.darkened(0.12))
				img.set_pixel(clampi(int(q.x), 0, 127), clampi(int(q.y), 0, 127), shade)
	img.generate_mipmaps()
	var s = Shader.new()
	s.code = "shader_type spatial; render_mode cull_disabled; uniform sampler2D t : source_color; varying float tint;
void vertex(){ tint=.78+.42*fract(sin(dot(floor(MODEL_MATRIX[3].xz*3.1),vec2(12.9,78.2)))*437.5);vec3 w=MODEL_MATRIX[3].xyz; float k=clamp(VERTEX.y*.25,0.,1.)*(1.+.9*max(0.,sin(TIME*.35+w.x*.03+w.z*.02))); VERTEX.x+=sin(TIME*1.6+w.x+VERTEX.y)*.09*k; VERTEX.z+=cos(TIME*1.3+w.z+VERTEX.x)*.06*k; VERTEX.y+=sin(TIME*4.5+VERTEX.x*3.+VERTEX.z*3.+w.x)*.025*k;} void fragment(){vec4 c=texture(t,UV); ALBEDO=c.rgb; ALPHA=c.a; ALPHA_SCISSOR_THRESHOLD=.4; ROUGHNESS=.75; ALBEDO*=tint; BACKLIGHT=c.rgb*.6*tint;}"
	var m = ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("t", ImageTexture.create_from_image(img))
	return m

static func card(st: SurfaceTool, p: Vector3, size: float, normal: Vector3):
	var b = Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
	for half in [0.0, 0.5]:
		for o in [Vector2(0, 0), Vector2(0.5, 0), Vector2(0, 1), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1)]:
			var uv: Vector2 = o + Vector2(half, 0)
			var fold := (0.5 - absf(uv.x - 0.5)) * 0.45
			st.set_uv(uv)
			st.set_normal(normal)
			st.add_vertex(p + b * Vector3(uv.x - 0.5, 0.5 - uv.y, fold) * size)

static func tree(pine: bool, leaf = "", wood = "5b4330") -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk = CylinderMesh.new()
	trunk.top_radius = 0.07
	trunk.bottom_radius = 0.3
	trunk.height = 5.0
	trunk.radial_segments = 12
	st.append_from(trunk, 0, Transform3D(Basis(), Vector3(0, 2.4, 0)))
	if not pine:
		var branch = CylinderMesh.new()
		branch.top_radius = 0.03
		branch.bottom_radius = 0.11
		branch.height = 2.0
		branch.radial_segments = 6
		for i in 6:
			var b = Basis(Vector3.UP, i * 1.1) * Basis(Vector3.RIGHT, 0.9)
			st.append_from(branch, 0, Transform3D(b, Vector3(0, 2.6 + i * 0.3, 0) + b.y * 0.9))
	var bark = wood_mat(Color(wood))
	st.set_material(bark)
	var mesh = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 90:
		if pine:
			var t = randf()
			var a = randf() * TAU
			var r = (1.0 - t) * 1.8 * sqrt(randf_range(0.2, 1.0)) + 0.1
			card(st, Vector3(cos(a) * r, 1.6 + t * 4.4, sin(a) * r), 0.95 - t * 0.45, Vector3(cos(a), 0.7, sin(a)).normalized())
		else:
			var d = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
			card(st, Vector3(0, 4.6, 0) + d * Vector3(2.1, 1.5, 2.1) * randf_range(0.5, 1.0), 1.0, (d + Vector3.UP * 0.4).normalized())
	st.set_material(leaf_mat(Color(leaf) if leaf != "" else (Color("23461f") if pine else Color("4d7a28"))))
	return st.commit(mesh)

static func scatter(parent: Node, mesh: Mesh, spots: Array, lo: float, hi: float, see: float):
	var cells = {}
	for p in spots:
		var key = Vector2i(floori(p.x / 80.0), floori(p.z / 80.0))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(p)
	for key in cells:
		var center = Vector3((key.x + 0.5) * 80.0, 0, (key.y + 0.5) * 80.0)
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells[key].size()
		for i in cells[key].size():
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(lo, hi)), cells[key][i] - center))
		var mi = MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = center
		mi.visibility_range_end = see * (1.35 if see >= 90.0 else 0.9) + 30.0
		parent.add_child(mi)

static func fruit(mesh: ArrayMesh, center: Vector3, radius: float, size: float, color: Color) -> ArrayMesh:
	var ball = SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 5
	ball.rings = 3
	var st = SurfaceTool.new()
	for i in 22:
		var d = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		st.append_from(ball, 0, Transform3D(Basis(), center + d * Vector3(radius, radius * 0.75, radius)))
	var mt = StandardMaterial3D.new()
	mt.albedo_color = color
	mt.roughness = 0.35
	st.set_material(mt)
	return st.commit(mesh)

static func grass() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var p := Vector3(randfn(0, 0.22), 0, randfn(0, 0.22))
		var a := randf() * TAU
		var side := Vector3(cos(a), 0, sin(a)) * randf_range(0.012, 0.022)
		var bend := Vector3(-sin(a), 0, cos(a)) * randf_range(0.05, 0.28)
		var tall := randf_range(0.22, 0.62)
		var mid := p + bend * 0.35 + Vector3(0, tall * 0.65, 0)
		for v in [p - side, p + side, mid + side * 0.65, p - side, mid + side * 0.65, mid - side * 0.65, mid - side * 0.65, mid + side * 0.65, p + bend + Vector3(0, tall, 0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var m := ShaderMaterial.new()
	m.shader = preload("res://grass.gdshader")
	m.set_shader_parameter("blade_color", Color(0.2, 0.33, 0.1, 1.0))
	m.set_shader_parameter("wind_strength", 0.1)
	st.set_material(m)
	return st.commit()

static func animal(parent: Node3D, kind: String) -> Array:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://animals.json"))[kind]
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	mat.normal_enabled = true
	mat.normal_texture = noise_tex(0.25, true)
	mat.normal_scale = 1.4
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * 2.5
	var legs: Array = []
	for part in d.p.size():
		var raw = Marshalls.base64_to_raw(d.p[part])
		var piv = Vector3.ZERO
		if part >= 1 and part <= d.v.size():
			piv = Vector3(d.v[part - 1][0], d.v[part - 1][1], d.v[part - 1][2])
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in raw.size() / 18:
			var p: Array = []
			for j in 3:
				var o: int = t * 18 + j * 6
				p.append(Vector3(raw.decode_s16(o), raw.decode_s16(o + 2), raw.decode_s16(o + 4)) / 1000.0)
			var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
			for j in [0, 2, 1]:
				var v: Vector3 = p[j]
				var c = Color(0.6, 0.36, 0.18)
				if kind == "deer":
					if part == 5:
						c = Color(0.8, 0.7, 0.5)
					elif v.y < 0.12:
						c = Color(0.12, 0.08, 0.05)
					elif n.y < -0.4 or (v.z < -0.8 and v.y > 1.0):
						c = Color(0.85, 0.74, 0.56)
					elif v.y < 0.6:
						c = Color(0.38, 0.22, 0.11)
				else:
					c = Color(0.48, 0.47, 0.47)
					if v.y < 0.55 or n.y < -0.35:
						c = Color(0.7, 0.66, 0.6)
					elif n.y > 0.45:
						c = Color(0.25, 0.26, 0.29)
					if v.z > 1.2 and v.y > 0.85:
						c = Color(0.1, 0.09, 0.09)
				st.set_color(c.darkened(randf() * 0.08))
				st.add_vertex(v - piv)
		st.index()
		st.generate_normals()
		var mi = MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.position = piv
		parent.add_child(mi)
		if piv != Vector3.ZERO:
			legs.append(mi)
	return legs

static func rabbit(parent: Node3D) -> Array:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color("cfc4b4")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rings = [[-.82,1.2,.01,.01],[-.7,1.18,.2,.24],[-.45,1.15,.3,.35],[0,1.08,.27,.32],[.35,1.14,.3,.4],[.58,1.3,.2,.31],[.72,1.55,.12,.19],[.82,1.8,.12,.15],[.95,1.88,.14,.15],[1.1,1.8,.085,.09],[1.27,1.75,.002,.002]]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings:
		for i in 17:
			var a = i / 16.0 * TAU
			st.add_vertex(Vector3(cos(a) * r[2], r[1] + sin(a) * r[3], r[0]))
	for j in rings.size() - 1:
		for i in 16:
			var a = j * 17 + i
			for k in [a, a + 1, a + 17, a + 1, a + 18, a + 17]:
				st.add_index(k)
	st.generate_normals()
	st.set_material(m)
	var body = MeshInstance3D.new()
	body.mesh = st.commit()
	parent.add_child(body)
	var legs: Array = []
	for v in [Vector3(-.11,2.2,.85), Vector3(.11,2.2,.85), Vector3(-.2,.45,-.42), Vector3(.2,.45,-.42), Vector3(-.2,.45,.42), Vector3(.2,.45,.42)]:
		var o = MeshInstance3D.new()
		var c = CapsuleMesh.new()
		c.radius = 0.07 if v.y > 1 else 0.11
		c.height = 0.6 if v.y > 1 else 0.9
		c.material = m
		o.mesh = c
		o.position = v
		parent.add_child(o)
		if v.y < 1:
			legs.append(o)
	return legs

static func wood_mat(color: Color) -> ShaderMaterial:
	var m = ShaderMaterial.new()
	m.shader = load("res://wood.gdshader")
	m.set_shader_parameter("base", color)
	return m
