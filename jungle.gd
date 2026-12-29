extends RefCounted
# Jungle + ancient ruins region, adapted from the player's generator script.
const Nature = preload("res://nature.gd")
const Flora = preload("res://flora.gd")
const Shapes = preload("res://shapes.gd")
const Village = preload("res://village.gd")
const CENTER := Vector2(-360, 60)
const SIZE := 320.0

static func random_spot(m, rng: RandomNumberGenerator) -> Vector3:
	var x := CENTER.x + rng.randf_range(-SIZE, SIZE) / 2.0
	var z := CENTER.y + rng.randf_range(-SIZE, SIZE) / 2.0
	return Vector3(x, m.h(x, z), z)

static func build(m):
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	Village.clear(m, Vector3(CENTER.x, 0, CENTER.y), 175.0)

	# ruins first, so trees do not grow through them: 2,3,2,2,3,2,2 of each kind
	var ruins: Array = []
	for kind in [0, 0, 1, 1, 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 6, 6]:
		for attempt in 80:
			var p := random_spot(m, rng)
			if p.y > 1.5 and ruins.all(func(q): return p.distance_to(q) > 22.0):
				ruins.append(p)
				ruin(m, p, kind, rng)
				break

	var tall: Array = []
	var palms: Array = []
	var ferns: Array = []
	var bushes: Array = []
	var rocks: Array = []
	for i in 6500:
		var p := random_spot(m, rng)
		if p.y < 1.3 or not ruins.all(func(q): return Vector2(p.x - q.x, p.z - q.z).length() > 11.0):
			continue
		if i < 1400:
			(palms if i % 5 == 0 else tall).append(p)
		elif i < 6200:
			(bushes if i % 3 == 0 else ferns).append(p)
		elif i < 6350:
			rocks.append(p)
	m.trees.append_array(tall)
	m.trees.append_array(palms)
	var stone: ArrayMesh = Shapes.lump()
	stone.surface_set_material(0, Shapes.flat(Color("56604a")))
	for set_of in [[tall, Nature.tree(false, "1f6a24"), 1.3, 2.3, 120.0], [palms, Flora.special(1), 1.0, 1.7, 110.0], [ferns, Flora.plant(0, "2f7a22"), 0.8, 1.8, 45.0], [bushes, Flora.plant(1, "1e5a1c"), 0.8, 1.8, 55.0], [rocks, stone, 0.5, 1.8, 70.0]]:
		if not set_of[0].is_empty():
			Nature.scatter(m, set_of[1], set_of[0], set_of[2], set_of[3], set_of[4])

static func add(root: Node3D, mesh: Mesh, color: String, pos: Vector3):
	Shapes.put(root, mesh, Shapes.flat(Color(color)), pos)

static func box(root: Node3D, size: Vector3, pos: Vector3, color: String):
	var b := BoxMesh.new()
	b.size = size
	add(root, b, color, pos)

static func pillar(root: Node3D, radius: float, height: float, pos: Vector3, color: String):
	var c := CylinderMesh.new()
	c.top_radius = radius * 0.8
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 12
	add(root, c, color, pos)

# Collision box given in the ruin's own coordinates.
static func solid(m, root: Node3D, x: float, z: float, hx: float, hz: float):
	m.add_solid(root.position + Vector3(x, 0, z).rotated(Vector3.UP, root.rotation.y), hx, hz, root.rotation.y)

static func ruin(m, p: Vector3, kind: int, rng: RandomNumberGenerator):
	var n := Node3D.new()
	n.position = p - Vector3(0, 0.3, 0)
	n.rotation.y = rng.randf_range(0, TAU)
	m.add_child(n)
	var a := "5c6052"
	var b := "3a4036"
	match kind:
		0: # forgotten temple
			for i in 4:
				var w := 14.0 - i * 3.0
				box(n, Vector3(w, 2, w), Vector3(0, 1 + i * 2, 0), a if i < 3 else b)
			for x in [-3.0, 3.0]:
				pillar(n, 0.8, 7.0, Vector3(x, 3.5, -8.2), a)
			for i in 6:
				box(n, Vector3(5, 0.4, 1.2), Vector3(0, 0.3 + i * 0.35, -9.5 + i * 0.5), a)
			box(n, Vector3(3, 0.7, 2), Vector3(4, 4.4, 4), b)
			solid(m, n, 0, 0, 7.0, 7.0)
		1: # watchtower
			pillar(n, 2.0, 10.0, Vector3(0, 5, 0), a)
			pillar(n, 3.0, 0.8, Vector3(0, 10.2, 0), b)
			for i in 7:
				box(n, Vector3(1.8, 0.4, 1.0), Vector3(-2.6, i, -1.5 + i * 0.3), a)
			solid(m, n, 0, 0, 1.9, 1.9)
		2: # giant gate
			for x in [-6.0, 6.0]:
				box(n, Vector3(3, 12, 3), Vector3(x, 6, 0), a)
				solid(m, n, x, 0, 1.5, 1.5)
			box(n, Vector3(16, 2, 3), Vector3(0, 13, 0), b)
			box(n, Vector3(7, 1.5, 2), Vector3(5, 0.8, 5), a)
		3: # fallen guardians
			pillar(n, 10.0, 0.6, Vector3(0, 0.2, 0), b)
			for i in 4:
				var at := Vector3(cos(i * PI / 2.0) * 7.0, 2.0, sin(i * PI / 2.0) * 7.0)
				box(n, Vector3(2, 4, 2), at, a)
				add(n, Shapes.lump(0.12), a, at + Vector3(0, 2.9, 0))
				solid(m, n, at.x, at.z, 1.0, 1.0)
			pillar(n, 0.8, 3.0, Vector3(0, 1.5, 0), a)
		4: # rootbound sanctuary
			box(n, Vector3(8, 3, 8), Vector3(0, 1.5, 0), b)
			box(n, Vector3(3, 2.6, 0.2), Vector3(0, 1.3, -4.05), "0c0e09")
			for i in 9:
				var t := rng.randf_range(0, TAU)
				var seg = load("res://hands.gd")
				seg.seg(n, Vector3(cos(t) * 5.5, 0, sin(t) * 5.5), Vector3(cos(t) * 2.5, 4.2, sin(t) * 2.5), 0.45, Shapes.flat(Color("2e1c0e")), 0.12)
			solid(m, n, 0, 0, 4.0, 4.0)
		5: # stone bridge with a missing middle
			for i in 12:
				if i == 6:
					continue
				box(n, Vector3(5, 0.7, 1.5), Vector3(0, 2.4, i * 1.5 - 8.0), a)
				if i % 2 == 0:
					for x in [-2.5, 2.5]:
						box(n, Vector3(0.7, 4.0, 0.7), Vector3(x, 1.5, i * 1.5 - 8.0), b)
						solid(m, n, x, i * 1.5 - 8.0, 0.35, 0.35)
			box(n, Vector3(2, 0.4, 2), Vector3(0.5, 0.4, 1.0), a)
		6: # royal tomb
			box(n, Vector3(10, 2, 10), Vector3(0, 1, 0), b)
			box(n, Vector3(7, 4, 7), Vector3(0, 4, 0), a)
			box(n, Vector3(9, 1.5, 9), Vector3(0, 6.7, 0), b)
			box(n, Vector3(2, 3, 0.2), Vector3(0, 3.5, -3.55), "0c0e09")
			box(n, Vector3(1.6, 1.0, 3), Vector3(0, 2.5, -4.6), "85703f")
			solid(m, n, 0, 0, 5.0, 5.0)
