class_name USCEpsteinPlaza
extends RefCounted

## Builds the compact, clearly signed USC Viterbi School of Engineering Quad around Epstein Family Plaza:
## Downey Way (N), McClintock Ave (W), Bloom Walk (S), Olin Hall (M3-M5), Ronald Tutor Hall (M8/M10),
## Vivian Hall Teaching Studio (M2), Biegler Hall, HEDCO, Viterbi Acoustic Stage (M6), and Aerospace (M7/M9).

const PLAZA_CENTER := Vector3(1.5, 0.0, 18.2)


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
	var dark_frame := _smat(Color(0.18, 0.20, 0.24), 0.42, 0.70)
	var bronze := _smat(Color(0.42, 0.32, 0.20), 0.38, 0.72)

	# 1. McClintock Ave (West border x=-24.5, cleanly framing Olin & RTH without unused outer fields)
	_static(host, "McClintockAve", Vector3(4.8, 0.04, 56.0), Vector3(-24.5, 0.02, 13.0), asphalt_pbr)
	for cz in range(-12, 38, 4):
		_deco(host, Vector3(0.14, 0.02, 1.8), Vector3(-24.5, 0.045, float(cz)), _smat(Color(0.94, 0.82, 0.30)), Vector3.ZERO, false)
	for x_off in [-1.1, 0.0, 1.1]:
		_deco(host, Vector3(0.42, 0.02, 1.8), Vector3(-24.5 + x_off, 0.045, 1.4), _smat(Color(0.92, 0.92, 0.90)), Vector3.ZERO, false)
		_deco(host, Vector3(0.42, 0.02, 1.8), Vector3(-24.5 + x_off, 0.045, 11.2), _smat(Color(0.92, 0.92, 0.90)), Vector3.ZERO, false)
	_static(host, "McClintockWalk", Vector3(2.4, 0.11, 52.0), Vector3(-21.2, 0.055, 13.0), concrete_walk)

	# Street intersection sign at Downey Way x McClintock Ave
	_deco(host, Vector3(0.08, 3.0, 0.08), Vector3(-21.2, 1.5, 10.6), dark_frame)
	_deco(host, Vector3(1.5, 0.28, 0.06), Vector3(-20.4, 2.85, 10.6), _smat(Color(0.10, 0.36, 0.22)))
	_sign(host, Vector3(-20.4, 2.85, 10.54), "DOWNEY WAY", Color.WHITE, 180.0, 0.0020)
	_deco(host, Vector3(0.06, 0.28, 1.6), Vector3(-21.2, 2.55, 11.3), _smat(Color(0.10, 0.36, 0.22)))
	_sign(host, Vector3(-21.13, 2.55, 11.3), "McCLINTOCK AVE", Color.WHITE, 90.0, 0.0019)

	# 2. Continuous Paved Epstein Family Plaza + Bloom Walk + East Courtyard (zero isolated pads!)
	# Bridges seamlessly from Olin Hall (-9.25) across fountain (1.5) to Vivian (10.5) & Biegler (23.6+)
	_static(host, "EpsteinBrickDeck", Vector3(33.5, 0.11, 17.5), Vector3(8.0, 0.055, 19.8), brick_plaza)
	_static(host, "BloomWalkDeck", Vector3(44.5, 0.11, 4.4), Vector3(1.5, 0.055, 27.6), brick_plaza)
	_static(host, "EastAerospaceWalk", Vector3(6.2, 0.11, 8.2), Vector3(23.5, 0.055, 12.2), concrete_walk)

	# Clean pale-concrete stone bands guiding players straight across the plaza
	for gx in [-6.0, -2.5, 5.5, 9.8, 16.0]:
		_deco(host, Vector3(0.42, 0.015, 17.2), Vector3(gx, 0.112, 19.8), white_conc, Vector3.ZERO, false)
	for gz in [13.2, 23.6, 25.5, 29.7]:
		_deco(host, Vector3(31.2, 0.015, 0.42), Vector3(7.0, 0.112, gz), white_conc, Vector3.ZERO, false)

	# Compact manicured lawn pockets framing Olin Hall & East Plaza (leaving 4.0m+ unobstructed walkways!)
	var lawn_specs := [
		{"pos": Vector3(-5.8, 0.115, 14.8), "sz": Vector2(4.0, 3.6)},
		{"pos": Vector3(-5.8, 0.115, 21.8), "sz": Vector2(4.0, 3.6)},
		{"pos": Vector3(8.0, 0.115, 14.8), "sz": Vector2(3.6, 3.4)},
		{"pos": Vector3(8.0, 0.115, 21.8), "sz": Vector2(3.6, 3.4)},
	]
	for lw in lawn_specs:
		var lp: Vector3 = lw["pos"]
		var ls: Vector2 = lw["sz"]
		_deco(host, Vector3(ls.x, 0.04, ls.y), lp, lawn_pbr, Vector3.ZERO, false)
		for edge_z in [-ls.y * 0.5, ls.y * 0.5]:
			_deco(host, Vector3(ls.x + 0.28, 0.08, 0.22), lp + Vector3(0, 0.03, edge_z), white_conc)
		for edge_x in [-ls.x * 0.5, ls.x * 0.5]:
			_deco(host, Vector3(0.22, 0.08, ls.y), lp + Vector3(edge_x, 0.03, 0), white_conc)
		if host.has_method("_build_3d_grass_patch"):
			host.call("_build_3d_grass_patch", lp + Vector3(0, 0.025, 0), Vector2(ls.x - 0.5, ls.y - 0.5), 750)

	# Shade & Courtyard Trees cleanly over lawns (never blocking walkways or roofs)
	_spawn_glb(host, "res://assets/models/benchmark/ph_shade_tree.glb", Vector3(-6.2, 0.12, 14.8), Vector3(0, 22, 0), 0.72)
	_spawn_glb(host, "res://assets/models/benchmark/ph_shade_tree.glb", Vector3(-6.2, 0.12, 22.0), Vector3(0, 140, 0), 0.70)
	_spawn_glb(host, "res://assets/models/benchmark/ph_courtyard_tree.glb", Vector3(8.2, 0.12, 14.8), Vector3(0, -35, 0), 0.78)
	_spawn_glb(host, "res://assets/models/benchmark/ph_courtyard_tree.glb", Vector3(8.2, 0.12, 22.0), Vector3(0, 75, 0), 0.76)
	_spawn_glb(host, "res://assets/models/benchmark/ph_palm_tree.glb", Vector3(-20.4, 0.12, 24.8), Vector3(0, 15, 0), 0.92)
	_spawn_glb(host, "res://assets/models/benchmark/ph_palm_tree.glb", Vector3(23.5, 0.12, 24.6), Vector3(0, -50, 0), 0.90)
	for sp in [Vector3(-4.2, 0.12, 13.5), Vector3(-4.2, 0.12, 23.1), Vector3(6.6, 0.12, 13.5), Vector3(6.6, 0.12, 23.1)]:
		_spawn_glb(host, "res://assets/models/benchmark/ph_shrub.glb", sp, Vector3(0, sp.x * 18.0, 0), 0.78)

	# 3. Epstein Plaza Cantilevered Concrete Fountain
	jets.append_array(_build_tiered_fountain(host, PLAZA_CENTER, white_conc, dark_fountain, water_mat))

	# 4. Grounded Patio Umbrellas + Legged Chairs + Lounge Chairs (clear of all main paths!)
	for u_pos in [
		Vector3(-2.6, 0.11, 13.8),
		Vector3(5.6, 0.11, 13.8),
		Vector3(-2.6, 0.11, 22.8),
		Vector3(5.6, 0.11, 22.8),
	]:
		_build_umbrella_table(host, u_pos, dark_frame, white_conc, cardinal, patio_wood)

	# Warm slatted-wood lounge chairs with full grounded steel frames facing the fountain
	for lx in [0.0, 1.5, 3.0]:
		_build_lounge_chair(host, Vector3(lx, 0.11, 14.3), 0.0, patio_wood, dark_frame)
		_build_lounge_chair(host, Vector3(lx, 0.11, 22.2), 180.0, patio_wood, dark_frame)

	# Brick seat walls & courtyard lamps/benches
	for sx in [-3.4, 6.4]:
		_static(host, "PlazaWall_" + str(int(sx)), Vector3(0.48, 0.48, 3.2), Vector3(sx, 0.35, 18.2), usc_brick)
		_deco(host, Vector3(0.58, 0.08, 3.35), Vector3(sx, 0.62, 18.2), white_conc)
	for lp in [Vector3(-2.0, 0.11, 11.4), Vector3(5.2, 0.11, 11.4), Vector3(-2.0, 0.11, 25.0), Vector3(5.2, 0.11, 25.0), Vector3(10.2, 0.11, 14.8)]:
		_spawn_glb(host, "res://assets/models/benchmark/ph_street_lamp.glb", lp, Vector3.ZERO, 0.90)
	_spawn_glb(host, "res://assets/models/benchmark/ph_street_bench.glb", Vector3(1.5, 0.11, 25.2), Vector3(0, 180, 0), 0.92)
	_spawn_glb(host, "res://assets/models/benchmark/ph_street_bench.glb", Vector3(-9.0, 0.11, 26.0), Vector3(0, 0, 0), 0.92)

	# Clear Mission Wayfinding Directory Kiosk at Downey Way x Epstein Plaza Entry!
	_static(host, "CampusDirBase", Vector3(2.8, 0.95, 0.48), Vector3(1.5, 0.58, 11.2), usc_brick)
	_deco(host, Vector3(2.96, 0.10, 0.62), Vector3(1.5, 1.10, 11.2), white_conc)
	_sign(host, Vector3(1.5, 0.80, 10.92), "EPSTEIN FAMILY PLAZA", Color(0.98, 0.86, 0.44), 180.0, 0.0024)

	_static(host, "MissionDirPost", Vector3(0.14, 1.85, 0.14), Vector3(7.2, 1.04, 11.4), dark_frame)
	_deco(host, Vector3(1.85, 0.85, 0.10), Vector3(7.2, 1.62, 11.4), _smat(Color(0.08, 0.12, 0.18), 0.45), Vector3(0, 16, 0))
	_deco(host, Vector3(1.93, 0.91, 0.06), Vector3(7.2, 1.62, 11.4), _smat(Color(0.92, 0.74, 0.30), 0.4), Vector3(0, 16, 0))
	_sign(host, Vector3(7.2, 1.62, 11.33),
		"CAMPUS LAB DIRECTORY\n<-- M3-M5 OLIN  |  M8/M10 TUTOR -->\nSTRAIGHT: M2 STUDIO  ·  M6 STAGE\nEAST GATE --> M7/M9 AEROSPACE",
		Color(0.96, 0.97, 1.0), 196.0, 0.0011)

	# Pioneer Statue beside East Aerospace Walkway
	var stat_pos := Vector3(19.8, 0.0, 11.6)
	_static(host, "PioneerPlinth", Vector3(1.10, 1.10, 1.10), stat_pos + Vector3(0, 0.60, 0), white_conc)
	_deco(host, Vector3(1.22, 0.14, 1.22), stat_pos + Vector3(0, 1.18, 0), bronze)
	_deco(host, Vector3(0.40, 1.20, 0.26), stat_pos + Vector3(0, 1.85, 0), bronze)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.16
	head.mesh = hm
	head.material_override = bronze
	head.position = stat_pos + Vector3(0, 2.62, 0)
	host.add_child(head)

	# 5. Architectural Landmark Facades Framing the Compact Quad
	_build_olin_hall_facade(host, Vector3(-15.0, 0.0, 18.2), white_conc, usc_brick, glass_mat, steel_pbr)
	_build_biegler_hall_facade(host, Vector3(28.0, 0.0, 17.5), white_conc, usc_brick, glass_mat)
	_build_tutor_hall_upper_facade(host, Vector3(-14.5, 0.0, 34.0), usc_brick, travertine, glass_mat, steel_pbr)
	_build_hedco_building(host, Vector3(1.5, 0.0, 34.8), usc_brick, travertine, glass_mat)
	_build_vivian_hall_upper_facade(host, Vector3(16.0, 0.0, 20.8), travertine, usc_brick, glass_mat)

	return jets


