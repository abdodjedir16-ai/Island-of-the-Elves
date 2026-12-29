extends Node3D
const Creature = preload("res://creature.gd")
const Hero = preload("res://hero.gd")
const Fx = preload("res://fx.gd")
const Nature = preload("res://nature.gd")
var ridge = FastNoiseLite.new()
var noise = FastNoiseLite.new()
var player: Node3D
var cam = Camera3D.new()
var all: Array = []
var yaw = 0.0
var hp = 100.0
var move = Vector2.ZERO
var move_id = -1
var look_id = -1
var origin = Vector2.ZERO
var hud = Label.new()
var btn = Label.new()
var sfx = {}
var spawn = 5.0
var ex = preload("res://extras.gd").new()
var world = preload("res://world.gd").new()
var trees: Array = []
var sleeper = preload("res://sleep.gd").new()
var act = preload("res://actions.gd").new()
var tree_cells: Dictionary = {}
var fruits: Array = []
var ground_mat: ShaderMaterial
var pitch = 0.0
var start = Vector3.ZERO
var solids: Array = []
var water_mat: ShaderMaterial
var shake = 0.0
var life = preload("res://life.gd").new()
var combo = 0
var cine
var combo_time = 0.0
var dodge_v = Vector3.ZERO
var dodge_t = 0.0
var last_step = 0
var flash = ColorRect.new()
var amb_t = 0.0
var thunder_t = 12.0

const HALF = 900
const N = 301
const VOLCANO = Vector2(-330, -300)
const SITE_SCALE = 0.43
var grid := PackedFloat32Array()
var floors: Array = []
var grass_tiles := {}
var grass_mesh: ArrayMesh
var grass_at := Vector2i(9999, 9999)

func raw_h(x: float, z: float) -> float:
	var wx := x + noise.get_noise_2d(x * 1.9 + 90.0, z * 1.9) * 28.0
	var wz := z + noise.get_noise_2d(x * 1.9, z * 1.9 + 90.0) * 28.0
	x = wx
	z = wz
	var p := Vector2(x, z)
	var r := p.length() + noise.get_noise_2d(x * 0.4, z * 0.4) * 160.0
	var coast := 1.0 - smoothstep(640.0, 830.0, r)
	var y := 4.0 + noise.get_noise_2d(x, z) * 8.0 + ridge.get_noise_2d(x * 2.5, z * 2.5) * 1.2
	var mount := smoothstep(0.0, 0.45, noise.get_noise_2d(x * 0.22 + 500.0, z * 0.22))
	y += mount * smoothstep(0.3, 1.0, 1.0 - absf(ridge.get_noise_2d(x * 0.8, z * 0.8))) * 26.0
	var river := 1.0 - smoothstep(0.015, 0.075, absf(ridge.get_noise_2d(x * 0.3 + 300.0, z * 0.3)))
	y = lerpf(y, -1.4, river * (1.0 - mount) * smoothstep(30.0, 90.0, p.length()))
	var east := smoothstep(170.0, 330.0, x)
	if y > 3.0:
		var step_y := (y - 3.0) / 5.0
		y = lerpf(y, 3.0 + (floorf(step_y) + smoothstep(0.55, 0.95, step_y - floorf(step_y))) * 6.5, east)
	y += smoothstep(170.0, 330.0, -x) * maxf(0.0, noise.get_noise_2d(x * 3.5, z * 3.5 + 200.0)) * 14.0
	var v := p.distance_to(VOLCANO)
	y += pow(maxf(0.0, 1.0 - v / 260.0), 1.7) * 95.0 - (1.0 - smoothstep(18.0, 55.0, v)) * 26.0
	return lerpf(-9.0, y, coast)

func build_grid():
	grid.resize(N * N)
	for i in N:
		for j in N:
			grid[i * N + j] = raw_h(i * 6 - HALF, j * 6 - HALF)
	for pass_n in 2:
		var src := grid.duplicate()
		for i in range(1, N - 1):
			for j in range(1, N - 1):
				var k := i * N + j
				grid[k] = src[k] * 0.4 + (src[k - 1] + src[k + 1] + src[k - N] + src[k + N]) * 0.15
	# Flatten the ground under every building so nothing floats or sinks.
	var spots: Array = [Vector2(-7, 18)]
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	for s in d.sites:
		spots.append(Vector2(sin(s[1]), cos(s[1])) * s[2] * SITE_SCALE)
	for c in spots:
		var level := maxf(raw_h(c.x, c.y), 2.5)
		for i in range(int((c.x + HALF) / 6) - 5, int((c.x + HALF) / 6) + 6):
			for j in range(int((c.y + HALF) / 6) - 5, int((c.y + HALF) / 6) + 6):
				if i >= 0 and j >= 0 and i < N and j < N:
					var k := smoothstep(15.0, 30.0, Vector2(i * 6 - HALF, j * 6 - HALF).distance_to(c))
					grid[i * N + j] = lerpf(level, grid[i * N + j], k)

