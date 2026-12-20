extends Node3D

var _player: PlayerController
var _hud: WorldHUD
var _thermo: ThermoClient
var _sun: DirectionalLight3D
var _pause_panel: PanelContainer
var _pause_settings_panel: PanelContainer
var _home_stand_anchor: Node3D
var _home_guitar_node: Node3D = null
var _studio_stand_anchor: Node3D
var _studio_guitar_node: Node3D = null
var _andrew_char: StylizedCharacter
var _penkova_char: StylizedCharacter
var _active_speaker_char: StylizedCharacter = null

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
		"gear": {"body": "lp", "neck": "mahogany", "bridge": "tom", "nut": "open_nut", "tuners": "standard_tuners", "str_mat": "nickel_steel"},
		"freq": 196.00,
		"notes": "Carved mahogany body with warm sustain and rock-solid Tune-O-Matic bridge.",
	},
	{
		"id": "strat_classic",
		"name": "SoCal Stratocaster",
		"glb": "res://assets/models/guitar_strat.glb",
		"price": 340,
		"scale": "25.50\" (0.648 m)",
		"neck": "Hard Rock Maple (4.2 ppm/K)",
		"bridge": "Floating 2-Point Tremolo",
		"strings": "Nickel-Plated Steel (11.5 ppm/K)",
		"gear": {"body": "strat", "neck": "maple", "bridge": "trem", "nut": "open_nut", "tuners": "standard_tuners", "str_mat": "nickel_steel"},
		"freq": 246.94,
		"notes": "Contoured double-cut classic. Floating cavity springs couple all 6 strings when tuning.",
	},
	{
		"id": "tele_butterscotch",
		"name": "Butterscotch Telecaster",
		"glb": "res://assets/models/guitar_tele.glb",
		"price": 360,
		"scale": "25.50\" (0.648 m)",
		"neck": "Hard Rock Maple (4.2 ppm/K)",
		"bridge": "Fixed String-Through Hardtail",
		"strings": "Nickel-Plated Steel (11.5 ppm/K)",
		"gear": {"body": "strat", "neck": "maple", "bridge": "hardtail", "nut": "open_nut", "tuners": "standard_tuners", "str_mat": "nickel_steel"},
		"freq": 220.00,
		"notes": "Simple, resonant fixed hardtail bridge—very straightforward to tune and maintain.",
	},
	{
		"id": "superstrat_emerald",
		"name": "Studio Superstrat",
		"glb": "res://assets/models/guitar_superstrat.glb",
		"price": 430,
		"scale": "25.50\" (0.648 m)",
		"neck": "Roasted Maple (3.1 ppm/K)",
		"bridge": "Fixed Hardtail + Locking Tuners",
		"strings": "Stainless Steel (14.5 ppm/K)",
		"gear": {"body": "superstrat", "neck": "roasted", "bridge": "hardtail", "nut": "roller_nut", "tuners": "locking_tuners", "str_mat": "stainless"},
		"freq": 293.66,
		"notes": "Kiln-roasted maple neck and 18:1 locking tuners minimize friction and capstan slip.",
	},
	{
		"id": "flying_v_carbon",
		"name": "Aero Flying V",
		"glb": "res://assets/models/guitar_v.glb",
		"price": 480,
		"scale": "24.75\" (0.629 m)",
		"neck": "Carbon Composite (1.4 ppm/K)",
		"bridge": "Fixed String-Through Hardtail",
		"strings": "Titanium-Core Alloy (8.6 ppm/K)",
		"gear": {"body": "flyingv", "neck": "carbon", "bridge": "hardtail", "nut": "roller_nut", "tuners": "locking_tuners", "str_mat": "titanium"},
		"freq": 329.63,
		"notes": "Carbon-fiber composite neck and titanium-core strings built for extreme thermal stability.",
	},
]


func _ready() -> void:
	_setup_lighting()
	_apply_graphics_preset()
	_build_district_streets_and_landscaping()
	_build_apartment()
	_build_residential_building()
	_build_guitar_store()
	_build_cafe_and_bookstore()
	_build_teaching_studio()
	_build_upcoming_campus_buildings()
	_build_background_skyline()

	_player = PlayerController.new()
	_player.name = "Player"
	_player.position = Vector3(-11.0, 0.22, -4.0)
	add_child(_player)

	_hud = WorldHUD.new()
	_hud.name = "WorldHUD"
	add_child(_hud)
	_player.interact_prompt_changed.connect(_hud.set_prompt)
	_hud.dialogue_closed.connect(_on_modal_closed)
	_hud.inspection_closed.connect(_on_modal_closed)
	_hud.tuner_closed.connect(_on_modal_closed)
	_hud.tuner_completed.connect(_on_mission2_tuner_completed)
	_hud.tuner_retune_requested.connect(_on_tuner_retune)
	_hud.pause_requested.connect(_open_pause_menu)
	_hud.guitar_purchased.connect(_on_guitar_purchased)
	_hud.setup_minimap(_player, [
		{"label": "Apartment", "pos": Vector3(-11.0, 0.0, -5.5), "color": Color(0.35, 0.85, 0.55)},
		{"label": "Guitar Store", "pos": Vector3(7.5, 0.0, -7.5), "color": Color(0.98, 0.72, 0.25)},
		{"label": "Teaching Studio", "pos": Vector3(11.0, 0.0, 21.5), "color": Color(0.32, 0.82, 0.98)},
		{"label": "Thermal Lab (Soon)", "pos": Vector3(-5.5, 0.0, 21.5), "color": Color(0.60, 0.64, 0.70)},
		{"label": "Cryo / Materials", "pos": Vector3(-19.5, 0.0, 21.5), "color": Color(0.60, 0.64, 0.70)},
		{"label": "Venue / Aerospace", "pos": Vector3(26.0, 0.0, 18.0), "color": Color(0.60, 0.64, 0.70)},
	])

	_thermo = ThermoClient.new()
	_thermo.name = "ThermoClient"
	add_child(_thermo)
	_thermo.state_updated.connect(_on_thermo_updated)
	_thermo.mission2_updated.connect(_on_mission2_updated)
	_thermo.connection_changed.connect(_on_thermo_conn_changed)
	_thermo.check_health()

	_build_pause_menu()

	if not GameState.purchased_guitar.is_empty():
		_refresh_guitar_props(GameState.purchased_guitar)
	if _andrew_char != null:
		_andrew_char.set_track_target(_player)
	if _penkova_char != null:
		_penkova_char.set_track_target(_player)

	if not GameState.intro_seen and not ("--snapshot" in OS.get_cmdline_user_args()):
		GameState.intro_seen = true
		GameState.save_game()
		call_deferred("_play_intro")

	if "--snapshot" in OS.get_cmdline_user_args():
		call_deferred("_capture_snapshots")


