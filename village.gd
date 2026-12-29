extends RefCounted
# Abandoned villages: broken walls, fallen beams and an old well.
const Nature = preload("res://nature.gd")
const Shapes = preload("res://shapes.gd")

static func block(n: Node3D, size: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO):
	var b := BoxMesh.new()
	b.size = size
	Shapes.put(n, b, mat, pos).rotation = rot

static func house(m, p: Vector3, yaw: float):
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	m.add_child(n)
	var w := randf_range(4.0, 6.0)
	var d := randf_range(3.5, 5.0)
	var stone := Shapes.flat(Color("7a7266").darkened(randf() * 0.3))
	var wood := Nature.wood_mat(Color("4a3420"))
	var tall := randf_range(1.8, 3.0)
	# [centre, length, turned]
	for wall in [[Vector3(0, 0, -d / 2), w, false], [Vector3(-w / 2, 0, 0), d, true], [Vector3(w / 2, 0, 0), d, true], [Vector3(-w * 0.34, 0, d / 2), w * 0.32, false], [Vector3(w * 0.34, 0, d / 2), w * 0.32, false]]:
		var c: Vector3 = wall[0]
		var length: float = wall[1]
		var turned: bool = wall[2]
		var count := int(length / 0.55) + 1
		for i in count:
			var off := (i + 0.5) / count * length - length / 2
			var height := tall * randf_range(0.35, 1.0)
			var at := c + (Vector3(0, 0, off) if turned else Vector3(off, 0, 0))
			block(n, Vector3(0.35 if turned else length / count, height + 1.0, length / count if turned else 0.35), stone, at + Vector3(0, height / 2 - 0.5, 0))
		m.add_solid(p + c.rotated(Vector3.UP, yaw), 0.2 if turned else length / 2, length / 2 if turned else 0.2, yaw)
	for i in 4:
		block(n, Vector3(w * 1.05, 0.16, 0.16), wood, Vector3(0, tall * randf_range(0.3, 0.9), -d / 2 + i * d / 3.5), Vector3(0, randf_range(-0.2, 0.2), randf_range(-0.45, 0.45)))
	for i in 10:
		var o := Shapes.put(n, Shapes.lump(), stone, Vector3(randf_range(-w, w) * 0.6, 0.05, randf_range(-d, d) * 0.7), Vector3(0.28, 0.16, 0.22) * randf_range(0.6, 1.4))
		o.rotation.y = randf() * TAU

static func clear(m, c: Vector3, radius: float):
	for i in range(m.trees.size() - 1, -1, -1):
		if Vector2(m.trees[i].x - c.x, m.trees[i].z - c.z).length() < radius:
			m.trees.remove_at(i)
	for node in m.get_children():
		if node is MultiMeshInstance3D and Vector2(node.position.x - c.x, node.position.z - c.z).length() < radius + 60.0:
			for i in node.multimesh.instance_count:
				var xf: Transform3D = node.multimesh.get_instance_transform(i)
				var q: Vector3 = node.position + xf.origin
				if Vector2(q.x - c.x, q.z - c.z).length() < radius:
					xf.basis = Basis().scaled(Vector3.ZERO)
					node.multimesh.set_instance_transform(i, xf)

static func build(m):
	for want in [Vector2(55, 60), Vector2(-190, 120), Vector2(160, -210), Vector2(-260, -240), Vector2(300, 220), Vector2(-60, 330)]:
		var spot := Vector2.INF
		for k in 200:
			var q: Vector2 = want + Vector2.from_angle(k * 2.4) * k * 0.6
			var y: float = m.h(q.x, q.y)
			if y > 2.0 and y < 14.0 and absf(m.h(q.x + 14, q.y) - y) < 2.0 and absf(m.h(q.x, q.y + 14) - y) < 2.0:
				spot = q
				break
		if spot == Vector2.INF:
			continue
		clear(m, Vector3(spot.x, 0, spot.y), 19.0)
		for i in 5:
			var a := i * TAU / 5.0
			var p := Vector3(spot.x + cos(a) * 12.0, 0, spot.y + sin(a) * 12.0)
			p.y = m.h(p.x, p.z)
			if p.y > 1.5:
				house(m, p, -a - PI / 2)
		var well := Node3D.new()
		well.position = Vector3(spot.x, m.h(spot.x, spot.y), spot.y)
		m.add_child(well)
		for i in 12:
			var a := i * TAU / 12.0
			Shapes.put(well, Shapes.lump(), Shapes.flat(Color("6d6a62")), Vector3(cos(a), 0.35, sin(a)), Vector3(0.3, 0.4, 0.3))
		m.add_solid(well.position, 1.1, 1.1, 0.0)