# Height on the exact rendered triangles.
func h(x: float, z: float) -> float:
	var u := clampf((x + HALF) / 6.0, 0.0, N - 1.001)
	var v := clampf((z + HALF) / 6.0, 0.0, N - 1.001)
	var i := int(u)
	var j := int(v)
	var a := u - i
	var b := v - j
	var k := i * N + j
	if a + b <= 1.0:
		return grid[k] + (grid[k + N] - grid[k]) * a + (grid[k + 1] - grid[k]) * b
	return grid[k + N + 1] + (grid[k + 1] - grid[k + N + 1]) * (1.0 - a) + (grid[k + N] - grid[k + N + 1]) * (1.0 - b)

# Terrain plus house floors and their entry ramp.
func walk_h(x: float, z: float) -> float:
	var y := h(x, z)
	for f in floors:
		var q: Vector2 = (Vector2(x, z) - f[0]).rotated(f[1])
		if absf(q.x) < 3.3 and absf(q.y) < 2.8:
			y = maxf(y, f[2])
		elif absf(q.x) < 1.2 and q.y >= 2.8 and q.y < 6.0:
			y = maxf(y, lerpf(f[2], y, (q.y - 2.8) / 3.2))
	return y

func update_grass():
	var at := Vector2i(floori(player.position.x / 16.0), floori(player.position.z / 16.0))
	if at == grass_at:
		return
	for key in grass_tiles.keys():
		if maxi(absi(key.x - at.x), absi(key.y - at.y)) > 2:
			grass_tiles[key].queue_free()
			grass_tiles.erase(key)
	for x in range(at.x - 2, at.x + 3):
		for z in range(at.y - 2, at.y + 3):
			var key := Vector2i(x, z)
			if grass_tiles.has(key):
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(key)
			var list: Array = []
			for i in 420:
				var p := Vector3((x + rng.randf()) * 16.0, 0, (z + rng.randf()) * 16.0)
				p.y = h(p.x, p.z)
				if p.y > 1.2 and p.y < 27.0 and Vector2(p.x + 400.0, p.z + 400.0).length() > 200.0 and absf(fposmod(p.x + sin(p.z * 0.035) * 22.0 + sin(p.z * 0.011) * 40.0 + 110.0, 240.0) - 120.0) > 2.0 and Vector2(p.x, p.z).distance_to(VOLCANO) > 200.0 and walk_h(p.x, p.z) <= p.y and not blocked_at(Vector3(9999, 0, 9999), p, 0.2):
					list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), p - Vector3(x * 16.0, 0.03, z * 16.0)))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = grass_mesh
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = Vector3(x * 16.0, 0, z * 16.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			var rocks := MultiMesh.new()
			rocks.transform_format = MultiMesh.TRANSFORM_3D
			var stone := SphereMesh.new()
			stone.radius = 0.16
			stone.height = 0.2
			stone.radial_segments = 7
			stone.rings = 3
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color("77736b")
			stone.material = smat
			rocks.mesh = stone
			rocks.instance_count = 45
			for i in 45:
				var q := Vector3((x + rng.randf()) * 16.0, 0, (z + rng.randf()) * 16.0)
				q.y = h(q.x, q.z)
				var size := rng.randf_range(0.3, 1.6)
				rocks.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * 0.7, size * 1.2)), q - mi.position))
			var ri := MultiMeshInstance3D.new()
			ri.multimesh = rocks
			mi.add_child(ri)
			grass_tiles[key] = mi
			return # one tile per frame, so walking never stutters
	grass_at = at

