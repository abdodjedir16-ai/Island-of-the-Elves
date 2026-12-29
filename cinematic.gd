extends Node
# Voyage -> Red Line -> Death Triangle -> whirlpool -> giant wave -> light from the deep.
const Hero = preload("res://hero.gd")
var m
var story
var elapsed := 0.0
var duration := 76.0
var active := true
var rig: Node3D
var ship: Node3D
var sea: ShaderMaterial
var sky_mat: ShaderMaterial
var env: Environment
var storm_light: DirectionalLight3D
var flash_light: OmniLight3D
var overlay: CanvasLayer
var fade: ColorRect
var white: ColorRect
var subtitle: Label
var rain: CPUParticles3D
var bubbles: CPUParticles3D
var rain_sound: AudioStreamPlayer
var beams: Array[Node3D] = []
var rays: StandardMaterial3D
var rng := RandomNumberGenerator.new()
var hero_silhouette: Node3D
var necklace: OmniLight3D
var people: Array[Node3D] = []
var pieces: Array = []
var lightning_bolts: Array[Node3D] = []
var camera_shake := 0.0
var struck := 0.0
var flash := 0.0
var broken := false
var thrown_from := Vector3.ZERO
var storm := 0.0
var vortex := 0.0
var wave_x := 110.0
var wave_h := 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.seed = 713
	m.life.cinema = true
	m.life.intro = 0.0
	m.move = Vector2.ZERO
	m.cam.current = true
	_build_stage()
	_build_overlay()
	m.ex.view.visible = false
	_hud(false)
	m.cam.environment = env