static func _build_tiered_fountain(host: Node3D, center: Vector3, light_conc: Material, dark_conc: Material, water_mat: Material) -> Array[MeshInstance3D]:
	var jets: Array[MeshInstance3D] = []
	var pool_w := 7.6
	var pool_d := 5.6

	# Lower reflecting pool coping rim + subtle submerged shelf for realistic edge-to-center water depth
	_static(host, "FountainPoolRimN", Vector3(pool_w + 0.56, 0.42, 0.40), center + Vector3(0, 0.30, -pool_d * 0.5), light_conc)
	_static(host, "FountainPoolRimS", Vector3(pool_w + 0.56, 0.42, 0.40), center + Vector3(0, 0.30, pool_d * 0.5), light_conc)
	_static(host, "FountainPoolRimW", Vector3(0.40, 0.42, pool_d), center + Vector3(-pool_w * 0.5, 0.30, 0), light_conc)
	_static(host, "FountainPoolRimE", Vector3(0.40, 0.42, pool_d), center + Vector3(pool_w * 0.5, 0.30, 0), light_conc)
	_static(host, "FountainPoolCoreCol", Vector3(pool_w - 0.3, 0.45, pool_d - 0.3), center + Vector3(0, 0.32, 0), null)

	# Deeper slate pool center + shallower concrete perimeter shelf underneath transparent water
	_deco(host, Vector3(pool_w - 0.3, 0.06, pool_d - 0.3), center + Vector3(0, 0.22, 0), _smat(Color(0.05, 0.14, 0.19), 0.72), Vector3.ZERO, false)
	_deco(host, Vector3(pool_w - 0.5, 0.10, 0.45), center + Vector3(0, 0.28, -pool_d * 0.5 + 0.38), light_conc, Vector3.ZERO, false)
	_deco(host, Vector3(pool_w - 0.5, 0.10, 0.45), center + Vector3(0, 0.28, pool_d * 0.5 - 0.38), light_conc, Vector3.ZERO, false)

	# Main pool water plane (uses natural edge-to-center gradient & gentle cross-ripples)
	_deco(host, Vector3(pool_w - 0.25, 0.04, pool_d - 0.25), center + Vector3(0, 0.45, 0), water_mat, Vector3.ZERO, false)

	# Staggered Cantilevered Concrete Fountain Decks
	_deco(host, Vector3(1.5, 0.56, 2.0), center + Vector3(-1.65, 0.48, -0.35), dark_conc)
	_deco(host, Vector3(2.6, 0.22, 2.8), center + Vector3(-1.55, 0.86, -0.30), dark_conc)
	_deco(host, Vector3(2.15, 0.04, 2.35), center + Vector3(-1.55, 0.96, -0.30), water_mat, Vector3.ZERO, false)

	_deco(host, Vector3(1.4, 0.48, 1.9), center + Vector3(1.75, 0.44, 0.45), dark_conc)
	_deco(host, Vector3(2.5, 0.22, 2.6), center + Vector3(1.65, 0.76, 0.40), dark_conc)
	_deco(host, Vector3(2.05, 0.04, 2.15), center + Vector3(1.65, 0.86, 0.40), water_mat, Vector3.ZERO, false)

	_deco(host, Vector3(2.9, 0.18, 1.9), center + Vector3(-0.15, 0.60, 0.38), dark_conc)
	_deco(host, Vector3(2.5, 0.04, 1.5), center + Vector3(-0.15, 0.69, 0.38), water_mat, Vector3.ZERO, false)
	_deco(host, Vector3(3.0, 0.16, 2.0), center + Vector3(0.40, 0.45, -0.82), dark_conc)
	_deco(host, Vector3(2.6, 0.04, 1.6), center + Vector3(0.40, 0.53, -0.82), water_mat, Vector3.ZERO, false)

	var foam_mat := _smat(Color(0.88, 0.94, 0.98, 0.72), 0.18)
	foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var jet_offsets := [
		Vector3(-2.10, 1.32, -0.75), Vector3(-1.55, 1.38, -0.75), Vector3(-1.00, 1.32, -0.75),
		Vector3(-2.10, 1.30, 0.15),  Vector3(-1.55, 1.36, 0.15),  Vector3(-1.00, 1.30, 0.15),
		Vector3(1.15, 1.22, 0.00),   Vector3(1.65, 1.28, 0.00),   Vector3(2.15, 1.22, 0.00),
		Vector3(1.15, 1.20, 0.80),   Vector3(1.65, 1.26, 0.80),   Vector3(2.15, 1.20, 0.80),
	]
	for jo in jet_offsets:
		var jet := _cyl(host, 0.028, 0.092, 0.68, center + jo, foam_mat, 10)
		jets.append(jet)

	_deco(host, Vector3(0.035, 0.40, 2.3), center + Vector3(-0.28, 0.66, -0.30), foam_mat, Vector3.ZERO, false)
	_deco(host, Vector3(2.2, 0.40, 0.035), center + Vector3(-1.55, 0.64, 1.06), foam_mat, Vector3.ZERO, false)
	_deco(host, Vector3(2.0, 0.34, 0.035), center + Vector3(1.65, 0.56, 1.66), foam_mat, Vector3.ZERO, false)
	_deco(host, Vector3(0.035, 0.30, 1.6), center + Vector3(1.22, 0.46, 0.38), foam_mat, Vector3.ZERO, false)

	return jets


