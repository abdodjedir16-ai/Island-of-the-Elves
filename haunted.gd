extends Node
# The gloomy region: bare forest, haunted houses with cobwebs, crows and a wrecked helicopter.
const Shapes = preload("res://shapes.gd")
const Nature = preload("res://nature.gd")
const Sites = preload("res://sites.gd")
const Village = preload("res://village.gd")
const CENTER := Vector2(-400, -400)
var m
var crows: Array = []
var caw: AudioStream
var timer := 3.0
var clock := 0.0

static func depth(p: Vector3) -> float:
	return 1.0 - smoothstep(170.0, 260.0, Vector2(p.x, p.z).distance_to(CENTER))

static func bare() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	limb(st, Vector3.ZERO, Vector3(randf_range(-0.1, 0.1), 1, randf_range(-0.1, 0.1)).normalized(), 2.8, 0.3, 0)
	st.set_material(Nature.wood_mat(Color("3a332e")))
	return st.commit()

static func limb(st: SurfaceTool, from: Vector3, dir: Vector3, length: float, r: float, level: int):
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r * 0.55
	c.height = length
	c.radial_segments = 8 - level * 2
	c.rings = 0
	var b := Basis(Quaternion(Vector3.UP, dir))
	st.append_from(c, 0, Transform3D(b, from + dir * length * 0.5))
	if level < 2:
		for i in 3:
			var out := (dir * 0.7 + Vector3(randf_range(-1, 1), randf_range(-0.2, 0.8), randf_range(-1, 1)).normalized()).normalized()
			limb(st, from + dir * length * (0.6 + i * 0.2), out, length * 0.62, r * 0.45, level + 1)

static func web_meshes() -> Array:
	var out: Array = []
	for part in JSON.parse_string(FileAccess.get_file_as_string("res://cobweb/webs.json")):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v: Array = part.v
		var uv: Array = part.uv
		for i in v.size() / 3:
			st.set_uv(Vector2(uv[i * 2], uv[i * 2 + 1]))
			st.add_vertex(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2]))
		st.generate_normals()
		var mat := Shapes.flat(Color(0.8, 0.82, 0.85, 0.75))
		mat.albedo_texture = load("res://cobweb/web%d.png" % int(part.m))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		st.set_material(mat)
		out.append(st.commit())
	return out

# Adds a box into a merged surface.
static func plank(st: SurfaceTool, size: Vector3, pos: Vector3, rot := Vector3.ZERO):
	var b := BoxMesh.new()
	b.size = size
	st.append_from(b, 0, Transform3D(Basis.from_euler(rot), pos))

