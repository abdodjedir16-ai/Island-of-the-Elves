extends Node
# Bow draw/release and multi-hit tree chopping.
const Hands = preload("res://hands.gd")
const HITS := 4
var m
var draw_t := -1.0
var holding := false
var hold_id := -1
var was_first := true
var rig: Node3D
var arrow: Node3D
var pull_hand: Node3D
var strings: Array = []
var hits := {}
var notches := {}
var falls: Array = []

func draw():
	if rig == null:
		build_rig()
	was_first = m.ex.first
	m.ex.first = true
	draw_t = 0.0
	holding = true
	hold_id = -1

func release():
	if not holding:
		return
	holding = false
	hold_id = -1
	if draw_t < 0.35: # let go too early: keep the arrow
		draw_t = -1.0
		m.world.arrows += 1
		m.ex.first = was_first
		return
	m.life.shoot(smoothstep(0.25, 0.95, draw_t))
	play(0.22, 190.0, 0.15)
	m.shake = 0.05
	draw_t = 1.25

func stick(p: Node3D, size: Vector3, mat: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	o.mesh = b
	o.material_override = mat
	p.add_child(o)
	return o

func build_rig():
	rig = Node3D.new()
	m.cam.add_child(rig)
	var wd := Hands.skin_mat(Color("6a3e1c"))
	var pts: Array = []
	for i in range(-7, 8):
		var t := i / 7.0
		pts.append(Vector3(0, t * 0.56, t * t * 0.2 - pow(absf(t), 6.0) * 0.07))
	for i in 14:
		Hands.seg(rig, pts[i], pts[i + 1], 0.024 - absf(i - 6.5) * 0.0022, wd)
	for end in [pts[0], pts[14]]:
		strings.append([stick(rig, Vector3(0.004, 0.004, 1.0), Hands.skin_mat(Color("e8e0d0"))), end])
	rig.add_child(Hands.hand(1.0)) # right hand holds the bow
	arrow = Node3D.new()
	rig.add_child(arrow)
	Hands.seg(arrow, Vector3.ZERO, Vector3(0, 0, -0.72), 0.007, wd)
	Hands.seg(arrow, Vector3(0, 0, -0.72), Vector3(0, 0, -0.81), 0.022, Hands.skin_mat(Color("9aa0a8")), 0.0)
	for side in [-1.0, 1.0]:
		stick(arrow, Vector3(0.002, 0.035, 0.11), Hands.skin_mat(Color("d8d0c0"))).position = Vector3(0, side * 0.018, -0.08)
	pull_hand = Hands.hand(-1.0) # left hand takes the arrow and string
	rig.add_child(pull_hand)

func update_bow(dt: float):
	var on: bool = m.ex.weapon == 2 and m.ex.first and m.life.busy <= 0.0 and m.life.intro < 0.0
	if draw_t >= 0.0 and not on:
		draw_t = -1.0
		holding = false
		hold_id = -1
		m.world.arrows += 1
		m.ex.first = was_first
	if rig == null:
		if not on:
			return
		build_rig()
	rig.visible = on
	var pull := 0.0
	if draw_t >= 0.0:
		draw_t += dt
		if holding:
			draw_t = minf(draw_t, 1.0)
		pull = smoothstep(0.25, 0.95, draw_t)
		if draw_t >= 1.25:
			pull = 0.0
		if draw_t > 1.65:
			draw_t = -1.0
			m.ex.first = was_first
	var aim: float = smoothstep(0.0, 0.4, draw_t) if draw_t >= 0.0 else 0.0
	var tremble := sin(draw_t * 45.0) * 0.0015 * pull
	rig.position = Vector3(0.24, -0.25, -0.72).lerp(Vector3(0.07 + tremble, -0.11, -0.8), aim)
	rig.rotation = Vector3(0, 0, lerpf(-0.45, -0.12, aim))
	var nock := Vector3(0, 0, 0.2 + 0.36 * pull)
	for s in strings:
		var d: Vector3 = nock - s[1]
		var o: MeshInstance3D = s[0]
		o.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.RIGHT).scaled_local(Vector3(1, 1, d.length())), s[1] + d * 0.5)
	arrow.position = nock
	arrow.visible = draw_t < 1.25
	pull_hand.visible = draw_t >= 0.0
	pull_hand.position = nock + Vector3(-0.02, 0, 0.02)