func _ready():
	act.m = self
	add_child(act)
	var wild = preload("res://wildlife.gd").new()
	wild.m = self
	add_child(wild)
	var dark = preload("res://haunted.gd").new()
	dark.m = self
	add_child(dark)
	sleeper.m = self
	add_child(sleeper)
	noise.seed = 7
	noise.frequency = 0.012
	ridge.seed = 21
	ridge.frequency = 0.018
	build_grid()
	grass_mesh = Nature.grass()
	AudioServer.set_bus_volume_db(0, -9.0)
	var env = Environment.new()
	var sky = Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://sky.gdshader")
	var cloud_noise := Nature.noise_tex(0.012)
	cloud_noise.noise.fractal_octaves = 5
	sky_mat.set_shader_parameter("noise", cloud_noise)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.66
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7f93b3")
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	env.fog_density = 0.0045
	env.fog_light_color = Color("9fbdd2")
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_color = Color("e6eeff")
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 40
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.5
	add_child(sun)
	var up = preload("res://upgrade.gd").new()
	add_child(up)
	up.setup(self)
	make_ground()
	var water = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(3200, 3200)
	plane.subdivide_width = 160
	plane.subdivide_depth = 160
	water.mesh = plane
	var sm = ShaderMaterial.new()
	sm.shader = preload("res://water.gdshader")
	var hm = Image.create(301, 301, false, Image.FORMAT_R8)
	for x in 301:
		for z in 301:
			hm.set_pixel(z, x, Color(clamp(-grid[x * N + z] / 6.0 + 0.5, 0.0, 1.0), 0, 0))
	sm.set_shader_parameter("heights", ImageTexture.create_from_image(hm))
	sm.set_shader_parameter("waves", Nature.noise_tex(0.03, true))
	water.material_override = sm
	water_mat = sm
	add_child(water)
	make_trees()
	# Start / respawn point: the ocean shore of the north coast, found from the sea inwards.
	var home_spot := Vector3(0, walk_h(0, 25), 25)
	var inland := Vector3(0, 0, 1)
	for step_i in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6]:
		var a: float = PI + float(step_i) * 0.12
		var out_dir := Vector3(sin(a), 0, cos(a))
		var r := 890.0
		while r > 200.0 and h(out_dir.x * r, out_dir.z * r) < 0.5:
			r -= 2.0
		var q: Vector3 = out_dir * (r - 3.0)
		q.y = h(q.x, q.z)
		var back: Vector3 = q - out_dir * 14.0
		if r > 200.0 and q.y > 0.3 and q.y < 2.5 and h(back.x, back.z) > 0.3 and h(back.x, back.z) < 6.0:
			home_spot = q
			inland = -out_dir
			break
	player = spawn_one("player", home_spot)
	start = player.position
	yaw = atan2(inland.x, inland.z)
	player.rotation.y = yaw
	for i in 18:
		spawn_one(["deer", "deer", "rabbit", "deer"][i % 4 if i > 3 else i % 3], random_land(20))
	for i in 28:
		spawn_one("zombie", zombie_spot(45.0, 180.0))
	add_child(cam)
	cam.current = true
	var ui = CanvasLayer.new()
	add_child(ui)
	hud.position = Vector2(30, 20)
	hud.add_theme_font_size_override("font_size", 30)
	flash.color = Color(0.6, 0.0, 0.0, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash)
	ui.add_child(hud)
	btn.text = "⚔ ضرب"
	btn.add_theme_font_size_override("font_size", 44)
	btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.position -= Vector2(220, 120)
	add_child(ex)
	ex.setup(self, env, sun, ui)
	add_child(world)
	world.setup(self, ui)
	add_child(life)
	life.setup(self, ui)
	sfx = {"hit": sound(0.15, 90, 0.6), "groan": sound(0.8, 70, 0.15), "wind": sound(4.0, 0, 1.0), "step": sound(0.09, 55, 0.85), "splash": sound(0.3, 1, 1.0)}
	sfx.step.volume_db = -12
	for key in [["water", sound(3.0, 0, 0.9)], ["thunder", sound(2.5, 1, 1.0)], ["breath", sound(0.6, 1, 1.0)]]:
		sfx[key[0]] = key[1]
	sfx.water.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sfx.water.stream.loop_end = 3 * 22050
	sfx.water.pitch_scale = 2.2
	sfx.water.volume_db = -60
	sfx.water.play()
	sfx.breath.pitch_scale = 1.8
	sfx.breath.volume_db = -16
	sfx.splash.volume_db = -8
	sfx.wind.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sfx.wind.stream.loop_end = 4 * 22050
	sfx.wind.volume_db = -30
	sfx.wind.play()
	var story = preload("res://story.gd").new()
	story.m = self
	add_child(story)
	sfx["waves"] = waves()
	sfx.waves.play()
	story.seen = true # the 3D opening replaces the old text cards
	# Cinematic voyage, then waking up on the beach. Runs once.
	if not FileAccess.file_exists("user://intro_v49"):
		player.position = start
		cine = preload("res://cinematic.gd").new()
		cine.m = self
		cine.story = story
		add_child(cine)
	var temples = preload("res://temples.gd").new()
	temples.m = self
	temples.story = story
	add_child(temples)
	var quest = preload("res://quest.gd").new()
	quest.m = self
	quest.story = story
	quest.temples = temples
	add_child(quest)

func sound(dur: float, freq: float, noisiness: float) -> AudioStreamPlayer:
	var data = PackedByteArray()
	data.resize(int(dur * 22050) * 2)
	var low = 0.0
	for i in data.size() / 2:
		var t = i / 22050.0
		low = lerp(low, randf_range(-1, 1), 0.04)
		var v = low * noisiness * 2.0 + sin(TAU * freq * t + sin(t * 30) * 2) * (1.0 - noisiness) * 0.5
		if freq > 0:
			v *= 1.0 - t / dur
		data.encode_s16(i * 2, int(clamp(v, -1, 1) * 20000))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	var p = AudioStreamPlayer.new()
	p.stream = w
	add_child(p)
	return p