static func house(mm, p: Vector3, yaw: float, webs: Array):
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	mm.add_child(n)
	var wall := SurfaceTool.new()
	var trim := SurfaceTool.new()
	var roof := SurfaceTool.new()
	for st in [wall, trim, roof]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# plank walls: [centre x, centre z, length, turned, opening centre, half width, bottom, top]
	for side in [[0, -3, 7.0, false, 0.0, 0.7, 1.0, 2.1], [-3.5, 0, 6.0, true, 0.0, 0.7, 1.0, 2.1], [3.5, 0, 6.0, true, 0.0, 0.7, 1.0, 2.1], [0, 3, 7.0, false, 0.0, 0.75, -1.0, 2.3]]:
		var turned: bool = side[3]
		var count := int(side[2] / 0.3)
		for i in count:
			var off: float = (i + 0.5) / count * side[2] - side[2] / 2.0
			var spans := [[-0.6, 3.0 + randf_range(-0.15, 0.05)]]
			if absf(off - side[4]) < side[5]:
				spans = [[-0.6, side[6]], [side[7], 3.0]]
			for s in spans:
				if s[1] - s[0] > 0.1:
					var at := Vector3(side[0], (s[0] + s[1]) / 2.0, side[1]) + (Vector3(0, 0, off) if turned else Vector3(off, 0, 0))
					plank(wall, Vector3(0.12 if turned else 0.27, s[1] - s[0], 0.27 if turned else 0.12), at, Vector3(0, 0, randf_range(-0.012, 0.012)))
	for x in [-3.5, 3.5]:
		for z in [-3.0, 3.0]:
			plank(trim, Vector3(0.24, 3.7, 0.24), Vector3(x, 1.25, z))
	for f in [Vector3(0, 0, -3), Vector3(-3.5, 0, 0), Vector3(3.5, 0, 0)]: # window frames
		var turned: bool = f.x != 0.0
		for y in [1.0, 1.55, 2.1]:
			plank(trim, Vector3(0.16 if turned else 1.5, 0.08, 1.5 if turned else 0.16), f + Vector3(0, y, 0))
		plank(trim, Vector3(0.1, 1.1, 0.1), f + Vector3(0, 1.55, 0))
	plank(trim, Vector3(1.3, 2.2, 0.08), Vector3(-1.15, 1.1, 3.4), Vector3(0, -0.9, 0.04)) # hanging door
	plank(trim, Vector3(7.0, 0.1, 6.0), Vector3(0, 0.02, 0))
	for s in [-1.0, 1.0]: # gable roof with missing shingles
		for row in 8:
			for i in 12:
				if randf() < 0.1:
					continue
				var t := (row + 0.5) / 8.0
				plank(roof, Vector3(0.66, 0.07, 0.55), Vector3(-3.6 + i * 0.66, 4.8 - t * 1.9, s * t * 3.5), Vector3(s * 0.5 + randf_range(-0.04, 0.04), 0, 0))
		plank(trim, Vector3(7.8, 0.16, 0.16), Vector3(0, 3.0, s * 3.0))
		for k in 7: # gable ends
			plank(wall, Vector3(0.12, 1.7 - absf(k - 3) * 0.45, 0.8), Vector3(s * 3.5, 3.0 + (1.7 - absf(k - 3) * 0.45) / 2.0, (k - 3) * 0.8))
	plank(trim, Vector3(7.8, 0.18, 0.18), Vector3(0, 4.85, 0))
	for x in [-2.6, 2.6]: # porch
		plank(trim, Vector3(0.16, 2.6, 0.16), Vector3(x, 1.3, 4.5))
	plank(roof, Vector3(6.0, 0.08, 1.8), Vector3(0, 2.7, 3.9), Vector3(0.18, 0, 0.02))
	plank(trim, Vector3(1.6, 0.08, 0.9), Vector3(1.8, 0.8, -1.6)) # table
	for x in [1.1, 2.5]:
		for z in [-1.95, -1.25]:
			plank(trim, Vector3(0.08, 0.8, 0.08), Vector3(x, 0.4, z))
	plank(trim, Vector3(0.55, 0.08, 0.55), Vector3(0.6, 0.3, -0.7), Vector3(1.1, 0.5, 0)) # fallen chair
	for y in [0.5, 1.2, 1.9]:
		plank(trim, Vector3(0.45, 0.07, 1.8), Vector3(-3.15, y, -1.4))
	for pair in [[wall, "4a4038"], [trim, "2a221c"], [roof, "25211f"]]:
		var o := MeshInstance3D.new()
		o.mesh = pair[0].commit()
		o.material_override = Nature.wood_mat(Color(pair[1]))
		n.add_child(o)
	# cobwebs: [position, yaw, size]
	for w in [[Vector3(-3.0, 2.5, -2.5), 0.8, 1.6], [Vector3(3.0, 2.5, -2.5), -0.8, 1.5], [Vector3(-3.0, 2.5, 2.5), 2.3, 1.4], [Vector3(3.0, 2.4, 2.5), -2.3, 1.7], [Vector3(0.4, 2.55, 2.9), 0.0, 0.9], [Vector3(3.4, 1.6, 0.0), -1.57, 1.3], [Vector3(1.8, 0.45, -1.6), 0.3, 0.8], [Vector3(-3.1, 1.55, -1.4), 1.57, 0.9], [Vector3(0.0, 2.8, -0.5), 0.4, 1.8]]:
		var o := Shapes.put(n, webs.pick_random(), null, w[0], Vector3.ONE * w[2])
		o.rotation.y = w[1]
		o.visibility_range_end = 45.0
	# collision, leaving the doorway open
	for c in [[0.0, -3.0, 3.5, 0.15], [-3.5, 0.0, 0.15, 3.0], [3.5, 0.0, 0.15, 3.0], [-2.15, 3.0, 1.35, 0.15], [2.15, 3.0, 1.35, 0.15]]:
		mm.add_solid(p + Vector3(c[0], 0, c[1]).rotated(Vector3.UP, yaw), c[2], c[3], yaw)

