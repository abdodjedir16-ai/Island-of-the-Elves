extends "res://creature.gd"
# Skeletal rig + AnimationTree for Michael and zombies.
var root: Node3D
var skel: Skeleton3D
var tree: AnimationTree
var player_anim: AnimationPlayer
var head: Node3D
var belt: Node3D
var grip: Node3D
var boots: Array = []
static var cache = {}
static var libs = {}
var air = 0.0
var crouch = false
var crouch_k = 0.0
var guard = 0.0
var hurt = 0.0
var combo = 1
var was_strike = 0.0
var was_hurt = 0.0
var was_guard = 0.0
var dead = false
# Set before build() to restyle a character: {"shirt","pants","hair": Color, "long": bool}
var look: Dictionary = {}
const Gem = preload("res://gem.gd")
# name, parent, rest position (model units)
const BONES = [["hips",-1,Vector3(0,2.3,0)],["spine",0,Vector3(0,2.35,0)],["neck",1,Vector3(0,3.85,0)],
["arm_r",1,Vector3(0.75,3.5,0)],["fore_r",3,Vector3(0.9,2.95,0)],["arm_l",1,Vector3(-0.75,3.5,0)],["fore_l",5,Vector3(-0.9,2.95,0)],
["thigh_r",0,Vector3(0.39,2.25,0)],["shin_r",7,Vector3(0.39,1.2,0)],["foot_r",8,Vector3(0.39,0.35,0)],
["thigh_l",0,Vector3(-0.39,2.25,0)],["shin_l",10,Vector3(-0.39,1.2,0)],["foot_l",11,Vector3(-0.39,0.35,0)]]

func col(c: String, rough = 0.6) -> StandardMaterial3D:
	var k = Color(c)
	if look.has("hair") and c in ["3b2112", "6a3d1e"]:
		k = look.hair
	if kind == "zombie":
		if c == "4f7a46":
			return mat(Color("ff1505"), true)
		k = Color("c9c23a") if c == "f2efe8" else Color("4c8c28").darkened((1.0 - k.get_luminance()) * 0.35)
	var m = mat(k)
	m.roughness = rough
	return m

func add(p: Node3D, mesh: Mesh, m: Material, pos: Vector3, sc = Vector3.ONE, rot = Vector3.ZERO) -> MeshInstance3D:
	var o = MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = m
	o.position = pos
	o.rotation_order = EULER_ORDER_XYZ
	o.rotation = rot
	o.scale = sc
	p.add_child(o)
	return o

