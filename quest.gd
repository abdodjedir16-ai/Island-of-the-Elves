extends Node3D
# Hidden jewels: Gorth's houses, maps, digging and the stone circle.
const Gem = preload("res://gem.gd")
const Shapes = preload("res://shapes.gd")
const Sites = preload("res://sites.gd")
const Village = preload("res://village.gd")
const Nature = preload("res://nature.gd")
const SAVE = "user://quest.save"
const COLORS = {"yellow": Color("ffd21f"), "blue": Color("1f7bff"), "green": Color("19e05a"), "pink": Color("ff4fb0"), "red": Color("ff1530")}
var m
var story
var temples
var s = {"house": -1, "shovel": false, "clue": false, "yellow": false, "map": false, "letter": false, "pushed": false, "green": false, "blue": false, "pink": false, "done": false}
var acts: Array = []
var current = null
var btn = Button.new()
var mapbtn = Button.new()
var sheet = Control.new()
var statue: Node3D
var circle: Node3D
var cine = -1.0
var flying: Array = []
var yellow_at = Vector3.ZERO
var back: Node3D
const LETTER = Vector2(520, 180)

func _ready():
	process_priority = 10
	if FileAccess.file_exists(SAVE):
		var d = str_to_var(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			s.merge(d, true)
	if s.house < 0:
		s.house = randi() % 4
		save()
	var ui = CanvasLayer.new()
	ui.layer = 4
	add_child(ui)
	for b in [btn, mapbtn]:
		b.add_theme_font_size_override("font_size", 34)
		ui.add_child(b)
	btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	btn.position.y -= 150
	btn.pressed.connect(press)
	mapbtn.text = "🗺 الخريطة"
	mapbtn.position = Vector2(440, 12)
	mapbtn.pressed.connect(func(): sheet.visible = not sheet.visible)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_top = 90
	sheet.hide()
	sheet.draw.connect(draw_map)
	sheet.gui_input.connect(close_map)
	ui.add_child(sheet)
	yellow_at = spot(-500, 270)
	houses()
	skeleton()
	if s.yellow:
		rest()
	rebuild_trees()

func press():
	if current != null:
		current.run.call()

func close_map(e):
	if e is InputEventMouseButton and e.pressed:
		sheet.hide()

func get_shovel(sh: Node3D):
	take("shovel", sh, "مجرفة غارث", "مجرفة منقوشة بالذهب. «ما يستحق الحفظ يُدفن».\nبدّل السلاح حتى تمسكها.")
	wear()

func read_letter():
	s.letter = true
	save()
	page("رسالة غارث", "«احفر تحت التمثال المرسوم عليه فراشة وسيف أسطوري».")

func save():
	var f = FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(var_to_str(s))

func spot(x: float, z: float) -> Vector3:
	var p = Sites.spot(m, Vector2(x, z), 1.0)
	if p == Vector3.INF:
		p = Vector3(x, maxf(m.h(x, z), 1.0), z)
	Village.clear(m, p, 7.0)
	return p

func rebuild_trees():
	m.tree_cells.clear()
	for p in m.trees:
		var c = Vector2i(floori(p.x / 12.0), floori(p.z / 12.0))
		if not m.tree_cells.has(c):
			m.tree_cells[c] = []
		m.tree_cells[c].append(p)

func node(at: Vector3) -> Node3D:
	var n = Node3D.new()
	n.position = at
	add_child(n)
	return n

func part(n: Node3D, size: Vector3, pos: Vector3, c: String, rot := Vector3.ZERO) -> MeshInstance3D:
	var b = BoxMesh.new()
	b.size = size
	var o = Shapes.put(n, b, Shapes.flat(Color(c)), pos)
	o.rotation = rot
	return o

func ball(n: Node3D, sc: Vector3, pos: Vector3, c: String) -> MeshInstance3D:
	var b = SphereMesh.new()
	b.radius = 0.5
	b.height = 1.0
	return Shapes.put(n, b, Shapes.flat(Color(c)), pos, sc)

func jewel(n: Node3D, key: String, pos: Vector3, r := 0.16) -> Node3D:
	var g = Gem.make(n, r, 0.7)
	var mat = g.get_child(0).material_override
	mat.albedo_color = COLORS[key]
	mat.emission = COLORS[key]
	mat.emission_energy_multiplier = 1.4
	g.get_node("light").light_color = COLORS[key]
	g.position = pos
	return g

func on(at: Vector3, r: float, label: String, can: Callable, run: Callable):
	acts.append({"at": at, "r": r, "label": label, "can": can, "run": run})

func page(t: String, body: String):
	story.show_page(t, body)

func take(key: String, g: Node3D, t: String, body: String):
	s[key] = true
	save()
	g.hide()
	page(t, body)

func houses():
	var memos = ["وصلنا الجزيرة علماءَ، وظننا أن الإلف أسطورة. كنا مخطئين.", "الإلف يربطون أرواحهم بالحجارة. من يكسر الحجر يكسر القوم.", "خبأت كل شيء. من يستحقه سيبحث بصبر لا بطمع.", "رأيت طفلاً من الإلف يلعب مع طفل بشري. ليتنا توقفنا هناك."]
	var spots = [Vector2(450, -80), Vector2(-150, -480), Vector2(380, 380), Vector2(-80, 520), Vector2(-520, -220)]
	for i in 5:
		var at = spot(spots[i].x, spots[i].y)
		var n = node(at)
		part(n, Vector3(6.4, 0.2, 5.4), Vector3(0, 0, 0), "5a4633")
		var walls = [[Vector3(6.4, 3, 0.3), Vector3(0, 1.5, -2.7)], [Vector3(0.3, 3, 5.4), Vector3(-3.2, 1.5, 0)], [Vector3(0.3, 3, 5.4), Vector3(3.2, 1.5, 0)], [Vector3(2.2, 3, 0.3), Vector3(-2.1, 1.5, 2.7)], [Vector3(2.2, 3, 0.3), Vector3(2.1, 1.5, 2.7)]]
		for w in walls:
			part(n, w[0], w[1], "8b8270")
			m.add_solid(at + w[1], w[0].x / 2, w[0].z / 2, 0.0)
		for side in [-1, 1]:
			part(n, Vector3(3.8, 0.2, 6.0), Vector3(side * 1.65, 3.55, 0), "4a2a1c", Vector3(0, 0, -side * 0.35))
		part(n, Vector3(1.4, 0.8, 0.8), Vector3(-1.8, 0.5, -1.8), "4b321f")
		if i == 4:
			var sh = shovel(n)
			sh.position = Vector3(2.6, 0.5, -2.2)
			sh.rotation.z = 0.25
			sh.visible = not s.shovel
			on(at + Vector3(1.8, 0, -1.4), 1.8, "خذ المجرفة", func(): return not s.shovel, get_shovel.bind(sh))
		else:
			part(n, Vector3(0.5, 0.08, 0.4), Vector3(-1.8, 0.95, -1.8), "7a1f1f")
			on(at + Vector3(-1.4, 0, -1.2), 1.6, "اقرأ المذكرة", func(): return true, read_memo.bind(i, memos[i]))
	if s.shovel:
		wear()

func read_memo(i: int, text: String):
	if i == s.house and not s.yellow:
		s.clue = true
		save()
		page("خريطة قديمة", text + "\n\nخلف الورقة رسم: «حيث يرقد صاحبي غرب الأرض، ينام النور الأصفر بجانبه».\nظهرت علامة تقريبية على خريطتك.")
	else:
		page("مذكرات غارث", text)

func shovel(n: Node3D) -> Node3D:
	var r = m.ex.shovel_model()
	n.add_child(r)
	return r

func wear():
	m.ex.has_shovel = true
	back = shovel(m.player.attach("spine", Vector3(0.05, 0.3, 0.34)))
	back.rotation.z = 0.6

func skeleton():
	var n = node(yellow_at)
	ball(n, Vector3(0.36, 0.34, 0.38), Vector3(0, 0.2, -0.9), "d8d0b8")
	for x in [-0.08, 0.08]:
		ball(n, Vector3.ONE * 0.08, Vector3(x, 0.34, -0.96), "14100c")
	part(n, Vector3(0.09, 0.09, 1.0), Vector3(0, 0.1, -0.2), "d8d0b8")
	for i in 5:
		part(n, Vector3(0.62 - i * 0.05, 0.05, 0.05), Vector3(0, 0.14, -0.55 + i * 0.15), "d8d0b8")
	for x in [-1, 1]:
		part(n, Vector3(0.08, 0.08, 0.95), Vector3(x * 0.2, 0.08, 0.75), "d8d0b8", Vector3(0, x * 0.15, 0))
		part(n, Vector3(0.07, 0.07, 0.8), Vector3(x * 0.48, 0.08, -0.2), "d8d0b8", Vector3(0, x * 0.4, 0))
	var g = jewel(n, "yellow", Vector3(0.9, 0.2, -0.4))
	g.visible = not s.yellow
	on(yellow_at, 2.2, "التقط الجوهرة الصفراء", func(): return not s.yellow, func():
		take("yellow", g, "شرح غارث", "أنا غارث. الجواهر خمس، وهي مفاتيح البوابة وأرواح الإلف. الحمراء على صدرك، وهذه الصفراء. بقيت الخضراء والزرقاء والوردية، فرّقتها بعيداً.\n\nالخضراء: ابدأ من معبد الأدغال، فالشجر يحفظ الأسرار.\nالزرقاء: حيث لا يذوب الثلج، وشاح بلونها.\nالوردية: عند من أحببت.\n\nثم عد بالخمس إلى دائرة الحجر.")
		rest()
		rebuild_trees())

func tree(at: Vector3):
	var t = MeshInstance3D.new()
	t.mesh = Nature.tree(false)
	node(at).add_child(t)
	m.add_solid(at, 0.4, 0.4, 0.0)

func rest():
	# jungle temple with the map hidden in one tree
	var tp = spot(-330, 40)
	var n = node(tp)
	part(n, Vector3(8, 0.4, 8), Vector3.ZERO, "59604a")
	for x in [-3.5, 3.5]:
		for z in [-3.5, 3.5]:
			part(n, Vector3(0.8, 4, 0.8), Vector3(x, 2, z), "6c705c")
	for i in 6:
		var p = tp + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6) * 10.0
		p.y = m.h(p.x, p.z)
		tree(p)
		if i == 4:
			var scroll = part(node(p), Vector3(0.28, 0.09, 0.09), Vector3(0, 1.2, 0.5), "a58f5c")
			on(p + Vector3(0, 0, 0.8), 1.3, "افحص الشجرة", func(): return not s.map, func(): take("map", scroll, "خريطة المعبد", "خريطة مطوية داخل اللحاء، عليها علامة واحدة بعيدة. افتح خريطتك."))
	# second letter
	var lp = spot(LETTER.x, LETTER.y)
	part(node(lp), Vector3(0.9, 0.6, 0.6), Vector3(0, 0.3, 0), "6c675c")
	part(node(lp), Vector3(0.3, 0.06, 0.2), Vector3(0, 0.66, 0), "c9b98a")
	on(lp, 1.8, "اقرأ الرسالة", func(): return s.map, read_letter)
	# statue
	var sp = spot(450, -360)
	statue = node(sp)
	part(statue, Vector3(2, 1, 1.6), Vector3(0, 0.5, 0), "77736b")
	part(statue, Vector3(0.8, 1.8, 0.6), Vector3(0, 1.9, 0), "8a867d")
	ball(statue, Vector3.ONE * 0.6, Vector3(0, 3.1, 0), "8a867d")
	for x in [-1, 1]:
		ball(statue, Vector3(0.3, 0.24, 0.04), Vector3(x * 0.17, 0.66, 0.82), "3f8fb0")
		ball(statue, Vector3(0.22, 0.17, 0.04), Vector3(x * 0.14, 0.46, 0.82), "3f8fb0")
	part(statue, Vector3(0.1, 1.9, 0.08), Vector3(0.65, 2.0, 0.35), "cfd6de")
	part(statue, Vector3(0.5, 0.1, 0.12), Vector3(0.65, 2.7, 0.35), "d9a93a")
	if s.pushed:
		statue.position.z -= 3.0
	else:
		m.add_solid(sp, 1.0, 0.8, 0.0)
	on(sp + Vector3(0, 0, 1.6), 2.2, "ادفع", func(): return s.letter and not s.pushed, func():
		s.pushed = true
		save()
		m.solids = m.solids.filter(func(q): return q[0].distance_to(Vector2(sp.x, sp.z)) > 0.1)
		m.shake = 0.3
		create_tween().tween_property(statue, "position:z", sp.z - 3.0, 2.5))
	var hole = node(sp)
	var soil = ball(hole, Vector3(1.6, 0.12, 1.4), Vector3(0, 0.02, 0), "3b2614")
	soil.visible = true # hidden under the plinth until the statue moves
	on(sp, 1.6, "احفر", func(): return s.pushed and not s.green, func():
		soil.visible = true
		if s.shovel and m.ex.weapon != 3:
			page("امسك المجرفة", "بدّل السلاح إلى المجرفة حتى تحفر.")
			return
		if not s.shovel:
			page("التراب صلب", "تحتاج إلى أداة حفر. ربما تركها أحدهم في أحد البيوت.")
			return
		m.player.strike = 1.0
		for i in 4:
			get_tree().create_timer(i * 0.4).timeout.connect(m.burst.bind(sp + Vector3(0, 0.4, 0), Color("5a3a1c")))
		s.green = true
		save()
		var g = jewel(hole, "green", Vector3(0, -0.2, 0))
		var tw = create_tween()
		tw.tween_interval(1.6)
		tw.tween_property(g, "position:y", 1.0, 1.0)
		tw.tween_callback(take.bind("green", g, "الجوهرة الخضراء", "خرجت من تحت التراب، شقيقة الحمراء.")))
	# snow field with the blue scarf tree
	var bp = spot(60, -580)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 30:
		for j in 30:
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x = bp.x - 45 + (i + c.x) * 3.0
				var z = bp.z - 45 + (j + c.y) * 3.0
				st.add_vertex(Vector3(x, m.h(x, z) + 0.08, z))
	st.generate_normals()
	var snow = MeshInstance3D.new()
	snow.mesh = st.commit()
	snow.material_override = Shapes.flat(Color("eef4fb"))
	add_child(snow)
	for i in 14:
		var p = bp + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (8.0 + i * 2.2)
		p.y = m.h(p.x, p.z)
		tree(p)
		ball(node(p), Vector3(3.2, 1.2, 3.2), Vector3(0, 5.2, 0), "eef4fb")
		if i == 9:
			var k = node(p)
			part(k, Vector3(0.75, 0.16, 0.75), Vector3(0, 1.5, 0), "1f5fd0")
			part(k, Vector3(0.16, 0.8, 0.05), Vector3(0.15, 1.1, 0.42), "1f5fd0", Vector3(0, 0, 0.2))
			var g = jewel(k, "blue", Vector3(0, 0.3, 0.7))
			g.visible = false
			on(p + Vector3(0, 0, 0.9), 1.5, "افحص الوشاح", func(): return not s.blue, func(): take("blue", g, "رسالة الوشاح", "«البرد يحفظ ما يفسده الدفء». وفي طيّة الوشاح... الجوهرة الزرقاء."))
	# Reina's grave
	var gp = spot(200, 560)
	var gr = node(gp)
	ball(gr, Vector3(1.4, 0.5, 2.6), Vector3(0, 0, 0), "4d3a26")
	part(gr, Vector3(1.2, 1.4, 0.25), Vector3(0, 0.7, -1.5), "77736b")
	var name3d = Label3D.new()
	name3d.text = "رينا"
	name3d.font_size = 72
	name3d.pixel_size = 0.005
	name3d.position = Vector3(0, 1.0, -1.36)
	gr.add_child(name3d)
	part(gr, Vector3(0.7, 0.4, 0.5), Vector3(0, 0.4, -0.6), "ff6fbd")
	var pink = jewel(gr, "pink", Vector3(0, 0.75, -0.6))
	pink.visible = false
	on(gp, 1.8, "افتح الصندوق الوردي", func(): return not s.pink, func(): take("pink", pink, "قبر رينا", "«البشر يمكن أن يتعايشوا مع الإلف لولا الظروف».\n\nحصلت على الجوهرة الوردية."))
	# stone circle
	var cp = spot(-300, 130)
	circle = node(cp)
	for i in 12:
		var a = i * TAU / 12
		part(circle, Vector3(1.0, 2.6 + (i % 3) * 0.4, 0.6), Vector3(cos(a) * 8, 1.2, sin(a) * 8), "6e6a62", Vector3(0, -a + PI / 2, 0))
	part(circle, Vector3(1.0, 1.0, 1.0), Vector3(0, 0.5, 0), "6e6a62")
	part(circle, Vector3(1.7, 0.2, 1.7), Vector3(0, 1.05, 0), "8a867d")
	for y in [0.15, 0.85]:
		part(circle, Vector3(1.1, 0.08, 1.1), Vector3(0, y, 0), "d9a93a")
	for i in 5:
		ball(circle, Vector3(0.3, 0.04, 0.3), hole_pos(i) - Vector3(0, 0.12, 0), "0c0806")
	m.add_solid(cp, 0.85, 0.85, 0.0)
	if s.done:
		var i = 0
		for key in ["yellow", "blue", "green", "pink", "red"]:
			jewel(circle, key, hole_pos(i))
			i += 1