func make_ground():
	var m := ShaderMaterial.new()
	ground_mat = m
	m.shader = preload("res://ground.gdshader")
	m.set_shader_parameter("tex", Nature.noise_tex(0.02))
	m.set_shader_parameter("bump", Nature.noise_tex(0.04, true))
	m.set_shader_parameter("volcano", VOLCANO)
	# 40x40-cell chunks so off-screen land is culled.
	for cx in range(0, N - 1, 50):
		for cz in range(0, N - 1, 50):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 51:
				for j in 51:
					var gi: int = cx + i
					var gj: int = cz + j
					var nx := grid[maxi(gi - 1, 0) * N + gj] - grid[mini(gi + 1, N - 1) * N + gj]
					var nz := grid[gi * N + maxi(gj - 1, 0)] - grid[gi * N + mini(gj + 1, N - 1)]
					st.set_normal(Vector3(nx, 12.0, nz).normalized())
					st.add_vertex(Vector3(gi * 6 - HALF, grid[gi * N + gj], gj * 6 - HALF))
			for i in 50:
				for j in 50:
					var a := i * 51 + j
					for k in [a, a + 51, a + 1, a + 51, a + 52, a + 1]:
						st.add_index(k)
			var g := MeshInstance3D.new()
			g.mesh = st.commit()
			g.material_override = m
			add_child(g)
	# Volcano crater glow and ash column.
	var top := Vector3(VOLCANO.x, h(VOLCANO.x, VOLCANO.y) + 1.0, VOLCANO.y)
	var lava := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 24.0
	disc.bottom_radius = 24.0
	disc.height = 0.5
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.albedo_color = Color(2.2, 0.55, 0.05)
	disc.material = lm
	lava.mesh = disc
	lava.position = top
	add_child(lava)
	var ash := Fx.particles(self, Vector2(34, 34), 28, 18.0, [Color(0.35, 0.12, 0.05, 0.0), Color(0.12, 0.11, 0.12, 0.7), Color(0.25, 0.25, 0.28, 0)], false)
	ash.position = top
	ash.spread = 14.0
	ash.initial_velocity_min = 5.0
	ash.initial_velocity_max = 8.0
	ash.gravity = Vector3(0.6, 0, 0.2)
	ash.preprocess = 18.0

func land(count: int, max_y: float, radius: float) -> Array:
	var out: Array = []
	for i in count * 8:
		var x := randf_range(-radius, radius)
		var z := randf_range(-radius, radius)
		var y := h(x, z)
		if y > 1.8 and y < max_y and Vector2(x, z).distance_to(VOLCANO) > 190.0 and not blocked_at(Vector3(9999, 0, 9999), Vector3(x, y, z), 2.0):
			out.append(Vector3(x, y - 0.12, z))
			if out.size() >= count:
				break
	return out

func forest(count: int, max_y: float) -> Array:
	return land(count, max_y, 760.0).filter(func(p): return Vector2(p.x, p.z).length() > 22.0)

func make_trees():
	print("SF 1: trees")
	for kind in [["5b4330", "", true], ["5b4330", "", true], ["5b4330", "", false], ["e8e4d8", "9ac23a", false], ["4a3024", "d0701f", false]]:
		var spots = forest(2600 if kind[2] else 1400, 30.0 if kind[2] else 14.0)
		trees.append_array(spots)
		Nature.scatter(self, Nature.tree(kind[2], kind[1], kind[0]), spots, 0.55, 1.35 if kind[2] else 1.1, 110.0)
	var apples = forest(160, 10.0)
	var berries = forest(500, 11.0)
	trees.append_array(apples)
	fruits = apples + berries
	Nature.scatter(self, Nature.fruit(Nature.tree(false), Vector3(0, 4.4, 0), 2.1, 0.17, Color("c8141c")), apples, 0.55, 0.7, 95.0)
	Nature.scatter(self, Nature.fruit(Nature.tree(false, "2f5f24"), Vector3(0, 4.6, 0), 2.2, 0.22, Color("6a1a8a")), berries, 0.18, 0.26, 55.0)
	print("SF 2: plants")
	preload("res://flora.gd").forest_extra(self)
	preload("res://flora.gd").more_trees(self)
	preload("res://flora.gd").groves(self)
	preload("res://flora.gd").add(self)
	var rock_src = SphereMesh.new()
	rock_src.radius = 0.5
	rock_src.height = 0.7
	rock_src.radial_segments = 16
	rock_src.rings = 9
	var rm = preload("res://upgrade.gd").rock_mat()
	var arr: Array = rock_src.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v := verts[i]
		verts[i] = v * (1.0 + ridge.get_noise_3d(v.x * 130.0, v.y * 130.0, v.z * 130.0) * 0.7)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in arr[Mesh.ARRAY_INDEX]:
		st.add_vertex(verts[k])
	st.index()
	st.generate_normals()
	st.set_material(rm)
	var rock := st.commit()
	var boulder = preload("res://upgrade.gd").boulder(rm)
	Nature.scatter(self, rock, land(2600, 45.0, 790), 0.25, 0.8, 70.0)
	# Large boulders are solid.
	var big := land(380, 40.0, 760).filter(func(p): return Vector2(p.x, p.z).length() > 30.0)
	Nature.scatter(self, boulder, big, 2.6, 2.6, 140.0)
	for p in big:
		add_solid(p, 1.0, 1.0, 0.0)
	print("SF 3: villages and caves")
	preload("res://village.gd").build(self)
	preload("res://sites.gd").build(self)
	preload("res://haunted.gd").build(self)
	print("SF jungle")
	preload("res://jungle.gd").build(self)
	# Spatial buckets keep tree collision checks light enough for mobile.
	tree_cells.clear()
	for tree_pos in trees:
		var cell := Vector2i(floori(tree_pos.x / 12.0), floori(tree_pos.z / 12.0))
		if not tree_cells.has(cell):
			tree_cells[cell] = []
		tree_cells[cell].append(tree_pos)

