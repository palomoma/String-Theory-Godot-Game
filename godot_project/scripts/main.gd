extends Node3D

var _player: PlayerController
var _hud: WorldHUD
var _thermo: ThermoClient
var _pause_panel: PanelContainer
var _home_stand_anchor: Node3D
var _home_guitar_node: Node3D = null

var _chamber_modes: Array[Dictionary] = [
	{"name": "Room 20°C", "env_temp": 20.0, "h": 12.0, "radiation": false},
	{"name": "Desert +45°C", "env_temp": 45.0, "h": 45.0, "radiation": false},
]
var _mode_idx: int = 0
var _poll_timer: float = 0.0
var _experiment_active: bool = false

const SHOP_GUITARS: Array[Dictionary] = [
	{
		"id": "lp_starter",
		"name": "Les Paul Prophecy",
		"glb": "res://assets/models/guitar_lp.glb",
		"price": 380,
		"scale": "24.75\" (0.629 m)",
		"neck": "Mahogany (5.0 ppm/K)",
		"bridge": "Fixed Tune-O-Matic + Stopbar",
		"strings": "Nickel-Plated Steel (11.5 ppm/K)",
		"freq": 196.00,
		"notes": "Warm mahogany sustain and solid fixed-bridge stability. Great all-around first electric guitar.",
	},
	{
		"id": "strat_classic",
		"name": "Socal Stratocaster",
		"glb": "res://assets/models/guitar_strat.glb",
		"price": 340,
		"scale": "25.50\" (0.648 m)",
		"neck": "Hard Rock Maple (4.2 ppm/K)",
		"bridge": "Floating 2-Point Tremolo",
		"strings": "Nickel-Plated Steel (11.5 ppm/K)",
		"freq": 246.94,
		"notes": "Longer 25.5\" scale and snappy single-coil clarity. Floating springs couple all 6 strings together.",
	},
	{
		"id": "flying_v_carbon",
		"name": "Aero Flying V",
		"glb": "res://assets/models/guitar_v.glb",
		"price": 460,
		"scale": "24.75\" (0.629 m)",
		"neck": "Carbon Composite (1.4 ppm/K)",
		"bridge": "Fixed String-Through Hardtail",
		"strings": "Titanium-Core Alloy (8.6 ppm/K)",
		"freq": 329.63,
		"notes": "Aerospace carbon neck and titanium-core strings resist thermal drift better than traditional woods.",
	},
	{
		"id": "strat_studio",
		"name": "Studio Superstrat",
		"glb": "res://assets/models/guitar_strat.glb",
		"price": 420,
		"scale": "25.50\" (0.648 m)",
		"neck": "Roasted Maple (3.1 ppm/K)",
		"bridge": "Hardtail + Locking Tuners",
		"strings": "Stainless Steel (14.5 ppm/K)",
		"freq": 293.66,
		"notes": "Kiln-roasted maple cuts wood expansion while locking tuners reduce capstan slip.",
	},
]


func _ready() -> void:
	_setup_lighting()
	_build_district_ground_and_props()
	_build_apartment()
	_build_residential_neighbor()
	_build_guitar_store()
	_build_campus_cafe()
	_build_campus_entrance()
	_build_background_skyline()

	_player = PlayerController.new()
	_player.name = "Player"
	_player.position = Vector3(-7.0, 0.18, -3.2)
	add_child(_player)

	_hud = WorldHUD.new()
	_hud.name = "WorldHUD"
	add_child(_hud)
	_player.interact_prompt_changed.connect(_hud.set_prompt)
	_hud.dialogue_closed.connect(_on_modal_closed)
	_hud.inspection_closed.connect(_on_modal_closed)
	_hud.pause_requested.connect(_open_pause_menu)
	_hud.guitar_purchased.connect(_on_guitar_purchased)
	_hud.setup_minimap(_player, [
		{"pos": Vector3(-7.0, 0.0, -4.5), "color": Color(0.35, 0.85, 0.55)}, # Home
		{"pos": Vector3(7.0, 0.0, -4.5), "color": Color(0.98, 0.72, 0.25)},  # Guitar Store
		{"pos": Vector3(23.5, 0.0, 2.5), "color": Color(0.75, 0.25, 0.28)},  # Campus
	])

	_thermo = ThermoClient.new()
	_thermo.name = "ThermoClient"
	add_child(_thermo)
	_thermo.state_updated.connect(_on_thermo_updated)
	_thermo.check_health()

	_build_pause_menu()

	if not GameState.purchased_guitar.is_empty():
		_spawn_purchased_guitar_at_home(GameState.purchased_guitar)

	if not GameState.intro_seen:
		GameState.intro_seen = true
		GameState.save_game()
		call_deferred("_play_intro")