func _capture_snapshots() -> void:
	_player.set_ui_locked(true)
	var cam := Camera3D.new()
	cam.fov = 72.0
	add_child(cam)
	cam.current = true
	var out_dir := ProjectSettings.globalize_path("res://").path_join("../docs/renders").simplify_path()
	var shots := [
		["godot_street_v2.png", Vector3(-4.5, 2.2, 13.8), Vector3(6.0, 2.1, -4.5)],
		["godot_studio_v2.png", Vector3(6.6, 1.9, 17.6), Vector3(11.4, 1.5, 23.8)],
		["godot_char_npc.png", Vector3(8.5, 1.55, 19.6), Vector3(9.2, 1.45, 22.8)],
	]
	for s in shots:
		cam.position = s[1]
		cam.look_at(s[2])
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(out_dir.path_join(s[0]))

	# Also capture Physical 3D Tuner UI + MathText Equation + Oscilloscope!
	_hud.open_tuner("res://assets/models/guitar_lp.glb")
	_hud.update_tuner_state({
		"strings": [
			{"idx": 0, "note": "E4", "f0": 329.6276, "freq": 325.59, "cents": -21.3, "tension": 66.66, "mu0": 0.00040, "L0": 0.62865, "in_tune": false},
			{"idx": 1, "note": "B3", "f0": 246.9417, "freq": 246.94, "cents": 0.0, "tension": 68.82, "mu0": 0.00071, "L0": 0.62865, "in_tune": true},
			{"idx": 2, "note": "G3", "f0": 195.9977, "freq": 192.85, "cents": -28.0, "tension": 64.10, "mu0": 0.00112, "L0": 0.62865, "in_tune": false},
			{"idx": 3, "note": "D3", "f0": 146.8324, "freq": 148.11, "cents": 15.0, "tension": 83.20, "mu0": 0.00238, "L0": 0.62865, "in_tune": false},
			{"idx": 4, "note": "A2", "f0": 110.0, "freq": 108.80, "cents": -19.0, "tension": 85.40, "mu0": 0.00456, "L0": 0.62865, "in_tune": false},
			{"idx": 5, "note": "E2", "f0": 82.4069, "freq": 83.60, "cents": 25.0, "tension": 79.10, "mu0": 0.00715, "L0": 0.62865, "in_tune": false},
		],
		"all_in_tune": false,
		"floating_bridge": false,
		"safeguard_note": "",
	})
	var tuner_ui := _hud.find_child("*TunerStationUI*", false, false)
	for child in _hud.get_children():
		if child is TunerStationUI:
			(child as TunerStationUI)._on_prediction_choice(true)
			break
	for _i in range(12):
		await get_tree().process_frame
	var t_img := get_viewport().get_texture().get_image()
	if t_img != null:
		t_img.save_png(out_dir.path_join("godot_tuner_ui.png"))

	# Also capture Mission 2 Completion Debrief (with Dr. Penkova)
	_hud.close_tuner()
	_on_mission2_tuner_completed()
	for _j in range(4):
		await get_tree().process_frame
	var d_img := get_viewport().get_texture().get_image()
	if d_img != null:
		d_img.save_png(out_dir.path_join("godot_m2_debrief.png"))
	get_tree().quit()


