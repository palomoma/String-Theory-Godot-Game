extends Node3D

## Visual Benchmark Scene (Section 12) showcasing 1K CC0 Poly Haven PBR materials,
## HDRI daylight lighting, realistic Palm & Jacaranda trees, furnished apartment,
## improved showroom display wall, upgraded character, and hero interactive guitar.

var _player: PlayerController
var _perf_lbl: Label
var _prompt_lbl: Label
var _hero_guitar: Node3D
var _hero_peg_angle: float = 0.0
var _catalog: Array[Dictionary] = []


func _ready() -> void:
	_catalog = GuitarCatalog.build_shop_catalog()
	_setup_environment()
	_build_street_section()
	_build_vegetation()
	_build_furnished_apartment()
	_build_guitar_showroom()
	_build_upgraded_character()
	_build_hero_guitar_station()
	_setup_player()
	_setup_hud()


func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var hdr_path := "res://assets/hdri/socal_day_1k.hdr"
	if ResourceLoader.exists(hdr_path):
		var sky := Sky.new()
		var pmat := PanoramaSkyMaterial.new()
		pmat.panorama = load(hdr_path) as Texture2D
		sky.sky_material = pmat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.65
		env.ambient_light_energy = 0.55
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.62, 0.78, 0.94)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.15
	env.glow_enabled = false
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.90)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	add_child(sun)


