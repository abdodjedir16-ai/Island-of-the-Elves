extends Node
# Drinking, eating, cooking, hunting arrows and the opening scene.
const Hands = preload("res://hands.gd")
const Fx = preload("res://fx.gd")
var m
var btn := Button.new()
var mode := ""
var busy := 0.0
var thirst := 80.0
var meat := 0
var cooked := 0
var arrows_air: Array = []
var intro := -1.0
var cinema := false # true while cinematic.gd owns the camera
var veil := ColorRect.new()
var line := Label.new()

func setup(main, ui: CanvasLayer):
	m = main
	btn.size = Vector2(190, 80)
	btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_theme_font_size_override("font_size", 32)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.09, 0.13, 0.85)
	st.border_color = Color("8fd8ff")
	st.set_border_width_all(3)
	st.set_corner_radius_all(40)
	btn.add_theme_stylebox_override("normal", st)
	ui.add_child(btn)
	veil.color = Color(0, 0, 0, 0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(veil)
	line.add_theme_font_size_override("font_size", 44)
	line.add_theme_color_override("font_outline_color", Color.BLACK)
	line.add_theme_constant_override("outline_size", 10)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	line.position.y -= 150
	ui.add_child(line)

func press(pos: Vector2) -> bool:
	if not btn.visible or not btn.get_global_rect().has_point(pos):
		return false
	if mode == "drink":
		act(Color(0.45, 0.7, 0.85, 0.65), 2.6, true)
		for i in 3:
			get_tree().create_timer(1.2 + i * 0.35).timeout.connect(gulp.bind(420.0))
		thirst = 100.0
	elif mode == "cook":
		meat -= 1
		cook()
	else:
		if mode == "meat":
			cooked -= 1
			m.hp = minf(100.0, m.hp + 30.0)
		else:
			m.world.berry -= 1
			m.hp = minf(100.0, m.hp + 12.0)
		act(Color("8a4524") if mode == "meat" else Color("b01822"), 2.0, false)
		for i in 3:
			get_tree().create_timer(0.8 + i * 0.3).timeout.connect(gulp.bind(130.0))
	return true

func gulp(freq: float):
	var p: AudioStreamPlayer = m.sound(0.16, freq, 0.25 if freq > 200 else 0.8)
	p.pitch_scale = randf_range(0.85, 1.2)
	p.volume_db = -6
	p.finished.connect(p.queue_free)
	p.play()

# Hands bring water (both) or food (one) up to the mouth.
func act(color: Color, dur: float, both: bool):
	busy = dur
	m.ex.view.visible = false
	m.player.crouch = both
	var rig := Node3D.new()
	m.cam.add_child(rig)
	rig.position = Vector3(0, -0.6, -0.5)
	for s in ([1.0, -1.0] if both else [1.0]):
		var h := Hands.hand(s)
		h.position = Vector3(0.09 * s, 0, 0)
		h.rotation = Vector3(-1.2, 0, 0.5 * s)
		rig.add_child(h)
	var food := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.04 if both else 0.11
	var mt := StandardMaterial3D.new()
	mt.albedo_color = color
	mt.roughness = 0.1 if both else 0.5
	if both:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ball.radius = 0.09
	ball.material = mt
	food.mesh = ball
	food.position = Vector3(0 if both else 0.03, 0.04, 0)
	rig.add_child(food)
	if both:
		ball.height = 0.012
		ball.radius = 0.075
		var drops := Fx.particles(rig, Vector2(0.012, 0.035), 40, 0.45, [Color(0.85, 0.95, 1, 0.8), Color(0.6, 0.8, 0.95, 0.6), Color(0.5, 0.7, 0.9, 0)], false)
		drops.position = Vector3(0, 0.02, 0)
		drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		drops.emission_sphere_radius = 0.06
		drops.direction = Vector3.DOWN
		drops.spread = 8.0
		drops.gravity = Vector3(0, -3.0, 0)
		drops.local_coords = true
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	if both: # reach down, scoop, then drink
		t.tween_property(rig, "position", Vector3(0, -0.45, -0.75), 0.6)
		t.tween_interval(0.25)
	t.tween_property(rig, "position", Vector3(0 if both else 0.06, -0.17, -0.3), 0.65)
	t.parallel().tween_property(rig, "rotation:x", 0.55, 0.65)
	t.tween_interval(dur - (1.95 if both else 1.1))
	t.tween_property(rig, "position", Vector3(0, -0.7, -0.45), 0.4)
	t.tween_callback(rig.queue_free)
	t.tween_callback(func():
		m.player.crouch = false
		m.ex.view.visible = true)

func cook():
	busy = 0.3
	var fire: Node3D = near_fire()
	var n := Node3D.new()
	fire.add_child(n)
	Hands.seg(n, Vector3(-0.6, 0.75, 0), Vector3(0.6, 0.75, 0), 0.015, Hands.skin_mat(Color("5a3a20")))
	var mt := Hands.skin_mat(Color("c0485a"))
	Hands.seg(n, Vector3(-0.15, 0.75, 0), Vector3(0.15, 0.75, 0), 0.09, mt)
	m.world.say("🍖 اللحم ينضج…")
	var t := create_tween()
	t.tween_property(mt, "albedo_color", Color("5c2c14"), 6.0)
	t.tween_callback(func():
		cooked += 1
		n.queue_free()
		m.world.say("🍖 نضج اللحم"))

func near_fire() -> Node3D:
	for f in m.ex.fires:
		if f.position.distance_to(m.player.position) < 3.5:
			return f
	return null

func shoot(power := 1.0):
	var n := Node3D.new()
	var shaft := Hands.skin_mat(Color("a57c4c"))
	Hands.seg(n, Vector3(0, 0, 0.45), Vector3(0, 0, -0.38), 0.009, shaft)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("b8bec6")
	steel.metallic = 0.85
	steel.roughness = 0.28
	Hands.seg(n, Vector3(0, 0, -0.37), Vector3(0, 0, -0.49), 0.028, steel, 0.0)
	Hands.seg(n, Vector3(0, 0, -0.34), Vector3(0, 0, -0.39), 0.013, Hands.skin_mat(Color("3a2a1c")))
	for i in 3:
		var turn := Basis(Vector3.BACK, i * TAU / 3.0)
		var vane := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.15, 0.04, 0.003)
		prism.left_to_right = 0.85
		vane.mesh = prism
		vane.material_override = Hands.skin_mat(Color("b8322a") if i == 0 else Color("e6ded0"))
		vane.transform = Transform3D(turn * Basis(Vector3.UP, -PI / 2) , turn * Vector3(0, 0.027, 0.33))
		n.add_child(vane)
	m.add_child(n)
	var dir: Vector3 = -m.cam.global_basis.z
	n.position = m.cam.position + dir * 0.8
	n.look_at(n.position + dir)
	arrows_air.append([n, dir * (30.0 + 55.0 * power)])
	gulp(95.0)

