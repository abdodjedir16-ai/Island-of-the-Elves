extends RefCounted
# Faceted red jewel of the necklace: flat facets, strong glow and a small red light.

static func make(parent: Node3D, radius: float, glow: float) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var sides := 8
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var g0 := Vector3(cos(a), sin(a), 0) * radius
		var g1 := Vector3(cos(b), sin(b), 0) * radius
		var t0 := g0 * 0.55 + Vector3(0, 0, -radius * 0.45)
		var t1 := g1 * 0.55 + Vector3(0, 0, -radius * 0.45)
		var table := Vector3(0, 0, -radius * 0.45)
		var tip := Vector3(0, 0, radius * 0.8)
		for v in [table, t0, t1, t0, g0, g1, t0, g1, t1, g0, tip, g1]:
			st.add_vertex(v)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("c4081c")
	mat.metallic = 0.5
	mat.roughness = 0.08
	mat.emission_enabled = true
	mat.emission = Color("ff1530")
	mat.emission_energy_multiplier = 2.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = mat
	root.add_child(mesh)
	var light := OmniLight3D.new()
	light.name = "light"
	light.light_color = Color("ff1830")
	light.light_energy = glow
	light.omni_range = 2.0
	light.position = Vector3(0, 0, -radius * 1.6)
	root.add_child(light)
	return root
