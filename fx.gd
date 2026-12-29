extends RefCounted
static var dot_tex: GradientTexture2D

static func soft() -> GradientTexture2D:
	if dot_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
		dot_tex = GradientTexture2D.new()
		dot_tex.gradient = g
		dot_tex.fill = GradientTexture2D.FILL_RADIAL
		dot_tex.fill_from = Vector2(0.5, 0.5)
		dot_tex.fill_to = Vector2(1.0, 0.5)
	return dot_tex

static func particles(parent: Node, size: Vector2, count: int, life: float, colors: Array, add_blend: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = soft()
	if add_blend:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	p.mesh = q
	p.amount = count
	p.lifetime = life
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray(colors)
	p.color_ramp = g
	p.gravity = Vector3.ZERO
	p.direction = Vector3.UP
	parent.add_child(p)
	return p

# Layered fire: flame, embers, smoke and a flickering light.
static func fire(parent: Node3D, pos: Vector3, s: float, energy: float, radius: float):
	var f := particles(parent, Vector2(0.3, 0.42) * s, 34, 0.65, [Color(1, 0.85, 0.45, 0.9), Color(1, 0.35, 0.05, 0.7), Color(0.4, 0.03, 0, 0)], true)
	f.position = pos
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.09 * s
	f.spread = 12.0
	f.gravity = Vector3(0, 1.4 * s, 0)
	f.initial_velocity_min = 0.15 * s
	f.initial_velocity_max = 0.55 * s
	f.scale_amount_min = 0.55
	f.scale_amount_max = 1.2
	var e := particles(parent, Vector2(0.03, 0.03) * s, 12, 1.4, [Color(1, 0.7, 0.2), Color(1, 0.4, 0.05), Color(1, 0.2, 0, 0)], true)
	e.position = pos
	e.spread = 30.0
	e.gravity = Vector3(0.15, 0.5, 0) * s
	e.initial_velocity_min = 0.3 * s
	e.initial_velocity_max = 1.0 * s
	var k := particles(parent, Vector2(0.5, 0.5) * s, 14, 2.6, [Color(0.15, 0.14, 0.14, 0), Color(0.2, 0.2, 0.22, 0.28), Color(0.3, 0.3, 0.32, 0)], false)
	k.position = pos + Vector3(0, 0.45 * s, 0)
	k.spread = 15.0
	k.initial_velocity_min = 0.3 * s
	k.initial_velocity_max = 0.6 * s
	var l := OmniLight3D.new()
	l.light_color = Color("ff8a35")
	l.light_energy = energy
	l.omni_range = radius
	l.position = pos + Vector3(0, 0.2, 0)
	parent.add_child(l)
	var t := l.create_tween().set_loops()
	for v in [1.25, 0.8, 1.1, 0.9, 1.3, 0.75]:
		t.tween_property(l, "light_energy", energy * v, randf_range(0.06, 0.14))