func _play_intro() -> void:
	_open_dialogue(GameState.player_name, [
		"Finally—a quiet morning before AME 310 labs kick off, and I've saved up $%d for my first real electric guitar." % GameState.credits,
		"Thermal Fret & Luthiery is just down the sidewalk to the east. Time to head outside and pick one out."
	])


func _process(delta: float) -> void:
	if not _experiment_active:
		return
	_poll_timer += delta
	if _poll_timer >= 0.8:
		_poll_timer = 0.0
		var mode: Dictionary = _chamber_modes[_mode_idx]
		if _thermo.connected:
			_thermo.step_chamber(float(mode["env_temp"]), float(mode["h"]), bool(mode["radiation"]), 2.0)


func _on_thermo_updated(data: Dictionary) -> void:
	_hud.update_thermo(str(_chamber_modes[_mode_idx]["name"]), data)


func _on_modal_closed() -> void:
	if not _pause_panel.visible and not _hud.is_modal_open():
		_player.set_ui_locked(false)


func _open_dialogue(speaker: String, lines: Array[String]) -> void:
	_player.set_ui_locked(true)
	_hud.open_dialogue(speaker, lines)


func _open_guitar_inspect(spec: Dictionary) -> void:
	AudioManager.play_guitar_pluck(float(spec.get("freq", 220.0)))
	GameState.record_guitar_inspected(str(spec.get("id", "")))
	_player.set_ui_locked(true)
	_hud.open_guitar_inspection(spec)


func _on_guitar_purchased(spec: Dictionary) -> void:
	_spawn_purchased_guitar_at_home(spec)
	_player.set_ui_locked(false)


func _spawn_purchased_guitar_at_home(spec: Dictionary) -> void:
	if _home_stand_anchor == null:
		return
	if _home_guitar_node != null:
		_home_guitar_node.queue_free()
	var glb_path := str(spec.get("glb", "res://assets/models/guitar_lp.glb"))
	_home_guitar_node = _spawn_glb(glb_path, Vector3(0.0, 0.24, 0.02), Vector3(-10.0, 0.0, 0.0))
	if _home_guitar_node != null:
		_home_stand_anchor.add_child(_home_guitar_node)


func _build_pause_menu() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.anchor_left = 0.5
	_pause_panel.anchor_right = 0.5
	_pause_panel.anchor_top = 0.5
	_pause_panel.anchor_bottom = 0.5
	_pause_panel.offset_left = -170
	_pause_panel.offset_right = 170
	_pause_panel.offset_top = -130
	_pause_panel.offset_bottom = 130
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.10, 0.16, 0.94)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	_pause_panel.add_theme_stylebox_override("panel", style)
	_pause_panel.visible = false
	_hud.add_child(_pause_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	_pause_panel.add_child(pv)

	var t := Label.new()
	t.text = "Paused"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	pv.add_child(t)

	var b_resume := Button.new()
	b_resume.text = "Resume"
	b_resume.custom_minimum_size = Vector2(0, 38)
	b_resume.pressed.connect(func() -> void:
		AudioManager.play_click()
		_pause_panel.visible = false
		_player.set_ui_locked(false)
	)
	pv.add_child(b_resume)

	var b_menu := Button.new()
	b_menu.text = "Main Menu"
	b_menu.custom_minimum_size = Vector2(0, 38)
	b_menu.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameState.save_game()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	pv.add_child(b_menu)

	var b_quit := Button.new()
	b_quit.text = "Quit Game"
	b_quit.custom_minimum_size = Vector2(0, 38)
	b_quit.pressed.connect(func() -> void:
		GameState.save_game()
		get_tree().quit()
	)
	pv.add_child(b_quit)


func _open_pause_menu() -> void:
	_pause_panel.visible = true
	_player.set_ui_locked(true)


func _setup_lighting() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.48, 0.82)
	sky_mat.sky_horizon_color = Color(0.84, 0.88, 0.94)
	sky_mat.ground_bottom_color = Color(0.24, 0.25, 0.24)
	sky_mat.ground_horizon_color = Color(0.70, 0.72, 0.74)
	sky.sky_material = sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.80
	e.fog_enabled = true
	e.fog_light_color = Color(0.82, 0.87, 0.92)
	e.fog_density = 0.0032
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44.0, -28.0, 0.0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	add_child(sun)