func play(dur: float, freq: float, noisy: float):
	var s: AudioStreamPlayer = m.sound(dur, freq, noisy)
	if not s.is_inside_tree():
		m.add_child(s)
	s.pitch_scale = randf_range(0.9, 1.1)
	s.play()
	get_tree().create_timer(dur + 0.5).timeout.connect(s.queue_free)

# Finds the MultiMesh instance that draws this tree.
func find_tree(p: Vector3) -> Array:
	for c in m.get_children():
		if c is MultiMeshInstance3D and c.multimesh != null and c.multimesh.mesh.get_aabb().size.y > 3.0:
			for i in c.multimesh.instance_count:
				var xf: Transform3D = c.multimesh.get_instance_transform(i)
				if (c.position + xf.origin).distance_to(p) < 0.8:
					return [c, i, xf]
	return []

func burst(at: Vector3, color: String, count: int, size: float, speed: float):
	var p := CPUParticles3D.new()
	var b := preload("res://shapes.gd").splinter(size)
	b.surface_set_material(0, preload("res://shapes.gd").flat(Color(color)))
	p.mesh = b
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = count
	p.lifetime = 1.1
	p.spread = 70.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.angle_max = 360.0
	p.gravity = Vector3(0, -9.8, 0)
	p.position = at
	m.add_child(p)
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)

func chop(tree: Vector3):
	await get_tree().create_timer(0.18).timeout
	if not tree in m.trees:
		return
	var info := find_tree(tree)
	if info.is_empty():
		return
	var mm: MultiMesh = info[0].multimesh
	var idx: int = info[1]
	var xf: Transform3D = info[2]
	var base: Vector3 = info[0].position + xf.origin
	var s: float = xf.basis.get_scale().x
	var to_player: Vector3 = m.player.position - base
	to_player.y = 0
	to_player = to_player.normalized()
	var n: int = hits.get(tree, 0) + 1
	hits[tree] = n
	var wound := base + Vector3(0, 1.05, 0) + to_player * 0.23 * s
	burst(wound, "c99a62", 10 + n * 4, 0.05, 4.0)
	play(0.16, 150.0, 0.75)
	m.shake = 0.07
	if not notches.has(tree):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("d6ab72")
		var cut := MeshInstance3D.new()
		cut.mesh = preload("res://shapes.gd").lump(0.6)
		cut.material_override = mat
		m.add_child(cut)
		notches[tree] = cut
	var notch: MeshInstance3D = notches[tree]
	notch.position = wound
	notch.rotation.y = atan2(to_player.x, to_player.z)
	notch.scale = Vector3(0.11 + n * 0.025, 0.025 * n, 0.045) * s
	if n < HITS:
		m.world.say("🪓 %d / %d" % [n, HITS])
		burst(base + Vector3(0, 4.0 * s, 0), "4f7a2a", 14, 0.07, 1.5)
		var axis := Vector3.UP.cross(-to_player).normalized()
		var wobble := func(t: float):
			if tree in m.trees:
				mm.set_instance_transform(idx, Transform3D(Basis(axis, sin(t * 28.0) * 0.035 * (1.0 - t)) * xf.basis, xf.origin))
		create_tween().tween_method(wobble, 0.0, 1.0, 0.45)
		return
	mm.set_instance_transform(idx, xf)
	m.cut_tree(tree, false)
	notch.queue_free()
	notches.erase(tree)
	hits.erase(tree)
	var pivot := Node3D.new()
	pivot.position = base + Vector3(0, 0.4, 0)
	m.add_child(pivot)
	var log_mesh := MeshInstance3D.new()
	log_mesh.mesh = mm.mesh
	log_mesh.material_override = info[0].material_override
	log_mesh.transform = Transform3D(xf.basis, Vector3(0, -0.4, 0))
	pivot.add_child(log_mesh)
	var stump := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = 0.31 * s
	cm.top_radius = 0.26 * s
	cm.height = 0.5
	stump.mesh = cm
	stump.material_override = Hands.skin_mat(Color("6a4a30"))
	stump.position = base + Vector3(0, 0.2, 0)
	m.add_child(stump)
	var away := -to_player
	var end: Vector3 = base + away * 4.0 * s
	var rest: float = PI / 2 - atan2(m.h(end.x, end.z) - base.y, 4.0 * s)
	falls.append({"node": pivot, "axis": Vector3.UP.cross(away).normalized(), "a": 0.02, "w": 0.0, "rest": rest, "end": end, "base": base, "s": s, "mesh": log_mesh, "hit": false, "done": false})
	play(1.1, 75.0, 0.85)
	m.world.wood += 2
	m.world.say("🌲 سقطت الشجرة! خشب +2")