# Returns the tree, ground or wall hit at this point.
func solid_at(prev: Vector3, q: Vector3) -> bool:
	var ground: float = m.h(q.x, q.z)
	if q.y < ground:
		return true
	var cell := Vector2i(floori(q.x / 12.0), floori(q.z / 12.0))
	for t in m.tree_cells.get(cell, []):
		if Vector2(q.x - t.x, q.z - t.z).length() < 0.24 and q.y < m.h(t.x, t.z) + 4.5:
			return true
	return q.y < ground + 3.0 and m.blocked_at(prev, q, 0.02)

func stuck(n: Node3D, at: Vector3, dir: Vector3):
	n.position = at - dir * 0.37
	var t := n.create_tween()
	t.tween_interval(90.0)
	t.tween_callback(n.queue_free)

func fly(dt: float):
	for a in arrows_air.duplicate():
		var n: Node3D = a[0]
		var from := n.position
		a[1] += Vector3(0, -9.8 * dt, 0)
		var to: Vector3 = from + a[1] * dt
		var dir: Vector3 = a[1].normalized()
		var done := false
		var prev := from
		var steps := int(from.distance_to(to) / 0.2) + 1
		for i in range(1, steps + 1):
			var q := from.lerp(to, float(i) / steps)
			for c in m.all.duplicate():
				if c.kind == "player":
					continue
				var mid: Vector3 = c.position + Vector3(0, 0.9, 0)
				if Geometry3D.get_closest_point_to_segment(mid, prev, q).distance_to(mid) < 0.6:
					stuck(n, q + dir * 0.25, dir)
					n.reparent(c)
					m.damage_creature(c, m.ex.damage() + 1, false)
					done = true
					break
			if not done and solid_at(prev, q):
				stuck(n, q, dir)
				play_hit()
				done = true
			if done:
				break
			prev = q
		if not done:
			n.position = to
			n.look_at(to + a[1])
			if from.distance_to(m.player.position) > 350.0:
				n.queue_free()
				done = true
		if done:
			arrows_air.erase(a)