func random_land(min_dist: float) -> Vector3:
	for i in 100:
		var p = Vector3(randf_range(-720, 720), 0, randf_range(-720, 720))
		p.y = h(p.x, p.z)
		if p.y > 1.8 and Vector2(p.x, p.z).length() > min_dist:
			return p
	return Vector3(30, h(30, 30), 30)

func zombie_spot(near: float, far: float) -> Vector3:
	for i in 30:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(near, far)
		var p := Vector3(player.position.x + v.x, 0, player.position.z + v.y)
		p.y = h(p.x, p.z)
		if p.y > 1.8:
			return p
	return random_land(30)

func spawn_one(k: String, pos: Vector3) -> Node3D:
	var c = Hero.new() if k in ["player", "zombie"] else Creature.new()
	add_child(c)
	c.build(k)
	c.position = pos
	if k != "player":
		all.append(c)
	return c

func _input(e):
	if sleeper.active or (e is InputEventScreenTouch and e.pressed and sleeper.press(e.position)):
		return
	var half = get_viewport().get_visible_rect().size.x / 2
	if ex.editing and (e is InputEventScreenTouch or e is InputEventScreenDrag):
		move_id = -1
		look_id = -1
		move = Vector2.ZERO
		ex.edit_touch(e)
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if life.intro >= 0.0:
				if life.cinema:
					if is_instance_valid(cine) and cine.elapsed > 3.0:
						cine._finish() # skip the film, still wake up on the beach
				elif life.intro > 2.0:
					life.finish()
			elif life.press(e.position) or ex.press(e.position):
				if act.holding and act.hold_id < 0:
					act.hold_id = e.index
			elif e.position.x < half:
				move_id = e.index
				origin = e.position
			else:
				look_id = e.index
		elif e.index == act.hold_id:
			act.release()
		elif e.index == move_id:
			move_id = -1
			move = Vector2.ZERO
		elif e.index == look_id:
			look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == move_id:
			move = ((e.position - origin) / 90.0).limit_length(1.0)
		elif e.index == look_id:
			yaw -= e.relative.x * 0.006
			pitch = clamp(pitch - e.relative.y * 0.004, -0.9, 0.9)
	elif e is InputEventKey and e.keycode == KEY_SPACE and not e.echo and life.intro < 0.0:
		if e.pressed:
			attack()
		else:
			act.release()

func dodge(dist: float):
	if dodge_t > 0.0:
		return
	dodge_v = Vector3(sin(player.rotation.y), 0, cos(player.rotation.y)) * dist * 2.2
	dodge_t = 0.22
	player.play("dodge")

func attack():
	if ex.weapon == 2:
		if act.draw_t < 0.0 and world.use_attack():
			act.draw()
		return
	if player.strike > 0.0:
		return
	player.strike = 1.0
	if not world.use_attack():
		return
	combo = combo % 3 + 1 if combo_time > 0.0 else 1
	combo_time = 1.3
	player.combo = combo
	get_tree().create_timer(0.18).timeout.connect(land_hit.bind(combo))

# Damage lands when the swing visually connects.
func land_hit(n: int):
	var fw := Vector3(sin(player.rotation.y), 0, cos(player.rotation.y))
	if ex.weapon == 2:
		life.shoot()
		return
	var targets: Array = []
	for c in all:
		var d: Vector3 = c.position - player.position
		d.y = 0
		if d.length() < ex.reach() and d.normalized().dot(fw) > (0.85 if ex.weapon == 1 else 0.45):
			targets.append(c)
	for c in targets:
		damage_creature(c, ex.damage() + (1 if n == 3 else 0), n == 3)

func damage_creature(c, amount: int, heavy: bool):
	sfx.hit.pitch_scale = 0.7 if heavy else randf_range(0.9, 1.15)
	sfx.hit.play()
	c.hp -= amount
	c.alarm = 5.0
	c.stun = 0.7 if heavy else 0.35
	c.cool = max(c.cool, c.stun)
	var push: Vector3 = c.position + (c.position - player.position).normalized() * (0.8 if heavy else 0.35)
	if not blocked_at(c.position, push, 0.4):
		c.position = push
	burst(c.position + Vector3(0, 1.1, 0), Color("7a1010"))
	shake = 0.16 if heavy else 0.08
	if "hurt" in c:
		c.hurt = 0.3
	if c.hp <= 0:
		all.erase(c)
		if c.kind != "zombie":
			var got: int = {"deer": 3, "wolf": 2, "rabbit": 1, "lion": 4, "horse": 4, "buffalo": 6}.get(c.kind, 1)
			life.meat += got
			world.say("🥩 لحم +%d — اشوِه على النار" % got)
		if c.has_method("die"):
			c.die()
		else:
			c.create_tween().tween_property(c, "rotation:z", PI / 2, 0.45)
		get_tree().create_timer(4.0).timeout.connect(c.queue_free)

