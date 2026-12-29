extends Node
const Fx = preload("res://fx.gd")
const Nature = preload("res://nature.gd")
var m
var data: Dictionary
var chests: Array = []
var opened: Array = []
var wood = 20
var arrows = 20
var cards = 0
var t = 0.0
var msg_time = 6.0
var ended = false
var blood = false
var picked_fruits: Array[int] = []
var msg = Label.new()
var panel = Label.new()
var home = Vector3.ZERO
var grain
var shade
const NEED = 8

func setup(main, ui: CanvasLayer):
	m = main
	data = JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	if not data is Dictionary or not data.has("sites") or not data.has("notes"):
		push_error("world.json is missing required sites/notes data")
		data = {"sites": [], "notes": []}
	for l in [msg, panel]:
		l.add_theme_font_size_override("font_size", 28)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 8)
		ui.add_child(l)
	msg.position = Vector2(230, 120)
	panel.position = Vector2(230, 170)
	panel.visible = false
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(0.04, 0.05, 0.07, 0.92)
	box_style.border_color = Color("e8c87a")
	box_style.set_border_width_all(3)
	box_style.set_corner_radius_all(18)
	box_style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("normal", box_style)
	for i in data.sites.size():
		var s: Array = data.sites[i]
		var p = ground(sin(s[1]) * s[2] * 0.43, cos(s[1]) * s[2] * 0.43)
		ruin(p, i, s[0])
		chest(p + Vector3(0.6, 0, 0.4))
	for i in 4:
		var p = ground(sin(i * 1.57 + 0.8) * 430.0, cos(i * 1.57 + 0.8) * 430.0)
		cave(p)
		chest(p + Vector3(0, 0, -2))
	# No starting house: only wreckage from the ship lies on the shore.
	home = m.start + Vector3(cos(m.yaw), 0, -sin(m.yaw)) * 7.0
	home.y = m.h(home.x, home.z)
	wreck(home)
	load_game()
	say("ابقَ على قيد الحياة… افتح الصناديق واكتشف سر الجزيرة")

func wreck(at: Vector3):
	for i in 9:
		var offset := Vector3(sin(i * 2.4) * (1.0 + i * 0.35), 0.12, cos(i * 2.4) * (1.0 + i * 0.3))
		offset.y += m.h(at.x + offset.x, at.z + offset.z) - at.y
		piece(at, box(0.25, 0.14, 1.4 + (i % 3) * 0.7), "4a3222", offset, Vector3(0, i * 1.1, (i % 4) * 0.12))
	piece(at, box(0.22, 0.22, 4.5), "3a281c", Vector3(0, 0.6, 0), Vector3(0.3, 0.7, 0))

func ground(x: float, z: float) -> Vector3:
	return Vector3(x, max(m.h(x, z), 0.6), z)

func box(x: float, y: float, z: float) -> BoxMesh:
	var b = BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func piece(base: Vector3, mesh: Mesh, color: String, offset: Vector3, rot = Vector3.ZERO) -> MeshInstance3D:
	var o = MeshInstance3D.new()
	o.mesh = mesh
	var mt = StandardMaterial3D.new()
	mt.albedo_color = Color(color)
	mt.roughness = 0.95
	if grain == null:
		grain = Nature.noise_tex(0.05, true)
		shade = Nature.noise_tex(0.03)
		var g = Gradient.new()
		g.set_color(0, Color(0.55, 0.55, 0.55))
		shade.color_ramp = g
	mt.albedo_texture = shade
	mt.normal_enabled = true
	mt.normal_texture = grain
	mt.uv1_triplanar = true
	mt.uv1_scale = Vector3.ONE * 0.35
	o.material_override = mt
	o.position = base + offset
	o.rotation = rot
	o.visibility_range_end = 180.0
	m.add_child(o)
	var size: Vector3 = mesh.get_aabb().size
	if size.y >= 0.55 and offset.y + size.y / 2 > 0.5 and offset.y - size.y / 2 < 1.5:
		var k := 0.42 if mesh is SphereMesh else 0.5
		m.add_solid(o.position, size.x * k, size.z * k, rot.y)
	return o