func _mat(color: Color, rough := 0.7, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var a := StandardMaterial3D.new()
	a.albedo_color = color
	a.roughness = rough
	a.metallic = metal
	if glow > 0.0:
		a.emission_enabled = true
		a.emission = color
		a.emission_energy_multiplier = glow
	return a

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	parent.add_child(n)
	return n

func _cyl(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	parent.add_child(n)
	return n


func _make_lightning(parent: Node3D, points: Array[Vector3], mat: Material):
	var root_bolt := Node3D.new()
	parent.add_child(root_bolt)
	for i in range(points.size()-1):
		var a := points[i]
		var b := points[i+1]
		var seg := _cyl(root_bolt,0.08,0.16,a.distance_to(b), (a+b)*0.5,mat)
		seg.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return root_bolt

# Bone rotations in radians; x > 0 swings a limb forward, z spreads the arms.
const POSES = {
	"idle": {"arm_r": Vector3(0, 0, 0.08), "arm_l": Vector3(0, 0, -0.08)},
	"captain": {"arm_r": Vector3(-0.2, 0, 0.6), "arm_l": Vector3(-0.2, 0, -0.6), "fore_r": Vector3(0.3, 0, -1.2), "fore_l": Vector3(0.3, 0, 1.2)},
	"point": {"arm_r": Vector3(1.55, 0, 0.15), "arm_l": Vector3(0, 0, -0.15), "neck": Vector3(0, 0.35, 0)},
	"rail": {"spine": Vector3(-0.35, 0, 0), "neck": Vector3(0.25, 0, 0), "arm_r": Vector3(0.9, 0, 0.1), "arm_l": Vector3(0.9, 0, -0.1), "fore_r": Vector3(0.5, 0, 0), "fore_l": Vector3(0.5, 0, 0)},
	"crossed": {"arm_r": Vector3(0.45, 0, 0.1), "arm_l": Vector3(0.5, 0, -0.1), "fore_r": Vector3(1.2, 0, -1.1), "fore_l": Vector3(1.0, 0, 1.1)},
	"talk": {"arm_r": Vector3(0.5, 0, 0.2), "fore_r": Vector3(1.4, 0, 0), "arm_l": Vector3(0, 0, -0.35), "neck": Vector3(0, -0.4, 0)},
	"sit": {"spine": Vector3(-0.15, 0, 0), "thigh_r": Vector3(1.55, 0, 0.08), "thigh_l": Vector3(1.55, 0, -0.08), "shin_r": Vector3(-1.55, 0, 0), "shin_l": Vector3(-1.55, 0, 0), "arm_r": Vector3(0.5, 0, 0.05), "arm_l": Vector3(0.5, 0, -0.05), "fore_r": Vector3(0.7, 0, 0), "fore_l": Vector3(0.7, 0, 0)}}

func _person(at: Vector3, style: Dictionary, pose: String) -> Node3D:
	var who: Node3D = Hero.new()
	who.look = style
	ship.add_child(who)
	who.build("player")
	who.position = at
	who.tree.active = false # hold a still pose instead of the idle animation
	var bones: Dictionary = POSES[pose]
	for bone in bones:
		who.skel.set_bone_pose_rotation(who.skel.find_bone(bone), Quaternion.from_euler(bones[bone]))
	if pose == "sit":
		who.skel.set_bone_pose_position(0, Vector3(0, 1.3, 0))
		_box(who, Vector3(0.6, 0.4, 0.5), Vector3(0, 0.2, -0.05), _mat(Color("493027"), 0.9))
	return who

func _additive(color: Color) -> StandardMaterial3D:
	var a := StandardMaterial3D.new()
	a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	a.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	a.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	a.cull_mode = BaseMaterial3D.CULL_DISABLED
	a.albedo_color = color
	return a

func _particles(count: int, size: Vector3, color: Color, extents: Vector3) -> CPUParticles3D:
	var fx := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _additive(color)
	fx.mesh = mesh
	fx.amount = count
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fx.emission_box_extents = extents
	fx.spread = 4.0
	fx.gravity = Vector3.ZERO
	fx.emitting = false
	rig.add_child(fx)
	return fx

func _noise_loop() -> AudioStreamPlayer:
	var count := 22050 * 2
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var low := 0.0
	for i in count:
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.35
		bytes.encode_s16(i * 2, int(low * 12000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = bytes
	var out := AudioStreamPlayer.new()
	out.stream = wav
	out.volume_db = -60.0
	add_child(out)
	out.play()
	return out

func _build_stage():
	rig = Node3D.new()
	rig.position = Vector3(0, 600, 6000) # far from the island
	add_child(rig)
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://storm_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 700)
	plane.subdivide_width = 200
	plane.subdivide_depth = 200
	water.mesh = plane
	sea = ShaderMaterial.new()
	sea.shader = preload("res://ocean.gdshader")
	water.material_override = sea
	water.extra_cull_margin = 30.0
	rig.add_child(water)
	ship = Node3D.new()
	rig.add_child(ship)
	var wood := _mat(Color("30221e"), 0.85)
	var darkwood := _mat(Color("17191d"), 0.72)
	var sail := _mat(Color("b9b5a8"), 0.9)
	var red := _mat(Color("8e151d"), 0.55, 0.2, 1.2)
	var metal := _mat(Color("555b63"), 0.35, 0.75)
	# layered hull with bow taper approximated by stacked bevel-like forms
	for side in [-1.0, 1.0]: # two halves, so the giant wave can break the hull
		_box(ship, Vector3(12.0, 1.2, 11.0), Vector3(0, 0, side * 5.5), wood)
		_box(ship, Vector3(10.2, 1.0, 9.5), Vector3(0, -0.55, side * 4.75), darkwood)
		_box(ship, Vector3(8.5, 1.3, 7.75), Vector3(0, -1.1, side * 3.9), wood)
	_box(ship, Vector3(4.0, 2.1, 3.2), Vector3(0, 1.1, 7.5), darkwood)
	_box(ship, Vector3(3.0, 1.5, 2.6), Vector3(0, 1.5, -7.5), wood)
	for z in [-6.5, 0.0, 6.0]:
		var mast := _cyl(ship, 0.18, 0.24, 13.0, Vector3(0, 6.0, z), darkwood)
		mast.rotation.z = 0.04
		_box(ship, Vector3(5.6, 5.2, 0.18), Vector3(0, 6.0, z - 0.3), sail)
		_box(ship, Vector3(0.24, 5.5, 0.3), Vector3(0, 6.0, z - 0.3), wood)
		_box(ship, Vector3(5.9, 0.18, 0.25), Vector3(0, 6.0, z - 0.3), wood)
	for x in [-4.5,4.5]:
		for z in [-8.0,-3.0,2.0,7.0]:
			_cyl(ship,0.11,0.11,1.2,Vector3(x,1.0,z),metal)
	# Crimson jewel glow beneath the prow.
	var jewel := MeshInstance3D.new()
	var gem := SphereMesh.new()
	gem.radius = 0.32
	gem.height = 0.6
	jewel.mesh = gem
	jewel.material_override = red
	jewel.position = Vector3(0,-0.1,11.2)
	ship.add_child(jewel)
	storm_light = DirectionalLight3D.new()
	storm_light.rotation_degrees = Vector3(-38, 25, 0)
	storm_light.light_color = Color("8c9bb8")
	rig.add_child(storm_light)
	flash_light = OmniLight3D.new()
	flash_light.light_color = Color("c8e5ff")
	flash_light.omni_range = 150.0
	flash_light.position = Vector3(0, 40, 0)
	flash_light.light_energy = 0.0
	# The survivor (game model and clothes) wearing the glowing necklace.
	hero_silhouette = _person(Vector3(0, 0.6, 2.5), {}, "idle")
	necklace = OmniLight3D.new()
	necklace.light_color = Color("ff1830")
	necklace.light_energy = 0.0
	necklace.omni_range = 9.0
	necklace.position = Vector3(0, 1.36, 0.5)
	hero_silhouette.add_child(necklace)
	# Captain, sailor and passengers: [spot, turn, shirt, pants, hair, long hair, pose]
	for c in [
		[Vector3(-1.6, 0.6, 3.8), 2.5, "1d2f55", "14161c", "b9b9b9", false, "captain"],
		[Vector3(0.4, 0.6, 4.4), -2.9, "d8d2c2", "4a3b2a", "0e0b09", false, "point"],
		[Vector3(3.4, 0.6, 1.0), 1.57, "7a1f24", "2b2420", "8a3b14", true, "rail"],
		[Vector3(-3.6, 0.6, -2.0), -1.57, "2f5d3a", "3a3328", "d7a94b", false, "crossed"],
		[Vector3(2.6, 0.6, -4.0), -0.6, "6b4a8a", "23202a", "17100c", true, "talk"],
		[Vector3(-2.2, 0.6, -4.6), 0.7, "b8862b", "31343c", "5a2d12", false, "sit"]]:
		var style := {"shirt": Color(c[2]), "pants": Color(c[3]), "hair": Color(c[4]), "long": c[5]}
		var who := _person(c[0], style, c[6])
		who.rotation.y = c[1]
		people.append(who)
	rig.add_child(flash_light)
	rain = _particles(700, Vector3(0.015, 0.9, 0.015), Color(0.6, 0.7, 0.85, 0.35), Vector3(28, 2, 28))
	rain.direction = Vector3(-0.35, -1, 0)
	rain.initial_velocity_min = 34.0
	rain.initial_velocity_max = 46.0
	rain.lifetime = 0.7
	bubbles = _particles(120, Vector3(0.07, 0.07, 0.07), Color(0.6, 0.85, 1.0, 0.6), Vector3(4, 3, 4))
	bubbles.direction = Vector3.UP
	bubbles.initial_velocity_min = 0.8
	bubbles.initial_velocity_max = 2.5
	bubbles.lifetime = 2.0
	rain_sound = _noise_loop()
	rays = _additive(Color(0.4, 0.8, 1.0, 0.0))
	for i in 7: # shafts of light rising from the seabed
		var beam := _cyl(rig, 0.4 + i % 3 * 0.5, 2.5 + i % 2, 46.0, Vector3(14.0 + sin(i * 2.4) * 4.0, -14.0, 8.0 + cos(i * 2.4) * 4.0), rays)
		beam.rotation = Vector3(sin(i * 1.7) * 0.18, 0, cos(i * 2.1) * 0.18)
		beam.visible = false
		beams.append(beam)

func _build_overlay():
	overlay = CanvasLayer.new()
	overlay.layer = 100
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	# cinematic black bars via top/bottom anchors
	var top := ColorRect.new()
	top.color = Color.BLACK
	top.anchor_right = 1.0
	top.anchor_bottom = 0.12
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(top)
	var bottom := ColorRect.new()
	bottom.color = Color.BLACK
	bottom.anchor_top = 0.88
	bottom.anchor_right = 1.0
	bottom.anchor_bottom = 1.0
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(bottom)
	fade = ColorRect.new()
	fade.color = Color(0,0,0,1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(fade)
	white = ColorRect.new()
	white.color = Color(0.85, 0.93, 1.0, 0.0)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(white)
	subtitle = Label.new()
	subtitle.anchor_left = 0.05
	subtitle.anchor_right = 0.95
	subtitle.anchor_top = 0.77
	subtitle.anchor_bottom = 0.99
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size",28)
	subtitle.add_theme_color_override("font_color",Color("f1e8d5"))
	subtitle.add_theme_color_override("font_outline_color",Color.BLACK)
	subtitle.add_theme_constant_override("outline_size",7)
	overlay.add_child(subtitle)

func _camera(pos: Vector3, target: Vector3, roll := 0.0):
	if camera_shake > 0.0:
		pos += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * camera_shake
	m.cam.global_position = rig.position + pos
	m.cam.look_at(rig.position + target, Vector3.UP)
	m.cam.rotation.z = roll

func _hud(on: bool):
	m.hud.visible = on
	m.ex.stick.visible = on
	m.ex.knob.visible = on

# Same surface as height() in ocean.gdshader, so the ship really rides the waves.
func sea_h(x: float, z: float, t: float) -> float:
	var a := 0.35 + storm * 2.0
	var s := sin(x * 0.09 + t * 1.1) * 0.5 + 0.5
	var y := a * ((s * s * 2.0 - 0.75) + sin(z * 0.13 - t * 1.5 + x * 0.04) * 0.7 + sin((x + z) * 0.21 + t * 2.2) * 0.35)
	y -= vortex * 14.0 * exp(-(x * x + z * z) / 484.0)
	var d := x - wave_x
	y += wave_h * exp(-d * d / (30.0 if d < 0.0 else 220.0))
	return y

# The hull reads the sea at bow, stern and both sides, then eases toward that tilt.
func _sail(t: float, dt: float):
	var r := 14.0 * sin(PI * smoothstep(48.0, 60.0, t))
	var a := smoothstep(48.0, 60.0, t) * TAU * 2.0
	var at := Vector3(sin(a) * r, 0, cos(a) * r)
	var yaw := a * smoothstep(48.0, 52.0, t)
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(fwd.z, 0, -fwd.x)
	var bow := sea_h(at.x + fwd.x * 9.0, at.z + fwd.z * 9.0, t)
	var stern := sea_h(at.x - fwd.x * 9.0, at.z - fwd.z * 9.0, t)
	var right := sea_h(at.x + side.x * 5.0, at.z + side.z * 5.0, t)
	var left := sea_h(at.x - side.x * 5.0, at.z - side.z * 5.0, t)
	at.y = (bow + stern + right + left + sea_h(at.x, at.z, t)) / 5.0 + 1.2
	var k := 1.0 - exp(-dt * 4.0)
	ship.position = ship.position.lerp(at, k)
	ship.rotation.y = yaw
	ship.rotation.x = lerpf(ship.rotation.x, clampf(atan2(stern - bow, 18.0), -0.4, 0.4), k)
	ship.rotation.z = lerpf(ship.rotation.z, clampf(atan2(right - left, 10.0), -0.4, 0.4) + vortex * 0.22, k)

func _break_ship():
	broken = true
	thrown_from = rig.to_local(hero_silhouette.global_position)
	hero_silhouette.reparent(rig)
	for person in people:
		person.visible = false
	for part in ship.get_children():
		if part is MeshInstance3D:
			part.reparent(rig)
			var away: Vector3 = part.position - ship.position
			pieces.append([part, Vector3(rng.randf_range(-16, -5), rng.randf_range(4, 15), away.z * 0.9 + rng.randf_range(-4, 4)), Vector3(rng.randf_range(-2, 2), rng.randf_range(-2, 2), rng.randf_range(-2, 2))])
	white.color.a = 0.8
	camera_shake = 1.4
	m.sfx.thunder.play()

func _line(t: float) -> String:
	var lines: Array = [
		[0.0, "العام: مجهول — البحر الغربي"],
		[5.0, "سفينة ضخمة تحمل تجاراً ومستكشفين نحو «جزيرة المفقودين»"],
		[11.0, "تقول الأساطير: فيها حضارة قديمة... وكل من قصدها اختفى"],
		[20.0, "البحّار: «تجاوزنا كل الخرائط... إذا استمررنا فلا طريق للعودة»"],
		[25.5, "القبطان: «لقد دفعنا ثمن هذه الرحلة. لن نعود الآن»"],
		[31.0, "عبرنا «الخط الأحمر»... الموضع الذي تنتهي عنده كل الخرائط"],
		[35.0, "البوصلة تدور بلا توقف... والنجوم تختفي"],
		[40.0, "«مثلث الموت»... بحر كامل لا يعود منه أحد"],
		[49.0, "دوامة! البحر يبتلع السفينة"],
		[57.0, "موجة كالجبل..."],
		[63.0, "ضوء هائل يصعد من قاع المحيط"],
		[68.0, "ما إن لمس الماء... أضاءت القلادة"],
		[73.0, "ثم اختفى من هذا العالم..."]]
	var text := ""
	for l in lines:
		if t >= float(l[0]):
			text = str(l[1])
	return text

func _process(dt):
	if not active:
		return
	elapsed += dt
	var t := elapsed
	var under := t >= 67.0
	storm = smoothstep(31.0, 45.0, t)
	vortex = smoothstep(47.0, 54.0, t) * (1.0 - smoothstep(62.0, 66.0, t))
	wave_x = lerpf(110.0, -70.0, clampf((t - 56.0) / 8.0, 0.0, 1.0))
	wave_h = 17.0 * smoothstep(56.0, 58.0, t) * (1.0 - smoothstep(62.5, 65.0, t))
	var deep_light := smoothstep(62.5, 65.0, t)
	if not broken:
		_sail(t, dt)
		if t >= 60.7:
			_break_ship()
	for piece in pieces:
		var part: Node3D = piece[0]
		var vel: Vector3 = piece[1]
		var floor_y := sea_h(part.position.x, part.position.z, t) - 0.4
		vel.y -= 14.0 * dt
		part.position += vel * dt
		part.rotation += piece[2] * dt
		if part.position.y < floor_y:
			part.position.y = floor_y
			vel = vel * 0.9
			vel.y = 0.0
		piece[1] = vel
	for pair in [["t", t], ["storm", storm], ["vortex", vortex], ["wave_x", wave_x], ["wave_h", wave_h], ["glow", deep_light * 3.0], ["glow_at", Vector2(14, 8)], ["ship_at", Vector2(ship.position.x, ship.position.z) if not broken else Vector2(9999, 9999)]]:
		sea.set_shader_parameter(pair[0], pair[1])
	# Weather, thunder and sound.
	flash = move_toward(flash, 0.0, dt * 3.0)
	struck -= dt
	if t > 37.0 and t < 66.0 and struck <= 0.0:
		struck = rng.randf_range(0.9, 2.4)
		flash = 1.0
		m.sfx.thunder.pitch_scale = rng.randf_range(0.7, 1.1)
		m.sfx.thunder.play()
		var x := rng.randf_range(-90, 90)
		var z := rng.randf_range(-120, -50)
		var bolt: Node3D = _make_lightning(rig, [Vector3(x, 60, z), Vector3(x + rng.randf_range(-9, 9), 38, z), Vector3(x + rng.randf_range(-6, 6), 20, z), Vector3(x + rng.randf_range(-12, 12), 0, z)], _mat(Color("e4f1ff"), 0.15, 0.0, 10.0))
		lightning_bolts.append(bolt)
		if lightning_bolts.size() > 2:
			lightning_bolts.pop_front().queue_free()
	for bolt in lightning_bolts:
		bolt.visible = flash > 0.55 and not under
	sky_mat.set_shader_parameter("storm", storm)
	sky_mat.set_shader_parameter("flash", flash)
	sky_mat.set_shader_parameter("t", t)
	flash_light.light_energy = flash * 6.0
	storm_light.light_energy = lerpf(0.9, 0.25, storm) + flash * 2.0
	env.ambient_light_color = Color("8d8fa8").lerp(Color("3a465c"), storm)
	env.ambient_light_energy = 0.8
	env.fog_light_color = Color("04283c") if under else Color("8b7f86").lerp(Color("141a24"), storm)
	env.fog_density = 0.05 if under else lerpf(0.002, 0.009, storm)
	env.fog_sky_affect = 1.0 if under else 0.0
	rain.emitting = t > 37.0 and not under
	rain_sound.volume_db = -60.0 if under else lerpf(-60.0, -22.0, smoothstep(37.0, 43.0, t))
	rays.albedo_color.a = deep_light * (0.1 + sin(t * 7.0) * 0.02)
	for beam in beams:
		beam.visible = deep_light > 0.0
	# Shot list.
	var p := Vector3.ZERO
	var target := Vector3.ZERO
	if not broken or t < 62.0:
		camera_shake = storm * 0.05 + wave_h * 0.015
	else:
		camera_shake = move_toward(camera_shake, 0.03, dt)
	if t < 11.0:
		var k := smoothstep(0.0, 11.0, t)
		p = Vector3(52, 17, -48).lerp(Vector3(22, 9, -24), k)
		target = ship.position + Vector3(0, 4, 0)
	elif t < 20.0: # life on deck
		var k := smoothstep(11.0, 20.0, t)
		p = ship.transform * Vector3(5.0, 4.2, -9.0).lerp(Vector3(3.6, 2.8, -1.5), k)
		target = ship.transform * Vector3(-0.5, 1.4, 2.0)
	elif t < 31.0: # sailor and captain
		var k := smoothstep(20.0, 31.0, t)
		p = ship.transform * Vector3(2.8, 2.5, 0.2).lerp(Vector3(-3.0, 2.4, 0.6), k)
		target = ship.transform * Vector3(-0.6, 1.7, 3.8)
	elif t < 40.0: # low over the water, crossing the Red Line
		var k := smoothstep(31.0, 40.0, t)
		p = Vector3(-24, 3, 30).lerp(Vector3(-19, 8, -16), k)
		target = ship.position + Vector3(0, 3, 0)
	elif t < 49.0:
		var k := smoothstep(40.0, 49.0, t)
		p = Vector3(30, 7, 22).lerp(Vector3(16, 15, -30), k)
		target = ship.position + Vector3(0, 2, 0)
	elif t < 56.0: # the whirlpool from above
		var a := (t - 49.0) * 0.22
		p = Vector3(sin(a) * 38.0, 34, cos(a) * 38.0)
		target = Vector3(0, -7, 0)
	elif t < 62.0: # the giant wave
		var k := smoothstep(56.0, 62.0, t)
		p = Vector3(-42, 10, 16).lerp(Vector3(-30, 6, 26), k)
		target = Vector3(6, 2, 0)
	elif not under:
		p = Vector3(-6, 9, 34)
		target = Vector3(12, 1, 6)
	else:
		var k := smoothstep(67.0, 73.0, t)
		p = Vector3(20, -4, 17).lerp(Vector3(16.5, -8, 12), k)
		target = hero_silhouette.position + Vector3(0, 1.4, 0)
	if not under:
		p.y = maxf(p.y, sea_h(p.x, p.z, t) + 1.8)
	rain.position = p + Vector3(0, 15, 0)
	# The survivor: thrown into the sea, sinks, then vanishes in the jewel's light.
	if broken:
		var entry := Vector3(14, sea_h(14, 8, t) - 1.0, 8)
		if not under:
			var k := clampf((t - 60.7) / 6.3, 0.0, 1.0)
			hero_silhouette.position = thrown_from.lerp(entry, k) + Vector3(0, sin(k * PI) * 16.0, 0)
			hero_silhouette.rotation = Vector3(k * 2.2, 0, -k * 4.0)
		else:
			hero_silhouette.position = entry.lerp(Vector3(14, -11, 8), smoothstep(67.0, 73.0, t))
			hero_silhouette.rotation = Vector3(-0.5, 0.4, sin(t) * 0.2)
			hero_silhouette.scale = Vector3.ONE * lerpf(1.0, 0.05, smoothstep(72.0, 73.3, t))
		bubbles.position = hero_silhouette.position
	bubbles.emitting = under and t < 73.0
	necklace.light_energy = smoothstep(67.0, 68.5, t) * (6.0 + sin(t * 12.0) * 2.0) + smoothstep(71.0, 73.0, t) * 25.0
	white.color.a = maxf(move_toward(white.color.a, 0.0, dt * 1.5), smoothstep(71.8, 73.0, t) * (1.0 - smoothstep(73.3, 74.5, t)))
	fade.color = Color(0, 0, 0, maxf(1.0 - smoothstep(0.5, 2.6, t), smoothstep(73.6, 75.2, t)))
	subtitle.text = _line(t)
	_camera(p, target, sin(t * 1.3) * 0.02 * storm)
	if t >= duration:
		_finish()

# Hands over to life.opening(): the survivor lies unconscious on the beach.
func _finish():
	if not active:
		return
	active = false
	_hud(true)
	m.cam.environment = null
	m.ex.view.visible = false
	m.life.cinema = false
	m.life.intro = 0.0
	m.life.veil.color.a = 1.0
	m.move = Vector2.ZERO
	overlay.queue_free()
	rig.queue_free()
	queue_free()