func _build_district_ground_and_props() -> void:
	var grass := _mat(Color(0.28, 0.42, 0.24), 0.92, 0.0)
	var concrete := _mat(Color(0.72, 0.71, 0.68), 0.88, 0.0)
	var asphalt := _mat(Color(0.18, 0.19, 0.21), 0.90, 0.0)
	var stripe := _mat(Color(0.94, 0.82, 0.30), 0.80, 0.0)
	var crosswalk := _mat(Color(0.92, 0.92, 0.90), 0.85, 0.0)
	var dark_metal := _mat(Color(0.16, 0.18, 0.20), 0.45, 0.75)
	var wood := _mat(Color(0.46, 0.29, 0.17), 0.66, 0.0)

	# District ground & avenue
	_static_box("Ground", Vector3(95.0, 0.4, 70.0), Vector3(2.0, -0.2, 4.0), grass)
	_static_box("NorthSidewalk", Vector3(64.0, 0.14, 4.2), Vector3(2.0, 0.07, 1.3), concrete)
	_static_box("SouthSidewalk", Vector3(64.0, 0.14, 3.6), Vector3(2.0, 0.07, 11.4), concrete)
	_static_box("CurbNorth", Vector3(64.0, 0.18, 0.22), Vector3(2.0, 0.09, 3.45), concrete)
	_static_box("CurbSouth", Vector3(64.0, 0.18, 0.22), Vector3(2.0, 0.09, 9.55), concrete)
	_static_box("Avenue", Vector3(64.0, 0.06, 6.0), Vector3(2.0, 0.03, 6.5), asphalt)

	for x in range(-26, 30, 4):
		_deco_box(Vector3(1.8, 0.02, 0.14), Vector3(float(x), 0.07, 6.5), stripe)
	for z_off in [-1.8, -0.9, 0.0, 0.9, 1.8]:
		_deco_box(Vector3(2.2, 0.02, 0.42), Vector3(0.0, 0.07, 6.5 + z_off), crosswalk)

	# Streetlights & SoCal Palm Trees
	for lx in [-18.0, -9.5, 0.0, 10.5, 19.5]:
		_deco_box(Vector3(0.14, 4.6, 0.14), Vector3(lx, 2.3, 3.05), dark_metal)
		_deco_box(Vector3(0.75, 0.12, 0.22), Vector3(lx, 4.62, 3.32), dark_metal)
		var palm := _spawn_glb("res://assets/models/palm_tree.glb", Vector3(lx + 2.8, 0.14, 2.85), Vector3(0.0, lx * 27.0, 0.0))
		if palm != null:
			add_child(palm)

	# Sidewalk benches & planters
	for bx in [-1.4, 13.0]:
		_static_box("BenchSeat_" + str(bx), Vector3(1.7, 0.08, 0.48), Vector3(bx, 0.48, 0.5), wood)
		_static_box("BenchBack_" + str(bx), Vector3(1.7, 0.42, 0.08), Vector3(bx, 0.72, 0.30), wood)

	# Boundary fences so player stays in the district cleanly
	_static_box("WestBound", Vector3(0.5, 4.0, 50.0), Vector3(-28.0, 2.0, 4.0), _mat(Color(0.55, 0.48, 0.42), 0.85, 0.0))
	_static_box("SouthBound", Vector3(64.0, 1.4, 0.4), Vector3(2.0, 0.7, 15.5), _mat(Color(0.52, 0.46, 0.40), 0.88, 0.0))