# Every site gets its own silhouette.
func ruin(p: Vector3, i: int, title: String):
	var stone: String = ["8d877a", "a08a66", "6f7268", "514a48", "9a9488", "7b6a5a"][i % 6]
	var at := func(x, y, z, w, hh, d, c = stone, ry = 0.0): piece(p, box(w, hh, d), c, Vector3(x, y, z), Vector3(0, ry, 0))
	var col := func(x, z, r, hh, c = stone):
		var cy := CylinderMesh.new()
		cy.top_radius = r * 0.8
		cy.bottom_radius = r
		cy.height = hh
		piece(p, cy, c, Vector3(x, hh / 2.0, z))
	if i >= 12: # seeded floor plans: every one differs
		var rng := RandomNumberGenerator.new()
		rng.seed = i * 977
		var rooms := 2 + i % 3
		var wide := 12.0 / rooms
		for r in rooms:
			var x := -6.0 + wide * (r + 0.5)
			var tall := rng.randf_range(1.2, 4.5)
			at.call(x, tall / 2.0, -6, wide - 0.2, tall, 0.5)
			at.call(x - wide / 2.0, tall * 0.35, -4, 0.45, tall * 0.7, rng.randf_range(2.0, 4.0))
			if rng.randf() < 0.6:
				col.call(x, -2.5, rng.randf_range(0.25, 0.7), rng.randf_range(1.0, 5.5))
			else:
				at.call(x, 0.55, -3, rng.randf_range(0.8, 2.0), 1.1, 0.9, "4a3422")
		at.call(6, 1.4, -4, 0.45, rng.randf_range(1.6, 4.0), 4)
	else:
		match i:
			0: # stone circle
				for k in 9:
					var a := k * TAU / 9.0
					at.call(cos(a) * 5, 1.3, sin(a) * 5, 1.1, 2.6 + (k % 3) * 0.7, 0.5, stone, -a + PI / 2)
			1: # temple
				for x in [-4, -1.5, 1.5, 4]:
					for z in [-3, 3]:
						col.call(x, z, 0.45, 4.6)
				at.call(0, 4.9, -3, 9.4, 0.6, 1.1)
				at.call(0, 4.9, 3, 9.4, 0.6, 1.1)
			2: # watchtower
				for k in 4:
					at.call(-3, 1.2 + k * 2.4, -3, 3.6 - k * 0.45, 2.4, 3.6 - k * 0.45)
				at.call(-3, 10.4, -3, 3.4, 0.4, 3.4, "4a3422")
			3: # stepped pyramid at the back
				for k in 5:
					at.call(0, 0.45 + k * 0.9, -5, 8.0 - k * 1.5, 0.9, 6.0 - k * 1.1)
			4: # chapel with cross
				at.call(-3.5, 2, -1, 0.5, 4, 7)
				at.call(3.5, 1.2, -1, 0.5, 2.4, 7)
				at.call(0, 2.5, -4.5, 7.5, 5, 0.5)
				at.call(0, 6.0, -4.5, 0.3, 2.0, 0.3, "3a2a1c")
				at.call(0, 6.4, -4.5, 1.3, 0.3, 0.3, "3a2a1c")
			5: # fort walls and corner towers
				for x in [-6, 6]:
					for z in [-6, 6]:
						col.call(x, z, 1.3, 5.0)
					at.call(x, 1.3, 0, 0.7, 2.6, 9.5)
				at.call(0, 1.3, -6, 9.5, 2.6, 0.7)
			6: # obelisks
				for k in 4:
					col.call(-4.5 + k * 3.0, -4, 0.55, 4.0 + (k % 2) * 3.0, "3c3638")
				at.call(0, 0.7, -1.5, 2.4, 1.4, 1.0, "3c3638")
			7: # great arch
				col.call(-3.5, -3, 0.9, 5.5)
				col.call(3.5, -3, 0.9, 5.5)
				for k in 7:
					var a := k * PI / 6.0
					at.call(cos(a) * 3.5, 5.5 + sin(a) * 2.2, -3, 1.6, 0.9, 1.3)
			8: # abandoned huts and a well
				for x in [-5, 4]:
					at.call(x, 1.1, -4, 3.2, 2.2, 0.3, "5b3f28")
					at.call(x - 1.6, 1.1, -2.5, 0.3, 2.2, 3.0, "5b3f28")
					at.call(x, 2.6, -3, 3.8, 0.25, 3.0, "3a2418")
				col.call(0, -4, 1.0, 0.9)
			9: # lighthouse
				for k in 5:
					col.call(-4, -4, 2.0 - k * 0.25, 2.2 * (k + 1), "d8d2c4" if k % 2 == 0 else "8a3026")
			10: # shipwreck
				for k in 8:
					at.call(-5.0 + k * 1.4, 0.9 + absf(k - 3.5) * 0.25, -4, 1.3, 1.8, 0.4, "4a3020")
					at.call(-5.0 + k * 1.4, 1.4, -2, 0.25, 2.8 - k * 0.15, 0.25, "3a2416")
				col.call(-1, -3, 0.25, 7.0, "3a2416")
			_: # guardian statue
				at.call(0, 1.0, -4, 3, 2, 3)
				col.call(0, -4, 0.9, 5.0)
				at.call(0, 5.7, -4, 1.2, 1.3, 1.1)
				at.call(0, 4.4, -4, 4.2, 0.5, 0.6)
	var label := Label3D.new()
	label.text = title
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 72
	label.outline_size = 18
	label.position = p + Vector3(0, 8, 0)
	label.visibility_range_end = 45.0
	m.add_child(label)