func burst(at: Vector3, color: Color):
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 0.06
	var mt := StandardMaterial3D.new()
	mt.albedo_color = color
	b.material = mt
	p.mesh = b
	p.amount = 18
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func add_solid(at: Vector3, hx: float, hz: float, rot: float):
	solids.append([Vector2(at.x, at.z), Vector2(hx, hz), rot])

# True only when moving INTO a solid, so nothing ever gets stuck inside one.
func blocked_at(from: Vector3, to: Vector3, r: float) -> bool:
	for s in solids:
		var c: Vector2 = s[0]
		if absf(to.x - c.x) > 8.0 or absf(to.z - c.y) > 8.0:
			continue
		var half: Vector2 = s[1] + Vector2(r, r)
		var b := (Vector2(to.x, to.z) - c).rotated(s[2])
		if absf(b.x) < half.x and absf(b.y) < half.y:
			var a := (Vector2(from.x, from.z) - c).rotated(s[2])
			if not (absf(a.x) < half.x and absf(a.y) < half.y):
				return true
	return false

func step(c: Node3D, dir: float, target: float, dt: float):
	c.speed = lerp(c.speed, target, 1.0 - exp(-dt * 5.0))
	if c.speed > 0.05:
		c.rotation.y = lerp_angle(c.rotation.y, dir, 1.0 - exp(-dt * 8.0))
		for off in [0.0, 0.8, -0.8, 1.6, -1.6]:
			var n: Vector3 = c.position + Vector3(sin(dir + off), 0, cos(dir + off)) * c.speed * dt
			var terrain: float = walk_h(n.x, n.z)
			var blocked := false
			var cell := Vector2i(floori(n.x / 12.0), floori(n.z / 12.0))
			for cx in range(cell.x - 1, cell.x + 2):
				for cz in range(cell.y - 1, cell.y + 2):
					for tree_pos in tree_cells.get(Vector2i(cx, cz), []):
						if Vector2(n.x - tree_pos.x, n.z - tree_pos.z).length() < (1.25 if c == player else 1.0):
							blocked = true
							break
					if blocked: break
				if blocked: break
			if not blocked and not blocked_at(c.position, n, 0.3 if c == player else 0.4) and (terrain > 0.2 or (c == player and terrain <= 0.2)) and abs(n.x) < 890 and abs(n.z) < 890:
				c.position = n
				break
	if c == player and dodge_t > 0.0:
		dodge_t -= dt
		var q: Vector3 = c.position + dodge_v * dt
		if not blocked_at(c.position, q, 0.3):
			c.position = q
	var terrain_y: float = walk_h(c.position.x, c.position.z)
	if c == player and terrain_y <= 0.2:
		# Smooth surface swimming: retain horizontal input and bob gently at water level.
		var swim_phase = Time.get_ticks_msec() * 0.001
		c.position.y = lerp(c.position.y, 0.16 + sin(swim_phase * 2.2) * 0.035, 1.0 - exp(-dt * 4.5))
		c.speed = min(c.speed, 3.8)
		if c == player:
			c.air = 0.18 + sin(swim_phase * 2.2) * 0.08
	else:
		if c == player:
			c.air = 0.0
		c.position.y = terrain_y
	c.animate(dt)