func play_hit():
	m.act.play(0.14, 120.0, 0.6)

func opening(dt: float):
	intro += dt
	var t := intro
	var p: Vector3 = m.player.position
	var rise := smoothstep(7.0, 11.0, t)
	m.cam.position = p + Vector3(0, lerpf(0.28, 1.72, rise), 0)
	m.cam.rotation = Vector3(lerpf(0.9, 0.0, smoothstep(3.0, 10.0, t)) + sin(t * 1.3) * 0.02, m.yaw + PI + sin(t * 0.7) * 0.25 * (1.0 - rise), lerpf(1.35, 0.0, rise))
	var blink := 0.0 if t < 2.0 else maxf(0.0, sin((t - 2.0) * 2.4)) * (1.0 - smoothstep(4.0, 6.5, t))
	veil.color.a = maxf(1.0 - smoothstep(1.2, 4.0, t), blink * 0.85)
	m.ex.view.visible = false
	line.text = "" if t < 2.0 else ("…صوت أمواج…" if t < 4.5 else ("رأسي… ماذا حدث؟" if t < 7.0 else ("السفينة… أين الجميع؟" if t < 9.5 else ("أين أنا؟" if t < 11.5 else "المهمة: ابقَ على قيد الحياة"))))
	if t > 14.0:
		finish()

func finish():
	intro = -1.0
	veil.color.a = 0.0
	line.text = ""
	m.ex.view.visible = true
	var f := FileAccess.open("user://intro_v49", FileAccess.WRITE)
	if f:
		f.store_string("1")

func _process(dt):
	fly(dt)
	if intro >= 0.0:
		btn.visible = false
		if not cinema:
			opening(dt)
		return
	busy -= dt
	thirst = maxf(0.0, thirst - dt * 0.25)
	if thirst <= 0.0:
		m.hp -= dt * 2.0
	var p: Vector3 = m.player.position
	var ahead: Vector3 = p + Vector3(sin(m.yaw), 0, cos(m.yaw)) * 2.5
	mode = ""
	if meat > 0 and near_fire() != null:
		mode = "cook"
	elif cooked > 0:
		mode = "meat"
	elif m.h(ahead.x, ahead.z) < 0.15 or m.h(p.x, p.z) < 0.3:
		mode = "drink"
	elif m.world.berry > 0:
		mode = "fruit"
	if mode == "meat" and thirst < 60.0 and m.h(ahead.x, ahead.z) < 0.15:
		mode = "drink"
	btn.visible = mode != "" and busy <= 0.0 and not m.world.panel.visible and not m.ex.buttons[3].visible
	btn.text = {"": "", "cook": "🔥 اشوِ اللحم", "meat": "🍖 كُل", "drink": "💧 اشرب", "fruit": "🍎 كُل"}[mode]
	var s: Vector2 = m.get_viewport().get_visible_rect().size
	btn.position = Vector2(s.x / 2 - 95, s.y - 105)
