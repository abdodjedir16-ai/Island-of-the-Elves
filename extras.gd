extends Node
const Hands = preload("res://hands.gd")
const Fx = preload("res://fx.gd")
const Nature = preload("res://nature.gd")
var sway = 0.0
var m
var env: Environment
var sun: DirectionalLight3D
var first = true
var night = false
var weapon = 0
var has_shovel = false
var fires: Array = []
var buttons: Array = []
var clock = 40.0
var rain: CPUParticles3D
var snow: CPUParticles3D
var held: Node3D
var torch: Node3D
var view: Node3D
var dot = ColorRect.new()
var info = Label.new()
var stick = Panel.new()
var knob = Panel.new()
var running = false
var jump = 0.0
var vy = 0.0
var map: TextureRect
var editing = false
var grab = -1
var custom = {}
var seen = {}
var fog_img: Image
var fog_tex: ImageTexture
var fog_t = 0.0
var snow_cover = 0.0
var puddle = 0.0
var ltorch: Node3D
var torch_on = true
var map_big = false
var names = ["🪓 فأس", "🔱 رمح", "🏹 قوس", "⚒ مجرفة"]

func setup(main, e: Environment, s: DirectionalLight3D, ui: CanvasLayer):
	m = main
	env = e
	sun = s
	var labels = ["⚔ ضرب", "🔄 سلاح", "👁 منظور أول", "🔥 نار 5", "⛺ خيمة 10", "🕯 شمعة 1", "🏠 بيت 30", "⚒ صناعة", "🎒 الحقيبة", "📖 الكتاب", "⤒\nقفز", "🏃\nركض", "💨\nمراوغة", "✋\nتفاعل", "🍓\nكُل", "🧎\nانحناء", "🛡\nصد", "✥\nترتيب", "🔥\nمشعل"]
	for i in labels.size():
		var b = Button.new()
		b.text = labels[i]
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_theme_font_size_override("font_size", 28)
		b.size = Vector2(170, 66)
		b.visible = i < 2 or i > 6
		var round_btn = i < 3 or (i > 9 and i < 17) or i == 18
		var st = StyleBoxFlat.new()
		st.bg_color = Color(0.05, 0.07, 0.06, 0.55)
		st.border_color = Color("e8c87a")
		st.set_border_width_all(3)
		st.set_corner_radius_all(80 if round_btn else 16)
		b.add_theme_stylebox_override("normal", st)
		if round_btn:
			var d = 150 if i == 0 else 108
			b.size = Vector2(d, d)
			b.text = b.text.replace("⚔ ", "🪓\n").replace("🔄 ", "🔄\n").replace("👁 ", "👁\n")
		ui.add_child(b)
		preload("res://icons.gd").dress(b, i, round_btn)
		buttons.append(b)
	for r in [[stick, 220, 0.3], [knob, 96, 0.75]]:
		var st = StyleBoxFlat.new()
		st.bg_color = Color(0.91, 0.78, 0.48, r[2])
		st.set_corner_radius_all(120)
		r[0].add_theme_stylebox_override("panel", st)
		r[0].size = Vector2(r[1], r[1])
		r[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(r[0])
	info.position = Vector2(30, 65)
	info.add_theme_font_size_override("font_size", 26)
	ui.add_child(info)
	var img = Image.create(300, 300, false, Image.FORMAT_RGB8)
	for x in 300:
		for z in 300:
			var wx: float = x * 6 - 900
			var wz: float = z * 6 - 900
			var y: float = m.h(wx, wz)
			var c := Color("1d5a86").lerp(Color("4fa3c4"), clampf(1.0 + y / 4.0, 0.0, 1.0))
			if y >= 0.2:
				c = Color("d8c58c") if y < 1.3 else Color("4f8a34").lerp(Color("2f5a28"), clampf((y - 3.0) / 6.0, 0.0, 1.0))
				c = c.lerp(Color("8a7a64"), clampf((y - 12.0) / 10.0, 0.0, 1.0)).lerp(Color("f2f4f8"), clampf((y - 27.0) / 8.0, 0.0, 1.0))
				var shade := clampf((y - m.h(wx - 8.0, wz - 8.0)) * 0.09, -0.35, 0.35)
				c = c.lightened(shade) if shade > 0.0 else c.darkened(-shade)
				if int(y / 6.0) != int(m.h(wx + 6.0, wz) / 6.0):
					c = c.darkened(0.18)
			if x < 3 or z < 3 or x > 296 or z > 296:
				c = Color("e8c87a")
			img.set_pixel(x, z, c)
	map = TextureRect.new()
	map.texture = ImageTexture.create_from_image(img)
	map.position = Vector2(30, 105)
	map.size = Vector2(160, 160)
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ui.add_child(map)
	dot.size = Vector2.ZERO
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(0, 9), Vector2(-5, -5), Vector2(5, -5)])
	arrow.color = Color("ff3020")
	dot.add_child(arrow)
	map.add_child(dot)
	rain = fall(Vector2(0.018, 0.75), Color(0.72, 0.82, 1, 0.55), 22.0, 1100)
	snow = fall(Vector2(0.075, 0.075), Color(0.95, 0.97, 1, 0.95), 1.6, 1400)
	snow.spread = 25.0
	snow.gravity = Vector3(0.35, 0, 0.15)
	view = Node3D.new()
	view.position = Vector3(0.27, -0.28, -0.48)
	m.cam.add_child(view)
	equip()