func _static_box(nm: String, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.position = pos
	sb.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	if mat != null:
		mi.material_override = mat
	sb.add_child(mi)
	add_child(sb)
	return mi


func _deco_box(sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if mat != null:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _spawn_glb(path: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, sc: float = 1.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = Vector3.ONE * sc
	add_child(inst)
	return inst


func _build_street_section() -> void:
	# Roadbed (Asphalt 1K PBR) + Sidewalk (Brushed Concrete 1K PBR) + Granite Curb
	_static_box("RoadAsphalt", Vector3(34.0, 0.20, 9.0), Vector3(0.0, -0.10, 7.5), PBRMaterials.get_preset("asphalt"))
	_static_box("SidewalkNorth", Vector3(34.0, 0.28, 4.6), Vector3(0.0, 0.0, 0.7), PBRMaterials.get_preset("concrete"))
	_static_box("SidewalkSouth", Vector3(34.0, 0.28, 3.6), Vector3(0.0, 0.0, 13.8), PBRMaterials.get_preset("concrete"))
	# Curb edge lip
	_deco_box(Vector3(34.0, 0.16, 0.24), Vector3(0.0, 0.07, 3.0), PBRMaterials.get_preset("concrete"))
	# Road dashed center markings & crosswalk
	var paint_mat := StandardMaterial3D.new()
	paint_mat.albedo_color = Color(0.90, 0.74, 0.24)
	paint_mat.roughness = 0.72
	for i in range(-3, 4):
		_deco_box(Vector3(2.2, 0.012, 0.16), Vector3(float(i) * 4.4, 0.008, 7.5), paint_mat, Vector3.ZERO, false)
	var white_paint := StandardMaterial3D.new()
	white_paint.albedo_color = Color(0.92, 0.92, 0.92)
	white_paint.roughness = 0.75
	for c in range(6):
		_deco_box(Vector3(2.4, 0.012, 0.48), Vector3(-11.8, 0.008, 4.0 + float(c) * 1.25), white_paint, Vector3.ZERO, false)

	# Street Furniture (Poly Haven CC0 1K GLBs)
	_spawn_glb("res://assets/models/benchmark/ph_street_lamp.glb", Vector3(-4.2, 0.14, 2.55), Vector3(0, 180, 0))
	_spawn_glb("res://assets/models/benchmark/ph_street_lamp.glb", Vector3(8.4, 0.14, 2.55), Vector3(0, 180, 0))
	_spawn_glb("res://assets/models/benchmark/ph_street_bench.glb", Vector3(2.2, 0.14, 2.2), Vector3(0, 180, 0))
	_spawn_glb("res://assets/models/benchmark/ph_fire_hydrant.glb", Vector3(11.6, 0.14, 2.55), Vector3(0, 0, 0))
	_spawn_glb("res://assets/models/benchmark/ph_planter_box.glb", Vector3(-1.2, 0.14, 2.2), Vector3(0, 0, 0))
	_spawn_glb("res://assets/models/benchmark/ph_shrub.glb", Vector3(-1.2, 0.56, 2.2), Vector3(0, 20, 0), 0.75)


func _build_vegetation() -> void:
	# Grass lawn bed on west corner + California Fan Palm, Mediterranean Courtyard Tree & Poly Haven Jacaranda Shade Tree
	_static_box("GrassLawn", Vector3(9.5, 0.28, 7.6), Vector3(-16.2, 0.0, -2.5), PBRMaterials.get_preset("grass"))
	_spawn_glb("res://assets/models/benchmark/ph_palm_tree.glb", Vector3(-1.8, 0.14, 1.65), Vector3(0, 25, 0), 0.95)
	_spawn_glb("res://assets/models/benchmark/ph_palm_tree.glb", Vector3(13.2, 0.14, 1.65), Vector3(0, -40, 0), 1.02)
	_spawn_glb("res://assets/models/benchmark/ph_courtyard_tree.glb", Vector3(15.0, 0.14, -2.0), Vector3(0, 35, 0), 0.90)
	_spawn_glb("res://assets/models/benchmark/ph_shade_tree.glb", Vector3(-16.2, 0.14, 0.8), Vector3(0, 15, 0), 0.85)
	_spawn_glb("res://assets/models/benchmark/ph_shrub.glb", Vector3(-13.2, 0.14, 1.2), Vector3(0, 10, 0), 0.95)
	_spawn_glb("res://assets/models/benchmark/ph_shrub.glb", Vector3(-17.8, 0.14, 1.3), Vector3(0, 75, 0), 1.05)


func _build_furnished_apartment() -> void:
	# Floor: Hardwood 1K PBR, Walls: Stucco/Plaster 1K PBR, Mullioned Front Window
	var wall_m := PBRMaterials.get_preset("wall_int")
	var ext_m := PBRMaterials.get_preset("stucco_ext")
	var steel_m := PBRMaterials.get_preset("steel")
	var glass_m := PBRMaterials.get_preset("glass")

	_static_box("AptFloor", Vector3(9.4, 0.28, 8.4), Vector3(-6.8, 0.0, -5.8), PBRMaterials.get_preset("hardwood"))
	_static_box("AptCeil", Vector3(9.4, 0.24, 8.4), Vector3(-6.8, 3.65, -5.8), wall_m)
	_static_box("AptBack", Vector3(9.4, 3.6, 0.24), Vector3(-6.8, 1.85, -10.0), wall_m)
	_static_box("AptWest", Vector3(0.24, 3.6, 8.4), Vector3(-11.4, 1.85, -5.8), ext_m)
	# Front facade with large window + open doorway into street
	_static_box("AptFrontL", Vector3(2.0, 3.6, 0.24), Vector3(-10.4, 1.85, -1.7), ext_m)
	_static_box("AptFrontTop", Vector3(5.6, 1.2, 0.24), Vector3(-6.8, 3.05, -1.7), ext_m)
	_static_box("AptFrontLow", Vector3(3.4, 0.95, 0.24), Vector3(-7.7, 0.55, -1.7), ext_m)
	_static_box("AptFrontR", Vector3(1.8, 3.6, 0.24), Vector3(-3.0, 1.85, -1.7), ext_m)
	# Window glass + steel mullions
	_deco_box(Vector3(3.3, 1.45, 0.03), Vector3(-7.7, 1.75, -1.7), glass_m, Vector3.ZERO, false)
	_deco_box(Vector3(3.4, 0.06, 0.10), Vector3(-7.7, 1.03, -1.7), steel_m)
	_deco_box(Vector3(3.4, 0.06, 0.10), Vector3(-7.7, 2.46, -1.7), steel_m)
	_deco_box(Vector3(0.06, 1.45, 0.10), Vector3(-7.7, 1.75, -1.7), steel_m)

	# Furnished Apartment Poly Haven CC0 1K Furniture
	_spawn_glb("res://assets/models/benchmark/ph_sofa.glb", Vector3(-9.2, 0.14, -7.2), Vector3(0, 90, 0))
	_spawn_glb("res://assets/models/benchmark/ph_coffee_table.glb", Vector3(-7.4, 0.14, -7.1), Vector3(0, 0, 0))
	_spawn_glb("res://assets/models/benchmark/ph_lounge_chair.glb", Vector3(-5.8, 0.14, -8.2), Vector3(0, -38, 0))
	_spawn_glb("res://assets/models/benchmark/ph_desk.glb", Vector3(-4.5, 0.14, -9.2), Vector3(0, 0, 0))
	_spawn_glb("res://assets/models/benchmark/ph_desk_lamp.glb", Vector3(-4.9, 0.89, -9.3), Vector3(0, 28, 0))
	_spawn_glb("res://assets/models/benchmark/ph_bookshelf.glb", Vector3(-7.5, 0.14, -9.5), Vector3(0, 0, 0))
	_spawn_glb("res://assets/models/benchmark/ph_potted_plant.glb", Vector3(-10.1, 0.14, -5.2), Vector3(0, 0, 0))

	var apt_light := OmniLight3D.new()
	apt_light.position = Vector3(-6.8, 3.2, -6.2)
	apt_light.light_color = Color(1.0, 0.91, 0.78)
	apt_light.light_energy = 1.65
	apt_light.omni_range = 10.5
	add_child(apt_light)


func _build_guitar_showroom() -> void:
	# Brick Exterior + Carpeted Showroom + Acoustic Guitar-Wood Display Wall + Steel Trim
	var brick_m := PBRMaterials.get_preset("brick")
	var stucco_m := PBRMaterials.get_preset("stucco_ext")
	var steel_m := PBRMaterials.get_preset("steel")
	var gwood_m := PBRMaterials.get_preset("guitar_wood")
	var glass_m := PBRMaterials.get_preset("glass")

	_static_box("StoreFloor", Vector3(11.6, 0.28, 8.6), Vector3(5.6, 0.0, -5.8), PBRMaterials.get_preset("carpet"))
	_static_box("StoreCeil", Vector3(11.6, 0.26, 8.6), Vector3(5.6, 4.10, -5.8), PBRMaterials.get_preset("wall_int"))
	_static_box("StoreBack", Vector3(11.6, 4.1, 0.28), Vector3(5.6, 2.05, -10.0), stucco_m)
	_static_box("StoreEast", Vector3(0.28, 4.1, 8.6), Vector3(11.4, 2.05, -5.8), brick_m)
	_static_box("StoreDivider", Vector3(0.24, 4.1, 8.6), Vector3(-0.2, 2.05, -5.8), brick_m)

	# Brick Storefront Facade with Steel-Framed Display Window & Entrance Opening
	_static_box("StoreFrontL", Vector3(2.2, 4.1, 0.28), Vector3(0.9, 2.05, -1.6), brick_m)
	_static_box("StoreFrontTop", Vector3(9.4, 1.35, 0.28), Vector3(6.7, 3.45, -1.6), brick_m)
	_static_box("StoreFrontLow", Vector3(5.8, 0.72, 0.28), Vector3(7.6, 0.42, -1.6), brick_m)
	_static_box("StoreFrontR", Vector3(1.2, 4.1, 0.28), Vector3(10.8, 2.05, -1.6), brick_m)
	_deco_box(Vector3(12.2, 0.24, 0.55), Vector3(5.6, 4.22, -1.55), stucco_m)
	_deco_box(Vector3(11.6, 0.12, 1.25), Vector3(5.6, 2.82, -1.0), steel_m)
	_deco_box(Vector3(5.7, 2.0, 0.03), Vector3(7.6, 1.78, -1.6), glass_m, Vector3.ZERO, false)

	# Feature Wood-Slatted Guitar Display Wall on StoreBack
	_deco_box(Vector3(8.4, 2.9, 0.08), Vector3(5.6, 1.95, -9.82), gwood_m)
	_deco_box(Vector3(8.6, 0.08, 0.12), Vector3(5.6, 3.42, -9.80), steel_m)
	_deco_box(Vector3(8.6, 0.08, 0.12), Vector3(5.6, 0.52, -9.80), steel_m)
	for rail_y in [1.15, 2.25]:
		_deco_box(Vector3(8.0, 0.04, 0.06), Vector3(5.6, rail_y, -9.76), steel_m)

	# Display 5 shared-mesh guitars with distinct finishes on wall mounts
	var showcase_indices := [0, 2, 7, 13, 21]
	for i in range(showcase_indices.size()):
		var spec: Dictionary = _catalog[mini(showcase_indices[i], _catalog.size() - 1)]
		var gx := 2.4 + float(i) * 1.6
		_spawn_glb("res://assets/models/wall_mount.glb", Vector3(gx, 2.25, -9.74), Vector3.ZERO)
		var g_inst := _spawn_glb(str(spec.get("glb", "res://assets/models/guitar_lp.glb")), Vector3(gx, 1.42, -9.62), Vector3.ZERO)
		if g_inst != null:
			GuitarCatalog.apply_visual_spec(g_inst, spec)

	# Amp & Pedalboard Risers
	_deco_box(Vector3(2.8, 0.16, 1.2), Vector3(2.2, 0.22, -8.8), gwood_m)
	_spawn_glb("res://assets/models/tube_amp.glb", Vector3(1.6, 0.30, -8.8), Vector3(0, 14, 0))
	_spawn_glb("res://assets/models/pedalboard.glb", Vector3(2.8, 0.30, -8.6), Vector3(0, -10, 0))

	var store_light := OmniLight3D.new()
	store_light.position = Vector3(5.6, 3.65, -6.2)
	store_light.light_color = Color(1.0, 0.94, 0.86)
	store_light.light_energy = 2.0
	store_light.omni_range = 12.0
	add_child(store_light)


func _build_upgraded_character() -> void:
	var ch := StylizedCharacter.new()
	ch.position = Vector3(4.2, 0.14, -5.6)
	ch.rotation_degrees = Vector3(0.0, -25.0, 0.0)
	add_child(ch)
	ch.setup(
		Color(0.87, 0.70, 0.57),
		Color(0.18, 0.12, 0.09),
		Color(0.18, 0.32, 0.48),
		Color(0.90, 0.91, 0.93),
		Color(0.16, 0.20, 0.26),
		Color(0.10, 0.10, 0.12),
		null,
		"res://assets/models/benchmark/character_benchmark_pro.glb",
		false
	)
	ch.play_anim("Idle")


func _build_hero_guitar_station() -> void:
	var pos := Vector3(7.4, 0.14, -5.3)
	_deco_box(Vector3(1.1, 0.14, 1.1), pos + Vector3(0.0, 0.07, 0.0), PBRMaterials.get_preset("guitar_wood"))
	_spawn_glb("res://assets/models/guitar_stand.glb", pos + Vector3(0.0, 0.14, 0.0), Vector3(0, -25, 0))
	_hero_guitar = _spawn_glb("res://assets/models/benchmark/guitar_hero_strat_benchmark.glb", pos + Vector3(0.0, 0.21, 0.08), Vector3(-12, -25, 0))

	# Interactive pedestal trigger
	var sb := StaticBody3D.new()
	sb.name = "HeroGuitarInteract"
	sb.position = pos + Vector3(0.0, 0.75, 0.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.0, 1.4, 1.0)
	cs.shape = bs
	sb.add_child(cs)
	var scr := GDScript.new()
	scr.source_code = """extends StaticBody3D
var bench: Node
func get_interact_prompt() -> String:
	return "[E] Pluck & Turn Peg on Hero Strat"
func on_interact(_p: Node) -> void:
	if bench != null:
		bench.interact_hero_guitar()
"""
	scr.reload()
	sb.set_script(scr)
	sb.set("bench", self)
	add_child(sb)


func interact_hero_guitar() -> void:
	AudioManager.play_guitar_pluck(329.63, 0.85)
	if _hero_guitar != null:
		var peg := _hero_guitar.find_child("PegPivot_0", true, false) as Node3D
		if peg != null:
			_hero_peg_angle += 35.0
			peg.rotation_degrees.x = _hero_peg_angle


func _setup_player() -> void:
	_player = PlayerController.new()
	_player.position = Vector3(2.2, 0.25, 5.2)
	_player.rotation_degrees = Vector3(0.0, 15.0, 0.0)
	add_child(_player)


func _setup_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	var pnl := PanelContainer.new()
	pnl.position = Vector3(16, 16, 0).x * Vector2.RIGHT + Vector2(0, 16)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.08, 0.14, 0.82)
	st.border_color = Color(0.34, 0.78, 0.96, 0.85)
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	pnl.add_theme_stylebox_override("panel", st)
	cl.add_child(pnl)

	_perf_lbl = Label.new()
	_perf_lbl.add_theme_font_size_override("font_size", 13)
	_perf_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	pnl.add_child(_perf_lbl)

	_prompt_lbl = Label.new()
	_prompt_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_lbl.offset_top = -64
	_prompt_lbl.offset_bottom = -28
	_prompt_lbl.offset_left = -220
	_prompt_lbl.offset_right = 220
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 16)
	_prompt_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
	cl.add_child(_prompt_lbl)

	_player.interact_prompt_changed.connect(func(txt: String) -> void:
		_prompt_lbl.text = txt
	)


func _process(_delta: float) -> void:
	if _perf_lbl != null:
		var fps := Engine.get_frames_per_second()
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var rname := str(RenderingServer.get_current_rendering_method() if RenderingServer.has_method("get_current_rendering_method") else ProjectSettings.get_setting("rendering/renderer/rendering_method", "gl_compatibility"))
		_perf_lbl.text = "VISUAL BENCHMARK  |  Renderer: %s  |  FPS: %d  |  Draw Calls: %d  |  Tris: %d" % [
			rname, fps, int(dc), int(prims)
		]