func hole_pos(i: int) -> Vector3:
	if i == 4:
		return Vector3(0, 1.28, 0)
	return Vector3(cos(i * PI / 2) * 0.55, 1.28, sin(i * PI / 2) * 0.55)

func start_cine():
	cine = 0.0
	var i = 0
	for key in ["yellow", "blue", "green", "pink", "red"]:
		var g = jewel(circle, key, circle.to_local(m.player.position + Vector3(0, 1.4, 0)))
		var tw = create_tween()
		tw.tween_interval(0.5 + i * 0.9)
		tw.tween_property(g, "position", hole_pos(i) + Vector3(0, 1.2, 0), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(g, "position", hole_pos(i), 0.5)
		i += 1

func end_cine():
	cine = -1.0
	s.done = true
	save()
	temples.got = [true, true, true, true]
	for x in temples.sockets:
		x.show()
	temples.save()
	page("استيقظت الدائرة", "استقرت الجواهر الخمس، والحمراء في القلب. انفتح الطريق إلى البوابة العظيمة... والملك ينتظرك هناك.")

func _process(dt):
	var busy = m.life.intro >= 0.0 or story.panel.visible
	current = null
	if cine >= 0.0:
		cine += dt
		m.move = Vector2.ZERO
		var a = cine * 0.45
		m.cam.position = circle.position + Vector3(cos(a) * 4.0, 3.4, sin(a) * 4.0)
		m.cam.look_at(circle.position + Vector3(0, 1.4, 0))
		if cine > 7.0:
			end_cine()
	elif not busy:
		for x in acts:
			var d = x.at - m.player.position
			if Vector2(d.x, d.z).length() < x.r and x.can.call():
				current = x
				btn.text = x.label
				break
		if circle != null and not s.done and s.blue and s.green and s.pink and m.player.position.distance_to(circle.position) < 4.0:
			start_cine()
	btn.visible = current != null
	if back != null:
		back.visible = m.ex.weapon != 3
	mapbtn.visible = not busy and cine < 0.0 and (s.clue or s.map or s.yellow)
	if busy:
		sheet.hide()
	if sheet.visible:
		sheet.queue_redraw()

func draw_map():
	var side = minf(sheet.size.x, sheet.size.y)
	var o = (sheet.size - Vector2(side, side)) / 2
	sheet.draw_rect(Rect2(o, Vector2(side, side)), Color("2d5066"))
	for i in 60:
		for j in 60:
			var y = m.h(i * 30 - 885, j * 30 - 885)
			if y > 0.5:
				sheet.draw_rect(Rect2(o + Vector2(i, j) * side / 60, Vector2.ONE * (side / 60 + 1)), Color("c9b47c").darkened(clampf(y / 60.0, 0, 0.5)))
	var at = func(x, z): return o + (Vector2(x, z) + Vector2(900, 900)) / 1800.0 * side
	sheet.draw_circle(at.call(m.player.position.x, m.player.position.z), 7, Color.WHITE)
	if s.clue and not s.yellow:
		sheet.draw_arc(at.call(yellow_at.x, yellow_at.z), 28, 0, TAU, 32, Color.RED, 4)
	if s.map and not s.letter:
		sheet.draw_arc(at.call(LETTER.x, LETTER.y), 20, 0, TAU, 32, Color.RED, 4)