func sm(a: float, b: float, v: float) -> float:
	var t := clampf((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static var model: Dictionary = {}

static func _data() -> Dictionary:
	if model.is_empty():
		model = JSON.parse_string(FileAccess.get_file_as_string("res://hero.json"))
	return model

func make_mesh(z: bool) -> ArrayMesh:
	var d: Dictionary = _data()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in d.p.size() / 3:
		var v := Vector3(d.p[i * 3], d.p[i * 3 + 1], d.p[i * 3 + 2])
		var c := Color(d.c[i * 3], d.c[i * 3 + 1], d.c[i * 3 + 2])
		if z: # bare green hide with veins and mottling
			var vein := absf(sin(v.x * 9.0 + sin(v.y * 7.0) * 2.0) * sin(v.z * 8.0 + v.y * 5.0))
			c = Color(0.27, 0.53, 0.13).darkened(absf(sin(v.x * 31.0 + v.z * 27.0 + v.y * 19.0)) * 0.25)
			if vein < 0.08:
				c = Color(0.07, 0.2, 0.08)
		if not z and not look.is_empty():
			if v.y > 3.95 and c.r < 0.35:
				c = look.hair
			elif c.r < 0.6 and v.y > 2.45 and v.y <= 3.95:
				c = look.shirt
			elif c.r < 0.6 and v.y > 0.45 and v.y <= 2.25:
				c = look.pants
		var w: Array = [int(d.s[i * 3]), int(d.s[i * 3 + 1]), float(d.s[i * 3 + 2])]
		st.set_color(c)
		st.set_bones(PackedInt32Array([w[0], w[1], 0, 0]))
		st.set_weights(PackedFloat32Array([1.0 - w[2], w[2], 0.0, 0.0]))
		st.add_vertex(v)
	for i in d.i:
		st.add_index(int(i))
	st.generate_normals()
	return st.commit()

func attach(bone: String, offset: Vector3) -> Node3D:
	var a := BoneAttachment3D.new()
	skel.add_child(a)
	a.bone_name = bone
	return joint(a, offset)

func build(who: String):
	kind = who
	root = joint(self, Vector3.ZERO)
	root.rotation.y = PI
	root.scale = Vector3.ONE * 0.3875
	var z = kind == "zombie"
	skel = Skeleton3D.new()
	skel.name = "Skel"
	root.add_child(skel)
	for i in BONES.size():
		var b: Array = BONES[i]
		skel.add_bone(b[0])
		skel.set_bone_parent(i, b[1])
		var local: Vector3 = b[2] - (BONES[b[1]][2] if b[1] >= 0 else Vector3.ZERO)
		skel.set_bone_rest(i, Transform3D(Basis(), local))
		skel.set_bone_pose_position(i, local)
	var key: String = str(kind) + str(look)
	if not cache.has(key):
		cache[key] = make_mesh(z)
	var body_mat := StandardMaterial3D.new()
	body_mat.vertex_color_use_as_albedo = true
	body_mat.vertex_color_is_srgb = true
	body_mat.roughness = 0.75
	body_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := add(skel, cache[key], body_mat, Vector3.ZERO)
	mi.extra_cull_margin = 4.0
	mi.skin = skel.create_skin_from_rest_transforms()
	head = attach("neck", Vector3(0, 0.4, 0))
	belt = attach("hips", Vector3(0, 0.12, 0))
	grip = attach("fore_r", Vector3(0.1, -0.8, 0))
	grip.scale = Vector3.ONE / 0.3875
	var ball = SphereMesh.new()
	ball.radius = 1
	ball.height = 2
	ball.radial_segments = 8
	ball.rings = 4
	var skin = col("b98266")
	var hair = col("3b2112", 0.45)
	var light = col("6a3d1e", 0.4)
	var leather = col("2a1409", 0.4)
	var brass = col("d9a93a", 0.25)
	var black = col("0c0806", 0.3)
	for k in [-1, 1]:
		var e = Vector3(k * 0.088, 0.065, -0.247)
		add(head, ball, col("f2efe8"), e, Vector3(0.045, 0.027, 0.022))
		add(head, ball, col("4f7a46"), e + Vector3(0, 0, -0.017), Vector3(0.022, 0.022, 0.009))
		add(head, ball, black, e + Vector3(0, 0, -0.025), Vector3(0.011, 0.011, 0.004))
		add(head, ball, hair, Vector3(k * 0.092, 0.118, -0.25), Vector3(0.062, 0.013, 0.018), Vector3(0, 0, -k * 0.12))
		add(head, ball, skin, Vector3(k * 0.258, -0.01, 0.03), Vector3(0.025, 0.065, 0.045))
		add(head, ball, skin, Vector3(k * 0.027, -0.043, -0.282), Vector3(0.022, 0.019, 0.022))
	add(head, ball, skin, Vector3(0, 0.02, -0.262), Vector3(0.022, 0.075, 0.03), Vector3(0.25, 0, 0))
	add(head, ball, skin, Vector3(0, -0.035, -0.298), Vector3(0.033, 0.027, 0.03))
	add(head, ball, col("9a4f46"), Vector3(0, -0.118, -0.272), Vector3(0.064, 0.012, 0.017))
	for i in (0 if z else 18):
		add(head, ball, hair if i % 4 else light, Vector3((i % 6 - 2.5) * 0.018, -0.14 - (i / 6) * 0.012, -0.262), Vector3(0.009, 0.014, 0.008))
	if not z:
		var cap = SphereMesh.new()
		cap.radius = 0.285
		cap.height = 0.285
		cap.is_hemisphere = true
		add(head, cap, hair, Vector3(0, 0.11, 0.04), Vector3(1, 1.12, 1.18), Vector3(0.4, 0, 0))
		var strands: int = 20 if z else 100
		for i in strands:
			var a = (i % 20 - 9.5) * 0.105
			var t = -0.82 + (i / 20) * 0.43
			add(head, ball, hair if i % 6 else light, Vector3(sin(a) * cos(t) * 0.29, 0.11 + cos(a) * cos(t) * 0.31, 0.04 + sin(t) * 0.34), Vector3(0.027, 0.032, 0.145), Vector3(-t, a * 0.3, -a))
		for i in 11:
			var k = i - 5
			add(head, ball, hair if i % 3 else light, Vector3(k * 0.035, 0.19 - abs(k) * 0.004, -0.225), Vector3(0.026, 0.05, 0.045), Vector3(0, 0, -k * 0.055))
	if not z:
		add(belt, cyl(1, 1, 0.12), leather, Vector3.ZERO, Vector3(0.4, 1, 0.29))
		add(belt, box(0.14, 0.11, 0.04), brass, Vector3(0, 0, -0.3))
	for k in [1, -1]:
		var g = attach("foot_r" if k == 1 else "foot_l", Vector3(-0.03 if k == 1 else -0.03, -0.05, -0.05 if k == 1 else 0.1))
		boots.append(g)
		if z:
			add(g, ball, skin, Vector3(0, -0.14, -0.1), Vector3(0.14, 0.11, 0.3))
			for n in 3:
				add(g, cyl(0.03, 0.0, 0.16), mat(Color("d8d2a8")), Vector3((n - 1) * 0.08, -0.18, -0.42), Vector3.ONE, Vector3(PI / 2, 0, 0))
			continue
		add(g, cyl(0.155, 0.13, 0.55), leather, Vector3(0, 0.17, 0.02))
		add(g, cyl(0.175, 0.175, 0.056), light, Vector3(0, 0.45, 0.02))
		add(g, ball, leather, Vector3(0, -0.13, -0.12), Vector3(0.16, 0.13, 0.34))
		add(g, box(0.31, 0.07, 0.66), black, Vector3(0, -0.255, -0.11))
		for n in 5:
			add(g, box(0.012, 0.012, 0.09), brass, Vector3((n - 2) * 0.045, 0.02, -0.105))
		for y in [0.02, 0.27]:
			add(g, cyl(0.162, 0.162, 0.045), black, Vector3(0, y, 0.02))
			add(g, box(0.07, 0.07, 0.03), brass, Vector3(k * 0.08, y, -0.14))
	if look.get("long", false):
		add(head, ball, hair, Vector3(0, -0.08, 0.17), Vector3(0.25, 0.34, 0.14))
	if kind == "player" and look.is_empty():
		var chest := attach("spine", Vector3(0, 1.08, -0.33))
		Gem.make(chest, 0.1, 0.6)
	if z:
		var bone := mat(Color("d8d2a8"))
		for k in [-1, 1]:
			add(head, cyl(0.014, 0.0, 0.085), bone, Vector3(k * 0.035, -0.135, -0.285))
			var hand := attach("fore_r" if k == 1 else "fore_l", Vector3(k * 0.1, -0.85, 0))
			for n in 3:
				add(hand, cyl(0.026, 0.0, 0.3), bone, Vector3((n - 1) * 0.07, -0.16, -0.05), Vector3.ONE, Vector3(0.35, 0, 0))
		var back := attach("spine", Vector3.ZERO)
		for i in 5:
			add(back, cyl(0.0, 0.055, 0.2), bone, Vector3(0, 0.1 + i * 0.27, 0.33), Vector3.ONE, Vector3(1.3, 0, 0))
	var shade := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(1.1, 1.1)
	shade.mesh = quad
	var sh := StandardMaterial3D.new()
	sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh.albedo_texture = preload("res://fx.gd").soft()
	sh.albedo_color = Color(0, 0, 0, 0.65)
	shade.material_override = sh
	shade.position.y = 0.04
	add_child(shade)
	make_animations()

func cyl(top: float, bottom: float, height: float) -> CylinderMesh:
	var c = CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	return c

func box(x: float, y: float, z: float) -> BoxMesh:
	var b = BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

# Pose values: hip/knee/sh/el are Vector2(right,left); lean, twist, roll, y.
func gait(t: float, amp: float, run: float, low: float) -> Dictionary:
	var p := {"hip": Vector2.ZERO, "knee": Vector2.ZERO, "sh": Vector2.ZERO, "el": Vector2.ZERO}
	var ph := t * TAU
	for i in 2:
		var a := ph + PI * i
		p.hip[i] = sin(a) * amp * (0.55 + run * 0.4) + run * 0.16 + low * 0.75
		p.knee[i] = (pow(maxf(0.0, cos(a)), 1.7) * (1.05 + run * 0.95) + maxf(0.0, -sin(2 * a)) * 0.22) * amp + 0.03 + low * 1.35
		p.sh[i] = -sin(a) * amp * (0.55 + run * 0.7) + run * 0.1
		p.el[i] = 0.22 + run * 1.4 + maxf(0.0, -sin(a)) * amp * 0.35
	p.lean = amp * (0.07 + run * 0.27) + low * 0.35 + sin(ph) * 0.015 * (1.0 - amp)
	p.twist = sin(ph) * amp * (0.12 + run * 0.1)
	p.roll = sin(ph) * 0.035 * amp
	p.y = run * absf(cos(ph)) * 0.24
	p.lean += run * 0.08
	if kind == "zombie":
		p.sh = Vector2(1.35 + sin(ph) * 0.12, 1.2 - sin(ph) * 0.12)
		p.el = Vector2(0.2, 0.35)
		p.lean += 0.34
		p.roll *= 2.5
	return p

# Key = [time, right shoulder, right elbow, left shoulder, left elbow, lean, twist]
func clip_pose(k: Array) -> Dictionary:
	return {"hip": Vector2(0.18, -0.12), "knee": Vector2(0.2, 0.25), "sh": Vector2(k[1], k[3]), "el": Vector2(k[2], k[4]), "lean": k[5], "twist": k[6], "roll": 0.0, "y": 0.0}

func write_pose(a: Animation, tracks: Dictionary, t: float, p: Dictionary):
	var rot := {"spine": Vector3(-p.lean, p.twist, 0), "neck": Vector3(p.lean * 0.6, -p.twist * 0.7, 0), "hips": Vector3(0, -p.twist * 0.35, p.roll),
		"arm_r": Vector3(p.sh.x, 0, 0.04), "arm_l": Vector3(p.sh.y, 0, -0.04), "fore_r": Vector3(p.el.x, 0, 0), "fore_l": Vector3(p.el.y, 0, 0),
		"thigh_r": Vector3(p.hip.x, 0, 0), "thigh_l": Vector3(p.hip.y, 0, 0), "shin_r": Vector3(-p.knee.x, 0, 0), "shin_l": Vector3(-p.knee.y, 0, 0),
		"foot_r": Vector3((p.knee.x - p.hip.x) * 0.8, 0, 0), "foot_l": Vector3((p.knee.y - p.hip.y) * 0.8, 0, 0)}
	for bone in rot:
		if tracks.has(bone):
			a.rotation_track_insert_key(tracks[bone], t, Quaternion.from_euler(rot[bone]))
	# Keep the lowest foot on the ground.
	var low: float = minf(leg(Vector2(0.1, 0), p.hip.x, p.knee.x).x, leg(Vector2(0.1, 0), p.hip.y, p.knee.y).x)
	a.position_track_insert_key(tracks["pos"], t, Vector3(0, 2.3 + 0.1 - low + p.y, 0))

func new_clip(length: float, loop: bool) -> Array:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for b in BONES:
		var i := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(i, "Skel:" + b[0])
		tracks[b[0]] = i
	var ip := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(ip, "Skel:hips")
	tracks["pos"] = ip
	return [a, tracks]

func make_library() -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for g in [["idle", 0.0, 0.0, 0.0], ["walk", 1.0, 0.0, 0.0], ["run", 1.0, 1.0, 0.0], ["crouch_idle", 0.0, 0.0, 1.0], ["crouch_walk", 0.6, 0.0, 1.0]]:
		var c := new_clip(1.0, true)
		for i in 17:
			write_pose(c[0], c[1], i / 16.0, gait(i / 16.0, g[1], g[2], g[3]))
		lib.add_animation(g[0], c[0])
	var rest := [0.0, 0.1, 0.25, 0.1, 0.25, 0.05, 0.0]
	var clips := {
		"attack1": [[0.14, 2.5, 1.2, 0.5, 0.9, -0.1, -0.55], [0.2, 1.3, 0.2, -0.3, 0.6, 0.35, 0.45], [0.32, 0.5, 0.3, -0.4, 0.5, 0.42, 0.6]],
		"attack2": [[0.14, 1.5, 1.6, 0.4, 0.8, 0.0, 0.7], [0.2, 1.4, 0.15, -0.2, 0.7, 0.22, -0.35], [0.32, 0.9, 0.5, -0.3, 0.6, 0.2, -0.65]],
		"attack3": [[0.16, 3.0, 0.9, 2.8, 1.0, -0.3, 0.0], [0.23, 1.1, 0.1, 1.0, 0.2, 0.6, 0.0], [0.36, 0.5, 0.2, 0.45, 0.3, 0.7, 0.0]],
		"block": [[0.1, 1.3, 1.6, 1.2, 1.7, -0.05, 0.2], [0.42, 1.3, 1.6, 1.2, 1.7, -0.05, 0.2]],
		"hurt": [[0.08, -0.5, 0.9, -0.4, 1.0, -0.38, 0.3], [0.22, -0.2, 0.6, -0.2, 0.7, -0.12, 0.1]],
		"dodge": [[0.08, -0.7, 0.7, -0.7, 0.7, 0.6, 0.0], [0.2, 0.8, 0.9, 0.8, 0.9, 0.45, 0.0]]}
	if kind == "zombie":
		clips["attack1"] = [[0.2, 2.3, 0.3, 2.2, 0.3, -0.2, 0.0], [0.35, 1.1, 0.9, 1.1, 0.9, 0.6, 0.0]]
	for name in clips:
		var keys: Array = clips[name]
		var c := new_clip(0.5, false)
		write_pose(c[0], c[1], 0.0, clip_pose(rest))
		for k in keys:
			write_pose(c[0], c[1], k[0], clip_pose(k))
		write_pose(c[0], c[1], 0.5, clip_pose(rest))
		lib.add_animation(name, c[0])
	var die := new_clip(0.9, false)
	for k in [[0.0, 0.0, 0.0], [0.3, -0.35, 0.9], [0.9, -0.1, 0.2]]:
		var p := clip_pose([k[0], -k[1] * 3.0, 0.4, -k[1] * 2.0, 0.6, k[1], 0.0])
		p.knee = Vector2(k[2], k[2] * 1.3)
		p.hip = Vector2(k[2] * 0.5, k[2] * 0.4)
		write_pose(die[0], die[1], k[0], p)
	lib.add_animation("die", die[0])
	return lib

func anim_node(name: String) -> AnimationNodeAnimation:
	var n := AnimationNodeAnimation.new()
	n.animation = name
	return n

func space(points: Array) -> AnimationNodeBlendSpace1D:
	var b := AnimationNodeBlendSpace1D.new()
	b.min_space = 0.0
	b.max_space = 9.0
	b.sync = true
	for p in points:
		b.add_blend_point(anim_node(p[0]), p[1])
	return b

func make_animations():
	if not libs.has(kind):
		libs[kind] = make_library()
	player_anim = AnimationPlayer.new()
	root.add_child(player_anim)
	player_anim.add_animation_library("", libs[kind])
	var bt := AnimationNodeBlendTree.new()
	bt.add_node("stand", space([["idle", 0.0], ["walk", 3.2], ["run", 8.0]]))
	bt.add_node("low", space([["crouch_idle", 0.0], ["crouch_walk", 2.2]]))
	bt.add_node("crouch", AnimationNodeBlend2.new())
	bt.add_node("rate", AnimationNodeTimeScale.new())
	bt.add_node("clip", anim_node("attack1"))
	var shot := AnimationNodeOneShot.new()
	shot.fadein_time = 0.08
	shot.fadeout_time = 0.18
	# Upper body only, so legs keep walking during actions.
	shot.filter_enabled = true
	for bone in ["spine", "neck", "arm_r", "arm_l", "fore_r", "fore_l"]:
		shot.set_filter_path("Skel:" + bone, true)
	bt.add_node("action", shot)
	bt.connect_node("crouch", 0, "stand")
	bt.connect_node("crouch", 1, "low")
	bt.connect_node("rate", 0, "crouch")
	bt.connect_node("action", 0, "rate")
	bt.connect_node("action", 1, "clip")
	bt.connect_node("output", 0, "action")
	tree = AnimationTree.new()
	tree.tree_root = bt
	root.add_child(tree)
	tree.anim_player = tree.get_path_to(player_anim)
	tree.active = true

func play(name: String):
	if dead:
		return
	(tree.tree_root as AnimationNodeBlendTree).get_node("clip").animation = name
	tree.set("parameters/action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func die():
	dead = true
	tree.active = false
	player_anim.play("die", 0.1)
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_property(root, "rotation:x", PI / 2, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(root, "position:y", 0.12, 0.55)

func rot_p(p: Vector2, py: float, an: float) -> Vector2:
	var d = p.x - py
	return Vector2(py + d * cos(an) - p.y * sin(an), d * sin(an) + p.y * cos(an))

func leg(p: Vector2, hip: float, knee: float) -> Vector2:
	p = rot_p(p, 0.35, (knee - hip) * 0.8 * smoothstep(0.0, 1.0, clamp((0.55 - p.x) / 0.25, 0.0, 1.0)))
	p = rot_p(p, 1.2, -knee * clamp((1.38 - p.x) / 0.3, 0.0, 1.0))
	return rot_p(p, 2.25, hip * clamp((2.5 - p.x) / 0.55, 0.0, 1.0))

func animate(dt: float):
	phase += dt * speed * (2.3 - min(speed, 8.0) * 0.08)
	strike = max(0.0, strike - dt * 2.0)
	crouch_k = move_toward(crouch_k, 1.0 if crouch else 0.0, dt * 5.0)
	guard = maxf(0.0, guard - dt)
	hurt = maxf(0.0, hurt - dt)
	if strike > was_strike:
		play("attack%d" % (combo if kind == "player" else 1))
	if hurt > was_hurt:
		play("hurt")
	if guard > was_guard:
		play("block")
	was_strike = strike
	was_hurt = hurt
	was_guard = guard
	tree.set("parameters/stand/blend_position", speed)
	tree.set("parameters/low/blend_position", speed)
	tree.set("parameters/crouch/blend_amount", crouch_k)
	tree.set("parameters/rate/scale", maxf(0.35, speed * (2.3 - minf(speed, 8.0) * 0.08) / TAU))