func think(c: Node3D, dt: float):
	var to = player.position - c.position
	var d = to.length()
	var at = atan2(to.x, to.z)
	c.think -= dt
	c.alarm -= dt
	c.cool -= dt
	if c.stun > 0.0:
		c.stun -= dt
		c.speed = 0.0
		c.animate(dt)
		return # staggered
	if c.think < 0:
		c.think = randf_range(2, 5)
		c.wander = randf() * TAU if randf() < 0.7 else -10.0
	var dir: float = c.wander
	var sp = 0.0 if c.wander < -9 else 1.2
	if c.kind in ["zombie", "wolf", "lion"]:
		var z: bool = c.kind == "zombie"
		if c.kind == "wolf" and c.hp <= 1:
			dir = at + PI
			sp = 6.0
		elif d < (22.0 if z else 16.0) * (0.45 if player.crouch else 1.0) or c.alarm > 0:
			dir = at
			sp = 2.6 if z else 5.0
			if not z and d > 4:
				dir += sin(c.phase * 0.2) * 0.9
			if d < 1.5:
				sp = 0.0
				c.rotation.y = lerp_angle(c.rotation.y, at, dt * 8)
				if c.cool <= 0:
					c.cool = 1.4
					c.strike = 1.0
					get_tree().create_timer(0.35).timeout.connect(bite.bind(c))
					if z:
						sfx.groan.play()
	else:
		if d < 9 and (player.speed > 3 or d < 4):
			c.alarm = 4.0
			for o in all:
				if o.kind == c.kind and o.position.distance_to(c.position) < 14:
					o.alarm = max(o.alarm, 3.0)
		if c.alarm > 0:
			dir = at + PI + sin(c.phase * 0.3) * 0.5
			sp = 7.0
	if c.kind == "wolf" and c.has_meta("den"):
		var lair: Vector3 = c.get_meta("den")
		if c.position.distance_to(lair) > 14.0:
			dir = atan2(lair.x - c.position.x, lair.z - c.position.z)
			sp = 2.5
	if c.kind == "wolf" and d < 18.0:
		var scared: bool = ex.torch_on and ex.weapon != 2
		for f in ex.fires:
			if player.position.distance_to(f.position) < 8.0:
				scared = true
		if scared:
			dir = at + PI
			sp = 5.5
	for f in ex.fires:
		if c.position.distance_to(f.position) < 7.0 and (c.kind in ["zombie", "wolf", "lion"]):
			dir = atan2(c.position.x - f.position.x, c.position.z - f.position.z)
			sp = 4.0
	var flee := false
	if c.kind == "zombie":
		var lit: bool = ex.torch_on and ex.weapon != 2
		if lit and c.position.distance_to(player.position) < 8.0:
			flee = true
			dir = atan2(c.position.x - player.position.x, c.position.z - player.position.z)
			sp = 5.0
		for f in ex.fires:
			if c.position.distance_to(f.position) < 10.0:
				flee = true
				dir = atan2(c.position.x - f.position.x, c.position.z - f.position.z)
				sp = 5.0
	c.set_meta("flee", flee)
	for o in all:
		var away: Vector3 = c.position - o.position
		away.y = 0
		var gap := away.length()
		if o != c and gap < 1.3 and gap > 0.01:
			var n: Vector3 = c.position + away / gap * (1.3 - gap) * minf(dt * 6.0, 1.0)
			if not blocked_at(c.position, n, 0.4):
				c.position = n
	step(c, dir, sp, dt)

func bite(c):
	if is_instance_valid(c) and c.hp > 0 and c.stun <= 0.0 and not c.get_meta("flee", false) and c.position.distance_to(player.position) < 1.8:
		var guarded: bool = player.guard > 0.0
		hp -= 2 if guarded else 8
		shake = 0.06 if guarded else 0.2
		if not guarded:
			player.hurt = 0.3
			flash.color.a = 0.35