func _play_intro() -> void:
	_open_dialogue(GameState.player_name, [
		"Morning in Los Angeles—another semester of AME 310 Thermodynamics ahead, and I finally saved $%d for my first electric guitar." % GameState.credits,
		"Thermal Fret & Luthiery is right across the side street to the east. Time to head out the front door and check out their showroom."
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


func _on_thermo_conn_changed(ok: bool, msg: String) -> void:
	if not ok:
		_hud.set_tuner_offline(msg)


func _on_mission2_updated(data: Dictionary) -> void:
	_hud.update_tuner_state(data)


func _on_tuner_retune(string_index: int, delta_cents: float) -> void:
	if _thermo.connected:
		_thermo.mission2_retune(string_index, delta_cents)
	else:
		_thermo.check_health()
		_hud.set_tuner_offline("Python engine offline. Start via Play_String_Theory.bat.")


func _on_mission2_tuner_completed() -> void:
	GameState.complete_mission2()
	_open_dialogue("Dr. Anita Penkova", [
		"Well done, %s! All 6 strings are tuned within +-3.0 cents. You just verified the ideal vibrating-string relationship:" % GameState.player_name,
		"  f = (1 / 2L) * sqrt(F / mu)  [See Research Notebook [N] for full LaTeX equation, assumptions, and saved log!]",
		"Holding L and mu constant, turning a peg changes tension F, shifting pitch f proportional to sqrt(F). Remember: this is a mechanical law, NOT a thermodynamic law.",
		"Next in AME 310: we'll expose your guitar to cold, heat, and orbital vacuum to see how thermal expansion changes L and tension F!"
	], _penkova_char)


func _on_modal_closed() -> void:
	if _active_speaker_char != null:
		_active_speaker_char.set_talking(false)
		_active_speaker_char = null
	if not _pause_panel.visible and not _hud.is_modal_open():
		_player.set_ui_locked(false)


func _open_dialogue(speaker: String, lines: Array[String], npc_char: StylizedCharacter = null) -> void:
	if _active_speaker_char != null:
		_active_speaker_char.set_talking(false)
	_active_speaker_char = npc_char
	if _active_speaker_char != null:
		_active_speaker_char.set_talking(true)
	_player.set_ui_locked(true)
	_hud.open_dialogue(speaker, lines)


func _open_guitar_inspect(spec: Dictionary) -> void:
	AudioManager.play_guitar_pluck(float(spec.get("freq", 220.0)))
	GameState.record_guitar_inspected(str(spec.get("id", "")))
	_player.set_ui_locked(true)
	_hud.open_guitar_inspection(spec)


func _on_guitar_purchased(spec: Dictionary) -> void:
	_refresh_guitar_props(spec)
	_player.set_ui_locked(false)


func _refresh_guitar_props(spec: Dictionary) -> void:
	var glb_path := str(spec.get("glb", "res://assets/models/guitar_lp.glb"))
	if _home_stand_anchor != null:
		if _home_guitar_node != null:
			_home_guitar_node.queue_free()
		_home_guitar_node = _spawn_glb(glb_path, Vector3(0.0, 0.076, 0.090), Vector3(-12.0, 0.0, 0.0))
		if _home_guitar_node != null:
			_home_stand_anchor.add_child(_home_guitar_node)
	if _studio_stand_anchor != null:
		if _studio_guitar_node != null:
			_studio_guitar_node.queue_free()
		_studio_guitar_node = _spawn_glb(glb_path, Vector3(0.0, 0.076, 0.090), Vector3(-12.0, 0.0, 0.0))
		if _studio_guitar_node != null:
			_studio_stand_anchor.add_child(_studio_guitar_node)


func _apply_graphics_preset() -> void:
	var q := clampi(GameState.graphics_quality, 0, 2)
	if _sun != null:
		_sun.shadow_enabled = q >= 1
	var vp := get_viewport()
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_DISABLED if q == 0 else (Viewport.MSAA_2X if q == 1 else Viewport.MSAA_4X)


func _build_pause_menu() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.anchor_left = 0.5
	_pause_panel.anchor_right = 0.5
	_pause_panel.anchor_top = 0.5
	_pause_panel.anchor_bottom = 0.5
	_pause_panel.offset_left = -185
	_pause_panel.offset_right = 185
	_pause_panel.offset_top = -175
	_pause_panel.offset_bottom = 175
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.10, 0.16, 0.95)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	_pause_panel.add_theme_stylebox_override("panel", style)
	_pause_panel.visible = false
	_hud.add_child(_pause_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	_pause_panel.add_child(pv)

	var t := Label.new()
	t.text = "Paused"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	pv.add_child(t)

	_add_pause_btn(pv, "Resume", func() -> void:
		_pause_panel.visible = false
		_player.set_ui_locked(false)
	)
	_add_pause_btn(pv, "Settings", func() -> void:
		_pause_panel.visible = false
		_pause_settings_panel.visible = true
	)
	_add_pause_btn(pv, "Return to Apartment (Unstuck)", func() -> void:
		_pause_panel.visible = false
		_player.unstuck_to(Vector3(-11.0, 0.22, -4.0), 180.0)
		_player.set_ui_locked(false)
		_hud.show_notification("Returned to Apartment 4B.")
	)
	_add_pause_btn(pv, "Main Menu", func() -> void:
		GameState.save_game()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	_add_pause_btn(pv, "Quit Game", func() -> void:
		GameState.save_game()
		get_tree().quit()
	)

	# In-game Settings Subpanel
	_pause_settings_panel = PanelContainer.new()
	_pause_settings_panel.anchor_left = 0.5
	_pause_settings_panel.anchor_right = 0.5
	_pause_settings_panel.anchor_top = 0.5
	_pause_settings_panel.anchor_bottom = 0.5
	_pause_settings_panel.offset_left = -210
	_pause_settings_panel.offset_right = 210
	_pause_settings_panel.offset_top = -195
	_pause_settings_panel.offset_bottom = 195
	_pause_settings_panel.add_theme_stylebox_override("panel", style)
	_pause_settings_panel.visible = false
	_hud.add_child(_pause_settings_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	_pause_settings_panel.add_child(sv)

	var st := Label.new()
	st.text = "Settings"
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_font_size_override("font_size", 20)
	sv.add_child(st)

	var sens := HSlider.new()
	sens.min_value = 0.0008
	sens.max_value = 0.0060
	sens.step = 0.0002
	sens.value = GameState.mouse_sensitivity
	sv.add_child(_lbl("Mouse Sensitivity"))
	sv.add_child(sens)

	var fov := HSlider.new()
	fov.min_value = 60.0
	fov.max_value = 100.0
	fov.step = 1.0
	fov.value = GameState.fov
	sv.add_child(_lbl("Field of View"))
	sv.add_child(fov)

	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = GameState.master_volume
	sv.add_child(_lbl("Volume"))
	sv.add_child(vol)

	var gfx := OptionButton.new()
	gfx.add_item("Low (Max FPS)", 0)
	gfx.add_item("Medium (Balanced)", 1)
	gfx.add_item("High", 2)
	gfx.selected = clampi(GameState.graphics_quality, 0, 2)
	sv.add_child(_lbl("Graphics Quality"))
	sv.add_child(gfx)

	var bob := CheckButton.new()
	bob.text = "Head Bob"
	bob.button_pressed = GameState.head_bob_enabled
	sv.add_child(bob)

	var hints := CheckButton.new()
	hints.text = "Show Educational Hints"
	hints.button_pressed = GameState.show_hints
	sv.add_child(hints)

	var back := Button.new()
	back.text = "Apply & Back"
	back.custom_minimum_size = Vector2(0, 38)
	back.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameState.mouse_sensitivity = float(sens.value)
		GameState.fov = float(fov.value)
		GameState.master_volume = float(vol.value)
		GameState.graphics_quality = gfx.selected
		GameState.head_bob_enabled = bob.button_pressed
		GameState.show_hints = hints.button_pressed
		GameState.save_game()
		_apply_graphics_preset()
		_pause_settings_panel.visible = false
		_pause_panel.visible = true
	)
	sv.add_child(back)


func _add_pause_btn(parent: VBoxContainer, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(0, 36)
	b.pressed.connect(func() -> void:
		AudioManager.play_click()
		cb.call()
	)
	parent.add_child(b)


func _lbl(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	return l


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
	e.ambient_light_energy = 0.82
	e.fog_enabled = true
	e.fog_light_color = Color(0.82, 0.87, 0.92)
	e.fog_density = 0.0028
	env.environment = e
	add_child(env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-44.0, -28.0, 0.0)
	_sun.light_energy = 1.35
	_sun.light_color = Color(1.0, 0.95, 0.86)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 75.0
	add_child(_sun)


func _build_district_streets_and_landscaping() -> void:
	var grass := _mat(Color(0.28, 0.43, 0.24), 0.92, 0.0)
	var concrete := _mat(Color(0.73, 0.72, 0.69), 0.88, 0.0)
	var asphalt := _mat(Color(0.18, 0.19, 0.21), 0.90, 0.0)
	var stripe := _mat(Color(0.94, 0.82, 0.30), 0.80, 0.0)
	var crosswalk := _mat(Color(0.92, 0.92, 0.90), 0.85, 0.0)
	var dark_metal := _mat(Color(0.16, 0.18, 0.20), 0.45, 0.75)
	var wood := _mat(Color(0.46, 0.29, 0.17), 0.66, 0.0)

	# District ground (y = 0.0)
	_static_box("Ground", Vector3(110.0, 0.4, 90.0), Vector3(3.0, -0.2, 8.0), grass)

	# Main University Avenue (z = 3.0 to 10.0) & North-South Cross Street (x = -4.5 to -0.5)
	_static_box("UniversityAve", Vector3(84.0, 0.04, 7.0), Vector3(3.0, 0.02, 6.5), asphalt)
	_static_box("CrossStreet", Vector3(4.0, 0.04, 56.0), Vector3(-2.5, 0.02, 8.0), asphalt)

	# Sidewalks (y_top = 0.11; smooth step-up + curb ramps at crosswalks!)
	_static_box("NorthSidewalkW", Vector3(24.0, 0.11, 4.5), Vector3(-16.5, 0.055, 0.75), concrete)
	_static_box("NorthSidewalkE", Vector3(32.0, 0.11, 4.5), Vector3(15.5, 0.055, 0.75), concrete)
	_static_box("SouthSidewalkW", Vector3(24.0, 0.11, 4.2), Vector3(-16.5, 0.055, 12.1), concrete)
	_static_box("SouthSidewalkE", Vector3(32.0, 0.11, 4.2), Vector3(15.5, 0.055, 12.1), concrete)

	# Dashed road centerlines & crosswalks
	for x in range(-28, 34, 4):
		if x < -5 or x > 0:
			_deco_box(Vector3(1.8, 0.02, 0.14), Vector3(float(x), 0.045, 6.5), stripe)
	for z_off in [-2.0, -1.0, 0.0, 1.0, 2.0]:
		_deco_box(Vector3(1.9, 0.02, 0.42), Vector3(1.2, 0.045, 6.5 + z_off), crosswalk)
		_deco_box(Vector3(1.9, 0.02, 0.42), Vector3(-6.2, 0.045, 6.5 + z_off), crosswalk)
	for x_off in [-1.1, 0.0, 1.1]:
		_deco_box(Vector3(0.45, 0.02, 1.8), Vector3(-2.5 + x_off, 0.045, 1.5), crosswalk)
		_deco_box(Vector3(0.45, 0.02, 1.8), Vector3(-2.5 + x_off, 0.045, 11.5), crosswalk)

	# Streetlamps, Palm Trees, Broadleaf Trees, Planter Shrubs, Parked Cars, Campus Students
	for lx in [-22.0, -13.0, 3.0, 14.0, 24.0]:
		var lamp := _spawn_glb("res://assets/models/streetlamp.glb", Vector3(lx, 0.11, 2.65), Vector3.ZERO)
		if lamp != null:
			add_child(lamp)
		var palm := _spawn_glb("res://assets/models/palm_tree.glb", Vector3(lx + 2.6, 0.11, 2.45), Vector3(0.0, lx * 21.0, 0.0))
		if palm != null:
			add_child(palm)

	for px in [-16.5, 1.5, 12.2]:
		var planter := _spawn_glb("res://assets/models/planter_shrub.glb", Vector3(px, 0.11, -0.65), Vector3.ZERO)
		if planter != null:
			add_child(planter)
		_static_box("PlanterCol_" + str(px), Vector3(1.15, 0.9, 1.15), Vector3(px, 0.56, -0.65), _invisible_mat())

	for tx in [-16.0, -7.0, 7.0, 19.0]:
		var tree := _spawn_glb("res://assets/models/street_tree.glb", Vector3(tx, 0.11, 10.6), Vector3(0.0, tx * 15.0, 0.0))
		if tree != null:
			add_child(tree)

	# Ambient campus students near Cafe & Plaza
	var stu1 := StylizedCharacter.new()
	stu1.position = Vector3(19.5, 0.11, -0.4)
	stu1.rotation_degrees = Vector3(0, -35, 0)
	add_child(stu1)
	stu1.setup(Color(0.72, 0.53, 0.39), Color(0.14, 0.11, 0.09), Color(0.48, 0.16, 0.18), Color(0.92, 0.92, 0.92))
	var stu2 := StylizedCharacter.new()
	stu2.position = Vector3(26.2, 0.11, 11.2)
	stu2.rotation_degrees = Vector3(0, 155, 0)
	add_child(stu2)
	stu2.setup(Color(0.95, 0.80, 0.69), Color(0.78, 0.62, 0.30), Color(0.16, 0.42, 0.32), Color(0.20, 0.22, 0.26))

	# Parked sedans along the avenue
	for cx in [-15.5, 16.5]:
		var car := _spawn_glb("res://assets/models/parked_car.glb", Vector3(cx, 0.04, 4.15), Vector3(0.0, 0.0, 0.0))
		if car != null:
			add_child(car)
		_static_box("CarCol_" + str(cx), Vector3(4.1, 1.35, 1.8), Vector3(cx, 0.72, 4.15), _invisible_mat())

	# Sidewalk benches
	for bx in [-14.2, 13.5]:
		_static_box("BenchSeat_" + str(bx), Vector3(1.7, 0.08, 0.48), Vector3(bx, 0.52, 0.4), wood)
		_static_box("BenchBack_" + str(bx), Vector3(1.7, 0.42, 0.08), Vector3(bx, 0.76, 0.20), wood)

	# District perimeter boundaries
	_static_box("BoundW", Vector3(0.5, 4.0, 70.0), Vector3(-31.0, 2.0, 8.0), _invisible_mat())
	_static_box("BoundE", Vector3(0.5, 4.0, 70.0), Vector3(38.0, 2.0, 8.0), _invisible_mat())
	_static_box("BoundN", Vector3(72.0, 4.0, 0.5), Vector3(3.0, 2.0, -18.0), _invisible_mat())
	_static_box("BoundS", Vector3(72.0, 4.0, 0.5), Vector3(3.0, 2.0, 32.0), _invisible_mat())


func _build_apartment() -> void:
	var origin := Vector3(-11.0, 0.0, -5.5) # x in [-15.5, -6.5], z in [-9.5, -1.5]
	var wall_ext := _mat(Color(0.85, 0.79, 0.71), 0.86, 0.0)
	var wall_int := _mat(Color(0.91, 0.89, 0.84), 0.88, 0.0)
	var floor_wood := _mat(Color(0.52, 0.37, 0.24), 0.56, 0.0)
	var tile := _mat(Color(0.82, 0.83, 0.85), 0.45, 0.0)
	var roof_mat := _mat(Color(0.32, 0.24, 0.22), 0.85, 0.0)
	var trim := _mat(Color(0.24, 0.22, 0.20), 0.55, 0.1)

	# 9m x 8m cozy lived-in apartment (floor top = 0.12)
	_static_box("AptFloor", Vector3(9.0, 0.12, 8.0), origin + Vector3(0, 0.06, 0), floor_wood)
	_static_box("AptCeiling", Vector3(9.4, 0.26, 8.4), origin + Vector3(0, 3.25, 0), roof_mat)
	_static_box("AptBack", Vector3(9.0, 3.1, 0.24), origin + Vector3(0, 1.67, -3.88), wall_int)
	_static_box("AptWest", Vector3(0.24, 3.1, 8.0), origin + Vector3(-4.38, 1.67, 0), wall_ext)
	_static_box("AptEast", Vector3(0.24, 3.1, 8.0), origin + Vector3(4.38, 1.67, 0), wall_ext)

	# Front wall with doorway at x=0, z=+3.88 & window with curtains
	_static_box("AptFrontL", Vector3(3.85, 3.1, 0.24), origin + Vector3(-2.58, 1.67, 3.88), wall_ext)
	_static_box("AptFrontHeader", Vector3(1.30, 0.90, 0.24), origin + Vector3(0.0, 2.77, 3.88), wall_ext)
	_static_box("AptFrontMid", Vector3(0.95, 3.1, 0.24), origin + Vector3(1.12, 1.67, 3.88), wall_ext)
	_static_box("AptWinLow", Vector3(1.8, 0.95, 0.24), origin + Vector3(2.50, 0.60, 3.88), wall_ext)
	_static_box("AptWinTop", Vector3(1.8, 0.65, 0.24), origin + Vector3(2.50, 2.90, 3.88), wall_ext)
	_static_box("AptFrontR", Vector3(1.1, 3.1, 0.24), origin + Vector3(3.95, 1.67, 3.88), wall_ext)
	_deco_box(Vector3(1.8, 1.5, 0.04), origin + Vector3(2.50, 1.82, 3.88), _glass_mat())
	# Curtains framing window
	var curtain := _mat(Color(0.26, 0.36, 0.48), 0.92, 0.0)
	_deco_box(Vector3(0.25, 1.65, 0.08), origin + Vector3(1.70, 1.80, 3.74), curtain)
	_deco_box(Vector3(0.25, 1.65, 0.08), origin + Vector3(3.30, 1.80, 3.74), curtain)

	# Door frame & working front door (flush with sidewalk at y=0.11!)
	_deco_box(Vector3(0.08, 2.24, 0.28), origin + Vector3(-0.64, 1.24, 3.88), trim)
	_deco_box(Vector3(0.08, 2.24, 0.28), origin + Vector3(0.64, 1.24, 3.88), trim)
	var apt_door := HingedDoor.new()
	apt_door.name = "ApartmentDoor"
	apt_door.position = origin + Vector3(-0.60, 0.12, 3.88)
	add_child(apt_door)
	apt_door.setup(1.20, 2.20, 0.07, Color(0.38, 0.24, 0.15), "Apartment Door", -1.0)
	_add_sign(origin + Vector3(0, 2.86, 4.08), "APT 4B — STUDENT HOME", Color(0.98, 0.96, 0.90))

	var apt_light := OmniLight3D.new()
	apt_light.position = origin + Vector3(0, 2.85, 0)
	apt_light.light_color = Color(1.0, 0.93, 0.80)
	apt_light.light_energy = 2.0
	apt_light.omni_range = 10.5
	add_child(apt_light)

	# Area rug in living space
	_deco_box(Vector3(2.8, 0.015, 2.1), origin + Vector3(-1.4, 0.13, 1.15), _mat(Color(0.58, 0.34, 0.26), 0.95, 0.0))

	# Furniture (Blender GLBs with clean floor contact at y=0.12)
	var bed := _spawn_glb("res://assets/models/bed_frame.glb", origin + Vector3(-3.15, 0.12, -2.55), Vector3.ZERO)
	if bed != null:
		add_child(bed)
	_static_box("BedCol", Vector3(1.45, 0.65, 2.05), origin + Vector3(-3.15, 0.45, -2.55), _invisible_mat())

	var sofa := _spawn_glb("res://assets/models/sofa.glb", origin + Vector3(-3.05, 0.12, 1.15), Vector3(0, 90, 0))
	if sofa != null:
		add_child(sofa)
	_static_box("SofaCol", Vector3(0.9, 0.75, 1.9), origin + Vector3(-3.05, 0.50, 1.15), _invisible_mat())

	var shelf := _spawn_glb("res://assets/models/bookshelf.glb", origin + Vector3(-1.35, 0.12, -3.52), Vector3.ZERO)
	if shelf != null:
		add_child(shelf)
	_static_box("ShelfCol", Vector3(1.05, 1.85, 0.36), origin + Vector3(-1.35, 1.04, -3.52), _invisible_mat())

	var desk := _spawn_glb("res://assets/models/study_desk.glb", origin + Vector3(1.05, 0.12, -3.20), Vector3.ZERO)
	if desk != null:
		add_child(desk)
	_static_box("DeskCol", Vector3(1.65, 0.85, 0.82), origin + Vector3(1.05, 0.55, -3.20), _invisible_mat())

	# Optional Desk Telemetry Preview
	_make_interact_box(
		"StudyDeskInteract",
		Vector3(1.65, 1.1, 0.9),
		origin + Vector3(1.05, 0.85, -3.20),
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

	# Kitchenette nook (East-South interior corner)
	_static_box("KitchenCounter", Vector3(0.72, 0.90, 2.2), origin + Vector3(3.85, 0.57, 1.6), tile)
	_static_box("MiniFridge", Vector3(0.66, 1.35, 0.68), origin + Vector3(3.85, 0.80, 3.15), _mat(Color(0.86, 0.88, 0.90), 0.35, 0.4))

	# Guitar Corner: Amp + Upright Stand + Posters
	var amp := _spawn_glb("res://assets/models/tube_amp.glb", origin + Vector3(3.55, 0.12, -2.55), Vector3(0, -90, 0))
	if amp != null:
		add_child(amp)
	_deco_box(Vector3(0.03, 0.85, 0.62), origin + Vector3(4.24, 1.75, -1.6), _mat(Color(0.18, 0.32, 0.52), 0.6, 0.0))

	_home_stand_anchor = Node3D.new()
	_home_stand_anchor.position = origin + Vector3(3.45, 0.12, -1.55)
	_home_stand_anchor.rotation_degrees = Vector3(0, -75, 0)
	add_child(_home_stand_anchor)
	var stand := _spawn_glb("res://assets/models/guitar_stand.glb", Vector3.ZERO, Vector3.ZERO)
	if stand != null:
		_home_stand_anchor.add_child(stand)

	_make_interact_box(
		"HomeGuitarStand",
		Vector3(0.85, 1.35, 0.85),
		origin + Vector3(3.45, 0.75, -1.55),
		"[E] Guitar Stand",
		func(_actor: Node) -> void:
			if GameState.mission1_stage == 3 and not GameState.purchased_guitar.is_empty():
				AudioManager.play_purchase()
				GameState.complete_mission1()
				_open_dialogue("Mission 1 Complete!", [
					"You set your new %s onto its stand beside your amp." % str(GameState.purchased_guitar.get("name", "guitar")),
					"You just got a message from Dr. Anita Penkova: 'Welcome to AME 310! Bring your new guitar to the University Teaching Studio across University Ave for an introductory tuning lab.'"
				])
			elif not GameState.purchased_guitar.is_empty():
				AudioManager.play_guitar_pluck(float(GameState.purchased_guitar.get("freq", 220.0)))
				_hud.show_notification("Strummed your %s!" % str(GameState.purchased_guitar.get("name", "guitar")))
			else:
				_hud.show_notification("Your guitar stand is empty. Visit Thermal Fret & Luthiery!")
	)


func _build_residential_building() -> void:
	var origin := Vector3(-23.0, 0.0, -6.0)
	_static_box("ResMain", Vector3(11.0, 6.8, 8.5), origin + Vector3(0, 3.4, 0), _mat(Color(0.78, 0.68, 0.56), 0.88, 0.0))
	_deco_box(Vector3(11.4, 0.4, 8.9), origin + Vector3(0, 6.95, 0), _mat(Color(0.42, 0.24, 0.18), 0.84, 0.0))
	for wx in [-3.4, 0.0, 3.4]:
		for wy in [2.1, 4.6]:
			_deco_box(Vector3(1.6, 1.4, 0.08), origin + Vector3(wx, wy, 4.26), _glass_mat())
	_add_sign(origin + Vector3(0, 3.1, 4.35), "FIGUEROA COURTYARD APTS", Color(0.95, 0.94, 0.88))


func _build_guitar_store() -> void:
	# Large Guitar Center-inspired showroom: 14m wide x 12m deep!
	var origin := Vector3(7.5, 0.0, -7.5) # x in [0.5, 14.5], z in [-13.5, -1.5]
	var wall_ext := _mat(Color(0.46, 0.29, 0.24), 0.86, 0.0)
	var wall_int := _mat(Color(0.84, 0.80, 0.74), 0.84, 0.0)
	var slat_wood := _mat(Color(0.54, 0.36, 0.22), 0.55, 0.0)
	var floor_wood := _mat(Color(0.38, 0.25, 0.16), 0.50, 0.0)
	var roof_mat := _mat(Color(0.18, 0.20, 0.23), 0.84, 0.0)
	var counter_mat := _mat(Color(0.26, 0.19, 0.14), 0.48, 0.0)

	_static_box("ShopFloor", Vector3(14.0, 0.12, 12.0), origin + Vector3(0, 0.06, 0), floor_wood)
	_static_box("ShopCeiling", Vector3(14.4, 0.30, 12.4), origin + Vector3(0, 4.05, 0), roof_mat)
	_static_box("ShopBack", Vector3(14.0, 3.9, 0.24), origin + Vector3(0, 2.07, -5.88), wall_int)
	_static_box("ShopWest", Vector3(0.24, 3.9, 12.0), origin + Vector3(-6.88, 2.07, 0), wall_ext)
	_static_box("ShopEast", Vector3(0.24, 3.9, 12.0), origin + Vector3(6.88, 2.07, 0), wall_ext)

	# Wide glass storefront + double-wide center entry
	_static_box("ShopFrontLBase", Vector3(6.2, 0.85, 0.24), origin + Vector3(-3.88, 0.54, 5.88), wall_ext)
	_static_box("ShopFrontLTop", Vector3(6.2, 0.90, 0.24), origin + Vector3(-3.88, 3.55, 5.88), wall_ext)
	_deco_box(Vector3(5.8, 2.16, 0.05), origin + Vector3(-3.88, 2.02, 5.88), _glass_mat())
	_static_box("ShopFrontHeader", Vector3(1.56, 1.55, 0.24), origin + Vector3(0.0, 3.22, 5.88), wall_ext)
	_static_box("ShopFrontRBase", Vector3(6.2, 0.85, 0.24), origin + Vector3(3.88, 0.54, 5.88), wall_ext)
	_static_box("ShopFrontRTop", Vector3(6.2, 0.90, 0.24), origin + Vector3(3.88, 3.55, 5.88), wall_ext)
	_deco_box(Vector3(5.8, 2.16, 0.05), origin + Vector3(3.88, 2.02, 5.88), _glass_mat())
	_deco_box(Vector3(13.6, 0.18, 1.35), origin + Vector3(0, 2.92, 6.55), _mat(Color(0.14, 0.24, 0.34), 0.72, 0.0))

	var shop_door := HingedDoor.new()
	shop_door.name = "GuitarStoreDoor"
	shop_door.position = origin + Vector3(-0.74, 0.12, 5.88)
	add_child(shop_door)
	shop_door.setup(1.48, 2.32, 0.07, Color(0.18, 0.28, 0.36), "Guitar Store Door", -1.0)

	# Trigger inside store to advance stage 0 -> 1
	var shop_area := Area3D.new()
	shop_area.position = origin + Vector3(0, 1.4, 3.4)
	var acol := CollisionShape3D.new()
	var ashape := BoxShape3D.new()
	ashape.size = Vector3(12.0, 2.4, 4.0)
	acol.shape = ashape
	shop_area.add_child(acol)
	shop_area.body_entered.connect(func(b: Node3D) -> void:
		if b == _player and GameState.mission1_stage == 0:
			GameState.mission1_stage = 1
			GameState.save_game()
			GameState.state_changed.emit()
	)
	add_child(shop_area)

	_deco_box(Vector3(7.6, 0.80, 0.18), origin + Vector3(0, 3.60, 6.08), _mat(Color(0.08, 0.12, 0.18), 0.4, 0.2))
	_add_sign(origin + Vector3(0, 3.60, 6.20), "THERMAL FRET & LUTHIERY", Color(0.98, 0.82, 0.42))

	for lx in [-3.4, 3.4]:
		for lz in [-2.4, 2.4]:
			var sl := OmniLight3D.new()
			sl.position = origin + Vector3(lx, 3.55, lz)
			sl.light_color = Color(1.0, 0.94, 0.84)
			sl.light_energy = 1.85
			sl.omni_range = 10.5
			add_child(sl)

	# Section Signage inside store
	_add_sign(origin + Vector3(-2.6, 3.25, -5.70), "ELECTRIC WALL", Color(0.95, 0.84, 0.46))
	_add_sign(origin + Vector3(3.8, 3.25, -5.70), "ACOUSTIC GALLERY", Color(0.95, 0.84, 0.46))
	_add_sign(origin + Vector3(-6.70, 3.05, 1.0), "AMP & DEMO ZONE", Color(0.84, 0.90, 0.98)).rotation_degrees = Vector3(0, 90, 0)

	# Acoustic Gallery accent slat wall + 3 acoustic guitars on mounts & stands
	_deco_box(Vector3(4.6, 3.0, 0.08), origin + Vector3(3.8, 1.75, -5.72), slat_wood)
	for ax in [2.3, 3.8, 5.3]:
		var mnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(ax, 2.38, -5.66), Vector3.ZERO)
		if mnt != null:
			add_child(mnt)
		var ac := _spawn_glb("res://assets/models/guitar_acoustic.glb", origin + Vector3(ax, 1.38, -5.56), Vector3.ZERO)
		if ac != null:
			add_child(ac)

	# Electric Guitar Wall (5 Interactive Hero Guitars + Decorative Extra Row)
	var hero_x := [-5.6, -4.1, -2.6, -1.1, 0.4]
	for i in range(SHOP_GUITARS.size()):
		var spec: Dictionary = SHOP_GUITARS[i]
		var gx: float = hero_x[i]
		var mnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(gx, 2.40, -5.72), Vector3.ZERO)
		if mnt != null:
			add_child(mnt)
		var g_node := _spawn_glb(str(spec["glb"]), origin + Vector3(gx, 1.36, -5.62), Vector3.ZERO)
		if g_node != null:
			add_child(g_node)
		_make_interact_box(
			"Inspect_" + str(spec["id"]),
			Vector3(0.90, 1.50, 0.85),
			origin + Vector3(gx, 1.75, -5.25),
			"[E] Inspect %s ($%d)" % [str(spec["name"]), int(spec["price"])],
			func(_actor: Node) -> void:
				_open_guitar_inspect(spec)
		)

	# Center Showroom Islands: Pedals, Cases, Strings/Accessories Shelves
	_static_box("PedalIsland", Vector3(2.8, 0.88, 1.1), origin + Vector3(-1.5, 0.56, -0.4), counter_mat)
	for px in [-2.2, -0.8]:
		var ped := _spawn_glb("res://assets/models/pedalboard.glb", origin + Vector3(px, 1.00, -0.4), Vector3.ZERO)
		if ped != null:
			add_child(ped)

	# Accessory Shelf & Guitar Cases on West-Center
	var acc_shelf := _spawn_glb("res://assets/models/bookshelf.glb", origin + Vector3(1.8, 0.12, -0.4), Vector3(0, -90, 0))
	if acc_shelf != null:
		add_child(acc_shelf)
	_static_box("AccCol", Vector3(0.42, 1.85, 1.10), origin + Vector3(1.8, 1.04, -0.4), _invisible_mat())
	for cz in [-2.2, -1.65]:
		var gc := _spawn_glb("res://assets/models/guitar_case.glb", origin + Vector3(-6.25, 0.12, cz), Vector3(0, 90, 0))
		if gc != null:
			add_child(gc)

	# Amp & Demo Corner (West wall)
	for az in [0.2, 1.4, 2.6]:
		var amp := _spawn_glb("res://assets/models/tube_amp.glb", origin + Vector3(-6.20, 0.12, az), Vector3(0, 90, 0))
		if amp != null:
			add_child(amp)
	var demo_stand := _spawn_glb("res://assets/models/guitar_stand.glb", origin + Vector3(-4.8, 0.12, 1.6), Vector3(0, 60, 0))
	if demo_stand != null:
		add_child(demo_stand)
		var demo_g := _spawn_glb("res://assets/models/guitar_strat.glb", Vector3(0.0, 0.076, 0.090), Vector3(-12.0, 0.0, 0.0))
		if demo_g != null:
			demo_stand.add_child(demo_g)

	# Checkout & Repair Counter (East side) + Articulated Andrew NPC
	_static_box("CheckoutCounter", Vector3(1.0, 0.98, 4.2), origin + Vector3(4.2, 0.61, 0.6), counter_mat)
	_andrew_char = StylizedCharacter.new()
	_andrew_char.name = "AndrewNPC"
	_andrew_char.position = origin + Vector3(5.3, 0.12, 0.6)
	_andrew_char.rotation_degrees = Vector3(0, -90, 0)
	add_child(_andrew_char)
	_andrew_char.setup(
		Color(0.84, 0.68, 0.56),
		Color(0.32, 0.20, 0.12),
		Color(0.18, 0.36, 0.52),
		Color(0.90, 0.90, 0.88)
	)

	_make_interact_box(
		"ShopkeeperTrigger",
		Vector3(1.4, 1.9, 1.6),
		origin + Vector3(5.0, 1.05, 0.6),
		"[E] Talk to Andrew (Master Luthier)",
		func(_actor: Node) -> void:
			if GameState.mission1_stage <= 1:
				GameState.mission1_stage = 2
				GameState.save_game()
				GameState.state_changed.emit()
				_open_dialogue("Andrew — Master Luthier", [
					"Welcome to Thermal Fret & Luthiery, %s! Feel free to walk the showroom—we've got electrics on the back wall, acoustics to the right, and amps on the left." % GameState.player_name,
					"Inspect at least 3 electric guitars on the display wall to compare scale length, neck wood, bridge hardware, and string alloys.",
					"Pick whichever fits your $%d budget, then take it home to your apartment stand!" % GameState.credits
				], _andrew_char)
			elif GameState.mission1_stage == 2:
				_open_dialogue("Andrew — Master Luthier", [
					"You've checked out %d/3 guitars so far. Press [E] on any guitar along the back wall to compare specs and purchase." % mini(GameState.inspected_guitars.size(), 3)
				], _andrew_char)
			else:
				_open_dialogue("Andrew — Master Luthier", [
					"That %s is a great pick! Head back to your apartment stand—and don't forget Dr. Penkova's Teaching Studio across University Ave." % str(GameState.purchased_guitar.get("name", "guitar"))
				], _andrew_char)
	)


func _build_cafe_and_bookstore() -> void:
	var origin := Vector3(21.5, 0.0, -6.0)
	_static_box("CafeBuilding", Vector3(9.5, 4.4, 8.2), origin + Vector3(0, 2.2, 0), _mat(Color(0.82, 0.74, 0.62), 0.86, 0.0))
	_deco_box(Vector3(8.8, 0.16, 1.3), origin + Vector3(0, 2.8, 4.65), _mat(Color(0.62, 0.22, 0.20), 0.75, 0.0))
	_deco_box(Vector3(6.8, 1.9, 0.06), origin + Vector3(0, 1.6, 4.12), _glass_mat())
	_add_sign(origin + Vector3(0, 3.45, 4.22), "TROJAN ROASTERS & BOOKS", Color(0.98, 0.90, 0.72))


func _build_teaching_studio() -> void:
	# Mission 2: University Teaching Studio on South side of University Ave!
	var origin := Vector3(11.0, 0.0, 20.5) # x in [5.5, 16.5], z in [16.0, 25.0], faces North (-Z)
	var wall_ext := _mat(Color(0.56, 0.24, 0.20), 0.86, 0.0) # USC brick tone
	var wall_int := _mat(Color(0.90, 0.88, 0.85), 0.85, 0.0)
	var floor_mat := _mat(Color(0.45, 0.34, 0.24), 0.52, 0.0)
	var roof_mat := _mat(Color(0.24, 0.22, 0.22), 0.85, 0.0)

	_static_box("StudioFloor", Vector3(11.0, 0.12, 9.0), origin + Vector3(0, 0.06, 0), floor_mat)
	_static_box("StudioCeiling", Vector3(11.4, 0.28, 9.4), origin + Vector3(0, 3.75, 0), roof_mat)
	_static_box("StudioBack", Vector3(11.0, 3.6, 0.24), origin + Vector3(0, 1.92, 4.38), wall_int)
	_static_box("StudioWest", Vector3(0.24, 3.6, 9.0), origin + Vector3(-5.38, 1.92, 0), wall_ext)
	_static_box("StudioEast", Vector3(0.24, 3.6, 9.0), origin + Vector3(5.38, 1.92, 0), wall_ext)

	# North-facing front wall (door at z = -4.38)
	_static_box("StudioFrontL", Vector3(4.75, 3.6, 0.24), origin + Vector3(-3.12, 1.92, -4.38), wall_ext)
	_static_box("StudioFrontHdr", Vector3(1.50, 1.40, 0.24), origin + Vector3(0.0, 3.02, -4.38), wall_ext)
	_static_box("StudioFrontR", Vector3(4.75, 3.6, 0.24), origin + Vector3(3.12, 1.92, -4.38), wall_ext)
	_deco_box(Vector3(3.0, 1.7, 0.06), origin + Vector3(-3.12, 1.95, -4.38), _glass_mat())
	_deco_box(Vector3(3.0, 1.7, 0.06), origin + Vector3(3.12, 1.95, -4.38), _glass_mat())

	var studio_door := HingedDoor.new()
	studio_door.name = "TeachingStudioDoor"
	studio_door.position = origin + Vector3(-0.68, 0.12, -4.38)
	add_child(studio_door)
	studio_door.setup(1.36, 2.28, 0.07, Color(0.24, 0.20, 0.18), "Teaching Studio Door", 1.0)

	var sign := _add_sign(origin + Vector3(0, 3.25, -4.60), "UNIVERSITY TEACHING STUDIO (M2)", Color(0.98, 0.86, 0.44))
	sign.rotation_degrees = Vector3(0, 180, 0)

	# Concrete patio walkway connecting SouthSidewalk (z=14.2) to Studio door (z=16.12)
	_static_box("StudioWalk", Vector3(3.6, 0.11, 2.2), Vector3(origin.x, 0.055, 15.1), _mat(Color(0.73, 0.72, 0.69), 0.88, 0.0))

	for lx in [-2.8, 2.8]:
		var sl := OmniLight3D.new()
		sl.position = origin + Vector3(lx, 3.3, 0)
		sl.light_color = Color(1.0, 0.96, 0.88)
		sl.light_energy = 1.9
		sl.omni_range = 10.5
		add_child(sl)

	# Teaching Board (dark slate + crisp MathText PNG Sprite3D + variable key)
	_deco_box(Vector3(4.2, 1.8, 0.08), origin + Vector3(0.0, 2.05, 4.22), _mat(Color(0.08, 0.13, 0.18), 0.55, 0.0))
	var eq_tex := load("res://assets/equations/eq_ideal_string.png") as Texture2D
	if eq_tex != null:
		var eq_sp := Sprite3D.new()
		eq_sp.texture = eq_tex
		eq_sp.pixel_size = 0.0014
		eq_sp.position = origin + Vector3(-0.65, 2.22, 4.15)
		eq_sp.rotation_degrees = Vector3(0, 180, 0)
		add_child(eq_sp)
	var wb_lbl := _add_sign(origin + Vector3(1.05, 2.05, 4.15), "IDEAL STRING MODEL\nf: Frequency (Hz)\nL: Vibrating Length (m)\nF: Tension (N)\nμ: Linear Density (kg/m)", Color(0.84, 0.92, 0.98))
	wb_lbl.rotation_degrees = Vector3(0, 180, 0)
	wb_lbl.pixel_size = 0.0036

	# Dr. Anita Penkova's Instructor Workstation, Bookshelf, Instruments & Posters
	var inst_desk := _spawn_glb("res://assets/models/study_desk.glb", origin + Vector3(-3.6, 0.12, 2.5), Vector3(0, 180, 0))
	if inst_desk != null:
		add_child(inst_desk)
	_static_box("StudioDeskCol", Vector3(1.65, 0.85, 0.82), origin + Vector3(-3.6, 0.55, 2.5), _invisible_mat())
	var inst_stool := _spawn_glb("res://assets/models/lab_stool.glb", origin + Vector3(-3.6, 0.12, 3.3), Vector3.ZERO)
	if inst_stool != null:
		add_child(inst_stool)

	var studio_shelf := _spawn_glb("res://assets/models/bookshelf.glb", origin + Vector3(-4.95, 0.12, -1.2), Vector3(0, 90, 0))
	if studio_shelf != null:
		add_child(studio_shelf)
	_static_box("StudioShelfCol", Vector3(0.42, 1.85, 1.1), origin + Vector3(-4.95, 1.04, -1.2), _invisible_mat())

	# Scientific Rolling Oscilloscope Cart + Studio Amp + Lab Stools + Wall Posters
	var osc_cart := _spawn_glb("res://assets/models/oscilloscope_cart.glb", origin + Vector3(3.1, 0.12, 2.4), Vector3(0, 180, 0))
	if osc_cart != null:
		add_child(osc_cart)
	_static_box("OscCol", Vector3(0.75, 1.15, 0.55), origin + Vector3(3.1, 0.70, 2.4), _invisible_mat())

	var bench_stool := _spawn_glb("res://assets/models/lab_stool.glb", origin + Vector3(1.4, 0.12, 1.35), Vector3.ZERO)
	if bench_stool != null:
		add_child(bench_stool)

	var st_amp := _spawn_glb("res://assets/models/tube_amp.glb", origin + Vector3(4.65, 0.12, 1.6), Vector3(0, -90, 0))
	if st_amp != null:
		add_child(st_amp)

	var ref_mnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(4.95, 2.35, -0.5), Vector3(0, -90, 0))
	if ref_mnt != null:
		add_child(ref_mnt)
	var ref_g := _spawn_glb("res://assets/models/guitar_acoustic.glb", origin + Vector3(4.82, 1.35, -0.5), Vector3(0, -90, 0))
	if ref_g != null:
		add_child(ref_g)

	# Framed Lab Posters on East/West walls
	_deco_box(Vector3(0.04, 1.1, 0.85), origin + Vector3(-5.22, 2.05, 0.8), _mat(Color(0.16, 0.30, 0.48), 0.5, 0.0))
	_deco_box(Vector3(0.04, 1.1, 0.85), origin + Vector3(5.22, 2.05, -2.2), _mat(Color(0.56, 0.24, 0.20), 0.5, 0.0))

	# Dr. Anita Penkova NPC (Articulated StylizedCharacter + Head Tracking + Talk Anim)
	_penkova_char = StylizedCharacter.new()
	_penkova_char.name = "PenkovaNPC"
	_penkova_char.position = origin + Vector3(-1.8, 0.12, 2.3)
	_penkova_char.rotation_degrees = Vector3(0, 170, 0)
	add_child(_penkova_char)
	_penkova_char.setup(
		Color(0.90, 0.75, 0.65),
		Color(0.22, 0.16, 0.12),
		Color(0.92, 0.93, 0.95), # Lab coat / academic blazer
		Color(0.46, 0.18, 0.22)  # Cardinal shirt
	)

	_make_interact_box(
		"PenkovaTrigger",
		Vector3(1.3, 1.9, 1.3),
		origin + Vector3(-1.8, 1.05, 2.1),
		"[E] Speak with Dr. Anita Penkova",
		func(_actor: Node) -> void:
			if GameState.mission1_stage < 4:
				_open_dialogue("Dr. Anita Penkova", [
					"Hi %s! Finish picking up your first guitar from Thermal Fret & Luthiery and placing it on your apartment stand first, then come right back here for our tuning lab." % GameState.player_name
				], _penkova_char)
			elif GameState.mission2_stage <= 1:
				GameState.mission2_stage = 2
				GameState.save_game()
				GameState.state_changed.emit()
				_open_dialogue("Dr. Anita Penkova", [
					"Welcome to the Teaching Studio, %s! Glad you brought your %s." % [GameState.player_name, str(GameState.purchased_guitar.get("name", "guitar"))],
					"Before we heat or cool any instrument in AME 310, we need to understand how tension, vibrating length, and linear mass density govern pitch.",
					"Step up to the Guitar Workbench beside me and press [E]. Pluck a string, predict what tension changes do, and rotate the 3D pegs until all 6 strings are in tune!"
				], _penkova_char)
			elif GameState.mission2_stage == 2:
				_open_dialogue("Dr. Anita Penkova", [
					"Step over to the Guitar Workbench [E] next to the oscilloscope cart and tune all 6 strings within +-3.0 cents."
				], _penkova_char)
			else:
				_open_dialogue("Dr. Anita Penkova", [
					"Great work on Mission 2! Press [N] anytime to review your Research Notebook and equations. Our upcoming thermal labs will test how temperature shifts tension F."
				], _penkova_char)
	)

	# Tuning Station Workbench + Purchased Guitar Stand
	_static_box("TuningWorkbench", Vector3(2.2, 0.88, 1.0), origin + Vector3(1.4, 0.56, 2.3), _mat(Color(0.32, 0.24, 0.18), 0.5, 0.0))
	_studio_stand_anchor = Node3D.new()
	_studio_stand_anchor.position = origin + Vector3(1.4, 1.00, 2.3)
	_studio_stand_anchor.rotation_degrees = Vector3(0, 180, 0)
	add_child(_studio_stand_anchor)
	var st_stand := _spawn_glb("res://assets/models/guitar_stand.glb", Vector3.ZERO, Vector3.ZERO)
	if st_stand != null:
		_studio_stand_anchor.add_child(st_stand)

	_make_interact_box(
		"TuningStationTrigger",
		Vector3(2.2, 1.5, 1.3),
		origin + Vector3(1.4, 1.15, 2.1),
		"[E] Use Guitar Tuning Station",
		func(_actor: Node) -> void:
			if GameState.mission1_stage < 4:
				_hud.show_notification("Buy your first guitar and place it at home first (Mission 1).")
				return
			if GameState.mission2_stage < 2:
				GameState.mission2_stage = 2
				GameState.save_game()
				GameState.state_changed.emit()
			var glb_path := str(GameState.purchased_guitar.get("glb", "res://assets/models/guitar_lp.glb"))
			var gear: Dictionary = GameState.purchased_guitar.get("gear", {})
			_player.set_ui_locked(true)
			_hud.open_tuner(glb_path)
			_thermo.mission2_start(gear)
	)


func _build_upcoming_campus_buildings() -> void:
	var brick := _mat(Color(0.54, 0.22, 0.19), 0.88, 0.0)
	var stone := _mat(Color(0.84, 0.80, 0.74), 0.82, 0.0)
	var slate := _mat(Color(0.32, 0.38, 0.46), 0.84, 0.0)

	# Thermal Engineering & Cryo Lab (South-Center)
	_static_box("ThermalLabBldg", Vector3(11.0, 5.2, 8.5), Vector3(-5.5, 2.6, 20.5), slate)
	_add_sign(Vector3(-5.5, 3.2, 16.1), "THERMAL & CRYO LAB\n[Upcoming Missions 3-4]", Color(0.85, 0.92, 1.0)).rotation_degrees = Vector3(0, 180, 0)

	# Materials Science & Luthiery Forge (South-West)
	_static_box("MaterialsBldg", Vector3(10.0, 4.8, 8.5), Vector3(-19.5, 2.4, 20.5), _mat(Color(0.42, 0.44, 0.40), 0.86, 0.0))
	_add_sign(Vector3(-19.5, 3.0, 16.1), "MATERIALS SCIENCE LAB\n[Upcoming Mission 8]", Color(0.90, 0.92, 0.85)).rotation_degrees = Vector3(0, 180, 0)

	# Acoustics & Performance Venue (South-East)
	_static_box("VenueBldg", Vector3(10.0, 5.4, 8.5), Vector3(24.5, 2.7, 20.5), _mat(Color(0.24, 0.26, 0.32), 0.82, 0.0))
	_add_sign(Vector3(24.5, 3.2, 16.1), "ACOUSTIC PERFORMANCE HALL\n[Upcoming Mission 6]", Color(0.98, 0.84, 0.52)).rotation_degrees = Vector3(0, 180, 0)

	# USC Campus Entrance Arch & Aerospace Wing (East end of University Ave)
	var gate := Vector3(31.0, 0.0, 6.5)
	_static_box("CampusPillarN", Vector3(1.1, 4.5, 1.1), gate + Vector3(0, 2.25, -2.8), brick)
	_static_box("CampusPillarS", Vector3(1.1, 4.5, 1.1), gate + Vector3(0, 2.25, 2.8), brick)
	_static_box("CampusArch", Vector3(0.9, 0.9, 6.8), gate + Vector3(0, 4.75, 0), stone)
	_add_sign(gate + Vector3(-0.55, 4.75, 0), "USC ENGINEERING CAMPUS", Color(0.98, 0.84, 0.38)).rotation_degrees = Vector3(0, -90, 0)
	_static_box("AerospaceWing", Vector3(6.5, 6.0, 12.0), gate + Vector3(4.5, 3.0, 0), slate)
	_add_sign(gate + Vector3(1.1, 3.5, 0), "AEROSPACE & ORBITAL WING\n[Upcoming Missions 7 & 9]", Color(0.82, 0.92, 1.0)).rotation_degrees = Vector3(0, -90, 0)


func _build_background_skyline() -> void:
	var b_colors := [Color(0.56, 0.60, 0.66), Color(0.68, 0.64, 0.58), Color(0.48, 0.52, 0.58)]
	var specs := [
		Vector3(-28, 0, -20), Vector3(-12, 0, -22), Vector3(4, 0, -22), Vector3(20, 0, -20), Vector3(36, 0, -18),
		Vector3(-26, 0, 34), Vector3(-6, 0, 35), Vector3(12, 0, 35), Vector3(28, 0, 34),
	]
	for i in range(specs.size()):
		var h := 10.0 + float((i * 3) % 7) * 2.0
		_deco_box(Vector3(11.0, h, 8.0), specs[i] + Vector3(0, h * 0.5, 0), _mat(b_colors[i % b_colors.size()], 0.88, 0.0))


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