func cabin(p: Vector3, yaw: float):
	var base_y := p.y
	for c in [Vector3(-3.3, 0, -2.8), Vector3(3.3, 0, -2.8), Vector3(-3.3, 0, 2.8), Vector3(3.3, 0, 2.8), Vector3.ZERO]:
		var q: Vector3 = p + c.rotated(Vector3.UP, yaw)
		base_y = maxf(base_y, m.h(q.x, q.z))
	p.y = base_y
	m.floors.append([Vector2(p.x, p.z), yaw, p.y + 0.2])
	var n = Node3D.new()
	n.position = p
	n.rotation.y = yaw
	m.add_child(n)
	var log_mat = Nature.wood_mat(Color("80542f"))
	var dark = Nature.wood_mat(Color("3d2618"))
	for w in [[0.0, -2.5, 3.2, 0.2], [-3.0, 0.0, 0.2, 2.7], [3.0, 0.0, 0.2, 2.7], [-1.85, 2.5, 1.35, 0.2], [1.85, 2.5, 1.35, 0.2]]:
		m.add_solid(p + Vector3(w[0], 0, w[1]).rotated(Vector3.UP, yaw), w[2], w[3], yaw)
	var bed_at := Vector3(-2.1, 0.2, -0.9)
	part(n, box(1.15, 0.3, 2.3), "4a2e18", bed_at + Vector3(0, 0.15, 0))
	part(n, box(1.05, 0.18, 2.2), "d8d0bc", bed_at + Vector3(0, 0.38, 0))
	part(n, box(1.09, 0.1, 1.4), "8a2f2a", bed_at + Vector3(0, 0.47, 0.42))
	part(n, box(0.7, 0.14, 0.4), "f0ead8", bed_at + Vector3(0, 0.52, -0.82))
	part(n, box(1.2, 0.95, 0.1), "4a2e18", bed_at + Vector3(0, 0.45, -1.18))
	preload("res://sleep.gd").mark(n, bed_at + Vector3(0, 0.48, 0), 1.9)
	var logm = CylinderMesh.new()
	logm.top_radius = 0.17
	logm.bottom_radius = 0.17
	logm.height = 1.0
	part(n, box(6.6, 8.0, 5.6), "56524b", Vector3(0, -3.8, 0))
	part(n, box(2.4, 0.2, 3.4), "4a3826", Vector3(0, -0.35, 4.4), Vector3(0.18, 0, 0))
	for row in 9:
		var y = 0.35 + row * 0.31
		for w in [[0.0, -2.5, 6.4, false], [-3.0, 0.0, 5.4, true], [3.0, 0.0, 5.4, true], [-1.85, 2.5, 2.7, false], [1.85, 2.5, 2.7, false]]:
			var o = part(n, logm, "", Vector3(w[0], y, w[1]))
			o.material_override = log_mat
			o.basis = Basis.from_euler(Vector3(PI / 2, 0, 0) if w[3] else Vector3(0, 0, PI / 2)) * Basis.from_scale(Vector3(1, w[2], 1))
	part(n, box(1.0, 2.2, 0.08), "", Vector3(-0.45, 1.25, 2.75), Vector3(0, -0.5, 0)).material_override = dark
	for x in [-2.0, 2.0]:
		var glass = part(n, box(0.8, 0.7, 0.05), "ffcf70", Vector3(x, 1.7, 2.7))
		glass.material_override.emission_enabled = true
		glass.material_override.emission = Color("c07820")
		part(n, box(0.06, 0.8, 0.08), "2a1a10", Vector3(x, 1.7, 2.72))
		part(n, box(0.95, 0.08, 0.14), "2a1a10", Vector3(x, 1.3, 2.74))
	var gable = PrismMesh.new()
	gable.size = Vector3(6.0, 1.7, 5.0)
	part(n, gable, "", Vector3(0, 3.85, 0)).material_override = log_mat
	for s in [-1, 1]:
		for i in 7:
			var t = i / 7.0
			part(n, box(0.66, 0.09, 5.9), "", Vector3(s * (3.5 - t * 3.25), 3.02 + t * 1.77, 0), Vector3(0, 0, -s * 0.5)).material_override = dark if i % 2 else log_mat
	part(n, box(0.8, 3.0, 0.8), "6a625a", Vector3(2.0, 4.0, -1.2))