func _build_apartment() -> void:
	var origin := Vector3(-7.0, 0.0, -4.5)
	var wall_ext := _mat(Color(0.84, 0.78, 0.70), 0.86, 0.0) # warm SoCal stucco
	var wall_int := _mat(Color(0.90, 0.88, 0.83), 0.88, 0.0)
	var floor_wood := _mat(Color(0.52, 0.37, 0.24), 0.56, 0.0)
	var roof_mat := _mat(Color(0.32, 0.24, 0.22), 0.85, 0.0)
	var trim := _mat(Color(0.24, 0.22, 0.20), 0.55, 0.1)

	# 8m x 7.5m apartment
	_static_box("AptFloor", Vector3(8.0, 0.14, 7.5), origin + Vector3(0, 0.07, 0), floor_wood)
	_static_box("AptCeiling", Vector3(8.4, 0.26, 7.9), origin + Vector3(0, 3.25, 0), roof_mat)
	_static_box("AptBack", Vector3(8.0, 3.1, 0.24), origin + Vector3(0, 1.69, -3.63), wall_int)
	_static_box("AptWest", Vector3(0.24, 3.1, 7.5), origin + Vector3(-3.88, 1.69, 0), wall_ext)
	_static_box("AptEast", Vector3(0.24, 3.1, 7.5), origin + Vector3(3.88, 1.69, 0), wall_ext)

	# Front wall with 1.2m doorway & window
	_static_box("AptFrontL", Vector3(3.38, 3.1, 0.24), origin + Vector3(-2.31, 1.69, 3.63), wall_ext)
	_static_box("AptFrontHeader", Vector3(1.24, 0.90, 0.24), origin + Vector3(0.0, 2.79, 3.63), wall_ext)
	_static_box("AptFrontMid", Vector3(0.85, 3.1, 0.24), origin + Vector3(1.04, 1.69, 3.63), wall_ext)
	_static_box("AptWinLow", Vector3(1.6, 0.95, 0.24), origin + Vector3(2.26, 0.62, 3.63), wall_ext)
	_static_box("AptWinTop", Vector3(1.6, 0.65, 0.24), origin + Vector3(2.26, 2.92, 3.63), wall_ext)
	_static_box("AptFrontR", Vector3(0.94, 3.1, 0.24), origin + Vector3(3.53, 1.69, 3.63), wall_ext)
	_deco_box(Vector3(1.6, 1.5, 0.04), origin + Vector3(2.26, 1.84, 3.63), _glass_mat())

	# Door frame & working front door
	_deco_box(Vector3(0.08, 2.24, 0.28), origin + Vector3(-0.62, 1.26, 3.63), trim)
	_deco_box(Vector3(0.08, 2.24, 0.28), origin + Vector3(0.62, 1.26, 3.63), trim)
	var apt_door := HingedDoor.new()
	apt_door.name = "ApartmentDoor"
	apt_door.position = origin + Vector3(-0.60, 0.14, 3.63)
	add_child(apt_door)
	apt_door.setup(1.20, 2.20, 0.07, Color(0.38, 0.24, 0.15), "Apartment Door", -1.0)

	_static_box("AptStep", Vector3(2.0, 0.14, 0.7), origin + Vector3(0, 0.07, 4.10), _mat(Color(0.68, 0.67, 0.64), 0.88, 0.0))
	_add_sign(origin + Vector3(0, 2.86, 3.82), "APT 4B", Color(0.98, 0.96, 0.90))

	var apt_light := OmniLight3D.new()
	apt_light.position = origin + Vector3(0, 2.82, 0)
	apt_light.light_color = Color(1.0, 0.93, 0.80)
	apt_light.light_energy = 1.9
	apt_light.omni_range = 9.5
	add_child(apt_light)

	# Blender Furniture: Bed, Study Desk, Sofa, Amp, Guitar Stand
	var bed := _spawn_glb("res://assets/models/bed_frame.glb", origin + Vector3(-2.65, 0.14, -2.25), Vector3(0, 0, 0))
	if bed != null:
		add_child(bed)
	_static_box("BedCol", Vector3(1.45, 0.65, 2.05), origin + Vector3(-2.65, 0.45, -2.25), _invisible_mat())

	var sofa := _spawn_glb("res://assets/models/sofa.glb", origin + Vector3(-2.55, 0.14, 1.05), Vector3(0, 90, 0))
	if sofa != null:
		add_child(sofa)
	_static_box("SofaCol", Vector3(0.9, 0.75, 1.9), origin + Vector3(-2.55, 0.50, 1.05), _invisible_mat())

	var desk := _spawn_glb("res://assets/models/study_desk.glb", origin + Vector3(1.65, 0.14, -2.95), Vector3(0, 0, 0))
	if desk != null:
		add_child(desk)
	_static_box("DeskCol", Vector3(1.65, 0.82, 0.82), origin + Vector3(1.65, 0.55, -2.95), _invisible_mat())

	# Optional Study Desk Experiment Toggle (hidden until player chooses to inspect)
	_make_interact_box(
		"StudyDeskInteract",
		Vector3(1.65, 1.1, 0.9),
		origin + Vector3(1.65, 0.85, -2.95),
		"[E] Toggle Python Lab Telemetry Preview",
		func(_actor: Node) -> void:
			_experiment_active = not _experiment_active
			_hud.set_experiment_visible(_experiment_active)
			if _experiment_active:
				_mode_idx = 1
				var mode: Dictionary = _chamber_modes[_mode_idx]
				_thermo.step_chamber(float(mode["env_temp"]), float(mode["h"]), bool(mode["radiation"]), 2.0)
				_hud.show_notification("Experiment telemetry ON (Python V18 Engine)")
			else:
				_hud.show_notification("Experiment telemetry hidden")
	)

	var amp := _spawn_glb("res://assets/models/tube_amp.glb", origin + Vector3(2.95, 0.14, -1.65), Vector3(0, -90, 0))
	if amp != null:
		add_child(amp)

	_home_stand_anchor = Node3D.new()
	_home_stand_anchor.position = origin + Vector3(2.95, 0.14, -0.75)
	_home_stand_anchor.rotation_degrees = Vector3(0, -70, 0)
	add_child(_home_stand_anchor)
	var stand := _spawn_glb("res://assets/models/guitar_stand.glb", Vector3.ZERO, Vector3.ZERO)
	if stand != null:
		_home_stand_anchor.add_child(stand)

	_make_interact_box(
		"HomeGuitarStand",
		Vector3(0.75, 1.3, 0.75),
		origin + Vector3(2.95, 0.75, -0.75),
		"[E] Guitar Stand",
		func(_actor: Node) -> void:
			if GameState.mission1_stage == 3 and not GameState.purchased_guitar.is_empty():
				AudioManager.play_purchase()
				GameState.complete_mission1()
				_open_dialogue("Mission 1 Complete!", [
					"You set your new %s on the stand beside your amp." % str(GameState.purchased_guitar.get("name", "guitar")),
					"Next up in AME 310: testing how temperature swings and radiation affect tuning stability!"
				])
			elif not GameState.purchased_guitar.is_empty():
				AudioManager.play_guitar_pluck(float(GameState.purchased_guitar.get("freq", 220.0)))
				_hud.show_notification("Strummed your %s!" % str(GameState.purchased_guitar.get("name", "guitar")))
			else:
				_hud.show_notification("Your guitar stand is empty. Visit Thermal Fret & Luthiery!")
	)


