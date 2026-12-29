extends Node3D
# Jewel temples, elf guards, the great gate and the Last King.
const Sites = preload("res://sites.gd")
const Shapes = preload("res://shapes.gd")
const SAVE = "user://temples.save"
const INFO = [
["الجوهرة الزرقاء", Color(0.15, 0.55, 1.0), Vector2(-150, -200)],
["الجوهرة الخضراء", Color(0.2, 1.0, 0.4), Vector2(260, 60)],
["الجوهرة الوردية", Color(1.0, 0.3, 0.7), Vector2(-60, 240)],
["الجوهرة الصفراء — مختبر غارث", Color(1.0, 0.8, 0.15), Vector2(200, 250)]]
const PORTAL = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never;\nuniform float power = 0.2;\nvoid fragment() {\n\tvec2 p = UV - 0.5;\n\tfloat r = length(p) * 2.0;\n\tfloat s = sin(atan(p.y, p.x) * 5.0 + r * 14.0 - TIME * 3.0) * 0.5 + 0.5;\n\tALBEDO = mix(vec3(0.1, 0.4, 1.0), vec3(0.8, 0.2, 1.0), s) * (0.3 + s) * power * 2.0;\n\tALPHA = smoothstep(1.0, 0.6, r);\n}\n"
var m
var story
var puzzles
var got: Array = [false, false, false, false]
var won := false
var sites: Array = []
var gems: Array = []
var guards: Array = [[], [], [], []]
var spawned: Array = [false, false, false, false]
var gate := Vector3.ZERO
var portal := ShaderMaterial.new()
var sockets: Array = []
var king: Node3D
var wave := 5.0
var clock := 0.0
var hint := Label.new()

func _ready():
	if FileAccess.file_exists(SAVE):
		var d = str_to_var(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary:
			got = d.get("got", got)
			won = d.get("won", false)
	for i in INFO.size():
		sites.append(place(INFO[i][2]))
	gate = place(Vector2(40, -130))
	build_gate()
	var ui := CanvasLayer.new()
	add_child(ui)
	hint.position = Vector2(440, 70)
	hint.add_theme_font_size_override("font_size", 26)
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 8)
	ui.add_child(hint)

func place(want: Vector2) -> Vector3:
	var p: Vector3 = Sites.spot(m, want, 1.0)
	if p == Vector3.INF:
		p = m.random_land(60)
	return p

