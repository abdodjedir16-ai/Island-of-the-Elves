extends RefCounted
# Procedural forearm + hand with curled fingers, gripping a vertical handle at the origin.
static func seg(n: Node3D, a: Vector3, b: Vector3, r: float, m: Material, r2 := -1.0):
	var o := MeshInstance3D.new()
	var d := b - a
	if r2 < 0.0:
		var c := CapsuleMesh.new()
		c.radius = r
		c.height = d.length() + r * 2.0
		c.radial_segments = 10
		c.rings = 3
		o.mesh = c
	else:
		var c := CylinderMesh.new()
		c.bottom_radius = r
		c.top_radius = r2
		c.height = d.length()
		o.mesh = c
	o.material_override = m
	o.position = (a + b) / 2.0
	o.quaternion = Quaternion(Vector3.UP, d.normalized())
	n.add_child(o)

static func skin_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var t := NoiseTexture2D.new()
	t.noise = FastNoiseLite.new()
	t.noise.frequency = 0.06
	var g := Gradient.new()
	g.set_color(0, Color(0.88, 0.8, 0.76))
	t.color_ramp = g
	m.albedo_texture = t
	m.albedo_color = c
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 6.0
	m.roughness = 0.55
	m.rim_enabled = true
	m.rim = 0.25
	return m

static func hand(s: float) -> Node3D:
	var n := Node3D.new()
	var skin := skin_mat(Color("b39282"))
	var cloth := skin_mat(Color("4a3222"))
	for i in 4:
		var y := 0.045 - i * 0.029
		var r := 0.0135 - i * 0.0008
		var pts: Array = []
		for a in [0.1, 1.25, 2.45, 3.5]:
			pts.append(Vector3(cos(a) * 0.043 * s, y - a * 0.004, -sin(a) * 0.043))
		for k in 3:
			seg(n, pts[k], pts[k + 1], r * (1.0 - k * 0.1), skin)
		var tip: Vector3 = pts[3]
		var out := Vector3(tip.x, 0, tip.z).normalized()
		seg(n, pts[1], pts[1] + Vector3(0, 0.002, 0), r * 1.22, skin)
		seg(n, tip + out * r * 0.55, tip.lerp(pts[2], 0.3) + out * r * 0.55, r * 0.55, skin_mat(Color("d8a8a0")))
		seg(n, pts[0], Vector3(0.05 * s, y * 0.7 - 0.01, 0.05), 0.018, skin)
	seg(n, Vector3(0.045 * s, -0.035, 0.05), Vector3(0.0, 0.035, 0.05), 0.02, skin)
	seg(n, Vector3(0.0, 0.035, 0.05), Vector3(-0.042 * s, 0.062, 0.012), 0.015, skin)
	var wrist := Vector3(0.06 * s, -0.035, 0.085)
	var elbow := wrist + Vector3(0.14 * s, -0.19, 0.25)
	seg(n, Vector3(0.048 * s, -0.01, 0.05), wrist, 0.034, skin)
	seg(n, wrist, elbow, 0.034, skin, 0.055)
	seg(n, wrist.lerp(elbow, 0.55), elbow + (elbow - wrist) * 0.6, 0.06, cloth, 0.078)
	var leather := skin_mat(Color("2e1b0e"))
	# palm heel, thumb pad, knuckles and tendons
	seg(n, Vector3(0.036 * s, -0.04, 0.03), Vector3(0.042 * s, 0.035, 0.022), 0.024, skin)
	seg(n, Vector3(0.028 * s, -0.035, 0.045), Vector3(0.004, 0.02, 0.052), 0.024, skin)
	for i in 4:
		var y := 0.045 - i * 0.029
		var k := Vector3(0.044 * s, y, -0.006)
		seg(n, k, k + Vector3(0.001, 0.001, 0), 0.0155 - i * 0.0008, skin)
		seg(n, k, Vector3(0.056 * s, y * 0.4 - 0.02, 0.07), 0.005, skin)
	# fingerless leather glove strap and stitched bracer
	for f in [0.02, 0.3, 0.55]:
		var a := wrist.lerp(elbow, f)
		seg(n, a, a + (elbow - wrist) * 0.07, 0.04 + f * 0.024, leather, 0.042 + f * 0.024)
	return n