func _build_residential_neighbor() -> void:
	var origin := Vector3(-17.0, 0.0, -5.0)
	_static_box("ResBuilding", Vector3(8.5, 6.2, 7.5), origin + Vector3(0, 3.1, 0), _mat(Color(0.76, 0.68, 0.58), 0.88, 0.0))
	_deco_box(Vector3(8.8, 0.35, 7.8), origin + Vector3(0, 6.35, 0), _mat(Color(0.38, 0.24, 0.18), 0.82, 0.0))
	for wx in [-2.4, 0.0, 2.4]:
		for wy in [1.9, 4.3]:
			_deco_box(Vector3(1.4, 1.3, 0.08), origin + Vector3(wx, wy, 3.76), _glass_mat())
	_add_sign(origin + Vector3(0, 3.0, 3.85), "FIGUEROA COURTYARD APTS", Color(0.95, 0.94, 0.88))


func _build_guitar_store() -> void:
	var origin := Vector3(7.0, 0.0, -4.5)
	var wall_ext := _mat(Color(0.48, 0.30, 0.25), 0.86, 0.0)
	var wall_int := _mat(Color(0.84, 0.80, 0.74), 0.84, 0.0)
	var floor_wood := _mat(Color(0.42, 0.28, 0.18), 0.50, 0.0)
	var roof_mat := _mat(Color(0.20, 0.21, 0.24), 0.84, 0.0)
	var counter_mat := _mat(Color(0.28, 0.20, 0.14), 0.48, 0.0)

	# 9m x 7.5m store
	_static_box("ShopFloor", Vector3(9.0, 0.14, 7.5), origin + Vector3(0, 0.07, 0), floor_wood)
	_static_box("ShopCeiling", Vector3(9.4, 0.28, 7.9), origin + Vector3(0, 3.65, 0), roof_mat)
	_static_box("ShopBack", Vector3(9.0, 3.5, 0.24), origin + Vector3(0, 1.89, -3.63), wall_int)
	_static_box("ShopWest", Vector3(0.24, 3.5, 7.5), origin + Vector3(-4.38, 1.89, 0), wall_ext)
	_static_box("ShopEast", Vector3(0.24, 3.5, 7.5), origin + Vector3(4.38, 1.89, 0), wall_ext)

	# Storefront windows + center entrance
	_static_box("ShopFrontLBase", Vector3(3.85, 0.82, 0.24), origin + Vector3(-2.58, 0.55, 3.63), wall_ext)
	_static_box("ShopFrontLTop", Vector3(3.85, 0.82, 0.24), origin + Vector3(-2.58, 3.22, 3.63), wall_ext)
	_deco_box(Vector3(3.6, 1.96, 0.05), origin + Vector3(-2.58, 1.94, 3.63), _glass_mat())
	_static_box("ShopFrontHeader", Vector3(1.30, 1.25, 0.24), origin + Vector3(0.0, 3.00, 3.63), wall_ext)
	_static_box("ShopFrontRBase", Vector3(3.85, 0.82, 0.24), origin + Vector3(2.58, 0.55, 3.63), wall_ext)
	_static_box("ShopFrontRTop", Vector3(3.85, 0.82, 0.24), origin + Vector3(2.58, 3.22, 3.63), wall_ext)
	_deco_box(Vector3(3.6, 1.96, 0.05), origin + Vector3(2.58, 1.94, 3.63), _glass_mat())

	# Storefront awning
	_deco_box(Vector3(8.8, 0.16, 1.25), origin + Vector3(0, 2.75, 4.25), _mat(Color(0.14, 0.24, 0.34), 0.72, 0.0))

	var shop_door := HingedDoor.new()
	shop_door.name = "GuitarStoreDoor"
	shop_door.position = origin + Vector3(-0.62, 0.14, 3.63)
	add_child(shop_door)
	shop_door.setup(1.24, 2.24, 0.07, Color(0.18, 0.28, 0.36), "Guitar Store Door", -1.0)

	# Trigger area inside store to advance stage 0 -> 1
	var shop_area := Area3D.new()
	shop_area.position = origin + Vector3(0, 1.2, 1.8)
	var acol := CollisionShape3D.new()
	var ashape := BoxShape3D.new()
	ashape.size = Vector3(8.0, 2.2, 3.0)
	acol.shape = ashape
	shop_area.add_child(acol)
	shop_area.body_entered.connect(func(b: Node3D) -> void:
		if b == _player and GameState.mission1_stage == 0:
			GameState.mission1_stage = 1
			GameState.save_game()
			GameState.state_changed.emit()
	)
	add_child(shop_area)

	_static_box("ShopStep", Vector3(2.0, 0.14, 0.7), origin + Vector3(0, 0.07, 4.10), _mat(Color(0.66, 0.65, 0.62), 0.88, 0.0))
	_deco_box(Vector3(6.2, 0.72, 0.18), origin + Vector3(0, 3.36, 3.80), _mat(Color(0.08, 0.12, 0.18), 0.4, 0.2))
	_add_sign(origin + Vector3(0, 3.36, 3.92), "THERMAL FRET & LUTHIERY", Color(0.98, 0.82, 0.42))

	for lx in [-2.0, 2.0]:
		var sl := OmniLight3D.new()
		sl.position = origin + Vector3(lx, 3.15, 0.2)
		sl.light_color = Color(1.0, 0.94, 0.82)
		sl.light_energy = 2.0
		sl.omni_range = 9.5
		add_child(sl)

	# Sales counter & demo amp
	_static_box("ShopCounter", Vector3(2.8, 0.96, 0.78), origin + Vector3(2.2, 0.62, -1.2), counter_mat)
	var shop_amp := _spawn_glb("res://assets/models/tube_amp.glb", origin + Vector3(-3.45, 0.14, -2.55), Vector3(0, 35, 0))
	if shop_amp != null:
		add_child(shop_amp)

	# Shopkeeper Andrew
	_deco_box(Vector3(0.40, 0.78, 0.22), origin + Vector3(2.2, 0.53, -2.1), _mat(Color(0.18, 0.19, 0.22), 0.85, 0.0))
	_deco_box(Vector3(0.48, 0.64, 0.26), origin + Vector3(2.2, 1.24, -2.1), _mat(Color(0.20, 0.42, 0.56), 0.8, 0.0))
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.15
	sph.height = 0.30
	head.mesh = sph
	head.material_override = _mat(Color(0.84, 0.68, 0.56), 0.7, 0.0)
	head.position = origin + Vector3(2.2, 1.74, -2.1)
	add_child(head)

	_make_interact_box(
		"ShopkeeperTrigger",
		Vector3(1.2, 1.9, 1.3),
		origin + Vector3(2.2, 1.05, -1.8),
		"[E] Talk to Andrew (Master Luthier)",
		func(_actor: Node) -> void:
			if GameState.mission1_stage <= 1:
				GameState.mission1_stage = 2
				GameState.save_game()
				GameState.state_changed.emit()
				_open_dialogue("Andrew — Master Luthier", [
					"Hey %s! Looking for your first electric guitar?" % GameState.player_name,
					"Take your time browsing the wall. Inspect at least 3 different guitars to compare scale length, neck wood, and string alloy.",
					"Notice how maple, mahogany, and carbon necks each expand differently—and when you're ready, pick the one that fits your $%d budget!" % GameState.credits
				])
			elif GameState.mission1_stage == 2:
				_open_dialogue("Andrew — Master Luthier", [
					"You've inspected %d/3 guitars so far. Press [E] on any guitar on the wall to compare specs and buy one!" % mini(GameState.inspected_guitars.size(), 3)
				])
			else:
				_open_dialogue("Andrew — Master Luthier", [
					"Enjoy your new %s! Take it back to your apartment stand—and swing by the engineering labs whenever you're ready to test thermal drift." % str(GameState.purchased_guitar.get("name", "guitar"))
				])
	)

	# 4 Display Guitars (Blender GLBs + Interactive Inspect Boxes)
	var x_slots := [-2.7, -1.4, -0.1, 1.2]
	for i in range(SHOP_GUITARS.size()):
		var spec: Dictionary = SHOP_GUITARS[i]
		var gx: float = x_slots[i]
		var g_node := _spawn_glb(str(spec["glb"]), origin + Vector3(gx, 1.55, -3.32), Vector3.ZERO)
		if g_node != null:
			add_child(g_node)
		_make_interact_box(
			"Inspect_" + str(spec["id"]),
			Vector3(0.82, 1.35, 0.72),
			origin + Vector3(gx, 1.75, -3.05),
			"[E] Inspect %s ($%d)" % [str(spec["name"]), int(spec["price"])],
			func(_actor: Node) -> void:
				_open_guitar_inspect(spec)
		)