static func helicopter(mm, p: Vector3):
	var n := Node3D.new()
	n.position = p
	n.rotation = Vector3(0.0, randf() * TAU, 0.09)
	mm.add_child(n)
	mm.add_solid(p, 1.6, 2.6, n.rotation.y)
	if ResourceLoader.exists("res://mi2.glb"): # the real model, if the player adds it
		var model: Node3D = load("res://mi2.glb").instantiate()
		n.add_child(model)
		return
	# Mi-2 layout: nose at +z, twin turbines on the roof, wheeled gear
	var hull := Shapes.flat(Color("56623f"), 0.55)
	var belly := Shapes.flat(Color("7d8a90"), 0.6)
	var rust := Shapes.flat(Color("6a3a1e"), 0.85)
	var glass := Shapes.flat(Color("15242c"), 0.08)
	var black := Shapes.flat(Color("121212"), 0.9)
	var seg = load("res://hands.gd")
	n.add_child(body_mesh([[-2.3, 1.55, 0.3, 0.35], [-1.6, 1.5, 0.85, 0.8], [-0.6, 1.45, 1.05, 1.0], [1.0, 1.4, 1.05, 1.0], [2.0, 1.32, 0.95, 0.88], [2.7, 1.2, 0.68, 0.62], [3.1, 1.1, 0.25, 0.25], [3.15, 1.1, 0.01, 0.01]], hull))
	Shapes.put(n, Shapes.lump(0.0), belly, Vector3(0, 0.72, 0.3), Vector3(0.8, 0.3, 2.0))
	for side in [-1.0, 1.0]:
		# cockpit glass and frames
		Village.block(n, Vector3(0.05, 0.62, 0.8), glass, Vector3(side * 0.88, 1.75, 2.15), Vector3(0, side * 0.22, side * 0.3))
		Village.block(n, Vector3(0.62, 0.6, 0.05), glass, Vector3(side * 0.34, 1.7, 2.82), Vector3(-0.6, side * 0.4, 0))
		for i in 3: # round cabin windows
			Shapes.put(n, Shapes.lump(0.0), rust, Vector3(side * 1.02, 1.65, 1.0 - i * 0.8), Vector3(0.05, 0.3, 0.3))
			Shapes.put(n, Shapes.lump(0.0), glass, Vector3(side * 1.05, 1.65, 1.0 - i * 0.8), Vector3(0.05, 0.23, 0.23))
		# turbines with intakes and exhausts
		seg.seg(n, Vector3(side * 0.42, 2.55, 1.1), Vector3(side * 0.42, 2.55, -1.1), 0.36, hull, 0.3)
		seg.seg(n, Vector3(side * 0.42, 2.55, 1.12), Vector3(side * 0.42, 2.55, 1.2), 0.27, black)
		seg.seg(n, Vector3(side * 0.55, 2.55, -1.0), Vector3(side * 0.95, 2.6, -1.5), 0.19, rust)
		# external fuel tank
		seg.seg(n, Vector3(side * 1.25, 0.95, 0.6), Vector3(side * 1.25, 0.95, -0.9), 0.27, belly)
		# tail stabiliser
		Village.block(n, Vector3(0.85, 0.06, 0.38), hull, Vector3(side * 0.6, 1.85, -5.1), Vector3(0, 0, side * 0.05))
		# main wheels; the left tyre is flat
		seg.seg(n, Vector3(side * 0.8, 0.9, -0.6), Vector3(side * 1.55, 0.36, -0.6), 0.07, rust)
		seg.seg(n, Vector3(side * 1.55, 0.36, -0.6), Vector3(side * 1.82, 0.36, -0.6), 0.36 if side > 0.0 else 0.26, black)
		seg.seg(n, Vector3(side * 0.13, 0.25, 2.2), Vector3(side * 0.3, 0.25, 2.2), 0.25, black)
	seg.seg(n, Vector3(0, 0.8, 2.2), Vector3(0, 0.25, 2.2), 0.07, rust)
	# tail boom, fin and two-blade tail rotor
	seg.seg(n, Vector3(0, 1.75, -1.9), Vector3(0, 2.05, -6.8), 0.42, hull, 0.14)
	Village.block(n, Vector3(0.12, 1.55, 0.6), hull, Vector3(0, 2.65, -6.95), Vector3(-0.55, 0, 0))
	Village.block(n, Vector3(0.04, 2.4, 0.16), black, Vector3(0.24, 3.0, -7.2), Vector3(0.5, 0, 0))
	# mast and three drooping blades, one snapped
	seg.seg(n, Vector3(0, 2.8, 0), Vector3(0, 3.45, 0), 0.14, rust)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		var mid := Vector3(0, 3.42, 0) + out * 3.6 - Vector3(0, 0.35, 0)
		seg.seg(n, Vector3(0, 3.42, 0), mid, 0.075, black, 0.065)
		if i < 2:
			seg.seg(n, mid, mid + out * 3.4 - Vector3(0, 1.1 + i * 0.7, 0), 0.065, black, 0.04)
		else:
			seg.seg(n, mid + out * 0.8 - Vector3(0, 2.9, 0), mid + out * 3.6 - Vector3(0, 3.1, 0), 0.06, black)
	# rust stains and moss
	var moss := Shapes.flat(Color("35481c"))
	for i in 26:
		var a := randf_range(-0.3, PI + 0.3)
		Shapes.put(n, Shapes.lump(0.6), rust if i % 2 == 0 else moss, Vector3(cos(a) * 1.02, 1.42 + sin(a) * 0.97, randf_range(-1.2, 1.4)), Vector3(0.09, 0.09, randf_range(0.1, 0.35)))

