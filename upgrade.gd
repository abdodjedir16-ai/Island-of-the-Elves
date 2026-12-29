extends Node
# Soft fill light, ground mist, motion blur, color grade and auto resolution.
var m
var blur: ShaderMaterial
var mist: CPUParticles3D
var last_yaw := 0.0
var clock := 0.0

static func rock_mat() -> StandardMaterial3D:
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	n.fractal_octaves = 5
	var grain := NoiseTexture2D.new()
	grain.seamless = true
	grain.noise = n
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("3d3a35"), Color("a39d90")])
	grain.color_ramp = ramp
	var bump := NoiseTexture2D.new()
	bump.seamless = true
	bump.as_normal_map = true
	bump.bump_strength = 9.0
	bump.noise = n
	var r := StandardMaterial3D.new()
	r.albedo_texture = grain
	r.normal_enabled = true
	r.normal_texture = bump
	r.uv1_triplanar = true
	r.uv1_scale = Vector3.ONE * 0.9
	r.roughness = 0.92
	return r

static func boulder(material: Material) -> ArrayMesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 0.75
	s.radial_segments = 28
	s.rings = 16
	var arr := s.get_mesh_arrays()
	var n := FastNoiseLite.new()
	n.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n.frequency = 1.0
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in arr[Mesh.ARRAY_INDEX]:
		var v: Vector3 = verts[k]
		st.add_vertex(v * (1.0 + n.get_noise_3dv(v * 2.6) * 0.35))
	st.index()
	st.generate_normals()
	st.set_material(material)
	return st.commit()

func setup(main):
	m = main
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -145, 0)
	fill.light_color = Color("ffd2a0")
	fill.light_energy = 0.18
	add_child(fill)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount;
void fragment(){
\tvec2 d = SCREEN_UV - 0.5;
\tvec3 c = vec3(0.0);
\tfor (int i = 0; i < 5; i++) c += texture(screen, SCREEN_UV - d * amount * float(i) * dot(d, d)).rgb;
\tc /= 5.0;
\tfloat l = dot(c, vec3(0.299, 0.587, 0.114));
\tc *= mix(vec3(0.9, 1.0, 1.08), vec3(1.08, 1.02, 0.92), smoothstep(0.15, 0.7, l));
\tc = mix(c, c * c * (3.0 - 2.0 * c), 0.25);
\tc *= 1.0 - dot(d, d) * 0.45;
\tCOLOR = vec4(c, 1.0);
}"""
	blur = ShaderMaterial.new()
	blur.shader = sh
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = blur
	layer.add_child(rect)
	mist = preload("res://fx.gd").particles(self, Vector2(7, 2.6), 22, 9.0, [Color(0.6, 0.65, 0.7, 0), Color(0.6, 0.65, 0.7, 0.09), Color(0.6, 0.65, 0.7, 0)], false)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(22, 0.3, 22)
	mist.direction = Vector3(1, 0, 0.3)
	mist.spread = 10.0
	mist.initial_velocity_min = 0.2
	mist.initial_velocity_max = 0.6
	mist.preprocess = 9.0

func _process(dt):
	if m.player == null or not m.player.is_inside_tree():
		return
	mist.global_position = m.player.global_position + Vector3(0, 0.8, 0)
	var turn: float = absf(angle_difference(last_yaw, m.yaw)) / maxf(dt, 0.001)
	last_yaw = m.yaw
	var want := clampf((m.player.speed - 5.0) * 0.012 + turn * 0.008, 0.0, 0.05)
	blur.set_shader_parameter("amount", want)
	# Keep the frame rate smooth: trade resolution only when needed.
	clock += dt
	if clock > 2.0:
		clock = 0.0
		var fps := Engine.get_frames_per_second()
		var vp := get_viewport()
		if fps < 40:
			vp.scaling_3d_scale = maxf(0.55, vp.scaling_3d_scale - 0.05)
		elif fps > 55:
			vp.scaling_3d_scale = minf(0.85, vp.scaling_3d_scale + 0.05)