func _build_campus_cafe() -> void:
	var origin := Vector3(16.8, 0.0, -5.0)
	_static_box("CafeBuilding", Vector3(7.6, 4.2, 7.2), origin + Vector3(0, 2.1, 0), _mat(Color(0.82, 0.74, 0.62), 0.86, 0.0))
	_deco_box(Vector3(7.0, 0.16, 1.2), origin + Vector3(0, 2.7, 4.1), _mat(Color(0.62, 0.22, 0.20), 0.75, 0.0))
	_deco_box(Vector3(5.2, 1.8, 0.06), origin + Vector3(0, 1.5, 3.62), _glass_mat())
	_add_sign(origin + Vector3(0, 3.3, 3.72), "TROJAN ROASTERS CAFE", Color(0.98, 0.90, 0.72))


func _build_campus_entrance() -> void:
	var origin := Vector3(24.5, 0.0, 2.2)
	var brick := _mat(Color(0.56, 0.22, 0.18), 0.88, 0.0)
	var stone := _mat(Color(0.84, 0.80, 0.74), 0.82, 0.0)
	# Two brick gate pillars & overhead arch sign
	_static_box("CampusPillarN", Vector3(1.1, 4.4, 1.1), origin + Vector3(0, 2.2, -2.6), brick)
	_static_box("CampusPillarS", Vector3(1.1, 4.4, 1.1), origin + Vector3(0, 2.2, 2.6), brick)
	_static_box("CampusArch", Vector3(0.9, 0.9, 6.4), origin + Vector3(0, 4.65, 0), stone)
	var sign_lbl := _add_sign(origin + Vector3(-0.52, 4.65, 0), "USC ENGINEERING CAMPUS", Color(0.98, 0.84, 0.38))
	sign_lbl.rotation_degrees = Vector3(0, -90, 0)
	_static_box("CampusPlaza", Vector3(10.0, 0.14, 12.0), origin + Vector3(5.0, 0.07, 0), stone)
	_static_box("CampusStopWall", Vector3(0.4, 3.0, 14.0), origin + Vector3(9.5, 1.5, 0), brick)