static func _build_umbrella_table(host: Node3D, base_pos: Vector3, pole_mat: Material, table_mat: Material, canopy_mat: Material, wood_mat: Material) -> void:
	# Grounded round cafe table + pole + canopy + 4 legged wooden chairs cleanly facing the table center
	_cyl(host, 0.24, 0.28, 0.06, base_pos + Vector3(0, 0.03, 0), pole_mat, 12) # base footplate sitting on ground
	_cyl(host, 0.034, 0.034, 2.40, base_pos + Vector3(0, 1.20, 0), pole_mat, 8)
	_cyl(host, 0.64, 0.64, 0.06, base_pos + Vector3(0, 0.74, 0), table_mat, 14) # 0.74m table height
	_cyl(host, 0.09, 1.42, 0.44, base_pos + Vector3(0, 2.36, 0), canopy_mat, 8)
	for ang_deg in [45.0, 135.0, 225.0, 315.0]:
		var rad := deg_to_rad(ang_deg)
		var c_pos := base_pos + Vector3(cos(rad) * 0.94, 0.0, sin(rad) * 0.94)
		var c_root := Node3D.new()
		c_root.position = c_pos
		c_root.rotation_degrees = Vector3(0.0, -ang_deg - 90.0, 0.0) # -Z local faces table center
		host.add_child(c_root)
		var add_part := func(sz: Vector3, off: Vector3, mat: Material, rx: float = 0.0) -> void:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = sz
			mi.mesh = bm
			mi.position = off
			mi.rotation_degrees = Vector3(rx, 0, 0)
			mi.material_override = mat
			c_root.add_child(mi)
		# 4 steel legs resting squarely at local y = 0.0 (tabletop 0.74, seat 0.44)
		for lx in [-0.18, 0.18]:
			for lz in [-0.17, 0.17]:
				add_part.call(Vector3(0.038, 0.43, 0.038), Vector3(lx, 0.215, lz), pole_mat, 0.0)
		add_part.call(Vector3(0.42, 0.045, 0.39), Vector3(0, 0.44, 0), wood_mat, 0.0)
		add_part.call(Vector3(0.42, 0.40, 0.045), Vector3(0, 0.65, 0.18), wood_mat, 8.0)
		for lx in [-0.18, 0.18]:
			add_part.call(Vector3(0.036, 0.38, 0.036), Vector3(lx, 0.62, 0.18), pole_mat, 8.0)
	_static(host, "UmbrellaCol_" + str(int(base_pos.x * 10 + base_pos.z)), Vector3(1.15, 1.0, 1.15), base_pos + Vector3(0, 0.50, 0), null)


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
	# Seat & reclined backrest cleanly braced on 4 grounded steel legs
	add_p.call(Vector3(0.60, 0.055, 0.52), Vector3(0, 0.38, 0.02), wood_mat, -6.0)
	add_p.call(Vector3(0.60, 0.52, 0.055), Vector3(0, 0.64, -0.23), wood_mat, -14.0)
	for sx in [-0.28, 0.28]:
		add_p.call(Vector3(0.044, 0.53, 0.044), Vector3(sx, 0.265, 0.23), steel_mat, 0.0)  # front leg up to armrest
		add_p.call(Vector3(0.044, 0.54, 0.044), Vector3(sx, 0.270, -0.22), steel_mat, 0.0) # rear leg up to backrest
		add_p.call(Vector3(0.040, 0.040, 0.46), Vector3(sx, 0.22, 0.0), steel_mat, 0.0)     # side cross-rail
		add_p.call(Vector3(0.068, 0.050, 0.50), Vector3(sx, 0.54, 0.0), wood_mat, 0.0)     # armrest flush on leg tops