func _process(dt: float):
	if m.ex == null or m.cam == null:
		return
	update_bow(dt)
	for f in falls.duplicate():
		if f.done:
			continue
		f.w += 2.4 * sin(f.a + 0.08) * dt
		f.a += f.w * dt
		if f.a >= f.rest:
			f.a = f.rest
			if not f.hit:
				f.hit = true
				play(0.7, 45.0, 0.6)
				m.shake = 0.22
				burst(f.end, "7a6a4a", 40, 0.1, 4.5)
				burst(f.end + Vector3(0, 0.5, 0), "4f7a2a", 40, 0.09, 3.5)
				impact(f.base, f.end)
			f.w = -f.w * 0.22 # small bounce
			if absf(f.w) < 0.08:
				f.done = true
				shatter(f)
		f.node.quaternion = Quaternion(f.axis, f.a)

# The falling trunk hurts creatures and crushes the undergrowth along its path.
func impact(a: Vector3, b: Vector3):
	for c in m.all.duplicate():
		if Geometry3D.get_closest_point_to_segment(c.position, a, b).distance_to(c.position) < 1.8:
			m.damage_creature(c, 4, true)
	for node in m.get_children():
		if node is MultiMeshInstance3D and node.position.distance_to(b) < 70.0 and node.multimesh.mesh.get_aabb().size.y < 2.0:
			for i in node.multimesh.instance_count:
				var xf: Transform3D = node.multimesh.get_instance_transform(i)
				var p: Vector3 = node.position + xf.origin
				if xf.basis.get_scale().x < 1.6 and Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p) < 1.6:
					xf.basis = xf.basis.scaled(Vector3(1.2, 0.2, 1.2))
					node.multimesh.set_instance_transform(i, xf)

# Breaks the trunk into rolling pieces, then they sink away.
func shatter(f: Dictionary):
	await get_tree().create_timer(0.6).timeout
	var a: Vector3 = f.base
	var along: Vector3 = f.end - a
	var s: float = f.s
	f.node.queue_free()
	play(0.5, 80.0, 0.9)
	var mat := Hands.skin_mat(Color("6a4a30"))
	for i in 3:
		var p: Vector3 = a + along * (0.2 + i * 0.3)
		p.y = m.h(p.x, p.z) + 0.25 * s
		var o := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.bottom_radius = (0.3 - i * 0.07) * s
		cm.top_radius = (0.24 - i * 0.07) * s
		cm.height = along.length() * 0.24
		o.mesh = cm
		o.material_override = mat
		o.quaternion = Quaternion(Vector3.UP, along.normalized())
		o.position = p + Vector3(0, 0.6, 0)
		m.add_child(o)
		burst(p, "c99a62", 14, 0.08, 3.5)
		burst(p + Vector3(0, 0.4, 0), "4f7a2a", 20, 0.09, 3.0)
		var side := Vector3(-along.z, 0, along.x).normalized() * randf_range(-0.5, 0.5)
		var t := o.create_tween()
		t.tween_property(o, "position", p + side, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		t.tween_interval(4.0)
		t.tween_property(o, "position", p + side + Vector3(0, -0.9, 0), 1.2)
		t.tween_callback(o.queue_free)