func mesh(parent: Node3D, me: Mesh, color: String, pos: Vector3, rot = Vector3.ZERO) -> MeshInstance3D:
	var o = MeshInstance3D.new()
	o.mesh = me
	var mt = StandardMaterial3D.new()
	mt.albedo_color = Color(color)
	if color in ["9aa0a8", "b0b6be", "dfe4ea", "7d848c"]:
		mt.metallic = 0.85
		mt.roughness = 0.25
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	o.material_override = mt
	o.position = pos
	o.rotation = rot
	parent.add_child(o)
	return o

func box(x: float, y: float, z: float) -> BoxMesh:
	var b = BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func cyl(top: float, bottom: float, height: float, sides = 10) -> CylinderMesh:
	var c = CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	return c

func steel(c: Color, rough: float) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.metallic = 0.8
	mt.roughness = rough
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mt

# Spade: D grip, wooden shaft, brass collar and a pointed steel blade.
func shovel_model() -> Node3D:
	var n := Node3D.new()
	var wd := Nature.wood_mat(Color("7a4a22"))
	mesh(n, cyl(0.024, 0.024, 0.85), "7a4a22", Vector3(0, 0.2, 0)).material_override = wd
	for x in [-0.07, 0.07]:
		Hands.seg(n, Vector3(0, -0.2, 0), Vector3(x, -0.33, 0), 0.016, wd)
	Hands.seg(n, Vector3(-0.07, -0.33, 0), Vector3(0.07, -0.33, 0), 0.022, wd)
	var iron := steel(Color("9aa1a9"), 0.3)
	var gold := steel(Color("d9a93a"), 0.25)
	mesh(n, cyl(0.03, 0.038, 0.16), "d9a93a", Vector3(0, 0.66, 0)).material_override = gold
	mesh(n, box(0.23, 0.22, 0.022), "9aa1a9", Vector3(0, 0.84, 0)).material_override = iron
	var tip := mesh(n, cyl(0.0, 0.115, 0.15), "9aa1a9", Vector3(0, 1.025, 0))
	tip.material_override = iron
	tip.scale.z = 0.12
	for x in [-0.115, 0.115]:
		mesh(n, box(0.014, 0.22, 0.032), "9aa1a9", Vector3(x, 0.84, 0)).material_override = iron
	mesh(n, box(0.025, 0.24, 0.036), "d9a93a", Vector3(0, 0.82, 0)).material_override = gold
	return n

