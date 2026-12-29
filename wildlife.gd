extends Node
# Keeps animals around the player, flies birds and draws the aiming dot.
var m
var timer := 0.5
var clock := 0.0
var ready_said := false
var view_scale := 1.0
var fps_t := 8.0
var birds: Array = []
var aim: Control
var calls := {}
var call_t := 3.0
var howl_t := 4.0
var song_t := 5.0
var song: AudioStreamPlayer

func _ready():
	var layer := CanvasLayer.new()
	add_child(layer)
	aim = Control.new()
	aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(aim)
	aim.draw.connect(func():
		aim.draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.6))
		aim.draw_circle(Vector2.ZERO, 3.0, Color.WHITE)
		aim.draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 24, Color(1, 1, 1, 0.55), 2.0, true))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2a2624")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 12:
		var bird := Node3D.new()
		var wings: Array = []
		for s in [-1.0, 1.0]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v in [Vector3(0, 0, -0.14), Vector3(s * 0.55, 0, 0.06), Vector3(0, 0, 0.14)]:
				st.add_vertex(v)
			st.set_material(mat)
			var w := MeshInstance3D.new()
			w.mesh = st.commit()
			bird.add_child(w)
			wings.append(w)
		add_child(bird)
		birds.append([bird, wings, randf() * TAU, randf_range(10, 32), randf_range(9, 20)])

func _process(dt: float):
	if m.ex == null or m.player == null:
		return
	clock += dt
	if not ready_said and clock > 1.0:
		ready_said = true
		print("SF 4: running")
	aim.position = m.get_viewport().get_visible_rect().size / 2
	aim.visible = m.ex.first and m.life.intro < 0.0 and m.life.busy <= 0.0
	var p: Vector3 = m.player.position
	for i in birds.size():
		var b: Array = birds[i]
		var a: float = b[2] + clock * 6.0 / b[3]
		var n: Node3D = b[0]
		n.visible = not m.ex.night
		n.position = Vector3(p.x + cos(a) * b[3], p.y + b[4] + sin(clock + i) * 0.8, p.z + sin(a) * b[3])
		n.rotation.y = -a + PI
		for k in 2:
			b[1][k].rotation.z = sin(clock * 9.0 + i) * 0.6 * (-1.0 if k == 0 else 1.0)
	call_t -= dt
	if call_t <= 0.0:
		call_t = randf_range(2.0, 6.0)
		var close: Array = m.all.filter(func(c): return c.kind in ["horse", "buffalo"] and c.position.distance_to(p) < 45.0)
		if not close.is_empty():
			cry(close.pick_random())
	# birdsong in the ordinary forest: every 50 s, in dry daylight
	var calm: bool = not m.ex.night and not m.ex.rain.emitting and not m.ex.snow.emitting and preload("res://haunted.gd").depth(p) < 0.2
	if song == null:
		song = AudioStreamPlayer.new()
		song.stream = load("res://birds.wav")
		add_child(song)
	if not calm and song.playing:
		song.stop()
	song_t -= dt
	if song_t <= 0.0 and calm:
		song_t = 50.0
		song.play()
	howl_t -= dt
	if howl_t <= 0.0:
		howl_t = randf_range(14.0, 30.0)
		var den := nearest_den(p)
		if den and m.ex.night:
			var howl := AudioStreamPlayer3D.new()
			howl.stream = load("res://wolf_howl.wav")
			howl.unit_size = 45.0
			howl.volume_db = 8.0
			den.add_child(howl)
			howl.play()
			howl.finished.connect(howl.queue_free)
	timer -= dt
	if timer > 0.0:
		return
	timer = 2.0
	var near := 0
	for c in m.all.duplicate():
		if c.kind == "player" or c.kind == "zombie":
			continue
		var d: float = c.position.distance_to(p)
		if d < 70.0:
			near += 1
		elif d > 160.0:
			m.all.erase(c)
			c.queue_free()
	stock_den(p)
	if near < 14:
		var a := randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(20.0, 45.0)
		q.y = m.h(q.x, q.z)
		if q.y > 1.8:
			m.spawn_one(["deer", "deer", "deer", "rabbit", "rabbit", "horse", "horse", "buffalo", "buffalo"][randi() % 9], q)

# Synthesised voices, played from the animal's position.
func voice(kind: String) -> AudioStreamWAV:
	var cfg: Array = {"horse": [1.3, 640.0, 0.1, 55.0], "buffalo": [1.4, 115.0, 0.15, 9.0]}[kind]
	var data := PackedByteArray()
	data.resize(int(cfg[0] * 22050) * 2)
	var ph := 0.0
	var low := 0.0
	for i in data.size() / 2:
		var t: float = i / 22050.0
		var u: float = t / cfg[0]
		ph += TAU * cfg[1] * (0.8 + 0.35 * sin(u * PI)) / 22050.0
		low = lerpf(low, randf_range(-1, 1), 0.08)
		var tone := sin(ph) + 0.5 * sin(ph * 2.0) + 0.25 * sin(ph * 3.0)
		var v: float = (tone * 0.5 * (1.0 - cfg[2]) + low * 3.0 * cfg[2]) * sin(u * PI) * (0.75 + 0.25 * sin(t * cfg[3]))
		data.encode_s16(i * 2, int(clampf(v, -1, 1) * 24000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	return w

func cry(c: Node3D):
	var kind: String = c.kind
	if not calls.has(kind):
		calls[kind] = voice(kind)
	var a := AudioStreamPlayer3D.new()
	a.stream = calls[kind]
	a.unit_size = 14.0
	a.pitch_scale = randf_range(0.9, 1.1)
	c.add_child(a)
	a.play()
	a.finished.connect(a.queue_free)

func nearest_den(p: Vector3) -> Node3D:
	var best: Node3D = null
	for den in get_tree().get_nodes_in_group("cave"):
		if best == null or den.position.distance_to(p) < best.position.distance_to(p):
			best = den
	return best

func stock_den(p: Vector3):
	var den := nearest_den(p)
	if den == null or den.position.distance_to(p) > 90.0:
		return
	var count := 0
	for c in m.all:
		if c.kind == "wolf" and c.position.distance_to(den.position) < 30.0:
			count += 1
	for i in 2 - count:
		var q: Vector3 = den.position + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-3.0, 2.0))
		q.y = m.h(q.x, q.z)
		m.spawn_one("wolf", q)
		m.all.back().set_meta("den", den.position)
