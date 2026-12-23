class_name USCEpsteinPlaza
extends RefCounted

## Builds the USC Viterbi School of Engineering Quad around Epstein Family Plaza,
## matching the real campus geography: Downey Way (N), McClintock Ave (W), Bloom Walk (S),
## Olin Hall of Engineering (OHE), Ronald Tutor Hall (RTH), Biegler Hall (BHE),
## Vivian Hall (VHE), HEDCO (HED), and the multi-tiered cantilevered Epstein Plaza Fountain.

const PLAZA_CENTER := Vector3(2.2, 0.0, 19.8)


static func _smat(col: Color, rough: float = 0.78, met: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = met
	return m


static func _deco(host: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	return mi


static func _static(host: Node3D, nm: String, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.position = pos
	sb.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	sb.add_child(cs)
	if mat != null:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.material_override = mat
		sb.add_child(mi)
	host.add_child(sb)


static func _cyl(host: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	host.add_child(mi)
	return mi


static func _spawn_glb(host: Node3D, path: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, sc: float = 1.0) -> void:
	if not ResourceLoader.exists(path):
		return
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = Vector3.ONE * sc
	host.add_child(inst)


static func _sign(host: Node3D, pos: Vector3, text: String, col: Color, rot_y_deg: float = 0.0, px_size: float = 0.0036) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	lbl.font_size = 56
	lbl.pixel_size = px_size
	lbl.modulate = col
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.04, 0.05, 0.08, 0.94)
	host.add_child(lbl)


static func build_plaza_and_halls(host: Node3D, water_mat: Material, glass_mat: Material) -> Array[MeshInstance3D]:
	var jets: Array[MeshInstance3D] = []

	# Reuse 1K CC0 Poly Haven PBR materials when available, tinted to USC campus palette
	var brick_plaza := PBRMaterials.get_material("brick", Color(1.02, 0.68, 0.56), 0.55, true, 0.92, 0.0, 0.55)
	var usc_brick := PBRMaterials.get_material("brick", Color(0.92, 0.52, 0.44), 0.48, true, 0.94, 0.0, 0.78)
	var concrete_walk := PBRMaterials.get_preset("concrete")
	var white_conc := PBRMaterials.get_material("concrete", Color(1.16, 1.15, 1.12), 0.42, true, 0.88, 0.0, 0.35)
	var dark_fountain := PBRMaterials.get_material("concrete", Color(0.48, 0.47, 0.45), 0.45, true, 0.76, 0.0, 0.45)
	var travertine := PBRMaterials.get_material("stucco", Color(1.08, 1.00, 0.88), 0.42, true, 0.82, 0.0, 0.35)
	var lawn_pbr := PBRMaterials.get_preset("grass")
	var asphalt_pbr := PBRMaterials.get_preset("asphalt")
	var steel_pbr := PBRMaterials.get_preset("steel")
	var cardinal := _smat(Color(0.70, 0.11, 0.14), 0.68)
	var patio_wood := _smat(Color(0.74, 0.42, 0.22), 0.58)
	var bronze := _smat(Color(0.42, 0.32, 0.20), 0.38, 0.72)

	# 1. McClintock Ave (West border road, x=-33.5..-28.5) & Bloom Walk (South promenade, z=29.0..33.0)
	_static(host, "McClintockAve", Vector3(5.2, 0.04, 62.0), Vector3(-31.0, 0.02, 16.0), asphalt_pbr)
	for cz in range(-12, 44, 4):
		_deco(host, Vector3(0.14, 0.02, 1.8), Vector3(-31.0, 0.045, float(cz)), _smat(Color(0.94, 0.82, 0.30)), Vector3.ZERO, false)
	for x_off in [-1.2, 0.0, 1.2]:
		_deco(host, Vector3(0.45, 0.02, 1.8), Vector3(-31.0 + x_off, 0.045, 1.4), _smat(Color(0.92, 0.92, 0.90)), Vector3.ZERO, false)
		_deco(host, Vector3(0.45, 0.02, 1.8), Vector3(-31.0 + x_off, 0.045, 11.4), _smat(Color(0.92, 0.92, 0.90)), Vector3.ZERO, false)
	_static(host, "McClintockWalk", Vector3(2.8, 0.11, 56.0), Vector3(-27.0, 0.055, 16.0), concrete_walk)

	# Street signs along Downey Way & McClintock Ave
	_deco(host, Vector3(0.08, 3.0, 0.08), Vector3(-27.5, 1.5, 10.8), steel_pbr)
	_deco(host, Vector3(1.5, 0.28, 0.06), Vector3(-26.8, 2.85, 10.8), _smat(Color(0.10, 0.36, 0.22)))
	_sign(host, Vector3(-26.8, 2.85, 10.74), "DOWNEY WAY", Color.WHITE, 180.0, 0.0020)
	_deco(host, Vector3(0.06, 0.28, 1.6), Vector3(-27.5, 2.55, 11.5), _smat(Color(0.10, 0.36, 0.22)))
	_sign(host, Vector3(-27.43, 2.55, 11.5), "McCLINTOCK AVE", Color.WHITE, 90.0, 0.0019)

	# 2. Epstein Family Engineering Plaza Paving + Bloom Walk Brick Promenade
	# Continuous brick plaza floor (top = 0.11, level with SouthSidewalk for seamless step-free walking)
	_static(host, "EpsteinBrickDeck", Vector3(26.5, 0.11, 18.8), Vector3(2.0, 0.055, 20.6), brick_plaza)
	_static(host, "BloomWalkDeck", Vector3(56.5, 0.11, 4.4), Vector3(0.5, 0.055, 31.2), brick_plaza)
	# Pale gray stone grid inlays dividing the red-brick plaza cleanly like the real courtyard
	for gx in [-7.5, -2.5, 7.0, 12.2]:
		_deco(host, Vector3(0.45, 0.015, 18.4), Vector3(gx, 0.112, 20.6), white_conc, Vector3.ZERO, false)
	for gz in [13.5, 25.5, 29.2, 33.2]:
		_deco(host, Vector3(26.2, 0.015, 0.45), Vector3(2.0, 0.112, gz), white_conc, Vector3.ZERO, false)

	# Lush Green Plazas / Lawns flanking West (Olin side) & South-East (Biegler/Vivian side)
	var lawn_specs := [
		{"pos": Vector3(-7.4, 0.115, 16.0), "sz": Vector2(6.4, 5.2)},
		{"pos": Vector3(-7.4, 0.115, 24.4), "sz": Vector2(6.4, 5.2)},
		{"pos": Vector3(11.4, 0.115, 15.2), "sz": Vector2(5.8, 4.4)},
		{"pos": Vector3(11.4, 0.115, 24.8), "sz": Vector2(5.8, 4.4)},
	]
	for lw in lawn_specs:
		var lp: Vector3 = lw["pos"]
		var ls: Vector2 = lw["sz"]
		_deco(host, Vector3(ls.x, 0.04, ls.y), lp, lawn_pbr, Vector3.ZERO, false)
		for edge_z in [-ls.y * 0.5, ls.y * 0.5]:
			_deco(host, Vector3(ls.x + 0.3, 0.08, 0.24), lp + Vector3(0, 0.03, edge_z), white_conc)
		for edge_x in [-ls.x * 0.5, ls.x * 0.5]:
			_deco(host, Vector3(0.24, 0.08, ls.y), lp + Vector3(edge_x, 0.03, 0), white_conc)
		if host.has_method("_build_3d_grass_patch"):
			host.call("_build_3d_grass_patch", lp + Vector3(0, 0.025, 0), Vector2(ls.x - 0.5, ls.y - 0.5), 1100)

	# Real Poly Haven CC0 trees & landscaping (shade trees + Mediterranean courtyard trees + shrubs)
	_spawn_glb(host, "res://assets/models/benchmark/ph_shade_tree.glb", Vector3(-7.0, 0.12, 15.2), Vector3(0, 22, 0), 0.78)
	_spawn_glb(host, "res://assets/models/benchmark/ph_shade_tree.glb", Vector3(-7.0, 0.12, 25.0), Vector3(0, 140, 0), 0.75)
	_spawn_glb(host, "res://assets/models/benchmark/ph_courtyard_tree.glb", Vector3(12.2, 0.12, 14.6), Vector3(0, -35, 0), 0.88)
	_spawn_glb(host, "res://assets/models/benchmark/ph_courtyard_tree.glb", Vector3(12.0, 0.12, 25.8), Vector3(0, 75, 0), 0.84)
	_spawn_glb(host, "res://assets/models/benchmark/ph_palm_tree.glb", Vector3(-25.6, 0.12, 27.5), Vector3(0, 15, 0), 0.95)
	_spawn_glb(host, "res://assets/models/benchmark/ph_palm_tree.glb", Vector3(16.2, 0.12, 29.8), Vector3(0, -50, 0), 0.92)
	for sp in [Vector3(-4.8, 0.12, 14.0), Vector3(-4.8, 0.12, 26.2), Vector3(9.4, 0.12, 13.6), Vector3(9.4, 0.12, 26.4)]:
		_spawn_glb(host, "res://assets/models/benchmark/ph_shrub.glb", sp, Vector3(0, sp.x * 18.0, 0), 0.85)

	# 3. Multi-Tiered Cantilevered Concrete Epstein Plaza Fountain (matching reference photo!)
	jets.append_array(_build_tiered_fountain(host, PLAZA_CENTER, white_conc, dark_fountain, water_mat))

	# 4. USC Cardinal Red Patio Umbrellas, Slatted Wood Lounge Chairs & Biegler Accessibility Ramp
	for u_pos in [
		Vector3(-2.6, 0.11, 14.6),
		Vector3(7.0, 0.11, 14.6),
		Vector3(-2.6, 0.11, 25.4),
		Vector3(7.2, 0.11, 25.4),
	]:
		_build_umbrella_table(host, u_pos, steel_pbr, white_conc, cardinal, patio_wood)

	# Warm slatted-wood lounge chairs along the fountain terrace (seen in reference photo)
	for lx in [-0.2, 1.3, 3.2, 4.7]:
		_build_lounge_chair(host, Vector3(lx, 0.11, 15.2), 0.0, patio_wood, steel_pbr)
		_build_lounge_chair(host, Vector3(lx, 0.11, 24.4), 180.0, patio_wood, steel_pbr)

	# Brick & stone seat walls + Poly Haven street lamps / benches
	for sx in [-4.0, 8.4]:
		_static(host, "PlazaWall_" + str(int(sx)), Vector3(0.55, 0.48, 3.8), Vector3(sx, 0.35, 19.8), usc_brick)
		_deco(host, Vector3(0.65, 0.08, 3.95), Vector3(sx, 0.62, 19.8), white_conc)
	for lp in [Vector3(-3.2, 0.11, 12.2), Vector3(7.8, 0.11, 12.2), Vector3(-3.2, 0.11, 28.6), Vector3(7.8, 0.11, 28.6)]:
		_spawn_glb(host, "res://assets/models/benchmark/ph_street_lamp.glb", lp, Vector3.ZERO, 0.92)
	_spawn_glb(host, "res://assets/models/benchmark/ph_street_bench.glb", Vector3(2.2, 0.11, 28.4), Vector3(0, 180, 0), 0.95)
	_spawn_glb(host, "res://assets/models/benchmark/ph_street_bench.glb", Vector3(-11.0, 0.11, 29.8), Vector3(0, 0, 0), 0.95)

	# Accessibility concrete ramp + handrails on the Biegler Hall NE terrace (seen top-left of fountain photo)
	_deco(host, Vector3(5.6, 0.18, 1.5), Vector3(11.4, 0.28, 11.9), white_conc, Vector3(0, 0, -4.5))
	_deco(host, Vector3(5.6, 0.05, 0.05), Vector3(11.4, 1.12, 11.2), steel_pbr, Vector3(0, 0, -4.5))
	_deco(host, Vector3(5.6, 0.05, 0.05), Vector3(11.4, 1.12, 12.6), steel_pbr, Vector3(0, 0, -4.5))

	# Plaza Plaque Monument near Downey Way North Entry + Neil Armstrong / Aerospace Tribute Statue
	_static(host, "EpsteinMonument", Vector3(3.4, 0.95, 0.55), Vector3(2.2, 0.58, 11.9), usc_brick)
	_deco(host, Vector3(3.55, 0.12, 0.72), Vector3(2.2, 1.10, 11.9), white_conc)
	_sign(host, Vector3(2.2, 0.76, 11.58), "EPSTEIN FAMILY PLAZA", Color(0.98, 0.86, 0.44), 180.0, 0.0026)

	var stat_pos := Vector3(16.2, 0.0, 11.2)
	_static(host, "PioneerPlinth", Vector3(1.15, 1.15, 1.15), stat_pos + Vector3(0, 0.62, 0), white_conc)
	_deco(host, Vector3(1.28, 0.14, 1.28), stat_pos + Vector3(0, 1.22, 0), bronze)
	_deco(host, Vector3(0.42, 1.22, 0.28), stat_pos + Vector3(0, 1.90, 0), bronze)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.16
	head.mesh = hm
	head.material_override = bronze
	head.position = stat_pos + Vector3(0, 2.70, 0)
	host.add_child(head)

	# 5. Architectural Landmark Facades Framing Epstein Family Plaza
	_build_olin_hall_facade(host, Vector3(-18.0, 0.0, 19.5), white_conc, usc_brick, glass_mat, steel_pbr)
	_build_biegler_hall_facade(host, Vector3(21.5, 0.0, 12.6), white_conc, usc_brick, glass_mat)
	_build_tutor_hall_upper_facade(host, Vector3(-18.5, 0.0, 35.5), usc_brick, travertine, glass_mat, steel_pbr)
	_build_hedco_building(host, Vector3(2.2, 0.0, 38.2), usc_brick, travertine, glass_mat)
	_build_vivian_hall_upper_facade(host, Vector3(21.5, 0.0, 24.5), travertine, usc_brick, glass_mat)

	return jets


static func _build_tiered_fountain(host: Node3D, center: Vector3, light_conc: Material, dark_conc: Material, water_mat: Material) -> Array[MeshInstance3D]:
	var jets: Array[MeshInstance3D] = []
	var pool_w := 8.4
	var pool_d := 6.4

	# Wide lower reflecting pool rim (low pale-concrete coping walls + safe collision)
	_static(host, "FountainPoolRimN", Vector3(pool_w + 0.6, 0.42, 0.44), center + Vector3(0, 0.30, -pool_d * 0.5), light_conc)
	_static(host, "FountainPoolRimS", Vector3(pool_w + 0.6, 0.42, 0.44), center + Vector3(0, 0.30, pool_d * 0.5), light_conc)
	_static(host, "FountainPoolRimW", Vector3(0.44, 0.42, pool_d), center + Vector3(-pool_w * 0.5, 0.30, 0), light_conc)
	_static(host, "FountainPoolRimE", Vector3(0.44, 0.42, pool_d), center + Vector3(pool_w * 0.5, 0.30, 0), light_conc)
	_static(host, "FountainPoolCoreCol", Vector3(pool_w - 0.3, 0.45, pool_d - 0.3), center + Vector3(0, 0.32, 0), null)
	_deco(host, Vector3(pool_w - 0.3, 0.08, pool_d - 0.3), center + Vector3(0, 0.24, 0), _smat(Color(0.08, 0.16, 0.22), 0.6), Vector3.ZERO, false)

	# Main pool water plane filling the lower reflecting basin cleanly
	_deco(host, Vector3(pool_w - 0.25, 0.06, pool_d - 0.25), center + Vector3(0, 0.46, 0), water_mat, Vector3.ZERO, false)

	# Staggered Cantilevered Concrete Fountain Decks (Photo 2 silhouette!)
	# West high cantilevered slab
	_deco(host, Vector3(1.6, 0.58, 2.2), center + Vector3(-1.85, 0.48, -0.45), dark_conc)  # support plinth
	_deco(host, Vector3(2.8, 0.24, 3.0), center + Vector3(-1.75, 0.88, -0.40), dark_conc)  # wide cantilevered lip
	_deco(host, Vector3(2.3, 0.06, 2.5), center + Vector3(-1.75, 0.99, -0.40), water_mat, Vector3.ZERO, false)

	# East raised cantilevered slab
	_deco(host, Vector3(1.5, 0.50, 2.0), center + Vector3(1.95, 0.44, 0.55), dark_conc)
	_deco(host, Vector3(2.7, 0.24, 2.8), center + Vector3(1.85, 0.78, 0.50), dark_conc)
	_deco(host, Vector3(2.2, 0.06, 2.3), center + Vector3(1.85, 0.89, 0.50), water_mat, Vector3.ZERO, false)

	# Mid-stepped waterfall spillover trays bridging West and East decks
	_deco(host, Vector3(3.2, 0.20, 2.1), center + Vector3(-0.20, 0.62, 0.45), dark_conc)
	_deco(host, Vector3(2.8, 0.05, 1.7), center + Vector3(-0.20, 0.71, 0.45), water_mat, Vector3.ZERO, false)
	_deco(host, Vector3(3.4, 0.18, 2.2), center + Vector3(0.45, 0.46, -0.95), dark_conc)
	_deco(host, Vector3(3.0, 0.05, 1.8), center + Vector3(0.45, 0.54, -0.95), water_mat, Vector3.ZERO, false)

	# Foamy white aerated water jet plumes (2 rows on the cantilevered basins) & waterfall curtains
	var foam_mat := _smat(Color(0.90, 0.96, 1.0, 0.85), 0.12)
	foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_mat.emission_enabled = true
	foam_mat.emission = Color(0.75, 0.88, 0.98)
	foam_mat.emission_energy_multiplier = 0.28

	var jet_offsets := [
		Vector3(-2.35, 1.38, -0.90), Vector3(-1.75, 1.44, -0.90), Vector3(-1.15, 1.38, -0.90),
		Vector3(-2.35, 1.36, 0.10),  Vector3(-1.75, 1.42, 0.10),  Vector3(-1.15, 1.36, 0.10),
		Vector3(1.30, 1.28, 0.05),   Vector3(1.85, 1.34, 0.05),   Vector3(2.40, 1.28, 0.05),
		Vector3(1.30, 1.26, 0.95),   Vector3(1.85, 1.32, 0.95),   Vector3(2.40, 1.26, 0.95),
	]
	for jo in jet_offsets:
		var jet := _cyl(host, 0.032, 0.105, 0.72, center + jo, foam_mat, 10)
		jets.append(jet)

	# Cascading waterfall sheets pouring off cantilevered slab lips
	_deco(host, Vector3(0.04, 0.42, 2.5), center + Vector3(-0.36, 0.68, -0.40), foam_mat, Vector3.ZERO, false)
	_deco(host, Vector3(2.4, 0.42, 0.04), center + Vector3(-1.75, 0.66, 1.08), foam_mat, Vector3.ZERO, false)
	_deco(host, Vector3(2.2, 0.36, 0.04), center + Vector3(1.85, 0.58, 1.88), foam_mat, Vector3.ZERO, false)
	_deco(host, Vector3(0.04, 0.32, 1.8), center + Vector3(1.38, 0.48, 0.45), foam_mat, Vector3.ZERO, false)

	return jets


static func _build_umbrella_table(host: Node3D, base_pos: Vector3, pole_mat: Material, table_mat: Material, canopy_mat: Material, wood_mat: Material) -> void:
	_cyl(host, 0.035, 0.035, 2.45, base_pos + Vector3(0, 1.22, 0), pole_mat, 8)
	_cyl(host, 0.68, 0.68, 0.07, base_pos + Vector3(0, 0.76, 0), table_mat, 14)
	_cyl(host, 0.10, 1.48, 0.48, base_pos + Vector3(0, 2.38, 0), canopy_mat, 8)
	for ang_deg in [35.0, 145.0, 235.0, 325.0]:
		var rad := deg_to_rad(ang_deg)
		var c_pos := base_pos + Vector3(cos(rad) * 0.92, 0.24, sin(rad) * 0.92)
		_deco(host, Vector3(0.46, 0.06, 0.44), c_pos + Vector3(0, 0.20, 0), wood_mat, Vector3(0, -ang_deg, 0))
		_deco(host, Vector3(0.46, 0.44, 0.06), c_pos + Vector3(cos(rad) * 0.20, 0.44, sin(rad) * 0.20), wood_mat, Vector3(0, -ang_deg, 0))
	_static(host, "UmbrellaCol_" + str(int(base_pos.x * 10 + base_pos.z)), Vector3(1.3, 1.1, 1.3), base_pos + Vector3(0, 0.55, 0), null)


static func _build_lounge_chair(host: Node3D, pos: Vector3, yaw_deg: float, wood_mat: Material, steel_mat: Material) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees = Vector3(0, yaw_deg, 0)
	host.add_child(root)
	var add_p := func(sz: Vector3, off: Vector3, mat: Material, rx: float = 0.0) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.position = off
		mi.rotation_degrees = Vector3(rx, 0, 0)
		mi.material_override = mat
		root.add_child(mi)
	add_p.call(Vector3(0.64, 0.06, 0.56), Vector3(0, 0.36, 0), wood_mat, -6.0)
	add_p.call(Vector3(0.64, 0.58, 0.06), Vector3(0, 0.66, -0.24), wood_mat, -16.0)
	for sx in [-0.29, 0.29]:
		for sz in [-0.23, 0.23]:
			add_p.call(Vector3(0.045, 0.34, 0.045), Vector3(sx, 0.17, sz), steel_mat, 0.0)
		add_p.call(Vector3(0.065, 0.055, 0.54), Vector3(sx, 0.55, 0), wood_mat, 0.0)


static func _build_olin_hall_facade(host: Node3D, lab_center: Vector3, white_conc: Material, brick_mat: Material, glass_mat: Material, steel_mat: Material) -> void:
	# Iconic William Pereira 4-story Olin Hall of Engineering facade (vertical concrete grid over colonnade + red brick flanking bays)
	# Positioned around & above the East-facing Thermal & Cryo Lab shell without obstructing the ground-floor entrance at x = -11.95
	var f_pos := lab_center + Vector3(-0.2, 0.0, 0.0)
	# Red brick North & South flanking end-towers (seen on left/right sides of Olin in reference photos)
	_static(host, "OHE_BrickTowerN", Vector3(11.8, 12.8, 2.2), f_pos + Vector3(0, 6.4, -7.8), brick_mat)
	_static(host, "OHE_BrickTowerS", Vector3(11.8, 12.8, 2.2), f_pos + Vector3(0, 6.4, 7.8), brick_mat)

	# Upper 3 stories (y = 3.8 .. 12.6) spanning over the ground-floor lab + open East colonnade
	_deco(host, Vector3(12.0, 8.6, 13.6), f_pos + Vector3(0, 8.2, 0), _smat(Color(0.18, 0.22, 0.26), 0.35))
	# Famous Olin Hall horizontal concrete floor slabs + parapet cornice facing Epstein Plaza (+X)
	for sy in [3.85, 6.75, 9.65, 12.55]:
		_deco(host, Vector3(12.6, 0.36, 14.0), f_pos + Vector3(0.25, sy, 0), white_conc)
	# Signature rhythmic vertical white concrete louvers along East plaza elevation
	for iz in range(-6, 7):
		var z_off := float(iz) * 1.08
		_deco(host, Vector3(0.45, 8.75, 0.16), f_pos + Vector3(6.35, 8.2, z_off), white_conc)
	# Tall ground-floor colonnade pilotis supporting the overhanging upper wing (frames the open lab porch!)
	for pz in [-6.2, -3.6, 3.6, 6.2]:
		_cyl(host, 0.22, 0.24, 3.7, f_pos + Vector3(6.25, 1.95, pz), white_conc, 12)
	_deco(host, Vector3(1.1, 0.28, 14.0), f_pos + Vector3(6.25, 3.75, 0), white_conc)
	# Recessed upper glass bays
	_deco(host, Vector3(0.10, 8.2, 13.2), f_pos + Vector3(6.05, 8.2, 0), glass_mat, Vector3.ZERO, false)
	_deco(host, Vector3(2.8, 0.72, 2.2), f_pos + Vector3(-1.0, 13.05, 0), steel_mat) # rooftop mechanical penthouse
	_sign(host, f_pos + Vector3(6.62, 4.35, 0), "OLIN HALL OF ENGINEERING (OHE)", Color(0.98, 0.88, 0.50), 90.0, 0.0044)


static func _build_biegler_hall_facade(host: Node3D, pos: Vector3, white_conc: Material, brick_mat: Material, glass_mat: Material) -> void:
	# Biegler Hall (BHE) — 4-story white modernist colonnade with vertical concrete window fins directly behind the fountain!
	_static(host, "BHE_Core", Vector3(11.0, 12.2, 5.4), pos + Vector3(0, 6.1, 0), white_conc)
	_deco(host, Vector3(11.4, 12.2, 0.8), pos + Vector3(5.6, 6.1, 0), brick_mat)
	for sy in [3.6, 6.4, 9.2, 12.1]:
		_deco(host, Vector3(11.6, 0.34, 6.0), pos + Vector3(0, sy, 0), white_conc)
	# Dark recessed window glazing behind rhythmic vertical concrete fins facing West/South-West
	_deco(host, Vector3(0.12, 8.4, 5.2), pos + Vector3(-5.55, 7.9, 0), glass_mat, Vector3.ZERO, false)
	_deco(host, Vector3(10.4, 8.4, 0.12), pos + Vector3(0, 7.9, 2.75), glass_mat, Vector3.ZERO, false)
	for fz in range(-2, 3):
		_deco(host, Vector3(0.38, 8.6, 0.16), pos + Vector3(-5.70, 7.9, float(fz) * 0.96), white_conc)
	for fx in range(-5, 6):
		_deco(host, Vector3(0.16, 8.6, 0.38), pos + Vector3(float(fx) * 0.96, 7.9, 2.90), white_conc)
	# Open ground-floor covered walkway piers along South-West plaza edge
	for gx in [-4.8, -1.6, 1.6, 4.8]:
		_deco(host, Vector3(0.42, 3.5, 0.42), pos + Vector3(gx, 1.80, 2.95), white_conc)
	_sign(host, pos + Vector3(-5.95, 3.95, 0), "BIEGLER HALL (BHE)", Color(0.98, 0.88, 0.50), -90.0, 0.0040)
	_sign(host, pos + Vector3(0, 3.95, 3.18), "BIEGLER HALL (BHE)", Color(0.98, 0.88, 0.50), 0.0, 0.0040)


static func _build_tutor_hall_upper_facade(host: Node3D, lab_center: Vector3, brick_mat: Material, travertine: Material, glass_mat: Material, steel_mat: Material) -> void:
	# Ronald Tutor Hall (RTH) — Iconic terraced brick, limestone & glass curtain-wall upper floors above Materials Lab
	var p := lab_center + Vector3(0.0, 0.0, 0.4)
	_deco(host, Vector3(13.2, 8.2, 11.4), p + Vector3(0, 8.2, 0), brick_mat)
	for sy in [4.25, 8.10, 12.20]:
		_deco(host, Vector3(13.8, 0.34, 12.0), p + Vector3(0, sy, 0), travertine)
	for sx in [-5.8, -2.0, 2.0, 5.8]:
		_deco(host, Vector3(0.85, 8.2, 0.45), p + Vector3(sx, 8.2, -5.85), brick_mat)
	_deco(host, Vector3(9.4, 6.8, 0.14), p + Vector3(0, 8.2, -5.75), glass_mat, Vector3.ZERO, false)
	for mx in [-3.0, 0.0, 3.0]:
		_deco(host, Vector3(0.10, 6.8, 0.22), p + Vector3(mx, 8.2, -5.72), steel_mat)
	_sign(host, p + Vector3(0, 4.65, -6.12), "RONALD TUTOR HALL (RTH)", Color(0.98, 0.88, 0.50), 180.0, 0.0042)


static func _build_hedco_building(host: Node3D, pos: Vector3, brick_mat: Material, travertine: Material, glass_mat: Material) -> void:
	# HEDCO Chemical Engineering (HED) & Neely Petroleum framing south side of Bloom Walk
	_static(host, "HEDCO_Hall", Vector3(18.0, 11.2, 9.6), pos + Vector3(0, 5.6, 0), brick_mat)
	for sy in [3.6, 7.2, 11.1]:
		_deco(host, Vector3(18.5, 0.34, 10.1), pos + Vector3(0, sy, 0), travertine)
	_deco(host, Vector3(14.0, 5.6, 0.14), pos + Vector3(0, 6.8, -4.85), glass_mat, Vector3.ZERO, false)
	for px in [-7.8, -3.9, 0.0, 3.9, 7.8]:
		_deco(host, Vector3(0.55, 10.8, 0.45), pos + Vector3(px, 5.5, -4.90), travertine)
	_sign(host, pos + Vector3(0, 4.05, -5.22), "HEDCO CHEMICAL & NEELY PETROLEUM", Color(0.98, 0.88, 0.50), 180.0, 0.0038)


static func _build_vivian_hall_upper_facade(host: Node3D, studio_origin: Vector3, travertine: Material, brick_mat: Material, glass_mat: Material) -> void:
	# Vivian Hall of Engineering (VHE) upper levels rising over the Teaching Studio (M2)
	var p := studio_origin + Vector3(0, 0, 0.2)
	_deco(host, Vector3(11.6, 8.2, 9.4), p + Vector3(0, 8.1, 0), travertine)
	_deco(host, Vector3(12.0, 0.36, 9.8), p + Vector3(0, 12.2, 0), brick_mat)
	for sx in [-4.8, 0.0, 4.8]:
		_deco(host, Vector3(0.75, 8.4, 0.42), p + Vector3(sx, 8.1, -4.75), brick_mat)
	_deco(host, Vector3(8.6, 6.2, 0.12), p + Vector3(0, 8.1, -4.68), glass_mat, Vector3.ZERO, false)
	_sign(host, p + Vector3(0, 4.35, -5.05), "VIVIAN HALL OF ENGINEERING (VHE)", Color(0.98, 0.88, 0.50), 180.0, 0.0038)