func tool_model() -> Node3D:
	if weapon == 3:
		return shovel_model()
	var n = Node3D.new()
	if weapon == 0:
		mesh(n, cyl(0.022, 0.028, 0.8), "6b4a2a", Vector3(0, 0.2, 0)).material_override = Nature.wood_mat(Color("8a5a30"))
		var iron := steel(Color("5a5f66"), 0.45)
		var edge := steel(Color("dfe5ec"), 0.18)
		mesh(n, blade(0.052), "5a5f66", Vector3(0, 0.53, 0), Vector3(0, -PI / 2, 0)).material_override = iron
		var sharp := mesh(n, blade(0.056), "dfe5ec", Vector3(0, 0.53, -0.12), Vector3(0, -PI / 2, 0))
		sharp.material_override = edge
		sharp.scale = Vector3(0.45, 1.1, 0.6)
		mesh(n, box(0.085, 0.13, 0.085), "3a3e44", Vector3(0, 0.53, 0)).material_override = iron
		for i in 5:
			mesh(n, cyl(0.038, 0.038, 0.035), "2a1409", Vector3(0, -0.14 + i * 0.05, 0))
	elif weapon == 1:
		mesh(n, cyl(0.022, 0.022, 1.8), "7a5a34", Vector3(0, 0.35, 0))
		var tip := steel(Color("cfd6de"), 0.2)
		for part in [[cyl(0.0, 0.085, 0.3), 1.53], [cyl(0.085, 0.022, 0.13), 1.315]]:
			var o := mesh(n, part[0], "cfd6de", Vector3(0, part[1], 0))
			o.material_override = tip
			o.scale.z = 0.22
		mesh(n, box(0.012, 0.42, 0.028), "8a929c", Vector3(0, 1.44, 0)).material_override = steel(Color("8a929c"), 0.3)
		mesh(n, cyl(0.032, 0.032, 0.14), "2a1409", Vector3(0, 1.2, 0))
		for k in 5:
			mesh(n, box(0.012, 0.2, 0.012), "a8281c", Vector3(cos(k * 1.26) * 0.04, 1.06, sin(k * 1.26) * 0.04), Vector3(sin(k * 1.26) * 0.3, 0, -cos(k * 1.26) * 0.3))
	else:
		var wd := Nature.wood_mat(Color("6a3e1c"))
		var pts: Array = []
		for i in range(-7, 8):
			var t := i / 7.0
			pts.append(Vector3(0, t * 0.56, t * t * 0.2 - pow(absf(t), 6.0) * 0.07))
		for i in 14:
			Hands.seg(n, pts[i], pts[i + 1], 0.024 - absf(i - 6.5) * 0.0022, wd)
		var nock := Vector3(0, 0, 0.27)
		var cord := Hands.skin_mat(Color("e8e0d0"))
		Hands.seg(n, pts[0], nock, 0.003, cord)
		Hands.seg(n, pts[14], nock, 0.003, cord)
		var ar := Node3D.new()
		ar.name = "arrow"
		n.add_child(ar)
		Hands.seg(ar, nock, Vector3(0, 0, -0.32), 0.008, wd)
		Hands.seg(ar, Vector3(0, 0, -0.32), Vector3(0, 0, -0.41), 0.022, Hands.skin_mat(Color("9aa0a8")), 0.0)
	return n

func blade(depth: float) -> ArrayMesh:
	var pts = PackedVector2Array([Vector2(0.06, 0.055), Vector2(-0.08, 0.04), Vector2(-0.14, 0.085), Vector2(-0.19, 0.125), Vector2(-0.22, 0.05), Vector2(-0.22, -0.05), Vector2(-0.19, -0.125), Vector2(-0.12, -0.065), Vector2(-0.08, -0.04), Vector2(0.06, -0.055)])
	var tris = Geometry2D.triangulate_polygon(pts)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for s in [1.0, -1.0]:
		for i in range(0, tris.size(), 3):
			var order = [0, 1, 2] if s > 0 else [0, 2, 1]
			for j in order:
				var p = pts[tris[i + j]]
				st.add_vertex(Vector3(p.x, p.y, s * depth / 2))
	for i in pts.size():
		var a = pts[i]
		var b = pts[(i + 1) % pts.size()]
		for v in [[a, 1], [b, 1], [a, -1], [b, 1], [b, -1], [a, -1]]:
			st.add_vertex(Vector3(v[0].x, v[0].y, v[1] * depth / 2))
	st.generate_normals()
	return st.commit()