func _build_background_skyline() -> void:
	var b_colors := [Color(0.56, 0.60, 0.66), Color(0.68, 0.64, 0.58), Color(0.48, 0.52, 0.58)]
	var specs := [
		Vector3(-22, 0, -18), Vector3(-6, 0, -20), Vector3(10, 0, -19), Vector3(26, 0, -18),
		Vector3(-14, 0, 22), Vector3(4, 0, 23), Vector3(20, 0, 21),
	]
	for i in range(specs.size()):
		var h := 9.0 + float((i * 3) % 7) * 1.8
		_deco_box(Vector3(10.0, h, 8.0), specs[i] + Vector3(0, h * 0.5, 0), _mat(b_colors[i % b_colors.size()], 0.88, 0.0))


func _spawn_glb(res_path: String, pos: Vector3, rot_deg: Vector3) -> Node3D:
	var packed := load(res_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst != null:
		inst.position = pos
		inst.rotation_degrees = rot_deg
	return inst


func _make_interact_box(node_name: String, size: Vector3, pos: Vector3, prompt: String, callback: Callable) -> StaticBody3D:
	var owner_node := Interactable.new()
	owner_node.name = node_name
	owner_node.prompt_text = prompt
	add_child(owner_node)
	owner_node.interacted.connect(callback)

	var body := StaticBody3D.new()
	body.position = pos
	body.set_meta("interact_owner", owner_node)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body


func _static_box(node_name: String, size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	add_child(body)
	if mat != null:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return body


func _deco_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _add_sign(pos: Vector3, text: String, color: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.text = text
	lbl.modulate = color
	lbl.font_size = 44
	lbl.pixel_size = 0.0055
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0, 0, 0, 0.85)
	add_child(lbl)
	return lbl


func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _invisible_mat() -> Material:
	return null


func _glass_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.68, 0.84, 0.94, 0.30)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.1
	return m