func waves() -> AudioStreamPlayer:
	var rate := 22050
	var count := rate * 8
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var low := 0.0
	for i in count:
		var swell := pow(0.5 - 0.5 * cos(TAU * 2.0 * float(i) / count), 2.0)
		low += (rng.randf_range(-1.0, 1.0) - low) * (0.02 + 0.07 * swell)
		bytes.encode_s16(i * 2, int(clampf(low * (0.25 + swell) * 1.6, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = bytes
	var out := AudioStreamPlayer.new()
	out.stream = wav
	add_child(out)
	return out

func ambience(dt):
	var shore := player.position.distance_to(start)
	sfx.waves.volume_db = -22.0 if life.intro >= 0.0 else clampf(-22.0 - shore * 0.5, -60.0, -22.0)
	flash.color.a = move_toward(flash.color.a, 0.0, dt)
	amb_t -= dt
	if amb_t <= 0.0:
		amb_t = 0.6
		var p := player.position
		var near := 0.0
		for o in [Vector2(0, 0), Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
			if h(p.x + o.x, p.z + o.y) <= 0.2:
				near += 0.2
		sfx.water.volume_db = lerp(-60.0, -14.0, sqrt(near))
		if player.speed > 6.0 and not sfx.breath.playing:
			sfx.breath.play()
		# Positional groans: louder and panned by distance.
		var zs := all.filter(func(c): return c.kind == "zombie" and c.position.distance_to(p) < 35.0)
		if not zs.is_empty() and randf() < 0.18:
			var voice := AudioStreamPlayer3D.new()
			voice.stream = sfx.groan.stream
			voice.pitch_scale = randf_range(0.75, 1.25)
			voice.unit_size = 6.0
			voice.finished.connect(voice.queue_free)
			zs.pick_random().add_child(voice)
			voice.play()
	if ex.rain.emitting:
		thunder_t -= dt
		if thunder_t <= 0.0:
			thunder_t = randf_range(12, 30)
			sfx.thunder.play()

func _process(dt):
	if life.intro >= 0.0 or life.busy > 0.0:
		move = Vector2.ZERO
	ambience(dt)
	update_grass()
	combo_time -= dt
	var k = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	var m = k.limit_length(1.0) if k != Vector2.ZERO else move
	var dir = yaw + atan2(-m.x, -m.y)
	step(player, dir if m.length() > 0.05 else player.rotation.y, m.length() * (2.2 if player.crouch else (8.5 if ex.running else 4.5)), dt)
	player.position.y += ex.jump
	player.air = clamp(ex.jump * 2.0, 0.0, 1.0)
	if life.intro < 0.0: # nothing hunts an unconscious player
		for c in all.duplicate():
			var gap: float = c.position.distance_to(player.position)
			if c.kind == "zombie" and c.scale.x == 1.0 and gap > 230.0:
				all.erase(c)
				c.queue_free()
				continue
			c.visible = gap < 85.0 # far ones sleep to keep the phone fast
			if c.visible:
				think(c, dt)
		spawn -= dt
	if spawn < 0:
		spawn = 1.5
		if all.filter(func(c): return c.kind == "zombie").size() < (32 if ex.night else 22):
			spawn_one("zombie", zombie_spot(50.0, 150.0))
	if hp <= 0:
		hp = 100
		player.position = start
		player.speed = 0.0
	hp = min(100.0, hp + dt * 0.08) # slow recovery; survival requires food and rest
	var a = clamp(pitch - 0.22, -0.9, 0.35)
	var fw = Vector3(sin(yaw), 0, cos(yaw))
	var side = Vector3(-fw.z, 0, fw.x) * 0.55
	var target = player.position + Vector3(0, 2.25 - player.crouch_k * 0.55, 0) + side
	var want = target - fw * cos(a) * 4.6 + Vector3(0, -sin(a) * 4.6, 0)
	for i in range(1, 11):
		if blocked_at(target, target.lerp(want, i / 10.0), 0.2):
			want = target.lerp(want, (i - 1) / 10.0)
			break
	want.y = max(want.y, walk_h(want.x, want.z) + 0.6)
	cam.position = cam.position.lerp(want, 1.0 - exp(-dt * 12.0))
	cam.look_at(target + Vector3(0, sin(pitch) * 1.5, 0))
	if ex.first and life.intro < 0.0:
		player.rotation.y = yaw
		var bob: float = abs(sin(player.phase)) * 0.07 * minf(player.speed / 4.0, 1.0)
		cam.position = player.position + Vector3(0, 1.72 - player.crouch_k * 0.65 + bob, 0)
		cam.rotation = Vector3(pitch - (0.55 * player.crouch_k if life.busy > 0.0 else 0.0), yaw + PI, 0)
	shake = move_toward(shake, 0.0, dt * 0.7)
	cam.h_offset = randf_range(-shake, shake) * 0.5
	cam.v_offset = randf_range(-shake, shake) * 0.5
	var wet: bool = h(player.position.x, player.position.z) <= 0.2
	water_mat.set_shader_parameter("player_pos", player.position)
	water_mat.set_shader_parameter("ripple", (0.3 + minf(player.speed / 4.0, 1.0)) if wet else 0.0)
	var stride := floori(player.phase / PI)
	if stride != last_step and player.speed > 0.6 and ex.jump <= 0.0:
		var snd: AudioStreamPlayer = sfx.splash if wet else sfx.step
		snd.pitch_scale = randf_range(0.85, 1.15)
		snd.play()
	last_step = stride
	hud.text = "❤ %d   💧 %d   🥩 %d" % [int(hp), int(life.thirst), life.meat + life.cooked]

func cut_tree(tree_pos: Vector3, animate := true):
	# Remove its collision entry so the player can pass after the tree falls.
	var cell := Vector2i(floori(tree_pos.x / 12.0), floori(tree_pos.z / 12.0))
	if tree_cells.has(cell):
		var bucket: Array = tree_cells[cell]
		for j in range(bucket.size() - 1, -1, -1):
			if bucket[j].distance_to(tree_pos) < 0.8:
				bucket.remove_at(j)
	for j in range(trees.size() - 1, -1, -1):
		if trees[j].distance_to(tree_pos) < 0.8:
			trees.remove_at(j)
	# Remove the corresponding Multimesh foliage/trunk instance.
	for child in get_children():
		if child is MultiMeshInstance3D and child.multimesh != null:
			for idx in child.multimesh.instance_count:
				var xf: Transform3D = child.multimesh.get_instance_transform(idx)
				var world_pos: Vector3 = child.position + xf.origin
				if world_pos.distance_to(tree_pos) < 0.8:
					xf.basis = Basis().scaled(Vector3.ZERO)
					child.multimesh.set_instance_transform(idx, xf)
					break
	if not animate:
		return
	var falling := MeshInstance3D.new()
	falling.mesh = Nature.tree(false, "23461f", "5b4330")
	falling.position = tree_pos
	falling.position.y = h(tree_pos.x, tree_pos.z)
	falling.rotation.y = randf() * TAU
	add_child(falling)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(falling, "rotation:z", PI * 0.48, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(falling, "position", falling.position + Vector3(0, -0.2, -2.0), 0.9)
	tween.chain().tween_interval(2.2)
	tween.tween_callback(falling.queue_free)