static func _build_olin_hall_facade(host: Node3D, lab_center: Vector3, white_conc: Material, brick_mat: Material, glass_mat: Material, steel_mat: Material) -> void:
	var f_pos := lab_center + Vector3(-0.2, 0.0, 0.0)
	_static(host, "OHE_BrickTowerN", Vector3(11.8, 12.6, 2.2), f_pos + Vector3(0, 6.3, -7.8), brick_mat)
	_static(host, "OHE_BrickTowerS", Vector3(11.8, 12.6, 2.2), f_pos + Vector3(0, 6.3, 7.8), brick_mat)
	_deco(host, Vector3(12.0, 8.4, 13.6), f_pos + Vector3(0, 8.1, 0), _smat(Color(0.18, 0.22, 0.26), 0.35))
	for sy in [3.85, 6.75, 9.65, 12.45]:
		_deco(host, Vector3(12.6, 0.36, 14.0), f_pos + Vector3(0.25, sy, 0), white_conc)
	for iz in range(-6, 7):
		_deco(host, Vector3(0.45, 8.65, 0.16), f_pos + Vector3(6.35, 8.1, float(iz) * 1.08), white_conc)
	for pz in [-6.2, -3.6, 3.6, 6.2]:
		_cyl(host, 0.22, 0.24, 3.7, f_pos + Vector3(6.25, 1.95, pz), white_conc, 12)
	_deco(host, Vector3(1.1, 0.28, 14.0), f_pos + Vector3(6.25, 3.75, 0), white_conc)
	_deco(host, Vector3(0.10, 8.0, 13.2), f_pos + Vector3(6.05, 8.1, 0), glass_mat, Vector3.ZERO, false)
	_deco(host, Vector3(2.8, 0.72, 2.2), f_pos + Vector3(-1.0, 12.95, 0), steel_mat)
	_sign(host, f_pos + Vector3(6.62, 4.35, 0), "OLIN HALL OF ENGINEERING (OHE · M3–M5)", Color(0.98, 0.88, 0.50), 90.0, 0.0044)