func equip():
	if held:
		held.queue_free()
	for c in view.get_children():
		c.queue_free()
	if ltorch == null:
		var hand_torch := Node3D.new()
		hand_torch.position = Vector3(-0.34, -0.26, -0.6)
		hand_torch.rotation = Vector3(-0.15, 0.0, -0.2)
		mesh(hand_torch, cyl(0.03, 0.022, 0.5), "6b4425", Vector3(0, -0.06, 0)).material_override = Nature.wood_mat(Color("6b4425"))
		mesh(hand_torch, cyl(0.052, 0.038, 0.12), "1c120a", Vector3(0, 0.22, 0))
		var ftip := Node3D.new()
		ftip.position = Vector3(0, 0.3, 0)
		hand_torch.add_child(ftip)
		Fx.fire(ftip, Vector3.ZERO, 0.28, 1.3, 13.0)
		for c in ftip.get_children():
			if c is CPUParticles3D:
				c.local_coords = true
		m.cam.add_child(hand_torch)
		hand_torch.add_child(Hands.hand(-1.0))
		ltorch = hand_torch
	held = tool_model()
	held.rotation.x = -1.35
	m.player.grip.add_child(held)
	var mine := tool_model()
	mine.add_child(Hands.hand(1.0))
	view.add_child(mine)
	if torch == null:
		torch = m.player.attach("fore_l", Vector3(-0.1, -0.8, 0))
		torch.scale = Vector3.ONE / 0.3875
		var stick_n := Node3D.new()
		stick_n.rotation.x = -1.2
		torch.add_child(stick_n)
		mesh(stick_n, cyl(0.028, 0.02, 0.62), "6b4425", Vector3(0, 0.14, 0)).material_override = Nature.wood_mat(Color("6b4425"))
		mesh(stick_n, cyl(0.055, 0.04, 0.14), "1c120a", Vector3(0, 0.48, 0))
		for k in 3:
			mesh(stick_n, cyl(0.058, 0.058, 0.018), "8a7350", Vector3(0, 0.43 + k * 0.045, 0))
		var tip := Node3D.new()
		tip.position = Vector3(0, 0.58, 0)
		stick_n.add_child(tip)
		Fx.fire(tip, Vector3.ZERO, 0.45, 1.1, 8.0)

func reach() -> float:
	return [2.6, 3.6, 28.0, 2.8][weapon]

func damage() -> int:
	return [2, 2, 1, 2][weapon]

func fall(size: Vector2, color: Color, speed: float, count: int) -> CPUParticles3D:
	var p := Fx.particles(m, size, count, 14.0 / speed, [color, color, color], false)
	if size.y > 0.5:
		p.mesh.material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(20, 0.5, 20)
	p.direction = Vector3.DOWN
	p.spread = 3.0
	p.initial_velocity_min = speed
	p.initial_velocity_max = speed * 1.25
	p.preprocess = p.lifetime
	p.emitting = false
	return p

func light(n: Node3D, y: float, power: float, radius: float):
	var l = OmniLight3D.new()
	l.light_color = Color("ff9a3c")
	l.light_energy = power
	l.omni_range = radius
	l.position.y = y
	n.add_child(l)

func build(kind: int):
	if kind == 6:
		var at = m.player.position + Vector3(sin(m.yaw), 0, cos(m.yaw)) * 7.0
		at.y = m.h(at.x, at.z)
		if at.y > 0.4:
			m.world.cabin(at, m.yaw + PI)
		return
	var n = Node3D.new()
	var p: Vector3 = m.player.position + Vector3(sin(m.yaw), 0, cos(m.yaw)) * (6.0 if kind == 6 else 2.5)
	p.y = m.h(p.x, p.z)
	if p.y < 0.4:
		return
	n.position = p
	n.rotation.y = m.yaw + PI
	m.add_child(n)
	if kind == 4:
		var up := Vector3(m.h(p.x - 1, p.z) - m.h(p.x + 1, p.z), 2.0, m.h(p.x, p.z - 1) - m.h(p.x, p.z + 1)).normalized()
		n.basis = Basis(Quaternion(Vector3.UP, up)) * n.basis
	if kind == 3:
		preload("res://shapes.gd").campfire(n)
		for i in 6:
			mesh(n, cyl(0.06, 0.08, 0.8), "3a2416", Vector3(sin(i * 1.05) * 0.16, 0.22, cos(i * 1.05) * 0.16), Vector3(-cos(i * 1.05) * 0.75, 0, sin(i * 1.05) * 0.75)).material_override = Nature.wood_mat(Color("4a2c18"))
		Fx.fire(n, Vector3(0, 0.3, 0), 1.7, 5.0, 20.0)
		fires.append(n)
	elif kind == 4:
		preload("res://shapes.gd").tent(n)
		m.add_solid(p, 1.2, 1.3, n.rotation.y)
	elif kind == 5:
		mesh(n, cyl(0.09, 0.1, 0.05), "5a3a20", Vector3(0, 0.025, 0))
		mesh(n, cyl(0.035, 0.042, 0.26), "e9dfc0", Vector3(0, 0.18, 0))
		mesh(n, cyl(0.006, 0.006, 0.04), "1a1208", Vector3(0, 0.33, 0))
		Fx.fire(n, Vector3(0, 0.37, 0), 0.18, 0.8, 5.0)
	else:
		for w in [[0, -2.5, 6, 0.25], [-3, 0, 0.25, 5], [3, 0, 0.25, 5], [-2, 2.5, 2, 0.25], [2, 2.5, 2, 0.25]]:
			mesh(n, box(w[2], 2.8, w[3]), "7a5230", Vector3(w[0], 1.3, w[1]))
		var r = PrismMesh.new()
		r.size = Vector3(6.8, 1.8, 5.8)
		mesh(n, r, "5a2a1c", Vector3(0, 3.6, 0))
		mesh(n, box(6, 0.15, 5), "5b4028", Vector3(0, 0.05, 0))