func part(n: Node3D, me: Mesh, color: String, pos: Vector3, rot = Vector3.ZERO) -> MeshInstance3D:
	var o = MeshInstance3D.new()
	o.mesh = me
	var mt = StandardMaterial3D.new()
	mt.albedo_color = Color(color) if color != "" else Color("5b4028")
	mt.roughness = 0.9
	o.material_override = mt
	o.position = pos
	o.rotation = rot
	n.add_child(o)
	return o

func cave(p: Vector3):
	var rock = SphereMesh.new()
	rock.radius = 1.8
	rock.height = 3.2
	rock.radial_segments = 7
	rock.rings = 4
	for k in range(2, 13):
		var a = k * TAU / 12.0 + PI / 2
		for level in 2:
			var r = 5.0 - level * 1.3
			piece(p, rock, "4c4842", Vector3(cos(a) * r, 0.8 + level * 2.2, sin(a) * r), Vector3(randf(), randf(), randf()))
	for o in [Vector3(0, 4.6, 0), Vector3(2, 4.3, 1), Vector3(-2, 4.3, 1), Vector3(0, 4.3, 2.5), Vector3(0, 4.3, -2)]:
		piece(p, rock, "3c3934", o, Vector3(0, randf() * 3, 0))
	var glow = OmniLight3D.new()
	glow.light_color = Color("ff9040")
	glow.omni_range = 9.0
	glow.position = p + Vector3(0, 2.5, 0)
	m.add_child(glow)

func chest(p: Vector3):
	var n := Node3D.new()
	n.position = p
	m.add_child(n)
	var wd := Nature.wood_mat(Color("7a4a24"))
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("3b3d42")
	iron.metallic = 0.8
	iron.roughness = 0.4
	for d in [[Vector3(1.0, 0.5, 0.06), Vector3(0, 0.27, 0.32)], [Vector3(1.0, 0.5, 0.06), Vector3(0, 0.27, -0.32)], [Vector3(0.06, 0.5, 0.64), Vector3(0.47, 0.27, 0)], [Vector3(0.06, 0.5, 0.64), Vector3(-0.47, 0.27, 0)], [Vector3(1.0, 0.05, 0.66), Vector3(0, 0.04, 0)]]:
		part(n, box(d[0].x, d[0].y, d[0].z), "", d[1]).material_override = wd
	for x in [-0.32, 0.32]:
		part(n, box(0.08, 0.53, 0.72), "", Vector3(x, 0.27, 0)).material_override = iron
	var lid := Node3D.new()
	lid.name = "lid"
	lid.position = Vector3(0, 0.53, -0.34)
	n.add_child(lid)
	part(lid, box(1.04, 0.16, 0.7), "", Vector3(0, 0.08, 0.34)).material_override = wd
	for x in [-0.32, 0.32]:
		part(lid, box(0.09, 0.18, 0.72), "", Vector3(x, 0.09, 0.34)).material_override = iron
	part(lid, box(0.14, 0.18, 0.05), "d9a93a", Vector3(0, 0.02, 0.71))
	m.add_solid(p, 0.5, 0.35, 0.0)
	chests.append(n)