static func _build_biegler_hall_facade(host: Node3D, pos: Vector3, white_conc: Material, brick_mat: Material, glass_mat: Material) -> void:
	# Compact East Plaza anchor building (leaves Downey Way -> Vivian Hall Teaching Studio wide open!)
	_static(host, "BHE_Core", Vector3(8.8, 11.4, 6.0), pos + Vector3(0, 5.7, 0), white_conc)
	_deco(host, Vector3(0.8, 11.4, 6.4), pos + Vector3(4.5, 5.7, 0), brick_mat)
	for sy in [3.6, 6.2, 8.8, 11.3]:
		_deco(host, Vector3(9.4, 0.32, 6.6), pos + Vector3(0, sy, 0), white_conc)
	_deco(host, Vector3(0.12, 7.6, 5.8), pos + Vector3(-4.45, 7.4, 0), glass_mat, Vector3.ZERO, false)
	for fz in range(-2, 3):
		_deco(host, Vector3(0.36, 7.8, 0.16), pos + Vector3(-4.60, 7.4, float(fz) * 1.05), white_conc)
	for gz in [-2.6, 0.0, 2.6]:
		_deco(host, Vector3(0.40, 3.5, 0.40), pos + Vector3(-4.60, 1.80, gz), white_conc)
	_sign(host, pos + Vector3(-4.85, 3.95, 0), "BIEGLER HALL (BHE)", Color(0.98, 0.88, 0.50), -90.0, 0.0040)