func glow(c: Color, power := 2.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = power
	return mat

func cylinder(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	return c

func ring(n: Node3D, r: float, c: Color, y: float) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r - 0.12
	t.outer_radius = r
	return Shapes.put(n, t, glow(c), Vector3(0, y, 0))

func lamp(n: Node3D, c: Color, y: float, reach: float):
	var l := OmniLight3D.new()
	l.position.y = y
	l.light_color = c
	l.omni_range = reach
	l.light_energy = 2.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	n.add_child(l)

func temple(i: int):
	var c: Color = INFO[i][1]
	var n := Node3D.new()
	n.position = sites[i]
	add_child(n)
	var stone: StandardMaterial3D = Shapes.flat(Color("8d8878"))
	Shapes.put(n, cylinder(7.5, 8.5, 0.5, 16), stone, Vector3(0, -0.15, 0))
	Shapes.put(n, cylinder(1.0, 1.5, 1.0, 8), stone, Vector3(0, 0.6, 0))
	ring(n, 3.0, c, 0.15)
	ring(n, 6.5, c, 0.15)
	for k in 8:
		var a := k * TAU / 8.0
		var at := Vector3(cos(a) * 6.5, 0, sin(a) * 6.5)
		var tall := 2.2 if k % 3 == 0 else 5.0
		Shapes.put(n, cylinder(0.4, 0.55, tall, 8), stone, at + Vector3(0, tall / 2, 0))
		Shapes.put(n, cylinder(0.65, 0.65, 0.3, 8), stone, at + Vector3(0, tall, 0))
		Shapes.put(n, cylinder(0.0, 0.18, 0.6, 4), glow(c), at + Vector3(0, tall + 0.5, 0))
		m.add_solid(sites[i] + at, 0.5, 0.5, 0.0)
	var ball := SphereMesh.new()
	ball.radius = 0.55
	ball.height = 1.5
	ball.radial_segments = 6
	ball.rings = 1
	var gem: MeshInstance3D = Shapes.put(n, ball, glow(c, 3.0), Vector3(0, 2.2, 0))
	gem.visible = not got[i]
	gems.append(gem)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.albedo_color = Color(c.r, c.g, c.b, 0.18)
	Shapes.put(n, cylinder(0.5, 0.9, 60.0, 8), beam_mat, Vector3(0, 30, 0))
	var sparks := CPUParticles3D.new()
	var dot := BoxMesh.new()
	dot.size = Vector3.ONE * 0.08
	dot.material = glow(c, 3.0)
	sparks.mesh = dot
	sparks.amount = 40
	sparks.lifetime = 3.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 4.0
	sparks.gravity = Vector3(0, 0.6, 0)
	sparks.position.y = 1.0
	n.add_child(sparks)
	lamp(n, c, 3.0, 14.0)

func build_gate():
	var n := Node3D.new()
	n.position = gate
	add_child(n)
	var stone: StandardMaterial3D = Shapes.flat(Color("55505c"))
	Shapes.put(n, cylinder(9.0, 10.0, 0.5, 24), stone, Vector3(0, -0.15, 0))
	var frame := TorusMesh.new()
	frame.inner_radius = 4.0
	frame.outer_radius = 5.0
	Shapes.put(n, frame, stone, Vector3(0, 4.6, 0)).rotation.x = PI / 2
	var sh := Shader.new()
	sh.code = PORTAL
	portal.shader = sh
	portal.set_shader_parameter("power", 1.0 if won else 0.12)
	var quad := QuadMesh.new()
	quad.size = Vector2(8.4, 8.4)
	Shapes.put(n, quad, portal, Vector3(0, 4.6, 0))
	for i in 4:
		var x := -6.0 + i * 4.0
		Shapes.put(n, cylinder(0.5, 0.7, 1.4, 6), stone, Vector3(x, 0.8, 3.5))
		var s: MeshInstance3D = Shapes.put(n, cylinder(0.0, 0.4, 0.8, 6), glow(INFO[i][1], 3.0), Vector3(x, 2.0, 3.5))
		s.visible = got[i]
		sockets.append(s)
		m.add_solid(gate + Vector3(x, 0, 3.5), 0.6, 0.6, 0.0)
	m.add_solid(gate + Vector3(-4.5, 0, 0), 0.7, 0.7, 0.0)
	m.add_solid(gate + Vector3(4.5, 0, 0), 0.7, 0.7, 0.0)
	lamp(n, Color(0.6, 0.3, 1.0), 4.0, 18.0)

func elf(at: Vector3, size: float, health: int, c: Color) -> Node3D:
	at.y = m.walk_h(at.x, at.z)
	var z: Node3D = m.spawn_one("zombie", at)
	z.scale = Vector3.ONE * size
	z.hp = health
	for side in [-1.0, 1.0]:
		var ear: MeshInstance3D = Shapes.put(z, cylinder(0.0, 0.05, 0.3, 5), Shapes.flat(Color("8fae72")), Vector3(side * 0.18, 1.72, 0))
		ear.rotation.z = -side * 1.2
	ring(z, 0.6, c, 0.08)
	return z

func tell(t: String, s: String):
	story.show_page(t, s)

func save():
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(var_to_str({"got": got, "won": won}))

func near(a: Vector3, r: float) -> bool:
	var d: Vector3 = a - m.player.position
	return Vector2(d.x, d.z).length() < r

func _process(dt: float):
	clock += dt
	hint.visible = m.life.intro < 0.0
	if m.life.intro >= 0.0:
		return
	var count := got.count(true)
	var best := gate
	var far := 1e9
	if won:
		hint.text = "✨ فُتحت البوابة — أنهيت الفصل الأول"
		return
	if count == 4:
		best = gate
		if king == null and near(gate, 22.0):
			king = elf(gate + Vector3(0, 0, 9), 2.3, 45, Color(0.7, 0.1, 1.0))
			for k in 6:
				var a := k * TAU / 6.0
				Shapes.put(king, cylinder(0.0, 0.05, 0.25, 4), glow(Color(1.0, 0.8, 0.2)), Vector3(cos(a) * 0.17, 2.02, sin(a) * 0.17))
			lamp(king, Color(0.7, 0.1, 1.0), 1.5, 8.0)
			tell("الملك الأخير", "«أنت لا تنتمي إلى هذه الأرض. غارث حاول قبلك... وفشل».\nاحذر موجته البنفسجية: ابتعد عنه حين تظهر الحلقة!")
			return
		if king != null:
			if not is_instance_valid(king) or king.hp <= 0:
				won = true
				save()
				portal.set_shader_parameter("power", 1.0)
				tell("فُتحت البوابة", "سقط الملك وتحطمت الجوهرة البنفسجية. هدأت العواصف، ومات الزومبي المرتبط بطاقته.\n\nلكن تحت الأنقاض... يلمع ضوء بنفسجي خافت.\n\nSURVIVAL FURI — END OF CHAPTER ONE")
				return
			wave -= dt
			if wave <= 0.0 and near(king.position, 25.0):
				wave = 6.0
				shockwave(king.position)
	hint.visible = count == 4
	var v: Vector3 = best - m.player.position
	hint.text = "💎 %d/4  •  %s %d م" % [count, "البوابة" if count == 4 else "أقرب معبد", int(Vector2(v.x, v.z).length())]

func shockwave(at: Vector3):
	var n := Node3D.new()
	n.position = at
	add_child(n)
	ring(n, 1.0, Color(0.7, 0.1, 1.0), 0.3)
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3(7, 1, 7), 1.2)
	t.tween_callback(hit.bind(at))
	t.tween_callback(n.queue_free)

func hit(at: Vector3):
	if not won and near(at, 7.0):
		m.hp -= 15
		m.shake = 0.3