func mark(x: float, z: float, color: Color):
	var r := ColorRect.new()
	r.color = color
	r.size = Vector2(5, 5)
	r.set_meta("at", Vector2(x, z))
	map.add_child(r)

func edit_touch(e):
	var s: Vector2 = get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		if not e.pressed:
			grab = -1
		elif buttons[17].get_global_rect().has_point(e.position):
			editing = false
			var out := {}
			for i in custom:
				out[str(i)] = [custom[i].x, custom[i].y]
			var f := FileAccess.open("user://layout2.json", FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify(out))
			m.world.say("تم حفظ الترتيب")
		else:
			for i in buttons.size() - 1:
				if buttons[i].visible and buttons[i].get_global_rect().has_point(e.position):
					grab = i
	elif grab >= 0:
		var p: Vector2 = (e.position - buttons[grab].size / 2).clamp(Vector2.ZERO, s - buttons[grab].size)
		custom[grab] = s - p

func load_extra():
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://layout2.json")) if FileAccess.file_exists("user://layout2.json") else null
	if d is Dictionary:
		for key in d:
			custom[int(key)] = Vector2(d[key][0], d[key][1])
	var cells = JSON.parse_string(FileAccess.get_file_as_string("user://explore2.json")) if FileAccess.file_exists("user://explore2.json") else null
	fog_img = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	fog_img.fill(Color(0.16, 0.12, 0.08, 0.96))
	fog_tex = ImageTexture.create_from_image(fog_img)
	if cells is Array:
		for c in cells:
			reveal(int(c))
	var fog := TextureRect.new()
	fog.name = "fog"
	fog.texture = fog_tex
	fog.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.add_child(fog)
	fog.visible = false
	for c in 576:
		seen[c] = true

func reveal(c: int):
	seen[c] = true
	fog_img.set_pixel(c % 24, c / 24, Color(0, 0, 0, 0))
	fog_tex.update(fog_img)