# Smooth fuselage from rings of [z, y, half width, half height].
static func body_mesh(rings: Array, mat: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = load("res://beasts.gd").loft(rings)
	o.material_override = mat
	return o

static func build(mm):
	Village.clear(mm, Vector3(CENTER.x, 0, CENTER.y), 210.0)
	var trees: Array = []
	for i in 1600:
		var q := CENTER + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 210.0
		var p := Vector3(q.x, mm.h(q.x, q.y), q.y)
		if p.y > 1.5:
			trees.append(p)
	for k in 3:
		var part := trees.slice(k * trees.size() / 3, (k + 1) * trees.size() / 3)
		if not part.is_empty():
			Nature.scatter(mm, bare(), part, 0.8, 1.3, 90.0)
	mm.trees.append_array(trees)
	var webs := web_meshes()
	for i in 8:
		var a := i * TAU / 8.0
		var spot := Sites.spot(mm, CENTER + Vector2.from_angle(a) * (30.0 + (i % 2) * 25.0), 1.8)
		if spot != Vector3.INF:
			Village.clear(mm, spot, 8.0)
			house(mm, spot, -a - PI / 2, webs)
	for want in [CENTER + Vector2(75, 70), Vector2(-90, -130)]:
		var spot := Sites.spot(mm, want, 9.0)
		if spot == Vector3.INF: # no flat ledge found: still place it
			spot = Vector3(want.x, mm.h(want.x, want.y), want.y)
		Village.clear(mm, spot, 10.0)
		print("SF helicopter at ", spot)
		helicopter(mm, spot)

func _ready():
	var black := Shapes.flat(Color("0a0a0c"))
	for i in 10:
		var bird := Node3D.new()
		Shapes.put(bird, Shapes.lump(0.1), black, Vector3.ZERO, Vector3(0.12, 0.11, 0.3))
		var wings: Array = []
		for s in [-1.0, 1.0]:
			var w := Node3D.new()
			bird.add_child(w)
			Village.block(w, Vector3(0.6, 0.02, 0.24), black, Vector3(s * 0.34, 0, 0))
			wings.append(w)
		add_child(bird)
		crows.append([bird, wings])
	caw = load("res://crow.wav")

func _process(dt: float):
	if m.player == null:
		return
	var p: Vector3 = m.player.position
	var near := depth(p) > 0.2
	clock += dt
	for i in crows.size():
		var bird: Node3D = crows[i][0]
		bird.visible = near
		var a := clock * (0.25 + i * 0.02) + i * 1.7
		var r := 9.0 + i * 2.2
		bird.position = p + Vector3(cos(a) * r, 8.0 + i % 4 * 1.6 + sin(clock + i), sin(a) * r)
		bird.rotation.y = -a
		for k in 2:
			crows[i][1][k].rotation.z = sin(clock * 8.0 + i) * 0.6 * (-1.0 if k == 0 else 1.0)
	timer -= dt
	if near and timer <= 0.0:
		timer = caw.get_length() + randf_range(1.0, 6.0)
		var a := AudioStreamPlayer3D.new()
		a.stream = caw
		a.unit_size = 25.0
		a.volume_db = 4.0
		a.pitch_scale = randf_range(0.93, 1.05)
		crows.pick_random()[0].add_child(a)
		a.play()
		a.finished.connect(a.queue_free)
