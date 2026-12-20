class_name GuitarBuilder
extends RefCounted

## Builds accurate-proportion procedural electric guitars (scale length in meters).


static func build_guitar(style: String, body_color: Color, neck_color: Color, fretboard_color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Guitar_%s" % style

	var scale_len := 0.6477 if style in ["strat", "superstrat"] else 0.62865 # 25.5" or 24.75"
	var body_mat := _mat(body_color, 0.22, 0.12)
	var neck_mat := _mat(neck_color, 0.45, 0.0)
	var fb_mat := _mat(fretboard_color, 0.55, 0.0)
	var chrome := _mat(Color(0.86, 0.88, 0.92), 0.18, 0.95)
	var black_hw := _mat(Color(0.08, 0.09, 0.11), 0.4, 0.25)
	var fret_wire := _mat(Color(0.82, 0.84, 0.86), 0.2, 0.9)

	# Body silhouette built around bridge at y=0.0, neck extending upward (+Y)
	var thickness := 0.044
	var body_group := Node3D.new()
	body_group.name = "Body"
	root.add_child(body_group)

	if style == "flyingv":
		_add_box(body_group, Vector3(0.11, 0.20, thickness), Vector3(0.0, 0.05, 0.0), body_mat)
		var left_wing := _add_box(body_group, Vector3(0.11, 0.38, thickness), Vector3(-0.11, -0.14, 0.0), body_mat)
		left_wing.rotation.z = deg_to_rad(-28.0)
		var right_wing := _add_box(body_group, Vector3(0.11, 0.38, thickness), Vector3(0.11, -0.14, 0.0), body_mat)
		right_wing.rotation.z = deg_to_rad(28.0)
	else:
		# Lower bout
		_add_cyl(body_group, 0.165, thickness, Vector3(0.0, -0.04, 0.0), body_mat)
		# Waist
		_add_box(body_group, Vector3(0.22, 0.14, thickness), Vector3(0.0, 0.09, 0.0), body_mat)
		# Upper bout
		_add_cyl(body_group, 0.132, thickness, Vector3(0.0, 0.18, 0.0), body_mat)
		# Cutaway horn(s)
		if style in ["strat", "superstrat"]:
			var upper_horn := _add_cyl(body_group, 0.042, thickness, Vector3(-0.095, 0.27, 0.0), body_mat)
			upper_horn.scale = Vector3(0.95, 1.0, 1.45)
			var lower_horn := _add_cyl(body_group, 0.036, thickness, Vector3(0.088, 0.245, 0.0), body_mat)
			lower_horn.scale = Vector3(0.9, 1.0, 1.25)
		else:
			# Single-cut (Les Paul / EC-1000)
			_add_cyl(body_group, 0.055, thickness, Vector3(-0.072, 0.245, 0.0), body_mat)
			_add_box(body_group, Vector3(0.09, 0.08, thickness), Vector3(0.068, 0.225, 0.0), body_mat)

	# Pickups (2 humbuckers for LP/V/Superstrat, 3 single coils for Strat)
	if style == "strat":
		for py in [0.055, 0.125, 0.195]:
			_add_box(body_group, Vector3(0.074, 0.018, 0.018), Vector3(0.0, py, thickness * 0.5 + 0.008), black_hw)
	else:
		for py in [0.055, 0.165]:
			_add_box(body_group, Vector3(0.072, 0.036, 0.02), Vector3(0.0, py, thickness * 0.5 + 0.009), chrome)
			_add_box(body_group, Vector3(0.066, 0.012, 0.004), Vector3(0.0, py - 0.008, thickness * 0.5 + 0.02), black_hw)
			_add_box(body_group, Vector3(0.066, 0.012, 0.004), Vector3(0.0, py + 0.008, thickness * 0.5 + 0.02), black_hw)

	# Control knobs
	for k in range(3 if style == "strat" else 4):
		var kx: float = 0.085 + float(k % 2) * 0.038
		var ky: float = -0.07 - floorf(float(k) / 2.0) * 0.042
		_add_cyl(body_group, 0.012, 0.018, Vector3(kx, ky, thickness * 0.5 + 0.009), black_hw)

	# Bridge & Stopbar at y=0.0
	_add_box(root, Vector3(0.082, 0.016, 0.016), Vector3(0.0, 0.0, thickness * 0.5 + 0.009), chrome)
	_add_box(root, Vector3(0.086, 0.012, 0.012), Vector3(0.0, -0.038, thickness * 0.5 + 0.006), chrome)

	# Neck (nut at y = scale_len)
	var neck_len := scale_len - 0.21
	var neck_center_y := 0.21 + neck_len * 0.5
	_add_box(root, Vector3(0.049, neck_len, 0.022), Vector3(0.0, neck_center_y, 0.011), neck_mat)

	# Fretboard (from y = 0.165 to y = scale_len)
	var fb_len := scale_len - 0.165
	_add_box(root, Vector3(0.050, fb_len, 0.006), Vector3(0.0, 0.165 + fb_len * 0.5, 0.0245), fb_mat)

	# Nut at y = scale_len
	_add_box(root, Vector3(0.044, 0.005, 0.008), Vector3(0.0, scale_len, 0.028), _mat(Color(0.95, 0.93, 0.86), 0.35, 0.0))

	# 22 accurately positioned frets: d = L * (1 - 2^(-n/12))
	for n in range(1, 23):
		var fret_y := scale_len * (2.0 ** (-float(n) / 12.0))
		_add_box(root, Vector3(0.049, 0.002, 0.0025), Vector3(0.0, fret_y, 0.0282), fret_wire)

	# Headstock (angled back slightly)
	var head := Node3D.new()
	head.position = Vector3(0.0, scale_len + 0.002, 0.020)
	head.rotation.x = deg_to_rad(-11.0)
	root.add_child(head)
	_add_box(head, Vector3(0.068, 0.165, 0.016), Vector3(0.0, 0.082, -0.008), body_mat)

	# 6 tuning pegs (3+3 for LP/V, 6-in-line for Strat/Superstrat)
	for i in range(6):
		var px := 0.0
		var py := 0.0
		if style in ["strat", "superstrat"]:
			px = -0.036
			py = 0.03 + i * 0.023
		else:
			px = -0.038 if i < 3 else 0.038
			py = 0.035 + (i % 3) * 0.038
		_add_cyl(head, 0.006, 0.020, Vector3(px * 0.6, py, 0.004), chrome)
		_add_box(head, Vector3(0.018, 0.010, 0.006), Vector3(px, py, -0.008), chrome)

	# 6 strings with realistic graduated thicknesses (E2 thickest -> E4 thinnest)
	var radii := [0.0014, 0.0012, 0.0010, 0.00085, 0.00072, 0.00062]
	var str_mat := _mat(Color(0.84, 0.87, 0.90), 0.16, 0.92)
	for i in range(6):
		var t := float(i) / 5.0
		var sx_bridge := lerpf(-0.026, 0.026, t)
		var sx_nut := lerpf(-0.018, 0.018, t)
		var s_len := scale_len
		var mesh_inst := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = radii[i]
		cyl.bottom_radius = radii[i]
		cyl.height = s_len
		cyl.radial_segments = 6
		mesh_inst.mesh = cyl
		mesh_inst.material_override = str_mat
		mesh_inst.position = Vector3((sx_bridge + sx_nut) * 0.5, s_len * 0.5, 0.032)
		mesh_inst.rotation.z = atan2(sx_bridge - sx_nut, s_len)
		root.add_child(mesh_inst)

	return root


static func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 18
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.x = deg_to_rad(90.0)
	parent.add_child(mi)
	return mi