static func _build_tutor_hall_upper_facade(host: Node3D, lab_center: Vector3, brick_mat: Material, travertine: Material, glass_mat: Material, steel_mat: Material) -> void:
	var p := lab_center + Vector3(0.0, 0.0, 0.4)
	_deco(host, Vector3(13.0, 8.0, 11.4), p + Vector3(0, 8.1, 0), brick_mat)
	for sy in [4.25, 8.00, 12.00]:
		_deco(host, Vector3(13.6, 0.34, 12.0), p + Vector3(0, sy, 0), travertine)
	for sx in [-5.6, -1.9, 1.9, 5.6]:
		_deco(host, Vector3(0.82, 8.0, 0.45), p + Vector3(sx, 8.1, -5.85), brick_mat)
	_deco(host, Vector3(9.2, 6.6, 0.14), p + Vector3(0, 8.1, -5.75), glass_mat, Vector3.ZERO, false)
	for mx in [-3.0, 0.0, 3.0]:
		_deco(host, Vector3(0.10, 6.6, 0.22), p + Vector3(mx, 8.1, -5.72), steel_mat)
	_sign(host, p + Vector3(0, 4.65, -6.12), "RONALD TUTOR HALL (RTH · M8 & M10)", Color(0.98, 0.88, 0.50), 180.0, 0.0042)


