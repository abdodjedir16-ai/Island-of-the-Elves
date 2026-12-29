extends Node3D
var kind = "deer"
var hp = 3
var speed = 0.0
var phase = randf() * TAU
var legs: Array = []
var knees: Array = []
var arms: Array = []
var body: Node3D
var wander = randf() * TAU
var think = 0.0
var alarm = 0.0
var cool = 0.0
var strike = 0.0
var stun = 0.0

func mat(c: Color, glow = false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if glow:
		m.emission_enabled = true
		m.emission = c
	return m

func part(parent: Node3D, pos: Vector3, r: float, h: float, m: Material, ball = false) -> MeshInstance3D:
	var o = MeshInstance3D.new()
	if ball:
		var s = SphereMesh.new()
		s.radius = r
		s.height = r * 2
		o.mesh = s
	else:
		var c = CapsuleMesh.new()
		c.radius = r
		c.height = h
		o.mesh = c
	o.material_override = m
	o.position = pos
	parent.add_child(o)
	return o

func joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j = Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j

func limb(parent: Node3D, pos: Vector3, length: float, r: float, m: Material) -> Array:
	var a = joint(parent, pos)
	part(a, Vector3(0, -length / 2, 0), r, length + r, m)
	var b = joint(a, Vector3(0, -length, 0))
	part(b, Vector3(0, -length / 2, 0), r * 0.8, length + r, m)
	return [a, b]

func build(k: String):
	kind = k
	body = joint(self, Vector3.ZERO)
	if k == "player" or k == "zombie":
		var z = k == "zombie"
		var skin = mat(Color("6f8a58") if z else Color("c89070"))
		var cloth = mat(Color("3a2f2a") if z else Color("2f5d50"))
		part(body, Vector3(0, 1.2, 0), 0.24, 0.75, cloth)
		part(body, Vector3(0, 1.73, 0.02), 0.17, 0, skin, true)
		for s in [-1, 1]:
			var l = limb(self, Vector3(s * 0.14, 0.9, 0), 0.43, 0.1, mat(Color("25262e")))
			legs.append(l[0])
			knees.append(l[1])
			arms.append(limb(body, Vector3(s * 0.33, 1.47, 0), 0.34, 0.075, skin)[0])
			part(body, Vector3(s * 0.06, 1.76, 0.17), 0.025, 0, mat(Color("ff2a10") if z else Color("20140c"), z), true)
		if z:
			part(body, Vector3(0.05, 1.3, 0.2), 0.1, 0, mat(Color("4a0806")), true)
			for i in 3:
				part(body, Vector3(-0.08, 1.12 + i * 0.07, 0.23), 0.015, 0.18, mat(Color("cfc3a0"))).rotation.z = PI / 2
		else:
			part(arms[0], Vector3(0, -0.72, 0.25), 0.025, 0.7, mat(Color("6b4a2a"))).rotation.x = PI / 2
			part(arms[0], Vector3(0, -0.68, 0.55), 0.09, 0, mat(Color("9aa0a8")), true)
	elif k == "rabbit":
		legs = load("res://nature.gd").rabbit(body)
		load("res://shapes.gd").face(body, k)
		scale = Vector3.ONE * 0.35
	elif k in ["horse", "buffalo"]:
		legs = load("res://beasts.gd").build(body, k)
		hp = 6 if k == "horse" else 10
	elif k != "rabbit":
		var model := "wolf" if k == "lion" else k
		legs = load("res://nature.gd").animal(body, model)
		var shapes = load("res://shapes.gd")
		shapes.face(body, model)
		scale = Vector3.ONE * (0.8 if k == "wolf" else 1.0)
		if k == "lion":
			for part_node in body.find_children("*", "MeshInstance3D", false, false):
				if part_node.material_override.vertex_color_use_as_albedo:
					part_node.material_override.albedo_color = Color(2.0, 1.35, 0.6)
			shapes.mane(body)
			scale = Vector3.ONE * 1.3
			hp = 7
	else:
		var col: Color = {"deer": Color("9a6a3c"), "wolf": Color("55585e"), "rabbit": Color("c9bba6")}[k]
		var m = mat(col)
		var sc: float = {"deer": 1.0, "wolf": 0.85, "rabbit": 0.35}[k]
		part(body, Vector3(0, 0.95, 0), 0.3, 1.2, m).rotation.x = PI / 2
		part(body, Vector3(0, 1.2, 0.55), 0.13, 0.6, m).rotation.x = 0.7
		part(body, Vector3(0, 1.45, 0.75), 0.17, 0, m, true)
		part(body, Vector3(0, 1.4, 0.95), 0.08, 0.3, m).rotation.x = PI / 2
		for s in [-1, 1]:
			part(body, Vector3(s * 0.1, 1.66, 0.72), 0.04, 0.6 if k == "rabbit" else 0.22, m)
			part(body, Vector3(s * 0.07, 1.5, 0.9), 0.025, 0, mat(Color("d8ff4a") if k == "wolf" else Color.BLACK, k == "wolf"), true)
			for f in [-1, 1]:
				var l = limb(self, Vector3(s * 0.2, 0.85, f * 0.42), 0.42, 0.075, m)
				legs.append(l[0])
				knees.append(l[1])
		scale = Vector3.ONE * sc

func animate(dt: float):
	phase += dt * (2.0 + speed * 2.2)
	var amp: float = clamp(speed / 4.0, 0.0, 1.0)
	for i in legs.size():
		var offs: float = PI * i if legs.size() == 2 else [0.0, PI, PI, 0.0][i]
		var p = phase + offs
		legs[i].rotation.x = sin(p) * 0.75 * amp
		if i < knees.size():
			knees[i].rotation.x = max(0.0, cos(p + PI)) * 1.1 * amp
	strike = max(0.0, strike - dt * 3.0)
	for i in arms.size():
		var a = -sin(phase + PI * i) * 0.6 * amp
		if kind == "zombie":
			a = -1.35 + sin(phase * 0.7 + i) * 0.15
		if strike > 0 and (i == 0 or kind == "zombie"):
			a = -sin(strike * PI) * 2.3
		arms[i].rotation.x = a
	body.position.y = abs(sin(phase)) * 0.07 * amp + sin(phase * 0.5) * 0.008
	body.rotation.x = amp * 0.14 if arms.size() else 0.0