# Uncover 50 m map cells around Michael.
func explore():
	var cx := clampi(int((m.player.position.x + 900.0) / 75.0), 0, 23)
	var cz := clampi(int((m.player.position.z + 900.0) / 75.0), 0, 23)
	var changed := false
	for x in range(maxi(cx - 1, 0), mini(cx + 2, 24)):
		for z in range(maxi(cz - 1, 0), mini(cz + 2, 24)):
			if not seen.has(z * 24 + x):
				reveal(z * 24 + x)
				changed = true
	if changed:
		var f := FileAccess.open("user://explore2.json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(seen.keys()))

func press(pos: Vector2) -> bool:
	if map.get_global_rect().has_point(pos):
		map_big = not map_big
		return true
	for i in buttons.size():
		if buttons[i].visible and buttons[i].get_global_rect().has_point(pos):
			buttons[i].pivot_offset = buttons[i].size / 2
			buttons[i].scale = Vector2.ONE * 0.85
			create_tween().tween_property(buttons[i], "scale", Vector2.ONE, 0.15)
			if i == 18:
				torch_on = not torch_on
				if weapon == 2:
					m.world.say("المشعل ينشال مع القوس")
			elif i == 17:
				editing = true
				grab = -1
				m.world.say("اسحب الأزرار، ثم المس ✥ للحفظ")
			elif i == 15:
				m.player.crouch = not m.player.crouch
				buttons[i].modulate = Color("ffd36b") if m.player.crouch else Color.WHITE
			elif i == 16:
				m.player.guard = 0.9
			elif i == 10 and jump <= 0.0:
				vy = 6.0
			elif i == 11:
				running = not running
				buttons[i].modulate = Color("ffd36b") if running else Color.WHITE
			elif i == 12:
				m.dodge(6.0)
			elif i == 13:
				m.attack()
			elif i == 14:
				m.world.eat()
			elif i >= 10:
				pass
			elif i == 0:
				m.attack()
			elif i == 1:
				weapon = (weapon + 1) % (4 if has_shovel else 3)
				equip()
			elif i == 2:
				first = not first
			elif i == 7:
				m.world.panel.visible = false
				for j in range(3, 7):
					buttons[j].visible = not buttons[j].visible
			elif i > 7:
				for j in range(3, 7):
					buttons[j].visible = false
				m.world.show_panel(i == 9)
			elif m.world.spend([5, 10, 1, 30][i - 3]):
				build(i)
			return true
	return false

func _process(dt):
	clock += dt * 0.262 # slower in-game clock: longer days and nights
	var s: Vector2 = get_viewport().get_visible_rect().size
	var spots = {0: Vector2(175, 175), 10: Vector2(125, 300), 16: Vector2(125, 425), 11: Vector2(300, 135), 12: Vector2(300, 260), 15: Vector2(425, 135), 14: Vector2(425, 260), 1: Vector2(250, 385), 13: Vector2(250, 510), 17: Vector2(s.x - 30, s.y - 300), 18: Vector2(425, 385)}
	if fog_img == null:
		load_extra()
	fog_t -= dt
	if fog_t <= 0.0:
		fog_t = 0.5
		explore()
	var menu: bool = buttons[3].visible or m.world.panel.visible
	for i in buttons.size():
		if i >= 3 and i <= 6:
			buttons[i].position = Vector2(s.x / 2 - 85, 180 + (i - 3) * 82)
			continue
		if i >= 7 and i <= 9:
			buttons[i].position = Vector2(s.x - 190 - (i - 7) * 180, 20)
			continue
		if i == 2 or i == 14:
			buttons[i].visible = false
			continue
		buttons[i].position = s - (custom[i] if custom.has(i) else spots[i])
		buttons[i].visible = not menu and m.life.intro < 0.0
	var base = m.origin if m.move_id >= 0 else Vector2(180, s.y - 180)
	stick.position = base - stick.size / 2
	knob.position = base + m.move * 90.0 - knob.size / 2
	vy -= 18.0 * dt
	jump = max(0.0, jump + vy * dt)
	var daylight: float = clamp(sin(clock / 240.0 * TAU) * 2.0 + 0.6, 0.0, 1.0)
	night = daylight < 0.3
	var weather: int = [0, 0, 0, 0, 1, 0, 0, 2][int(clock / 30.0) % 8]
	var gloom: float = preload("res://haunted.gd").depth(m.player.position)
	if gloom > 0.5:
		weather = 2 if int(clock / 50.0) % 3 == 2 else 1
	var wet = 1.0 if weather > 0 else 0.0
	sun.rotation_degrees.x = -15.0 - 40.0 * daylight
	sun.light_energy = lerp(0.07, 0.64 - wet * 0.34, daylight)
	var ang: float = clock / 240.0 * TAU
	var sm: ShaderMaterial = env.sky.sky_material
	sm.set_shader_parameter("sun_h", sin(ang))
	sm.set_shader_parameter("sun_dir", Vector3(cos(ang), sin(ang), 0.35).normalized())
	sm.set_shader_parameter("storm", wet)
	puddle = move_toward(puddle, 1.0 if weather == 1 else 0.0, dt * 0.06)
	m.ground_mat.set_shader_parameter("puddle", puddle)
	env.ambient_light_energy = lerpf(0.4, 0.43, daylight)
	env.fog_light_color = Color("101828").lerp(Color("a9b9cf"), daylight)
	env.fog_density = 0.0022 + wet * 0.004
	sun.light_energy *= 1.0 - 0.65 * gloom
	env.ambient_light_energy *= 1.0 - 0.25 * gloom
	env.fog_density += 0.014 * gloom
	env.fog_light_color = env.fog_light_color.lerp(Color("25292e"), gloom)
	env.fog_sky_affect = 0.85 * gloom
	rain.emitting = weather == 1
	snow.emitting = weather == 2
	rain.position = m.player.position + Vector3(0, 12, 0)
	snow.position = rain.position
	snow_cover = move_toward(snow_cover, 1.0 if weather == 2 else 0.0, dt * 0.03)
	m.ground_mat.set_shader_parameter("snow", snow_cover)
	var s01: float = m.player.strike
	if weapon == 1: # level the spear and thrust
		view.rotation.x -= 1.15
		view.position += Vector3(-0.08, 0.04, -sin(s01 * PI) * 0.45 if s01 > 0.0 else 0.0)
	elif weapon == 2 and s01 > 0.0: # raise, draw, release
		var aim := sin(s01 * PI)
		view.position = view.position.lerp(Vector3(0.04, -0.14, -0.55), aim)
		view.rotation.z += 0.25 * aim
	for c in view.get_children():
		var ar := c.get_node_or_null("arrow")
		if ar:
			ar.visible = s01 > 0.64 or s01 <= 0.05
			ar.position.z = (1.0 - s01) * 0.25 if s01 > 0.64 else 0.0
	if ltorch:
		ltorch.visible = first and m.life.busy <= 0.0 and m.life.intro < 0.0
		ltorch.position.y = -0.26 + sin(m.player.phase) * 0.012 * minf(m.player.speed / 4.0, 1.0)
	if m.player.guard > 0.0:
		view.position += Vector3(-0.22, 0.14, 0)
		view.rotation.z += 0.9
	held.visible = not first
	view.visible = first and m.life.busy <= 0.0 and m.life.intro < 0.0
	var k = 1.0 - m.player.strike
	var swing = 0.0
	if m.player.strike > 0:
		swing = smoothstep(0.0, 0.3, k) * 0.7 - smoothstep(0.3, 0.55, k) * 2.1 + smoothstep(0.65, 1.0, k) * 1.4
	var amp = clamp(m.player.speed / 4.0, 0.0, 1.6)
	sway = lerp(sway, -vy * 0.012 if jump > 0.0 else 0.0, 1.0 - exp(-dt * 8.0))
	var ph = m.player.phase
	view.position = Vector3(0.32 + sin(ph) * 0.022 * amp, -0.31 - abs(cos(ph)) * 0.025 * amp + sway, -0.62 - abs(swing) * 0.055)
	view.rotation = Vector3((swing if weapon == 0 or weapon == 3 else 0.0) - 0.15 - (0.25 if running and amp > 1.0 else 0.0), 0.15, sin(ph) * 0.05 * amp - swing * 0.2)
	m.player.visible = not first
	var lit: bool = torch_on and weapon != 2
	if ltorch:
		ltorch.visible = ltorch.visible and lit
	if torch:
		torch.visible = lit
	if weapon == 2:
		view.visible = false
	var side: float = minf(s.y - 130.0, 560.0) if map_big else 160.0
	map.size = Vector2(side, side)
	map.move_to_front()
	var k2 := side / 1800.0
	var fog: TextureRect = map.get_node("fog")
	fog.size = map.size
	if dot.get_index() < map.get_child_count() - 1:
		map.move_child(dot, -1)
	if map.get_child_count() == 2:
		for site in m.world.data.sites:
			mark(sin(site[1]) * site[2] * 0.43, cos(site[1]) * site[2] * 0.43, Color("ffd36b"))
		mark(m.world.home.x, m.world.home.z, Color.WHITE)
	for c in map.get_children():
		if c.has_meta("at"):
			var at: Vector2 = c.get_meta("at")
			c.position = (at + Vector2(900, 900)) * k2 - c.size / 2
			c.visible = seen.has(int((at.y + 900) / 75) * 24 + int((at.x + 900) / 75))
	dot.position = Vector2(m.player.position.x + 900, m.player.position.z + 900) * k2
	dot.rotation = -m.player.rotation.y
	info.text = names[weapon] + "  " + ["☀ صحو", "🌧 مطر", "❄ ثلج"][weather] + ("  🌙" if night else "")