static func _build_hedco_building(host: Node3D, pos: Vector3, brick_mat: Material, travertine: Material, glass_mat: Material) -> void:
	_static(host, "HEDCO_Hall", Vector3(15.6, 10.6, 8.8), pos + Vector3(0, 5.3, 0), brick_mat)
	for sy in [3.5, 7.0, 10.5]:
		_deco(host, Vector3(16.1, 0.32, 9.3), pos + Vector3(0, sy, 0), travertine)
	_deco(host, Vector3(12.2, 5.2, 0.14), pos + Vector3(0, 6.5, -4.45), glass_mat, Vector3.ZERO, false)
	for px in [-6.8, -3.4, 0.0, 3.4, 6.8]:
		_deco(host, Vector3(0.50, 10.2, 0.42), pos + Vector3(px, 5.2, -4.50), travertine)
	_sign(host, pos + Vector3(0, 3.95, -4.80), "HEDCO CHEMICAL & NEELY PETROLEUM", Color(0.98, 0.88, 0.50), 180.0, 0.0036)


static func _build_vivian_hall_upper_facade(host: Node3D, studio_origin: Vector3, travertine: Material, brick_mat: Material, glass_mat: Material) -> void:
	var p := studio_origin + Vector3(0, 0, 0.2)
	_deco(host, Vector3(11.6, 7.6, 9.4), p + Vector3(0, 7.8, 0), travertine)
	_deco(host, Vector3(12.0, 0.34, 9.8), p + Vector3(0, 11.6, 0), brick_mat)
	for sx in [-4.8, 0.0, 4.8]:
		_deco(host, Vector3(0.75, 7.8, 0.42), p + Vector3(sx, 7.8, -4.75), brick_mat)
	_deco(host, Vector3(8.6, 5.8, 0.12), p + Vector3(0, 7.8, -4.68), glass_mat, Vector3.ZERO, false)
	_sign(host, p + Vector3(0, 4.35, -5.05), "VIVIAN HALL (VHE · M2 TEACHING STUDIO)", Color(0.98, 0.88, 0.50), 180.0, 0.0038)
