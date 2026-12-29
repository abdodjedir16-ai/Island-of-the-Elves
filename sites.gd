extends RefCounted
# Three kinds of rock cave and three kinds of ancient ruin.
const Shapes = preload("res://shapes.gd")
const Village = preload("res://village.gd")
const Fx = preload("res://fx.gd")

static func spot(m, want: Vector2, low: float) -> Vector3:
	for k in 500:
		var q: Vector2 = want + Vector2.from_angle(k * 2.4) * k * 0.7
		var y: float = m.h(q.x, q.y)
		if y > low and y < 22.0 and absf(m.h(q.x + 7, q.y) - y) < 1.2 and absf(m.h(q.x - 7, q.y) - y) < 1.2 and absf(m.h(q.x, q.y + 7) - y) < 1.2 and absf(m.h(q.x, q.y - 7) - y) < 1.2:
			return Vector3(q.x, y, q.y)
	return Vector3.INF

static func rock(n: Node3D, mat: Material, pos: Vector3, sc: Vector3):
	Shapes.put(n, Shapes.lump(), mat, pos, sc).rotation = Vector3(randf(), randf() * TAU, randf())

static func cave(m, p: Vector3, kind: int):
	var n := Node3D.new()
	n.position = p
	n.add_to_group("cave")
	m.add_child(n)
	var stone := Shapes.flat(Color(["5d5a56", "6e5a44", "454c55"][kind]))
	for j in 6:
		var z := 3.5 - j * 1.6
		for i in 9:
			var a := i / 8.0 * PI
			rock(n, stone, Vector3(cos(a) * 3.4, sin(a) * 3.1, z), Vector3.ONE * randf_range(0.95, 1.35))
	for i in 7:
		rock(n, stone, Vector3(randf_range(-2.5, 2.5), randf_range(0.0, 2.6), -6.0), Vector3.ONE * 1.6)
	m.add_solid(p + Vector3(-3.4, 0, -1.0), 0.9, 4.8, 0.0)
	m.add_solid(p + Vector3(3.4, 0, -1.0), 0.9, 4.8, 0.0)
	m.add_solid(p + Vector3(0, 0, -6.0), 3.5, 1.0, 0.0)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.6, -3.0)
	light.omni_range = 8.0
	light.light_color = Color(["ff9040", "ffd9a0", "50c8ff"][kind])
	n.add_child(light)
	for i in 14:
		var at := Vector3(randf_range(-2.2, 2.2), 0.1, randf_range(-4.8, -1.5))
		if kind == 0: # old campfire cave
			if i == 0:
				Shapes.campfire(n)
				Fx.fire(n, Vector3(0, 0.2, 0), 1.0, 2.0, 10.0)
		elif kind == 1: # bone cave
			Shapes.put(n, Shapes.lump(0.1), Shapes.flat(Color("d8cfb4")), at, Vector3(0.32, 0.05, 0.05)).rotation.y = randf() * TAU
		else: # crystal cave
			var shard := PrismMesh.new()
			shard.size = Vector3(0.22, randf_range(0.4, 1.1), 0.22)
			var glow := Shapes.flat(Color("7fe0ff"), 0.15)
			glow.emission_enabled = true
			glow.emission = Color("2a90c0")
			Shapes.put(n, shard, glow, at + Vector3(0, 0.25, 0)).rotation.z = randf_range(-0.4, 0.4)

static func ruin(m, p: Vector3, kind: int):
	var n := Node3D.new()
	n.position = p
	m.add_child(n)
	var stone := Shapes.flat(Color("a89c84"))
	if kind == 0: # temple with broken columns
		Village.block(n, Vector3(11, 1.2, 8), stone, Vector3(0, -0.5, 0))
		for i in 10:
			var at := Vector3(-4.5 + (i % 5) * 2.25, 0, -3.0 if i < 5 else 3.0)
			var c := CylinderMesh.new()
			c.top_radius = 0.34
			c.bottom_radius = 0.42
			c.height = randf_range(1.2, 4.2)
			Shapes.put(n, c, stone, at + Vector3(0, c.height / 2, 0))
			Village.block(n, Vector3(1.0, 0.25, 1.0), stone, at + Vector3(0, c.height + 0.1, 0))
			m.add_solid(p + at, 0.45, 0.45, 0.0)
	elif kind == 1: # fallen watch tower
		for row in 14:
			for i in 14:
				var a := (i + 0.5 * (row % 2)) * TAU / 14.0
				if row > 6 + 6.0 * sin(a * 1.0 + 1.0) or (row < 4 and i == 0):
					continue
				Village.block(n, Vector3(1.2, 0.55, 0.6), stone, Vector3(sin(a) * 2.7, row * 0.56 + 0.2, cos(a) * 2.7), Vector3(0, a, 0))
		for i in range(1, 14):
			var a := i * TAU / 14.0
			m.add_solid(p + Vector3(sin(a) * 2.7, 0, cos(a) * 2.7), 0.5, 0.5, 0.0)
	else: # standing stones and altar
		for i in 9:
			var a := i * TAU / 9.0
			var at := Vector3(cos(a) * 6.0, 1.3, sin(a) * 6.0)
			Shapes.put(n, Shapes.lump(0.2), stone, at, Vector3(0.6, randf_range(1.5, 2.4), 0.4)).rotation.y = -a
			m.add_solid(p + at, 0.5, 0.5, 0.0)
		Village.block(n, Vector3(2.2, 0.8, 1.2), stone, Vector3(0, 0.35, 0))

static func build(m):
	var caves := [Vector2(-90, 45), Vector2(140, 90), Vector2(-150, -130), Vector2(260, 40), Vector2(-300, 180), Vector2(60, -320)]
	for i in caves.size():
		var p := spot(m, caves[i], 6.0)
		if p != Vector3.INF:
			Village.clear(m, p, 9.0)
			cave(m, p, i % 3)
	var ruins := [Vector2(-70, -80), Vector2(110, -40), Vector2(-40, 150)]
	for i in 3:
		var p := spot(m, ruins[i], 2.5)
		if p != Vector3.INF:
			Village.clear(m, p, 11.0)
			ruin(m, p, i)