# Shake, splinter, then swing the lid open.
func break_chest(i: int):
	var n: Node3D = chests[i]
	var t := create_tween()
	for a in [0.09, -0.08, 0.05, 0.0]:
		t.tween_property(n, "rotation:z", a, 0.05)
	t.tween_property(n.get_node("lid"), "rotation:x", -2.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	m.burst(n.position + Vector3(0, 0.7, 0), Color("8a5a2c"))
	m.burst(n.position + Vector3(0, 0.9, 0), Color("ffd45a"))
	m.shake = 0.12

func say(text: String):
	msg.text = text
	msg_time = 6.0

func spend(cost: int) -> bool:
	if wood < cost:
		say("تحتاج خشب: %d" % cost)
		return false
	wood -= cost
	return true

func use_attack() -> bool:
	var p: Vector3 = m.player.position
	for i in chests.size():
		if not i in opened and chests[i].position.distance_to(p) < 3.0:
			open_chest(i)
			return false
	pick()
	if m.ex.weapon == 0:
		for tree in m.trees:
			if tree.distance_to(p) < 2.2:
				m.act.chop(tree)
				break
	if m.ex.weapon == 2:
		if arrows <= 0:
			say("خلصت السهام")
			return false
		arrows -= 1
	return true

func open_chest(i: int):
	opened.append(i)
	break_chest(i)
	wood += 4
	arrows += 6
	if i % 4 == 3:
		m.hp = 100.0
	if i in [3, 6, 11] and cards < 3:
		cards += 1
	var note: String = str(data.notes[i]) if i < data.notes.size() else "ذكرى جديدة تعود إليك"
	say("وجدت خشب وسهام\n🧠 " + note)
	if opened.size() == NEED:
		say("🧠 اكتملت الذكريات! ارجع إلى البيت 🏠")
	save_game()

func show_panel(book: bool):
	if panel.visible:
		panel.visible = false
		return
	panel.visible = true
	if book:
		var lines: Array = ["📖 الذكريات %d / %d" % [opened.size(), NEED]]
		for i in opened.slice(-6):
			if i < data.sites.size():
				lines.append("• " + str(data.sites[i][0]))
			else:
				lines.append("• كهف")
		panel.text = "\n".join(lines)
	else:
		panel.text = "🎒 خشب: %d\nسهام: %d\nبطاقات: %d/3\nصناديق: %d/%d" % [wood, arrows, cards, opened.size(), chests.size()]

func save_game():
	var f = FileAccess.open("user://save2.json", FileAccess.WRITE)
	if f == null:
		push_warning("Could not open save file for writing")
		return
	var p: Vector3 = m.player.position
	f.store_string(JSON.stringify({"p": [p.x, p.y, p.z], "w": wood, "a": arrows, "c": cards, "o": opened, "e": ended, "berries": berry, "picked": picked_fruits}))

func load_game():
	if not FileAccess.file_exists("user://save2.json"):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://save2.json"))
	if not d is Dictionary:
		return
	var saved_pos = d.get("p", [])
	if saved_pos is Array and saved_pos.size() == 3:
		m.player.position = Vector3(float(saved_pos[0]), float(saved_pos[1]), float(saved_pos[2]))
	wood = maxi(0, int(d.get("w", wood)))
	arrows = maxi(0, int(d.get("a", arrows)))
	cards = clampi(int(d.get("c", cards)), 0, 3)
	ended = bool(d.get("e", false))
	berry = maxi(0, int(d.get("berries", 0)))
	picked_fruits.clear()
	for value in d.get("picked", []):
		picked_fruits.append(int(value))
	for value in d.get("o", []):
		var index = int(value)
		if index >= 0 and index < chests.size() and not index in opened:
			opened.append(index)
			chests[index].get_node("lid").rotation.x = -2.0

func _process(dt):
	panel.position = Vector2(m.get_viewport().get_visible_rect().size.x / 2 - 170, 230)
	if m.life.intro < 0.0:
		msg_time -= dt
	msg.visible = msg_time > 0 and m.life.intro < 0.0
	t += dt
	if t > 10.0:
		t = 0.0
		save_game()
	var red: bool = m.ex.night and int(m.ex.clock / 240.0) % 3 == 2
	if red and not blood:
		say("🌕 القمر الدموي! أشعل ناراً واستعد")
		for i in 3:
			m.spawn_one("zombie", m.random_land(25))
	blood = red
	if not ended and opened.size() >= NEED and m.player.position.distance_to(home) < 6.0:
		ended = true
		say("تذكرت… أنا مايكل. هذا حطام السفينة التي حملتني إلى هنا.\nما زال هناك ناجون.")
		msg_time = 14.0
		save_game()

var berry = 0

func pick():
	for i in m.fruits.size():
		if i in picked_fruits:
			continue
		if m.fruits[i].distance_to(m.player.position) < 2.5:
			picked_fruits.append(i)
			berry += 2
			say("🍓 قطفت فاكهة، معك %d" % berry)
			save_game()
			return

func eat():
	if berry <= 0:
		say("ما معك فاكهة. اضرب أو تفاعل جنب شجرة مثمرة")
		return
	berry -= 1
	m.hp = min(100.0, m.hp + 12.0)
	say("🍓 +12 صحة")
