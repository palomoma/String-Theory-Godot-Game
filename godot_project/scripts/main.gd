extends Node3D

var _player: PlayerController
var _hud: WorldHUD
var _thermo: ThermoClient
var _sun: DirectionalLight3D
var _world_env: WorldEnvironment
var _day_night: DayNightCycle
var _street_lights: Array[OmniLight3D] = []
var _free_play_ui: FreePlayUI
var _pause_panel: PanelContainer
var _pause_settings_panel: PanelContainer
var _home_stand_anchor: Node3D
var _home_case_anchor: Node3D
var _home_case_interact: StaticBody3D = null
var _home_stand_interact: StaticBody3D = null
var _checkout_case_anchor: Node3D
var _checkout_pickup: StaticBody3D = null
var _studio_stand_anchor: Node3D
var _studio_pickup: StaticBody3D = null
var _studio_setup: StaticBody3D = null
var _apt_door: SlidingDoor = null
var _shop_door: SlidingDoor = null
var _studio_door: SlidingDoor = null
var _case_prop: Node3D = null
var _case_lid: Node3D = null
var _guitar_prop: Node3D = null
var _guitar_prop_spec_sig: String = ""
var _handling_item: bool = false
var _move_tween: Tween = null
var _guide_beacon: Node3D = null
var _guide_phase: float = 0.0
var _andrew_char: StylizedCharacter
var _penkova_char: StylizedCharacter
var _katrina_char: StylizedCharacter
var _stephanie_char: StylizedCharacter
var _active_speaker_char: StylizedCharacter = null
var _shop_catalog: Array[Dictionary] = []
var _thermal_anchors: Dictionary = {}
var _mounted_lab := 0
var _campus_lab_bounds: Dictionary = {}
var _mat_cache: Dictionary = {}
var _glass_mat_cached: StandardMaterial3D = null
var _fountain_jet: MeshInstance3D = null
var _fountain_jets: Array[MeshInstance3D] = []
const STUDIO_ORIGIN := Vector3(16.0, 0.0, 20.8)
var _fp_arms: Node3D = null
var _pbr_cache: Dictionary = {}
var _water_shader_mat: ShaderMaterial = null
var _nav_dots: Array[MeshInstance3D] = []
var _aerial_menu_cam: Camera3D = null
var _aerial_orbit_t: float = 0.0
var _wake_skip_pressed: bool = false

func _stand_pose() -> Transform3D:
	# Bottom centered in lower cradles (z=+0.112), back leaning -12 deg to kiss foam BackYoke cleanly
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(-12.0), 0.0, 0.0)), Vector3(0.0, 0.064, 0.112))


func _case_guitar_pose() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, 0.04))

var _chamber_modes: Array[Dictionary] = [
	{"name": "Room 20°C", "env_temp": 20.0, "h": 12.0, "radiation": false},
	{"name": "Desert +45°C", "env_temp": 45.0, "h": 45.0, "radiation": false},
]
var _mode_idx: int = 0
var _poll_timer: float = 0.0
var _experiment_active: bool = false


func _ready() -> void:
	_shop_catalog = GuitarCatalog.build_shop_catalog()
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

	if GameState.aerial_menu_preview:
		GameState.aerial_menu_preview = false
		_aerial_menu_cam = Camera3D.new()
		_aerial_menu_cam.fov = 58.0
		_aerial_menu_cam.position = Vector3(22.0, 22.5, 28.0)
		add_child(_aerial_menu_cam)
		_aerial_menu_cam.look_at(Vector3(2.0, 2.0, 4.0), Vector3.UP)
		_aerial_menu_cam.current = true
		return

	_player = PlayerController.new()
	_player.name = "Player"
	_player.position = Vector3(-11.0, 0.22, -4.0)
	add_child(_player)

	_hud = WorldHUD.new()
	_hud.name = "WorldHUD"
	add_child(_hud)
	_player.interact_prompt_changed.connect(_hud.set_prompt)
	_player.bed_state_changed.connect(_on_bed_state_changed)
	_hud.dialogue_closed.connect(_on_modal_closed)
	_hud.inspection_closed.connect(_on_modal_closed)
	_hud.modal_opened.connect(func() -> void:
		if _player != null:
			_player.set_ui_locked(true)
	)
	_hud.tuner_closed.connect(_on_modal_closed)
	_hud.tuner_completed.connect(_on_mission2_tuner_completed)
	_hud.thermal_completed.connect(GameState.log_thermal_experiment)
	_hud.tuner_retune_requested.connect(_on_tuner_retune)
	_hud.pause_requested.connect(_open_pause_menu)
	_hud.guitar_purchased.connect(_on_guitar_purchased)
	_hud.custom_setup_applied.connect(_on_custom_setup_applied)
	_hud.setup_minimap(_player, [
		{"label": "Apartment", "pos": Vector3(-11.0, 0.0, -5.5), "color": Color(0.35, 0.85, 0.55)},
		{"label": "Guitar Store (M1)", "pos": Vector3(10.5, 0.0, -9.0), "color": Color(0.98, 0.72, 0.25)},
		{"label": "Epstein Plaza", "pos": Vector3(1.5, 0.0, 18.2), "color": Color(0.86, 0.28, 0.26)},
		{"label": "Vivian Hall (M2)", "pos": STUDIO_ORIGIN, "color": Color(0.32, 0.82, 0.98)},
		{"label": "Olin Hall (M3-5)", "pos": Vector3(-15.0, 0.0, 18.2), "color": Color(0.60, 0.64, 0.70)},
		{"label": "Research Offices", "pos": Vector3(-1.5, 0.0, 33.8), "color": Color(0.92, 0.62, 0.72)},
		{"label": "Tutor Hall (M8/10)", "pos": Vector3(-14.5, 0.0, 34.0), "color": Color(0.60, 0.64, 0.70)},
		{"label": "Stage (M6 & Gig)", "pos": Vector3(17.5, 0.0, 35.0), "color": Color(0.80, 0.69, 0.52)},
		{"label": "Aerospace (M7/9)", "pos": Vector3(31.2, 0.0, 6.5), "color": Color(0.61, 0.75, 0.95)},
	])

	_thermo = ThermoClient.new()
	_thermo.name = "ThermoClient"
	add_child(_thermo)
	_thermo.state_updated.connect(_on_thermo_updated)
	_thermo.mission2_updated.connect(_on_mission2_updated)
	_thermo.connection_changed.connect(_on_thermo_conn_changed)
	_thermo.check_health()

	_build_pause_menu()
	_setup_guide_beacon()

	_refresh_guitar_props(GameState.purchased_guitar)
	if _andrew_char != null:
		_andrew_char.set_track_target(_player)
	if _penkova_char != null:
		_penkova_char.set_track_target(_player)
	if _katrina_char != null:
		_katrina_char.set_track_target(_player)
	if _stephanie_char != null:
		_stephanie_char.set_track_target(_player)

	if GameState.pending_wake_intro and not ("--snapshot" in OS.get_cmdline_user_args()):
		call_deferred("_play_wake_intro_sequence")
	elif GameState.spawn_in_bed and not ("--snapshot" in OS.get_cmdline_user_args()):
		GameState.spawn_in_bed = false
		_player.enter_bed_mode(Vector3(-14.15, 0.12, -8.45), Vector3(-12.95, 0.22, -7.85))
	elif not GameState.intro_seen and not ("--snapshot" in OS.get_cmdline_user_args()):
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
		["godot_street_v3.png", Vector3(-4.5, 2.2, 13.8), Vector3(10.0, 2.1, -4.5)],
		["godot_store_v3.png", Vector3(10.5, 2.0, -3.5), Vector3(10.5, 1.5, -15.5)],
		["godot_andrew_v3.png", Vector3(13.8, 1.55, -7.0), Vector3(16.8, 1.35, -7.0)],
		["godot_studio_v3.png", Vector3(6.8, 1.85, 18.0), Vector3(10.8, 1.45, 23.8)],
		["godot_penkova_v3.png", Vector3(9.2, 1.52, 20.5), Vector3(9.2, 1.35, 23.0)],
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

	# Preview open guitar case with purchased custom guitar inside apartment
	var sample_spec := _shop_catalog[1].duplicate(true)
	GameState.purchased_guitar = sample_spec
	GameState.guitar_location = GameState.GuitarLocation.OPEN_CASE
	GameState.ownership_phase = 3
	_refresh_guitar_props(sample_spec)
	cam.position = Vector3(-9.2, 1.45, -5.6)
	cam.look_at(Vector3(-8.2, 0.25, -7.0))
	for _k in range(4):
		await get_tree().process_frame
	var case_img := get_viewport().get_texture().get_image()
	if case_img != null:
		case_img.save_png(out_dir.path_join("godot_apt_case.png"))

	# Preview 3D Customization Workbench
	_hud.open_customizer("buy_custom", sample_spec)
	for _m in range(6):
		await get_tree().process_frame
	var cust_img := get_viewport().get_texture().get_image()
	if cust_img != null:
		cust_img.save_png(out_dir.path_join("godot_customizer_ui.png"))
	_hud.close_customizer()

	# Capture Physical 3D Tuner UI + rotate Peg 0 by 120 deg to prove NO peg detachment!
	_hud.open_tuner(sample_spec)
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
		"floating_bridge": true,
		"safeguard_note": "",
	})
	for child in _hud.get_children():
		if child is TunerStationUI:
			var tui := child as TunerStationUI
			tui._on_prediction_choice(true)
			tui._turn_peg(0, 42.0)
			tui._turn_peg(1, -24.0)
			break
	for _i in range(14):
		await get_tree().process_frame
	var t_img := get_viewport().get_texture().get_image()
	if t_img != null:
		t_img.save_png(out_dir.path_join("godot_tuner_peg_fixed.png"))
	get_tree().quit()


func _play_intro() -> void:
	_open_dialogue(GameState.player_name, [
		"Morning in Los Angeles: another semester of AME 310 Thermodynamics ahead, and I finally saved $%d for my first electric guitar." % GameState.credits,
		"Thermal Fret & Luthiery is right across the side street to the east. Time to head out the front door and check out their showroom."
	])


func _on_bed_state_changed(in_bed: bool) -> void:
	if in_bed:
		_hud.set_prompt("Lying in Bed  ·  [Mouse] Look Around  ·  [E / Space] Get Up")
	else:
		_hud.set_prompt("")
		if not GameState.intro_seen:
			GameState.intro_seen = true
			GameState.save_game()
			call_deferred("_play_intro")


func _play_wake_intro_sequence() -> void:
	_player.set_ui_locked(true)
	_hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_wake_skip_pressed = false

	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.position = Vector3(14.0, 23.0, 28.0)
	add_child(cam)
	cam.look_at(Vector3(-2.0, 1.8, 3.0), Vector3.UP)
	cam.current = true

	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)

	var lid := ColorRect.new()
	lid.set_anchors_preset(Control.PRESET_FULL_RECT)
	lid.color = Color(0.02, 0.03, 0.06, 0.0)
	lid.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(lid)

	var quote_box := CenterContainer.new()
	quote_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	quote_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(quote_box)

	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 12)
	quote_box.add_child(qv)

	var quote_lbl := Label.new()
	quote_lbl.custom_minimum_size = Vector2(760, 0)
	quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote_lbl.add_theme_font_size_override("font_size", 26)
	quote_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.99, 0.0))
	qv.add_child(quote_lbl)

	var attr_lbl := Label.new()
	attr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	attr_lbl.add_theme_font_size_override("font_size", 15)
	attr_lbl.add_theme_color_override("font_color", Color(0.45, 0.85, 0.98, 0.0))
	qv.add_child(attr_lbl)

	var skip_lbl := Label.new()
	skip_lbl.text = "Click or press [Space] to continue"
	skip_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	skip_lbl.offset_top = -42
	skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_lbl.add_theme_font_size_override("font_size", 13)
	skip_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92, 0.55))
	layer.add_child(skip_lbl)

	lid.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_wake_skip_pressed = true
	)

	# 1. Smoothly swoop down from aerial town view into Apartment 4B bed POV
	var pillow_pos := Vector3(-14.15, 0.86, -8.45)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cam, "position", Vector3(-11.0, 9.5, -5.5), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(cam, "rotation_degrees", Vector3(-58.0, -35.0, 0.0), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "fov", 74.0, 2.8)
	await tw.finished

	if not _wake_skip_pressed:
		var tw2 := create_tween().set_parallel(true)
		tw2.tween_property(cam, "position", pillow_pos, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw2.tween_property(cam, "rotation_degrees", Vector3(76.0, -145.0, 0.0), 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw2.tween_property(lid, "color:a", 0.94, 0.85).set_delay(0.65)
		await tw2.finished

	# 2. Regaining consciousness: 2 slow eyelid blinks staring up at the bedroom ceiling
	cam.position = pillow_pos
	cam.rotation_degrees = Vector3(78.0, -145.0, 0.0)
	if not _wake_skip_pressed:
		var blink := create_tween()
		blink.tween_property(lid, "color:a", 0.35, 0.45)
		blink.tween_property(lid, "color:a", 0.88, 0.28)
		blink.tween_property(lid, "color:a", 0.48, 0.65)
		await blink.finished

	# 3. Unknown random quotes fade in before Character Customization
	var quotes := [
		["\"Everything in the universe is vibrating, even when you think it's standing still.\"", "Unknown"],
		["\"Tension is a promise. Temperature is how the world tests whether you can keep it.\"", "Unknown"],
		["\"Heat is just motion you forgot to count.\"", "Unknown"],
		["\"Every wire remembers the cold it survived and the fire that shaped it.\"", "Unknown"],
		["\"Wake up. Your strings are already drifting.\"", "Unknown"],
		["\"Before you play a single note, physics is already tuning the room.\"", "Unknown"],
	]
	quotes.shuffle()
	for qi in range(2):
		if _wake_skip_pressed:
			break
		var q: Array = quotes[qi]
		quote_lbl.text = q[0]
		attr_lbl.text = q[1]
		AudioManager.play_guitar_pluck(196.0 if qi == 0 else 246.94, 0.25)
		var qt := create_tween().set_parallel(true)
		qt.tween_property(quote_lbl, "theme_override_colors/font_color:a", 1.0, 0.65)
		qt.tween_property(attr_lbl, "theme_override_colors/font_color:a", 1.0, 0.65)
		await qt.finished
		for _w in range(24):
			if _wake_skip_pressed or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER):
				_wake_skip_pressed = true
				break
			await get_tree().create_timer(0.08).timeout
		var qout := create_tween().set_parallel(true)
		qout.tween_property(quote_lbl, "theme_override_colors/font_color:a", 0.0, 0.45)
		qout.tween_property(attr_lbl, "theme_override_colors/font_color:a", 0.0, 0.45)
		await qout.finished

	GameState.pending_wake_intro = false
	layer.queue_free()
	cam.queue_free()
	get_tree().change_scene_to_file("res://scenes/character_creator.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if _hud != null and _hud.is_modal_open():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		if not GameState.purchased_guitar.is_empty() and (GameState.mission1_stage >= 4 or GameState.sandbox_mode):
			if GameState.guitar_location == GameState.GuitarLocation.CARRY_GUITAR:
				GameState.move_guitar(GameState.GuitarLocation.HOME_STAND)
				_refresh_guitar_props(GameState.purchased_guitar, true)
				_hud.show_notification("Holstered %s onto your home stand." % str(GameState.purchased_guitar.get("name", "guitar")))
			else:
				GameState.move_guitar(GameState.GuitarLocation.CARRY_GUITAR)
				AudioManager.play_guitar_pluck(float(GameState.purchased_guitar.get("freq", 220.0)), float(GameState.purchased_guitar.get("brightness", 0.5)))
				_refresh_guitar_props(GameState.purchased_guitar, true)
				_hud.show_notification("Holding %s!" % str(GameState.purchased_guitar.get("name", "guitar")))
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _aerial_menu_cam != null:
		_aerial_orbit_t += delta * 0.09
		var r := 32.0
		_aerial_menu_cam.position = Vector3(2.0 + sin(_aerial_orbit_t) * r, 22.5, 4.0 + cos(_aerial_orbit_t) * r)
		_aerial_menu_cam.look_at(Vector3(2.0, 2.0, 4.0), Vector3.UP)
		return
	if _player != null and _player.is_in_bed():
		_hud.set_prompt("Lying in Bed  ·  [Mouse] Look Around  ·  [E / Space] Get Up")
	_update_world_guidance(delta)
	if not _fountain_jets.is_empty():
		var t := Time.get_ticks_msec() * 0.0045
		for ji in range(_fountain_jets.size()):
			var j := _fountain_jets[ji]
			if j != null:
				var ph := t + float(ji) * 0.65
				j.scale = Vector3(0.96 + 0.08 * cos(ph * 1.3), 0.88 + 0.18 * sin(ph), 0.96 + 0.08 * sin(ph * 1.3))
	elif _fountain_jet != null:
		var t := Time.get_ticks_msec() * 0.004
		var sc := 0.92 + 0.14 * sin(t)
		_fountain_jet.scale = Vector3(1.0 + 0.06 * cos(t * 1.4), sc, 1.0 + 0.06 * sin(t * 1.4))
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
		var recovery := "Reload the page to reconnect." if OS.has_feature("web") else "Start via Play_String_Theory.bat."
		_hud.set_tuner_offline("Python engine offline. " + recovery)


func _on_mission2_tuner_completed() -> void:
	GameState.complete_mission2()
	_open_dialogue("Dr. Anita Penkova", [
		"Well done, %s! All 6 strings are tuned within +-3.0 cents. You just verified the ideal vibrating-string relationship:" % GameState.player_name,
		"  f = (1 / 2L) * sqrt(F / mu)  [See Research Notebook [N] for full LaTeX equation, assumptions, and saved log!]",
		"Holding L and mu constant, turning a peg changes tension F, shifting pitch f proportional to sqrt(F). Remember: this is a mechanical law, NOT a thermodynamic law.",
		# Clear dialogue guidance to Room 101 & Olin Hall
	"Lift your guitar from the cradle and head to Olin Hall (M3 to M5), or visit Katrina in Room 101 and Stephanie in Room 102 at the Research Offices on Bloom Walk."
	], _penkova_char)


func _on_modal_closed() -> void:
	if _mounted_lab != 0 and not _hud.is_modal_open():
		_mounted_lab = 0
		_move_instrument(_guitar_prop, _player.get_held_anchor(), _held_guitar_pose(), .43, .07, func() -> void:
			_player.set_ui_locked(false)
		)
		return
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
	if GameState.sandbox_mode:
		_hud.show_notification("Holding %s! Press [F] anytime to holster/hold." % str(spec.get("name", "guitar")))
	else:
		_hud.show_notification("Purchased %s! Pick up your hardshell case on the counter beside Andrew [E]." % str(spec.get("name", "guitar")))
	_player.set_ui_locked(false)


func _on_custom_setup_applied(spec: Dictionary) -> void:
	_guitar_prop_spec_sig = ""
	_refresh_guitar_props(spec)
	_hud.show_notification("Updated %s setup and saved!" % str(spec.get("name", "Guitar")))
	_player.set_ui_locked(false)


func _held_case_pose() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(-18.0), deg_to_rad(-72.0), deg_to_rad(12.0))).scaled(Vector3.ONE * 0.42), Vector3(0.0, -0.22, 0.0))


func _fp_rig_transform() -> Transform3D:
	# Exact camera-projected chest-arm rig: RH at (+0.06, -0.24, -0.46), LH at (-0.24, -0.08, -0.43)
	var b := Basis.from_euler(Vector3(deg_to_rad(-34.0), deg_to_rad(165.0), 0.0)).scaled(Vector3.ONE * 0.78)
	return Transform3D(b, Vector3(-0.17, -0.752, -0.156))


func _held_guitar_pose() -> Transform3D:
	# Exact Blender-solved guitar transform composed inside _fp_rig_transform() so hands stay locked on neck & strings
	var rig := _fp_rig_transform()
	var g_local := Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(-4.0), deg_to_rad(-7.1), deg_to_rad(-60.2))),
		Vector3(-0.17, 1.00, 0.215)
	)
	return rig * g_local


func _sync_fp_arms(show_arms: bool) -> void:
	var anchor := _player.get_held_anchor() if _player != null else null
	if anchor == null:
		return
	if _fp_arms == null and show_arms:
		_fp_arms = Node3D.new()
		_fp_arms.name = "FirstPersonGuitarArms"
		anchor.add_child(_fp_arms)
		var arms_holder := Node3D.new()
		arms_holder.transform = _fp_rig_transform()
		_fp_arms.add_child(arms_holder)
		var packed := load("res://assets/models/fp_guitar_arms.glb") as PackedScene
		if packed != null:
			var rig := packed.instantiate() as Node3D
			if rig != null:
				arms_holder.add_child(rig)
				_tint_fp_arms(rig)
				var ap := rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if ap != null:
					for cand in ap.get_animation_list():
						if str(cand).to_lower().contains("guitar_play"):
							# Hold steady anatomical playing pose instead of continuous idle arm motion
							ap.play(cand, 0.0)
							ap.seek(0.0, true)
							ap.pause()
							break
		# Subtle leather guitar strap running in camera/anchor space from upper strap horn back over left shoulder
		var strap_m: Material = PBRMaterials.get_preset("leather") if GameState.realism_mode else _mat(Color(0.11, 0.08, 0.07), 0.78, 0.0)
		var strap := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.034, 0.007, 0.40)
		strap.mesh = sm
		strap.material_override = strap_m
		strap.position = Vector3(-0.23, -0.02, -0.18)
		strap.rotation_degrees = Vector3(44.0, -10.0, 12.0)
		_fp_arms.add_child(strap)
	if _fp_arms != null:
		_fp_arms.visible = show_arms
		if show_arms:
			_tint_fp_arms(_fp_arms)


func _tint_fp_arms(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s_idx) as StandardMaterial3D
				if mat == null:
					continue
				var mn := str(mat.resource_name)
				if mn.begins_with("Mat_Skin") or mn.begins_with("Mat_Jacket") or mn.begins_with("Mat_Shirt"):
					var dup := mat.duplicate() as StandardMaterial3D
					if mn.begins_with("Mat_Skin"):
						dup.albedo_color = GameState.skin_color
					elif mn.begins_with("Mat_Jacket"):
						dup.albedo_color = Color(0.94, 0.94, 0.93) if GameState.wearing_lab_coat else GameState.jacket_color
						dup.roughness = 0.88 if GameState.wearing_lab_coat else 0.72
					elif mn.begins_with("Mat_Shirt"):
						dup.albedo_color = Color(0.92, 0.93, 0.95) if GameState.wearing_lab_coat else GameState.shirt_color
					mi.set_surface_override_material(s_idx, dup)
	for c in node.get_children():
		_tint_fp_arms(c)


func _ensure_props(spec: Dictionary) -> void:
	if _case_prop == null:
		_case_prop = _spawn_glb("res://assets/models/guitar_case.glb", Vector3.ZERO, Vector3.ZERO)
		if _case_prop != null:
			_case_prop.name = "PhysicalGuitarCase"
			add_child(_case_prop)
			_case_lid = _case_prop.find_child("CaseLidPivot", true, false) as Node3D

	var gear_d: Dictionary = spec.get("gear", {})
	var vis_d: Dictionary = spec.get("visual", {})
	var sig := "%s|%s|%s|%s|%s" % [str(spec.get("glb", "")), str(vis_d.get("finish", "")), str(vis_d.get("hardware", "")), str(gear_d.get("bridge", "")), str(gear_d.get("nut", ""))]
	if not spec.is_empty() and (_guitar_prop == null or sig != _guitar_prop_spec_sig):
		var old_parent: Node = _guitar_prop.get_parent() if _guitar_prop != null else null
		var old_tf: Transform3D = _guitar_prop.transform if _guitar_prop != null else Transform3D.IDENTITY
		if _guitar_prop != null:
			_guitar_prop.queue_free()
			_guitar_prop = null
		var glb_path := str(spec.get("glb", "res://assets/models/guitar_lp.glb"))
		_guitar_prop = _spawn_glb(glb_path, Vector3.ZERO, Vector3.ZERO)
		if _guitar_prop != null:
			_guitar_prop.name = "PhysicalOwnedGuitar"
			GuitarCatalog.apply_visual_spec(_guitar_prop, spec)
			if old_parent != null:
				old_parent.add_child(_guitar_prop)
				_guitar_prop.transform = old_tf
			else:
				add_child(_guitar_prop)
		_guitar_prop_spec_sig = sig


func _move_instrument(node: Node3D, new_parent: Node3D, target_local: Transform3D, duration: float = 0.48, arc_height: float = 0.08, on_landed: Callable = Callable()) -> void:
	if node == null or new_parent == null:
		if on_landed.is_valid():
			on_landed.call()
		return
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	node.visible = true
	if node.get_parent() == null:
		new_parent.add_child(node)
		node.transform = target_local
		if on_landed.is_valid():
			on_landed.call()
		return
	var was_visible := node.visible
	node.reparent(new_parent, true)
	node.visible = was_visible
	var start_pos := node.position
	var start_scale := node.scale
	var start_q := node.basis.orthonormalized().get_rotation_quaternion().normalized()
	var end_pos := target_local.origin
	var end_scale := target_local.basis.get_scale()
	var end_q := target_local.basis.orthonormalized().get_rotation_quaternion().normalized()
	_handling_item = true
	_move_tween = create_tween()
	_move_tween.set_trans(Tween.TRANS_CUBIC)
	_move_tween.set_ease(Tween.EASE_IN_OUT)
	_move_tween.tween_method(func(t: float) -> void:
		if not is_instance_valid(node):
			return
		var arc := sin(t * PI) * arc_height
		node.position = start_pos.lerp(end_pos, t) + Vector3(0.0, arc, 0.0)
		var q := start_q.slerp(end_q, t)
		var sc := start_scale.lerp(end_scale, t)
		node.basis = Basis(q).scaled(sc)
	, 0.0, 1.0, duration)
	_move_tween.finished.connect(func() -> void:
		_handling_item = false
		if is_instance_valid(node):
			node.transform = target_local
		if on_landed.is_valid():
			on_landed.call()
	)


func _set_interact_prompt(body: StaticBody3D, enabled: bool, text: String = "") -> void:
	if body == null:
		return
	body.set_collision_layer_value(1, enabled)
	if body.has_meta("interact_owner"):
		var ow: Interactable = body.get_meta("interact_owner")
		ow.prompt_text = text


func _refresh_guitar_props(spec: Dictionary, animate: bool = false) -> void:
	var has_guitar := not spec.is_empty()
	_ensure_props(spec)
	var loc := GameState.guitar_location
	var phase := GameState.ownership_phase
	var held_anchor: Node3D = _player.get_held_anchor() if _player != null else null
	var gname := str(spec.get("name", "Guitar"))

	if not has_guitar or loc == GameState.GuitarLocation.NONE:
		if _case_prop != null:
			_case_prop.visible = false
		if _guitar_prop != null:
			_guitar_prop.visible = false
		_set_interact_prompt(_checkout_pickup, false, "")
		_set_interact_prompt(_home_case_interact, false, "")
		_set_interact_prompt(_home_stand_interact, true, "[E] Guitar Stand (Empty)")
		_set_interact_prompt(_studio_pickup, false, "")
		return

	# Position/parent Case Prop cleanly according to guitar_location
	if _case_prop != null:
		match loc:
			GameState.GuitarLocation.CHECKOUT:
				_case_prop.visible = true
				if _case_lid != null:
					_case_lid.rotation_degrees.y = 0.0
				if _case_prop.get_parent() != _checkout_case_anchor:
					_case_prop.reparent(_checkout_case_anchor, false)
				_case_prop.transform = Transform3D.IDENTITY
			GameState.GuitarLocation.CARRY_CASE:
				_case_prop.visible = true
				if _case_lid != null:
					_case_lid.rotation_degrees.y = 0.0
				if held_anchor != null:
					if animate:
						_move_instrument(_case_prop, held_anchor, _held_case_pose(), 0.44, 0.07)
					else:
						_case_prop.reparent(held_anchor, false)
						_case_prop.transform = _held_case_pose()
			GameState.GuitarLocation.OPEN_CASE:
				_case_prop.visible = true
				if _case_prop.get_parent() != _home_case_anchor:
					if animate:
						_move_instrument(_case_prop, _home_case_anchor, Transform3D.IDENTITY, 0.46, 0.06, func() -> void:
							AudioManager.play_door()
						)
					else:
						_case_prop.reparent(_home_case_anchor, false)
						_case_prop.transform = Transform3D.IDENTITY
				if _case_lid != null and not animate:
					_case_lid.rotation_degrees.y = -105.0 if phase >= 3 else 0.0
			_:
				# After lifting guitar out, leave the neat empty hardshell case closed beside the stand at home
				_case_prop.visible = true
				if _case_lid != null:
					_case_lid.rotation_degrees.y = 0.0
				if _case_prop.get_parent() != _home_case_anchor:
					_case_prop.reparent(_home_case_anchor, false)
				_case_prop.transform = Transform3D.IDENTITY

	# Position/parent Guitar Prop cleanly according to guitar_location
	if _guitar_prop != null:
		match loc:
			GameState.GuitarLocation.CHECKOUT, GameState.GuitarLocation.CARRY_CASE:
				_guitar_prop.visible = false
				_sync_fp_arms(false)
			GameState.GuitarLocation.OPEN_CASE:
				if phase >= 3:
					_guitar_prop.visible = true
					_guitar_prop.reparent(_case_prop, false)
					_guitar_prop.transform = _case_guitar_pose()
				else:
					_guitar_prop.visible = false
			GameState.GuitarLocation.CARRY_GUITAR:
				_guitar_prop.visible = true
				if held_anchor != null:
					if animate:
						_move_instrument(_guitar_prop, held_anchor, _held_guitar_pose(), 0.46, 0.09)
					else:
						_guitar_prop.reparent(held_anchor, false)
						_guitar_prop.transform = _held_guitar_pose()
				_sync_fp_arms(true)
			GameState.GuitarLocation.HOME_STAND:
				_sync_fp_arms(false)
				_guitar_prop.visible = true
				if animate:
					_move_instrument(_guitar_prop, _home_stand_anchor, _stand_pose(), 0.50, 0.10, func() -> void:
						AudioManager.play_guitar_pluck(float(spec.get("freq", 220.0)), float(spec.get("brightness", 0.5)))
					)
				else:
					_guitar_prop.reparent(_home_stand_anchor, false)
					_guitar_prop.transform = _stand_pose()
			GameState.GuitarLocation.STUDIO_BENCH:
				_sync_fp_arms(false)
				_guitar_prop.visible = true
				if animate:
					_move_instrument(_guitar_prop, _studio_stand_anchor, _stand_pose(), 0.48, 0.10, func() -> void:
						AudioManager.play_guitar_pluck(float(spec.get("freq", 220.0)), float(spec.get("brightness", 0.5)))
					)
				else:
					_guitar_prop.reparent(_studio_stand_anchor, false)
					_guitar_prop.transform = _stand_pose()

	# Update contextual prompts strictly from current state
	_set_interact_prompt(_checkout_pickup, loc == GameState.GuitarLocation.CHECKOUT, "[E] Pick Up Hardshell Case (%s)" % gname)

	match loc:
		GameState.GuitarLocation.CARRY_CASE:
			_set_interact_prompt(_home_case_interact, true, "[E] Set Down Guitar Case")
		GameState.GuitarLocation.OPEN_CASE:
			if phase <= 2:
				_set_interact_prompt(_home_case_interact, true, "[E] Open Guitar Case Latches")
			else:
				_set_interact_prompt(_home_case_interact, true, "[E] Lift %s Out of Case" % gname)
		_:
			_set_interact_prompt(_home_case_interact, false, "")

	if loc == GameState.GuitarLocation.CARRY_GUITAR:
		_set_interact_prompt(_home_stand_interact, true, "[E] Place %s on Stand" % gname)
	elif loc == GameState.GuitarLocation.HOME_STAND:
		_set_interact_prompt(_home_stand_interact, true, "[E] Pick Up & Hold %s" % gname)
	else:
		_set_interact_prompt(_home_stand_interact, true, "[E] Guitar Stand (%s Elsewhere)" % gname)

	if _studio_pickup != null:
		if loc == GameState.GuitarLocation.CARRY_GUITAR:
			_set_interact_prompt(_studio_pickup, true, "[E] Set %s in Studio Cradle" % gname)
		elif loc == GameState.GuitarLocation.STUDIO_BENCH and GameState.mission2_stage >= 2:
			var next_dest := "Carry to Next Lab" if GameState.mission2_stage >= 3 else "Carry"
			_set_interact_prompt(_studio_pickup, true, "[E] Pick Up %s (%s)" % [gname, next_dest])
		elif loc == GameState.GuitarLocation.HOME_STAND and GameState.mission1_stage >= 4:
			_set_interact_prompt(_studio_pickup, true, "[E] Place %s in Studio Cradle" % gname)
		else:
			_set_interact_prompt(_studio_pickup, false, "")


func _apply_graphics_preset() -> void:
	var q := clampi(GameState.graphics_quality, 0, 2)
	var rm := RenderingServer.get_current_rendering_method()
	var is_forward := rm == "forward_plus"
	if _sun != null:
		_sun.shadow_enabled = q >= 1
		if q >= 2:
			_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			_sun.directional_shadow_max_distance = 68.0
			_sun.shadow_blur = 1.8
		elif q == 1:
			_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			_sun.directional_shadow_max_distance = 45.0
			_sun.shadow_blur = 1.4
	if _world_env != null and _world_env.environment != null:
		var e := _world_env.environment
		if q <= 0:
			e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			e.glow_enabled = false
			e.ssao_enabled = false
			e.ssr_enabled = false
			e.ssil_enabled = false
		elif q == 1:
			e.tonemap_mode = Environment.TONE_MAPPER_ACES
			e.tonemap_exposure = 1.03
			e.glow_enabled = GameState.hyper_real
			e.glow_intensity = 0.25 if GameState.hyper_real else 0.14
			e.ssao_enabled = false
			e.ssr_enabled = false
			e.ssil_enabled = false
		else:
			e.tonemap_mode = Environment.TONE_MAPPER_ACES
			e.tonemap_exposure = 1.06
			e.glow_enabled = true
			e.glow_intensity = 0.36 if GameState.hyper_real else 0.20
			e.glow_bloom = 0.14 if GameState.hyper_real else 0.06
			e.ssao_enabled = is_forward
			e.ssao_radius = 0.95
			e.ssao_intensity = 1.35
			e.ssr_enabled = is_forward
			e.ssr_max_steps = 32
			e.ssil_enabled = is_forward
	var vp := get_viewport()
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_DISABLED if q <= 0 else (Viewport.MSAA_2X if q == 1 else Viewport.MSAA_4X)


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
	var style := AcademyTheme.glass_panel(Color(0.036, 0.054, 0.098, 0.94), AcademyTheme.GOLD, 1, 16, 26, 22, 0.62, 26)
	style.border_width_top = 2
	style.border_width_bottom = 1
	style.border_width_left = 1
	style.border_width_right = 1
	_pause_panel.add_theme_stylebox_override("panel", style)
	_pause_panel.visible = false
	_hud.add_child(_pause_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 9)
	_pause_panel.add_child(pv)

	var t := Label.new()
	t.text = "PAUSED"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", AcademyTheme.GOLD)
	pv.add_child(t)

	_add_pause_btn(pv, "Resume", func() -> void:
		_pause_panel.visible = false
		_player.set_ui_locked(false)
	)
	_add_pause_btn(pv, "Guitar Free Play Studio", func() -> void:
		_pause_panel.visible = false
		if _free_play_ui == null:
			_free_play_ui = FreePlayUI.new()
			_free_play_ui.closed.connect(func() -> void:
				_player.set_ui_locked(false)
			)
			_hud.add_child(_free_play_ui)
		_free_play_ui.visible = true
		_player.set_ui_locked(true)
	)
	_add_pause_btn(pv, "Settings & Time of Day", func() -> void:
		_pause_panel.visible = false
		_pause_settings_panel.visible = true
	)
	_add_pause_btn(pv, "Sandbox Mode (Safe, No Save Overwrite)", func() -> void:
		if GameState.sandbox_mode:
			GameState.exit_sandbox_mode()
			_hud.show_notification("Exited Sandbox: career save restored.")
		else:
			GameState.enable_sandbox_mode()
			_hud.show_notification("SANDBOX ON: career save will NOT be overwritten!")
		_pause_panel.visible = false
		_player.set_ui_locked(false)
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
	_pause_settings_panel.offset_top = -245
	_pause_settings_panel.offset_bottom = 245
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

	var hyper_chk := CheckButton.new()
	hyper_chk.text = "Experimental: Hyper-Real (Astra Glow)"
	hyper_chk.button_pressed = GameState.hyper_real
	hyper_chk.toggled.connect(func(on: bool) -> void:
		GameState.hyper_real = on
		GameState.save_game()
		_hud.show_notification("Hyper-Real %s: reload scene to apply." % ("ON" if on else "OFF"))
	)
	sv.add_child(hyper_chk)

	var real_chk := CheckButton.new()
	real_chk.text = "Realism Mode (PBR Micro-Textures)"
	real_chk.button_pressed = GameState.realism_mode
	real_chk.toggled.connect(func(on: bool) -> void:
		GameState.realism_mode = on
		GameState.save_game()
		_hud.show_notification("Realism Mode %s: reload scene to apply textures." % ("ON" if on else "OFF"))
	)
	sv.add_child(real_chk)

	var hints := CheckButton.new()
	hints.text = "Navigation Guidance & Hints [G]"
	hints.button_pressed = GameState.show_hints
	sv.add_child(hints)

	var tod_opt := OptionButton.new()
	for idx in range(DayNightCycle.PRESETS.size()):
		tod_opt.add_item("Sky: " + str(DayNightCycle.PRESETS[idx]["label"]), idx)
	tod_opt.selected = 4 # Afternoon default
	tod_opt.item_selected.connect(func(idx: int) -> void:
		if _day_night != null and idx >= 0 and idx < DayNightCycle.PRESETS.size():
			_day_night.set_preset(str(DayNightCycle.PRESETS[idx]["id"]))
	)
	sv.add_child(_lbl("Time of Day (Visual Atmosphere)"))
	sv.add_child(tod_opt)

	var pause_tod := CheckButton.new()
	pause_tod.text = "Pause Day/Night Cycle"
	pause_tod.button_pressed = false
	pause_tod.toggled.connect(func(on: bool) -> void:
		if _day_night != null:
			_day_night.paused = on
	)
	sv.add_child(pause_tod)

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
	if _handling_item:
		return
	_pause_panel.visible = true
	_player.set_ui_locked(true)


func _setup_lighting() -> void:
	_world_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdr_path := "res://assets/hdri/socal_day_1k.hdr"
	if GameState.graphics_quality >= 1 and ResourceLoader.exists(hdr_path):
		var pmat := PanoramaSkyMaterial.new()
		pmat.panorama = load(hdr_path) as Texture2D
		sky.sky_material = pmat
		e.ambient_light_sky_contribution = 0.65
		e.ambient_light_energy = 0.56
	else:
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.22, 0.48, 0.82)
		sky_mat.sky_horizon_color = Color(0.84, 0.88, 0.94)
		sky_mat.ground_bottom_color = Color(0.24, 0.25, 0.24)
		sky_mat.ground_horizon_color = Color(0.70, 0.72, 0.74)
		sky.sky_material = sky_mat
		e.ambient_light_energy = 0.58
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.fog_enabled = true
	e.fog_light_color = Color(0.82, 0.87, 0.92)
	e.fog_density = 0.0020
	_world_env.environment = e
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-44.0, -28.0, 0.0)
	_sun.light_energy = 1.02
	_sun.light_color = Color(1.0, 0.95, 0.86)
	add_child(_sun)
	_apply_graphics_preset()

	# Warm streetlight pools driven dynamically by DayNightCycle at dusk & night
	for lp in [
		Vector3(-9.5, 4.2, 2.2),
		Vector3(2.0, 4.2, 2.2),
		Vector3(12.5, 4.2, 2.2),
		Vector3(1.5, 4.2, 18.2),
		Vector3(-1.5, 4.2, 27.6),
	]:
		var sl := OmniLight3D.new()
		sl.position = lp
		sl.light_color = Color(1.0, 0.78, 0.48)
		sl.light_energy = 0.0
		sl.omni_range = 12.0
		add_child(sl)
		_street_lights.append(sl)

	# Dynamic Day & Night Sky Controller (Rayleigh/Mie scattering, sun/moon/stars/clouds)
	_day_night = DayNightCycle.new()
	_day_night.name = "DayNightCycle"
	add_child(_day_night)
	_day_night.setup(e, _sun, _street_lights)

	# Reflection probes for glossy showroom guitars/lacquer & university studio
	for rp_cfg in [
		["ShopReflectionProbe", Vector3(13.0, 2.8, -4.0), Vector3(22.0, 8.0, 18.0)],
		["StudioReflectionProbe", Vector3(16.0, 2.6, 20.8), Vector3(14.0, 6.0, 14.0)],
	]:
		var rp := ReflectionProbe.new()
		rp.name = str(rp_cfg[0])
		rp.position = rp_cfg[1] as Vector3
		rp.size = rp_cfg[2] as Vector3
		rp.update_mode = ReflectionProbe.UPDATE_ONCE
		rp.interior = true
		rp.intensity = 0.85
		add_child(rp)


func _build_district_streets_and_landscaping() -> void:
	var grass := PBRMaterials.get_preset("grass")
	var concrete := PBRMaterials.get_preset("concrete")
	var asphalt := PBRMaterials.get_preset("asphalt")
	var stripe := _mat(Color(0.94, 0.82, 0.30), 0.80, 0.0)
	var crosswalk := _mat(Color(0.92, 0.92, 0.90), 0.85, 0.0)
	var wood := _mat(Color(0.46, 0.29, 0.17), 0.66, 0.0)

	# District ground (y = 0.0) + compact walkable perimeter around McClintock Ave, Downey Way & Viterbi Quad
	_static_box("Ground", Vector3(110.0, 0.4, 96.0), Vector3(4.0, -0.2, 13.0), grass)
	_deco_box(Vector3(340.0, 0.2, 340.0), Vector3(4.0, -0.22, 13.0), _mat(Color(0.24, 0.36, 0.21), 0.96, 0.0))

	# Downey Way (main E-W avenue z = 3.0..10.0) & North Cross Street (z < 3.0 so Epstein Plaza stays open)
	_static_box("UniversityAve", Vector3(84.0, 0.04, 7.0), Vector3(3.0, 0.02, 6.5), asphalt)
	_deco_box(Vector3(240.0, 0.03, 7.0), Vector3(3.0, 0.01, 6.5), asphalt)
	_static_box("CrossStreet", Vector3(4.0, 0.04, 22.0), Vector3(-2.5, 0.02, -8.0), asphalt)

	# Perimeter campus garden walls & hedges tightly enclosing the compact quad (no wasted outer grass!)
	var wall_m := _mat(Color(0.72, 0.68, 0.61), 0.86, 0.0)
	var hedge_m := _mat(Color(0.18, 0.38, 0.18), 0.84, 0.0)
	for side_x in [-27.6, 37.8]:
		_deco_box(Vector3(0.45, 0.85, 62.0), Vector3(side_x, 0.42, 13.0), wall_m)
		_deco_box(Vector3(0.95, 1.05, 60.0), Vector3(side_x + (1.0 if side_x > 0 else -1.0), 0.55, 13.0), hedge_m)

	# Sidewalks (y_top = 0.11; level continuation into Epstein Family Plaza & Aerospace)
	_static_box("NorthSidewalkW", Vector3(22.0, 0.11, 4.5), Vector3(-15.5, 0.055, 0.75), concrete)
	_static_box("NorthSidewalkE", Vector3(38.0, 0.11, 4.5), Vector3(18.5, 0.055, 0.75), concrete)
	_static_box("SouthSidewalkW", Vector3(22.0, 0.11, 2.8), Vector3(-15.5, 0.055, 11.4), concrete)
	_static_box("SouthSidewalkE", Vector3(38.0, 0.11, 2.8), Vector3(18.5, 0.055, 11.4), concrete)

	# Dashed road centerlines & crosswalks directly aligned to Apt -> Store -> Studio -> Plaza routes
	for x in range(-24, 24, 4):
		if x < -5 or x > 0:
			_deco_box(Vector3(1.8, 0.02, 0.14), Vector3(float(x), 0.045, 6.5), stripe)
	for z_off in [-2.0, -1.0, 0.0, 1.0, 2.0]:
		_deco_box(Vector3(1.9, 0.02, 0.42), Vector3(-6.2, 0.045, 6.5 + z_off), crosswalk)
		_deco_box(Vector3(1.9, 0.02, 0.42), Vector3(1.2, 0.045, 6.5 + z_off), crosswalk)
		_deco_box(Vector3(1.9, 0.02, 0.42), Vector3(10.5, 0.045, 6.5 + z_off), crosswalk)
	for x_off in [-1.1, 0.0, 1.1]:
		_deco_box(Vector3(0.45, 0.02, 1.8), Vector3(-2.5 + x_off, 0.045, 1.5), crosswalk)

	# Benchmark CC0 Streetlamps, California Fan Palms, Planters & Courtyard Trees along Downey Way
	for lx in [-20.0, -11.0, 3.0, 14.0, 22.0]:
		var lamp := _spawn_glb("res://assets/models/benchmark/ph_street_lamp.glb", Vector3(lx, 0.11, 2.65), Vector3.ZERO)
		if lamp != null:
			add_child(lamp)
		var palm := _spawn_glb("res://assets/models/benchmark/ph_palm_tree.glb", Vector3(lx + 2.4, 0.11, 2.45), Vector3(0.0, lx * 21.0, 0.0))
		if palm != null:
			add_child(palm)

	for px in [-16.5, 1.5, 12.2]:
		var planter := _spawn_glb("res://assets/models/planter_shrub.glb", Vector3(px, 0.11, -0.65), Vector3.ZERO)
		if planter != null:
			add_child(planter)
		_static_box("PlanterCol_" + str(px), Vector3(1.15, 0.9, 1.15), Vector3(px, 0.56, -0.65), _invisible_mat())

	for tx in [-19.0, -11.0, 19.5]:
		var tree := _spawn_glb("res://assets/models/benchmark/ph_courtyard_tree.glb", Vector3(tx, 0.11, 10.6), Vector3(0.0, tx * 15.0, 0.0))
		if tree != null:
			tree.scale = Vector3.ONE * 0.78
			add_child(tree)

	# Ambient campus students roaming open brick promenade lanes (clear of tables/doors)
	var stu1 := StylizedCharacter.new()
	stu1.position = Vector3(2.8, 0.11, 12.6)
	stu1.rotation_degrees = Vector3(0, -135, 0)
	add_child(stu1)
	stu1.setup(
		Color(0.76, 0.56, 0.42),
		Color(0.14, 0.11, 0.09),
		Color(0.48, 0.16, 0.18),
		Color(0.92, 0.92, 0.92),
		Color(0.16, 0.19, 0.25),
		Color(0.10, 0.10, 0.12),
		_player,
		"res://assets/models/character_female_casual.glb",
		false
	)
	stu1.enable_roaming(Vector3(2.8, 0.11, 12.6), 1.8, 0.78)
	var stu2 := StylizedCharacter.new()
	stu2.position = Vector3(-0.8, 0.11, 24.0)
	stu2.rotation_degrees = Vector3(0, 65, 0)
	add_child(stu2)
	stu2.setup(
		Color(0.95, 0.80, 0.69),
		Color(0.78, 0.62, 0.30),
		Color(0.16, 0.42, 0.32),
		Color(0.20, 0.22, 0.26),
		Color(0.16, 0.19, 0.25),
		Color(0.10, 0.10, 0.12),
		_player,
		"res://assets/models/character_female_casual.glb",
		false
	)
	stu2.enable_roaming(Vector3(-0.8, 0.11, 24.0), 1.8, 0.76)

	# Parked sedans along Downey Way
	for cx in [-15.5, 16.5]:
		var car := _spawn_glb("res://assets/models/parked_car.glb", Vector3(cx, 0.04, 4.15), Vector3(0.0, 0.0, 0.0))
		if car != null:
			add_child(car)
		_static_box("CarCol_" + str(cx), Vector3(4.1, 1.35, 1.8), Vector3(cx, 0.72, 4.15), _invisible_mat())

	# Sidewalk benches
	for bx in [-14.2, 13.5]:
		_static_box("BenchSeat_" + str(bx), Vector3(1.7, 0.08, 0.48), Vector3(bx, 0.52, 0.4), wood)
		_static_box("BenchBack_" + str(bx), Vector3(1.7, 0.42, 0.08), Vector3(bx, 0.76, 0.20), wood)

	# Compact walkable district bounds matching the tightened campus perimeter
	_static_box("BoundW", Vector3(0.5, 4.0, 70.0), Vector3(-28.0, 2.0, 13.0), _invisible_mat())
	_static_box("BoundE", Vector3(0.5, 4.0, 70.0), Vector3(38.5, 2.0, 13.0), _invisible_mat())
	_static_box("BoundN", Vector3(70.0, 4.0, 0.5), Vector3(4.0, 2.0, -18.0), _invisible_mat())
	_static_box("BoundS", Vector3(70.0, 4.0, 0.5), Vector3(4.0, 2.0, 43.0), _invisible_mat())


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
	# Exterior Craftsman-SoCal trim (purely visual — keeps doorway & interior clear)
	var stone_trim := _mat(Color(0.76, 0.72, 0.65), 0.82, 0.0)
	var terra := _mat(Color(0.56, 0.27, 0.19), 0.78, 0.0)
	_deco_box(Vector3(9.6, 0.22, 8.6), origin + Vector3(0, 3.44, 0), stone_trim) # cornice band
	_deco_box(Vector3(9.2, 0.34, 8.2), origin + Vector3(0, 3.70, 0), terra) # stepped parapet
	_deco_box(Vector3(9.5, 0.09, 8.5), origin + Vector3(0, 3.90, 0), stone_trim) # parapet cap
	for cx in [-4.45, 4.45]:
		for cz in [-3.95, 3.95]:
			_deco_box(Vector3(0.34, 3.25, 0.34), origin + Vector3(cx, 1.72, cz), stone_trim)
	_add_framed_window(origin + Vector3(2.50, 1.82, 3.98), Vector2(1.82, 1.52), 0.0, trim, _glass_mat(), 1, 1, 0.14)
	_add_awning(origin + Vector3(0.0, 2.58, 4.55), 2.15, 1.25, 0.09, terra, trim, 1.0, false)
	_add_rooftop_hvac(origin + Vector3(-2.3, 3.38, -1.5))
	_add_rooftop_skylight(origin + Vector3(1.6, 3.38, 0.2), Vector2(2.0, 1.4))
	# Curtains framing window
	var curtain := _mat(Color(0.26, 0.36, 0.48), 0.92, 0.0)
	_deco_box(Vector3(0.25, 1.65, 0.08), origin + Vector3(1.70, 1.80, 3.74), curtain)
	_deco_box(Vector3(0.25, 1.65, 0.08), origin + Vector3(3.30, 1.80, 3.74), curtain)

	# Door frame & working front door (flush with sidewalk at y=0.11!)
	_deco_box(Vector3(0.08, 2.24, 0.28), origin + Vector3(-0.64, 1.24, 3.88), trim)
	_deco_box(Vector3(0.08, 2.24, 0.28), origin + Vector3(0.64, 1.24, 3.88), trim)
	_apt_door = SlidingDoor.new()
	_apt_door.name = "ApartmentDoor"
	_apt_door.position = origin + Vector3(-0.60, 0.12, 3.88)
	add_child(_apt_door)
	_apt_door.setup(1.20, 2.20, 0.07, Color(0.38, 0.24, 0.15), "Apartment Door", 1.0)
	_add_sign(origin + Vector3(0, 2.86, 4.08), "APT 4B: STUDENT HOME", Color(0.98, 0.96, 0.90))

	var apt_light := OmniLight3D.new()
	apt_light.position = origin + Vector3(0, 2.85, 0)
	apt_light.light_color = Color(1.0, 0.93, 0.80)
	apt_light.light_energy = 2.0
	apt_light.omni_range = 10.5
	add_child(apt_light)

	# Area rug in living space (explicit woven fabric — never brick!)
	_deco_box(Vector3(2.8, 0.015, 2.1), origin + Vector3(-1.4, 0.13, 1.15), _mat_typed("fabric", Color(0.58, 0.34, 0.26), 0.95, 0.0))

	# Furniture (Blender GLBs with clean floor contact at y=0.12)
	var bed := _spawn_glb("res://assets/models/bed_frame.glb", origin + Vector3(-3.15, 0.12, -2.55), Vector3.ZERO)
	if bed != null:
		add_child(bed)
	_static_box("BedCol", Vector3(1.45, 0.65, 2.05), origin + Vector3(-3.15, 0.45, -2.55), _invisible_mat())
	_make_interact_box(
		"BedInteract",
		Vector3(1.65, 0.90, 2.25),
		origin + Vector3(-3.15, 0.55, -2.55),
		"[E] Lay in Bed",
		func(_p: Node) -> void:
			_player.enter_bed_mode(origin + Vector3(-3.15, 0.12, -2.95), origin + Vector3(-1.95, 0.22, -2.35))
	)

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

	# Interactive Wardrobe Closet (West wall between bed & sofa)
	var ward_pos := origin + Vector3(-3.98, 0.12, -0.75)
	_static_box("AptWardrobeBody", Vector3(0.68, 2.24, 1.50), ward_pos + Vector3(0.0, 1.12, 0.0), floor_wood)
	_deco_box(Vector3(0.06, 2.12, 0.68), ward_pos + Vector3(0.35, 1.12, -0.36), _mat(Color(0.42, 0.29, 0.19), 0.48, 0.0))
	_deco_box(Vector3(0.06, 2.12, 0.68), ward_pos + Vector3(0.35, 1.12, 0.36), _mat(Color(0.42, 0.29, 0.19), 0.48, 0.0))
	_deco_box(Vector3(0.03, 1.40, 0.42), ward_pos + Vector3(0.39, 1.24, -0.36), _mat(Color(0.76, 0.82, 0.86), 0.08, 0.85))
	_deco_box(Vector3(0.04, 0.20, 0.03), ward_pos + Vector3(0.40, 1.08, -0.06), _mat(Color(0.84, 0.66, 0.32), 0.30, 0.85))
	_deco_box(Vector3(0.04, 0.20, 0.03), ward_pos + Vector3(0.40, 1.08, 0.06), _mat(Color(0.84, 0.66, 0.32), 0.30, 0.85))
	_add_sign(ward_pos + Vector3(0.36, 2.40, 0.0), "WARDROBE & LAB COAT", Color(0.95, 0.84, 0.56)).rotation_degrees = Vector3(0, 90, 0)
	_make_interact_box(
		"WardrobeInteract",
		Vector3(1.15, 2.2, 1.65),
		ward_pos + Vector3(0.28, 1.1, 0.0),
		"[E] Open Wardrobe (Outfits & Lab Coat)",
		func(_actor: Node) -> void:
			GameState.set_meta("return_to_world", true)
			GameState.save_game()
			get_tree().change_scene_to_file("res://scenes/character_creator.tscn")
	)

	# Bathroom Door & Brass Handle (West-South corner)
	var bath_pos := origin + Vector3(-4.24, 0.12, 3.05)
	_deco_box(Vector3(0.06, 2.15, 0.96), bath_pos + Vector3(0.0, 1.08, 0.0), _mat(Color(0.90, 0.88, 0.84), 0.55, 0.0))
	_deco_box(Vector3(0.09, 2.22, 1.06), bath_pos + Vector3(-0.02, 1.11, 0.0), trim)
	_deco_box(Vector3(0.06, 0.05, 0.12), bath_pos + Vector3(0.06, 1.02, -0.32), _mat(Color(0.84, 0.66, 0.32), 0.30, 0.85))
	_add_sign(bath_pos + Vector3(0.07, 2.32, 0.0), "BATHROOM", Color(0.82, 0.86, 0.90)).rotation_degrees = Vector3(0, 90, 0)

	# Kitchenette nook (East-South interior corner) + upper cabinet, coffee mug & faucet
	_static_box("KitchenCounter", Vector3(0.72, 0.90, 2.2), origin + Vector3(3.85, 0.57, 1.6), tile)
	_deco_box(Vector3(0.36, 0.68, 2.1), origin + Vector3(4.06, 2.15, 1.6), floor_wood)
	_deco_box(Vector3(0.08, 0.22, 0.08), origin + Vector3(4.00, 1.12, 1.25), _mat(Color(0.78, 0.80, 0.84), 0.25, 0.85))
	_deco_box(Vector3(0.10, 0.12, 0.10), origin + Vector3(3.65, 1.08, 2.15), _mat(Color(0.86, 0.30, 0.24), 0.35, 0.0))
	_static_box("MiniFridge", Vector3(0.66, 1.35, 0.68), origin + Vector3(3.85, 0.80, 3.15), _mat(Color(0.86, 0.88, 0.90), 0.35, 0.4))
	# Extra apartment lived-in details: nightstand + warm bedside lamp, coffee table, floor lamp & framed posters
	_deco_box(Vector3(0.52, 0.54, 0.52), origin + Vector3(-2.05, 0.39, -3.20), floor_wood)
	_deco_box(Vector3(0.18, 0.28, 0.18), origin + Vector3(-2.05, 0.80, -3.20), _mat(Color(0.98, 0.88, 0.62), 0.35, 0.0))
	_deco_box(Vector3(0.75, 0.42, 1.25), origin + Vector3(-1.35, 0.33, 1.15), floor_wood)
	_deco_box(Vector3(0.08, 1.55, 0.08), origin + Vector3(-3.95, 0.90, 2.05), trim)
	_deco_box(Vector3(0.32, 0.26, 0.32), origin + Vector3(-3.95, 1.72, 2.05), _mat(Color(0.98, 0.90, 0.70), 0.45, 0.0))
	var apt_poster_m := StandardMaterial3D.new()
	apt_poster_m.albedo_color = Color(0.58, 0.20, 0.18)
	apt_poster_m.roughness = 0.55
	_deco_box(Vector3(0.88, 0.62, 0.03), origin + Vector3(-3.15, 1.98, -3.72), apt_poster_m)
	_deco_box(Vector3(0.62, 0.82, 0.03), origin + Vector3(1.10, 1.92, -3.72), _mat(Color(0.18, 0.36, 0.50), 0.55, 0.0))
	_deco_box(Vector3(0.03, 0.72, 1.10), origin + Vector3(-4.23, 1.85, -1.35), _mat(Color(0.24, 0.42, 0.34), 0.55, 0.0))
	_deco_box(Vector3(2.95, 0.012, 2.25), origin + Vector3(-1.4, 0.128, 1.15), _mat(Color(0.22, 0.16, 0.14), 0.95, 0.0))

	# Guitar Corner: Amp + Case Placement Spot + Upright Stand + Apartment Workbench
	var amp := _spawn_glb("res://assets/models/tube_amp.glb", origin + Vector3(3.55, 0.12, -2.55), Vector3(0, -90, 0))
	if amp != null:
		add_child(amp)
	_deco_box(Vector3(0.03, 0.85, 0.62), origin + Vector3(4.24, 1.75, -1.6), _mat(Color(0.18, 0.32, 0.52), 0.6, 0.0))

	# Apartment Luthiery Workbench Table + Mat Trigger (customize your owned guitar at home!)
	_static_box("AptWorkbenchTable", Vector3(1.05, 0.76, 0.72), origin + Vector3(2.50, 0.50, -3.20), floor_wood)
	_deco_box(Vector3(0.76, 0.02, 0.52), origin + Vector3(2.50, 0.89, -3.20), _mat(Color(0.12, 0.24, 0.36), 0.6, 0.0))
	_make_interact_box(
		"AptCustomizeTrigger",
		Vector3(1.05, 0.95, 0.85),
		origin + Vector3(2.50, 0.75, -3.20),
		"[E] Apartment Guitar Workbench (Customize)",
		func(_actor: Node) -> void:
			if GameState.purchased_guitar.is_empty():
				_hud.show_notification("Visit Thermal Fret & Luthiery first to acquire your guitar!")
				return
			_player.set_ui_locked(true)
			_hud.open_customizer("modify_owned", GameState.purchased_guitar)
	)

	# Physical Guitar Case Spot beside the stand (lays flat on floor; lid hinges upward)
	_home_case_anchor = Node3D.new()
	_home_case_anchor.position = origin + Vector3(2.55, 0.165, -1.45)
	_home_case_anchor.rotation_degrees = Vector3(-90.0, -15.0, 0.0)
	add_child(_home_case_anchor)

	_home_case_interact = _make_interact_box(
		"HomeGuitarCaseZone",
		Vector3(0.95, 1.05, 1.15),
		origin + Vector3(2.55, 0.48, -1.45),
		"[E] Guitar Case",
		func(_actor: Node) -> void:
			if _handling_item or GameState.purchased_guitar.is_empty():
				return
			var loc := GameState.guitar_location
			if loc == GameState.GuitarLocation.CARRY_CASE:
				GameState.guitar_location = GameState.GuitarLocation.OPEN_CASE
				GameState.ownership_phase = 2
				if _case_lid != null:
					_case_lid.rotation_degrees.y = 0.0
				_hud.show_notification("Set down guitar case beside your stand. Press [E] again to unlatch and open!")
				GameState.save_game()
				GameState.state_changed.emit()
				_refresh_guitar_props(GameState.purchased_guitar, true)
			elif loc == GameState.GuitarLocation.OPEN_CASE and GameState.ownership_phase <= 2:
				GameState.ownership_phase = 3
				AudioManager.play_click()
				_refresh_guitar_props(GameState.purchased_guitar, false)
				if _case_lid != null:
					var tw := create_tween()
					tw.tween_property(_case_lid, "rotation_degrees:y", -105.0, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				_hud.show_notification("Case opened! Press [E] to lift your %s out." % str(GameState.purchased_guitar.get("name", "guitar")))
				GameState.save_game()
				GameState.state_changed.emit()
			elif loc == GameState.GuitarLocation.OPEN_CASE and GameState.ownership_phase >= 3:
				GameState.move_guitar(GameState.GuitarLocation.CARRY_GUITAR)
				AudioManager.play_guitar_pluck(float(GameState.purchased_guitar.get("freq", 220.0)), float(GameState.purchased_guitar.get("brightness", 0.5)))
				_hud.show_notification("Carrying %s! Turn to your stand and press [E] to place it." % str(GameState.purchased_guitar.get("name", "guitar")))
				_refresh_guitar_props(GameState.purchased_guitar, true)
	)

	_home_stand_anchor = Node3D.new()
	_home_stand_anchor.position = origin + Vector3(3.45, 0.12, -1.55)
	_home_stand_anchor.rotation_degrees = Vector3(0, -75, 0)
	add_child(_home_stand_anchor)
	var stand := _spawn_glb("res://assets/models/guitar_stand.glb", Vector3.ZERO, Vector3.ZERO)
	if stand != null:
		_home_stand_anchor.add_child(stand)

	_home_stand_interact = _make_interact_box(
		"HomeGuitarStand",
		Vector3(0.85, 1.35, 0.85),
		origin + Vector3(3.45, 0.75, -1.55),
		"[E] Guitar Stand",
		func(_actor: Node) -> void:
			if _handling_item:
				return
			if GameState.purchased_guitar.is_empty():
				_hud.show_notification("Your guitar stand is empty. Visit Thermal Fret & Luthiery!")
				return
			var loc := GameState.guitar_location
			if loc == GameState.GuitarLocation.CARRY_CASE or loc == GameState.GuitarLocation.OPEN_CASE or loc == GameState.GuitarLocation.CHECKOUT:
				match loc:
					GameState.GuitarLocation.CHECKOUT:
						_hud.show_notification("Pick up your guitar case at checkout in Thermal Fret & Luthiery first!")
					GameState.GuitarLocation.CARRY_CASE:
						_hud.show_notification("Set the guitar case down on the floor beside your stand first [E]!")
					GameState.GuitarLocation.OPEN_CASE:
						if GameState.ownership_phase <= 2:
							_hud.show_notification("Open the guitar case beside your stand first [E]!")
						else:
							_hud.show_notification("Lift the guitar out of the open case first [E]!")
				return
			if loc == GameState.GuitarLocation.CARRY_GUITAR:
				if GameState.mission1_stage == 3:
					AudioManager.play_purchase()
					GameState.complete_mission1()
					_refresh_guitar_props(GameState.purchased_guitar, true)
					_open_dialogue("Mission 1 Complete!", [
						"You gently set your new %s onto its upright stand beside your amp." % str(GameState.purchased_guitar.get("name", "guitar")),
						"You just got a message from Dr. Anita Penkova: 'Welcome to AME 310! Pick up your guitar and bring it to the University Teaching Studio across University Ave for an introductory tuning lab.'"
					])
				else:
					GameState.move_guitar(GameState.GuitarLocation.HOME_STAND)
					_refresh_guitar_props(GameState.purchased_guitar, true)
					_hud.show_notification("Set your %s onto your apartment stand." % str(GameState.purchased_guitar.get("name", "guitar")))
			elif loc == GameState.GuitarLocation.HOME_STAND:
				# Always pick up & physically hold the guitar (never stuck only strumming!)
				GameState.move_guitar(GameState.GuitarLocation.CARRY_GUITAR)
				AudioManager.play_guitar_pluck(float(GameState.purchased_guitar.get("freq", 220.0)), float(GameState.purchased_guitar.get("brightness", 0.5)))
				_refresh_guitar_props(GameState.purchased_guitar, true)
				_hud.show_notification("Holding your %s! Place it back on the stand or carry it to any lab/stage [E]." % str(GameState.purchased_guitar.get("name", "guitar")))
			else:
				GameState.move_guitar(GameState.GuitarLocation.HOME_STAND)
				_refresh_guitar_props(GameState.purchased_guitar, true)
				_hud.show_notification("Placed your %s back on your apartment stand." % str(GameState.purchased_guitar.get("name", "guitar")))
	)


func _build_residential_building() -> void:
	var origin := Vector3(-23.0, 0.0, -6.0)
	var stucco := _mat(Color(0.84, 0.76, 0.65), 0.86, 0.0)
	var stone := _mat(Color(0.68, 0.64, 0.58), 0.84, 0.0)
	var terra := _mat(Color(0.50, 0.24, 0.17), 0.80, 0.0)
	var frame_m := _mat(Color(0.22, 0.20, 0.19), 0.50, 0.15)
	var dark_iron := _mat(Color(0.14, 0.15, 0.17), 0.42, 0.70)
	_static_box("ResMain", Vector3(11.0, 6.8, 8.5), origin + Vector3(0, 3.4, 0), stucco)
	# Base plinth wainscoting, mid-floor belt course, cornice & stepped terracotta parapet
	_deco_box(Vector3(11.24, 0.95, 8.74), origin + Vector3(0, 0.48, 0), stone)
	_deco_box(Vector3(11.34, 0.22, 8.84), origin + Vector3(0, 3.45, 0), stone)
	_deco_box(Vector3(11.55, 0.30, 9.05), origin + Vector3(0, 6.72, 0), stone)
	_deco_box(Vector3(11.35, 0.48, 8.85), origin + Vector3(0, 7.08, 0), terra)
	_deco_box(Vector3(11.65, 0.12, 9.15), origin + Vector3(0, 7.36, 0), stone)
	# Vertical pilasters dividing facade into bays
	for px in [-5.48, -1.75, 1.75, 5.48]:
		_deco_box(Vector3(0.32, 6.65, 0.26), origin + Vector3(px, 3.35, 4.26), stone)
		_deco_box(Vector3(0.32, 6.65, 0.26), origin + Vector3(px, 3.35, -4.26), stone)
	# Ground-floor arched/covered lobby porch
	_deco_box(Vector3(2.4, 2.55, 0.22), origin + Vector3(0, 1.32, 4.28), stone)
	_deco_box(Vector3(1.6, 2.25, 0.10), origin + Vector3(0, 1.20, 4.38), _mat(Color(0.26, 0.18, 0.13), 0.55, 0.05))
	_add_awning(origin + Vector3(0, 2.75, 4.88), 2.8, 1.25, 0.10, terra, dark_iron, 1.0, true)
	# Recessed multi-pane framed windows with sills + upper Juliette balconies
	var warm_win := _warm_window_mat()
	var cool_win := _tinted_window_mat()
	for i in range(3):
		var wx: float = [-3.6, 0.0, 3.6][i]
		if wx != 0.0:
			_add_framed_window(origin + Vector3(wx, 2.05, 4.29), Vector2(1.75, 1.45), 0.0, frame_m, warm_win if i == 0 else cool_win, 1, 1, 0.18)
		_add_framed_window(origin + Vector3(wx, 5.05, 4.29), Vector2(1.75, 1.45), 0.0, frame_m, cool_win if i == 1 else warm_win, 1, 1, 0.18)
		# Upper Juliette balcony deck & iron railing
		_deco_box(Vector3(2.1, 0.10, 0.55), origin + Vector3(wx, 4.28, 4.52), stone)
		_deco_box(Vector3(2.1, 0.06, 0.06), origin + Vector3(wx, 4.95, 4.76), dark_iron)
		for rx in [-0.95, -0.48, 0.0, 0.48, 0.95]:
			_deco_box(Vector3(0.04, 0.65, 0.04), origin + Vector3(wx + rx, 4.62, 4.76), dark_iron)
	# Side-wall windows so the building looks finished from every angle
	for sz in [-2.0, 2.0]:
		_add_framed_window(origin + Vector3(5.54, 5.05, sz), Vector2(1.5, 1.3), 90.0, frame_m, cool_win, 1, 1, 0.14)
	_add_rooftop_hvac(origin + Vector3(-2.8, 6.82, -1.2))
	_add_rooftop_hvac(origin + Vector3(2.6, 6.82, 1.0))
	_add_sign(origin + Vector3(0, 3.68, 4.46), "FIGUEROA COURTYARD APTS", Color(0.98, 0.95, 0.86))


func _build_guitar_store() -> void:
	# Large Guitar Center-inspired flagship showroom: 20m wide x 15m deep with 36 inspectable guitars!
	var origin := Vector3(10.5, 0.0, -9.0) # x in [0.5, 20.5], z in [-16.5, -1.5]
	var wall_ext := _mat(Color(0.46, 0.29, 0.24), 0.86, 0.0)
	var wall_int := _mat(Color(0.84, 0.80, 0.74), 0.84, 0.0)
	var slat_wood := _mat(Color(0.54, 0.36, 0.22), 0.55, 0.0)
	var dark_slat := _mat(Color(0.18, 0.20, 0.24), 0.58, 0.0)
	var floor_wood := _mat(Color(0.38, 0.25, 0.16), 0.50, 0.0)
	var roof_mat := _mat(Color(0.16, 0.18, 0.22), 0.84, 0.0)
	var counter_mat := _mat(Color(0.26, 0.19, 0.14), 0.48, 0.0)

	_static_box("ShopFloor", Vector3(20.0, 0.12, 15.0), origin + Vector3(0, 0.06, 0), floor_wood)
	_static_box("ShopCeiling", Vector3(20.4, 0.30, 15.4), origin + Vector3(0, 7.55, 0), roof_mat)
	_static_box("ShopBack", Vector3(20.0, 7.4, 0.24), origin + Vector3(0, 3.82, -7.38), wall_int)
	_static_box("ShopWest", Vector3(0.24, 7.4, 15.0), origin + Vector3(-9.88, 3.82, 0), wall_ext)
	_static_box("ShopEast", Vector3(0.24, 7.4, 15.0), origin + Vector3(9.88, 3.82, 0), wall_ext)

	# Wide glass storefront + 2nd-story atrium windows + center double-door entry
	_static_box("ShopFrontLBase", Vector3(9.2, 0.85, 0.24), origin + Vector3(-5.38, 0.54, 7.38), wall_ext)
	_static_box("ShopFrontLTop", Vector3(9.2, 1.00, 0.24), origin + Vector3(-5.38, 3.68, 7.38), wall_ext)
	_deco_box(Vector3(8.8, 2.30, 0.05), origin + Vector3(-5.38, 2.08, 7.38), _glass_mat())
	_static_box("ShopFrontHeader", Vector3(1.56, 1.75, 0.24), origin + Vector3(0.0, 3.30, 7.38), wall_ext)
	_static_box("ShopFrontRBase", Vector3(9.2, 0.85, 0.24), origin + Vector3(5.38, 0.54, 7.38), wall_ext)
	_static_box("ShopFrontRTop", Vector3(9.2, 1.00, 0.24), origin + Vector3(5.38, 3.68, 7.38), wall_ext)
	_deco_box(Vector3(8.8, 2.30, 0.05), origin + Vector3(5.38, 2.08, 7.38), _glass_mat())
	# 2nd-story facade band & tall glass atrium windows
	_static_box("ShopFront2ndWallL", Vector3(2.2, 3.35, 0.24), origin + Vector3(-8.90, 5.82, 7.38), wall_ext)
	_static_box("ShopFront2ndWallR", Vector3(2.2, 3.35, 0.24), origin + Vector3(8.90, 5.82, 7.38), wall_ext)
	_static_box("ShopFront2ndTop", Vector3(20.0, 0.65, 0.24), origin + Vector3(0.0, 7.18, 7.38), wall_ext)
	_deco_box(Vector3(15.6, 2.68, 0.05), origin + Vector3(0.0, 5.52, 7.38), _glass_mat())
	_deco_box(Vector3(19.6, 0.18, 1.40), origin + Vector3(0, 3.00, 8.08), _mat(Color(0.14, 0.24, 0.34), 0.72, 0.0))
	# Flagship 2-story architectural details: brick pilasters, stone plinth, stepped parapet, storefront mullions & rooftop HVAC
	var shop_stone := _mat(Color(0.74, 0.70, 0.64), 0.82, 0.0)
	var shop_trim := _mat(Color(0.12, 0.15, 0.20), 0.42, 0.55)
	var shop_gold := _mat(Color(0.86, 0.68, 0.30), 0.38, 0.45)
	_deco_box(Vector3(20.6, 0.26, 15.6), origin + Vector3(0, 7.72, 0), shop_stone)
	_deco_box(Vector3(20.3, 0.72, 15.3), origin + Vector3(0, 8.20, 0), _mat(Color(0.16, 0.20, 0.27), 0.72, 0.05))
	_deco_box(Vector3(20.5, 0.10, 15.5), origin + Vector3(0, 7.86, 0), shop_gold)
	_deco_box(Vector3(20.5, 0.12, 15.5), origin + Vector3(0, 8.60, 0), shop_stone)
	# Corner & storefront bay pilasters (full 2-story height!)
	for px in [-9.92, -5.35, -0.95, 0.95, 5.35, 9.92]:
		_deco_box(Vector3(0.32, 7.58, 0.34), origin + Vector3(px, 3.86, 7.42), shop_stone)
	for mx in [-7.65, -3.15, 3.15, 7.65]:
		_deco_box(Vector3(0.08, 2.34, 0.12), origin + Vector3(mx, 2.08, 7.42), shop_trim)
		_deco_box(Vector3(0.08, 2.68, 0.12), origin + Vector3(mx, 5.52, 7.42), shop_trim)
	_deco_box(Vector3(19.6, 0.10, 0.22), origin + Vector3(0, 3.00, 8.78), shop_gold) # canopy fascia edge
	_deco_box(Vector3(20.2, 0.18, 0.26), origin + Vector3(0, 4.18, 7.46), shop_gold) # 2nd-floor belt line
	_deco_box(Vector3(19.8, 0.24, 0.18), origin + Vector3(0, 0.18, 7.45), shop_stone)
	_add_rooftop_hvac(origin + Vector3(-6.0, 7.70, -2.5))
	_add_rooftop_hvac(origin + Vector3(5.5, 7.70, 1.5))
	_add_rooftop_skylight(origin + Vector3(0.0, 7.70, -0.5), Vector2(5.2, 2.2))
	# Two-story-tall iconic electric guitar landmark outside Thermal Fret & Luthiery!
	_deco_box(Vector3(1.75, 0.78, 1.75), origin + Vector3(-7.6, 0.45, 9.05), shop_stone)
	_deco_box(Vector3(1.92, 0.12, 1.92), origin + Vector3(-7.6, 0.88, 9.05), shop_gold)
	var giant_g := _spawn_glb("res://assets/models/guitar_lp.glb", origin + Vector3(-7.6, 0.94, 9.05), Vector3(-6.0, 18.0, -8.0))
	if giant_g != null:
		giant_g.scale = Vector3.ONE * 5.6
		GuitarCatalog.apply_visual_spec(giant_g, _shop_catalog[0])
		add_child(giant_g)

	var shop_marquee := _add_sign(origin + Vector3(0.0, 3.62, 7.65), "M1 · THERMAL FRET & LUTHIERY (GUITARS)", Color(0.98, 0.86, 0.42))
	shop_marquee.pixel_size = 0.0040
	_shop_door = SlidingDoor.new()
	_shop_door.name = "GuitarStoreDoor"
	_shop_door.position = origin + Vector3(-0.74, 0.12, 7.38)
	add_child(_shop_door)
	_shop_door.setup(1.48, 2.35, 0.07, Color(0.18, 0.28, 0.36), "Guitar Store Door", 1.0)

	# Trigger inside store to advance stage 0 -> 1
	var shop_area := Area3D.new()
	shop_area.position = origin + Vector3(0, 1.4, 4.8)
	var acol := CollisionShape3D.new()
	var ashape := BoxShape3D.new()
	ashape.size = Vector3(18.0, 2.4, 4.0)
	acol.shape = ashape
	shop_area.add_child(acol)
	shop_area.body_entered.connect(func(b: Node3D) -> void:
		if b == _player and GameState.mission1_stage == 0:
			GameState.mission1_stage = 1
			GameState.save_game()
			GameState.state_changed.emit()
	)
	add_child(shop_area)

	_deco_box(Vector3(8.6, 0.85, 0.18), origin + Vector3(0, 3.72, 7.58), _mat(Color(0.08, 0.12, 0.18), 0.4, 0.2))
	_add_sign(origin + Vector3(0, 3.72, 7.72), "THERMAL FRET & LUTHIERY", Color(0.98, 0.82, 0.42))

	for lx in [-5.0, 5.0]:
		for lz in [-3.5, 2.5]:
			var sl := OmniLight3D.new()
			sl.position = origin + Vector3(lx, 3.80, lz)
			sl.light_color = Color(1.0, 0.94, 0.84)
			sl.light_energy = 1.65
			sl.omni_range = 14.5
			sl.shadow_enabled = false
			add_child(sl)

	# Section Signage inside Showroom
	_add_sign(origin + Vector3(0.0, 3.55, -7.20), "ELECTRIC HERITAGE WALL", Color(0.96, 0.84, 0.46))
	_add_sign(origin + Vector3(-9.68, 3.45, -1.2), "CUSTOM & SHRED ALCOVE", Color(0.70, 0.88, 1.0)).rotation_degrees = Vector3(0, 90, 0)
	_add_sign(origin + Vector3(9.68, 3.45, -1.2), "ACOUSTIC GALLERY", Color(0.96, 0.84, 0.46)).rotation_degrees = Vector3(0, -90, 0)

	# Slat wood paneling on Back, West, and East walls
	_deco_box(Vector3(18.0, 2.8, 0.06), origin + Vector3(0.0, 1.85, -7.24), dark_slat)
	_deco_box(Vector3(0.06, 2.8, 11.5), origin + Vector3(-9.72, 1.85, -0.8), dark_slat)
	_deco_box(Vector3(0.06, 2.8, 7.8), origin + Vector3(9.72, 1.85, -2.65), slat_wood)

	var rail := _mat(Color("#422d26"), .83, .0)
	for i in range(12):
		_deco_box(Vector3(18.0, .018, .024), origin + Vector3(0, .32 + float(i) * .24, -7.196), rail)

	# 1) NORTH ELECTRIC HERO WALL (indices 0..11)
	for i in range(12):
		var spec: Dictionary = _shop_catalog[i]
		var gx := -8.25 + float(i) * 1.50
		var mnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(gx, 2.265, -7.20), Vector3.ZERO)
		if mnt != null:
			add_child(mnt)
		var g_node := _spawn_glb(str(spec["glb"]), origin + Vector3(gx, 1.48, -7.08), Vector3.ZERO)
		if g_node != null:
			GuitarCatalog.apply_visual_spec(g_node, spec)
			add_child(g_node)
		_add_guitar_tag(origin + Vector3(gx, 1.34, -7.05), Vector3.ZERO, spec)
		_make_interact_box(
			"Inspect_" + str(spec["id"]),
			Vector3(1.15, 1.28, .62),
			origin + Vector3(gx, 2.00, -6.88),
			"[E] Inspect %s ($%d)" % [str(spec["name"]), int(spec["price"])],
			func(_actor: Node) -> void:
				_open_guitar_inspect(spec)
		)

	# The lower row offers additional finishes on the same body families.
	var lower_finishes := ["surf_green", "nebula_violet", "olympic_white", "goldtop", "emerald_burst", "obsidian"]
	for i in range(12):
		var spec := _shop_catalog[i].duplicate(true)
		var finish: String = lower_finishes[i % lower_finishes.size()]
		var finish_item := GuitarCatalog.find_item(GuitarCatalog.FINISHES, finish)
		spec["id"] = str(spec["id"]) + "_wall_" + finish
		spec["name"] = "%s · %s" % [spec["name"], finish_item["name"]]
		spec["visual"]["finish"] = finish
		spec["notes"] = "Showroom finish: " + str(finish_item["name"])
		spec["price"] = mini(495, int(spec["price"]) + int(finish_item["cost"]))
		var gx := -8.25 + float(i) * 1.50
		var pos := origin + Vector3(gx, .18, -7.08)
		var guitar := _spawn_glb(str(spec["glb"]), pos, Vector3.ZERO)
		GuitarCatalog.apply_visual_spec(guitar, spec)
		add_child(guitar)
		var mount := _spawn_glb("res://assets/models/wall_mount.glb", pos + Vector3(0, 0.785, -0.12), Vector3.ZERO)
		add_child(mount)
		_add_guitar_tag(origin + Vector3(gx, .16, -6.97), Vector3.ZERO, spec)
		_make_interact_box("Inspect_" + str(spec["id"]), Vector3(1.06, 1.07, .55),
			origin + Vector3(gx, .72, -6.92), "[E] Inspect %s" % spec["name"],
			func(_actor: Node) -> void: _open_guitar_inspect(spec)
		)

	# 2) WEST CUSTOM & METAL GALLERY (indices 12..19) — cleanly clear of the elevator (z=1.6..3.5)!
	for i in range(8):
		var spec: Dictionary = _shop_catalog[12 + i]
		var gz := -5.90 + float(i) * 0.88
		var mnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(-9.68, 2.185, gz), Vector3(0, 90, 0))
		if mnt != null:
			add_child(mnt)
		var g_node := _spawn_glb(str(spec["glb"]), origin + Vector3(-9.54, 1.40, gz), Vector3(0, 90, 0))
		if g_node != null:
			GuitarCatalog.apply_visual_spec(g_node, spec)
			add_child(g_node)
		_add_guitar_tag(origin + Vector3(-9.50, 1.06, gz), Vector3(0, 90, 0), spec)
		_make_interact_box(
			"Inspect_" + str(spec["id"]),
			Vector3(1.00, 1.60, 1.10),
			origin + Vector3(-9.20, 1.75, gz),
			"[E] Inspect %s ($%d)" % [str(spec["name"]), int(spec["price"])],
			func(_actor: Node) -> void:
				_open_guitar_inspect(spec)
		)

	# 3) EAST ACOUSTIC GALLERY (indices 28..35) — packed cleanly at z=-5.8..+0.5, completely clear of East Stairs!
	for i in range(8):
		var spec: Dictionary = _shop_catalog[28 + i]
		var gz := -5.80 + float(i) * 0.90
		var mnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(9.68, 2.185, gz), Vector3(0, -90, 0))
		if mnt != null:
			add_child(mnt)
		var g_node := _spawn_glb(str(spec["glb"]), origin + Vector3(9.54, 1.38, gz), Vector3(0, -90, 0))
		if g_node != null:
			GuitarCatalog.apply_visual_spec(g_node, spec)
			add_child(g_node)
		_add_guitar_tag(origin + Vector3(9.46, 1.04, gz), Vector3(0, -90, 0), spec)
		_make_interact_box(
			"Inspect_" + str(spec["id"]),
			Vector3(1.00, 1.60, 1.10),
			origin + Vector3(9.15, 1.75, gz),
			"[E] Inspect %s ($%d)" % [str(spec["name"]), int(spec["price"])],
			func(_actor: Node) -> void:
				_open_guitar_inspect(spec)
		)

	# 4) CENTER DOUBLE-SIDED FLOOR DISPLAY RACKS (indices 20..27 -> 8 guitars!)
	var rack_x := [-5.0, -3.5, -2.0, -0.5, -5.0, -3.5, -2.0, -0.5]
	var rack_z := [-3.3, -3.3, -3.3, -3.3, -1.7, -1.7, -1.7, -1.7]
	var rack_rot := [180.0, 180.0, 180.0, 180.0, 0.0, 0.0, 0.0, 0.0]
	_deco_box(Vector3(6.2, 0.10, 2.2), origin + Vector3(-2.75, 0.17, -2.5), _mat(Color(0.16, 0.17, 0.20), 0.7, 0.0))
	for i in range(8):
		var spec: Dictionary = _shop_catalog[20 + i]
		var st := _spawn_glb("res://assets/models/guitar_stand.glb", origin + Vector3(rack_x[i], 0.22, rack_z[i]), Vector3(0, rack_rot[i], 0))
		if st != null:
			add_child(st)
			var g_node := _spawn_glb(str(spec["glb"]), _stand_pose().origin, Vector3(-12.0, 0.0, 0.0))
			if g_node != null:
				GuitarCatalog.apply_visual_spec(g_node, spec)
				st.add_child(g_node)
		var front_off := 0.35 if rack_rot[i] == 0.0 else -0.35
		_add_guitar_tag(origin + Vector3(rack_x[i], 0.38, rack_z[i] + front_off * 0.65), Vector3(-28.0 if rack_rot[i] == 0.0 else 28.0, rack_rot[i], 0.0), spec)
		_make_interact_box(
			"Inspect_" + str(spec["id"]),
			Vector3(0.95, 1.40, 0.75),
			origin + Vector3(rack_x[i], 0.85, rack_z[i] + front_off),
			"[E] Inspect %s ($%d)" % [str(spec["name"]), int(spec["price"])],
			func(_actor: Node) -> void:
				_open_guitar_inspect(spec)
		)

	# Center Showroom Islands: Pedals, Cases, Accessories Shelves
	_static_box("PedalIsland", Vector3(3.2, 0.88, 1.1), origin + Vector3(-2.4, 0.56, 2.2), counter_mat)
	for px in [-3.2, -1.6]:
		var ped := _spawn_glb("res://assets/models/pedalboard.glb", origin + Vector3(px, 1.00, 2.2), Vector3.ZERO)
		if ped != null:
			add_child(ped)

	var acc_shelf := _spawn_glb("res://assets/models/bookshelf.glb", origin + Vector3(8.7, 0.12, -3.2), Vector3(0, -90, 0))
	if acc_shelf != null:
		add_child(acc_shelf)
	_static_box("AccCol", Vector3(0.42, 1.85, 1.10), origin + Vector3(8.7, 1.04, -3.2), _invisible_mat())

	# ===== TRUE FULL 2ND FLOOR, WORKING ELEVATOR, STAIRCASE & PACKED GALLERIES =====
	var mez_y := 3.62
	var mez_front_z := 1.50
	_static_box("ShopMezzanine", Vector3(19.6, 0.18, 8.85), origin + Vector3(0.0, mez_y - 0.09, -2.92), floor_wood)
	# Balcony safety railings (glass + gold) along z=+1.50, leaving East Stair landing x in [7.75, 9.85] & Elevator landing x in [-9.1, -6.9] WIDE OPEN!
	_static_box("MezRailColM", Vector3(14.65, 1.05, 0.12), origin + Vector3(0.425, mez_y + 0.52, mez_front_z - 0.06), _invisible_mat())
	_deco_box(Vector3(14.65, 0.07, 0.09), origin + Vector3(0.425, mez_y + 1.02, mez_front_z - 0.06), shop_gold)
	_deco_box(Vector3(14.65, 0.88, 0.04), origin + Vector3(0.425, mez_y + 0.50, mez_front_z - 0.06), _glass_mat())

	# REAL WORKING GLASS & STEEL ELEVATOR (West atrium corner: x=-8.0, z=2.55)
	var elev_x := -8.0
	var elev_z := 2.55
	var elev_m := _mat(Color(0.14, 0.17, 0.22), 0.38, 0.72)
	for ex in [-1.02, 1.02]:
		_deco_box(Vector3(0.14, 7.25, 0.14), origin + Vector3(elev_x + ex, 3.74, elev_z - 0.95), elev_m)
		_deco_box(Vector3(0.14, 7.25, 0.14), origin + Vector3(elev_x + ex, 3.74, elev_z + 0.95), elev_m)
	_deco_box(Vector3(2.15, 7.25, 0.08), origin + Vector3(elev_x, 3.74, elev_z - 0.95), _glass_mat())
	_deco_box(Vector3(0.08, 7.25, 1.95), origin + Vector3(elev_x - 1.02, 3.74, elev_z), _glass_mat())
	_deco_box(Vector3(0.08, 7.25, 1.95), origin + Vector3(elev_x + 1.02, 3.74, elev_z), _glass_mat())
	_deco_box(Vector3(2.22, 0.22, 2.08), origin + Vector3(elev_x, 7.28, elev_z), shop_gold)
	# Animated Sliding Glass Elevator Doors (Floor 1 South & Floor 2 North)
	var ed_f1_l := _deco_box(Vector3(0.96, 2.45, 0.05), origin + Vector3(elev_x - 0.48, 1.35, elev_z + 0.95), _glass_mat())
	var ed_f1_r := _deco_box(Vector3(0.96, 2.45, 0.05), origin + Vector3(elev_x + 0.48, 1.35, elev_z + 0.95), _glass_mat())
	var ed_f2_l := _deco_box(Vector3(0.96, 2.45, 0.05), origin + Vector3(elev_x - 0.48, mez_y + 1.24, elev_z - 0.95), _glass_mat())
	var ed_f2_r := _deco_box(Vector3(0.96, 2.45, 0.05), origin + Vector3(elev_x + 0.48, mez_y + 1.24, elev_z - 0.95), _glass_mat())
	_add_sign(origin + Vector3(elev_x, 3.15, elev_z + 1.08), "ELEVATOR · 2F GUITARS & AMPS", Color(0.45, 0.92, 1.0)).pixel_size = 0.0028
	_add_sign(origin + Vector3(elev_x, mez_y + 2.85, elev_z - 1.08), "ELEVATOR · 1F MAIN SHOWROOM", Color(0.45, 0.92, 1.0)).pixel_size = 0.0028
	# Illuminated Elevator Call Buttons (Floor 1 -> Floor 2, Floor 2 -> Floor 1)
	_deco_box(Vector3(0.18, 0.36, 0.08), origin + Vector3(elev_x + 1.18, 1.35, elev_z + 0.92), elev_m)
	_deco_box(Vector3(0.10, 0.10, 0.09), origin + Vector3(elev_x + 1.18, 1.38, elev_z + 0.93), _mat(Color(0.32, 0.92, 1.0), 0.2, 0.0))
	var slide_doors := func(dl: Node3D, dr: Node3D, on_done: Callable) -> void:
		var lx0 := origin.x + elev_x - 0.48
		var rx0 := origin.x + elev_x + 0.48
		var tw := create_tween().set_parallel(true)
		tw.tween_property(dl, "position:x", lx0 - 0.46, 0.24)
		tw.tween_property(dr, "position:x", rx0 + 0.46, 0.24)
		tw.chain().tween_callback(on_done)
		tw.chain().tween_interval(0.35)
		tw.chain().tween_property(dl, "position:x", lx0, 0.28)
		tw.parallel().tween_property(dr, "position:x", rx0, 0.28)
	_make_interact_box(
		"ShopElevatorUp",
		Vector3(1.5, 2.2, 1.4),
		origin + Vector3(elev_x, 1.25, elev_z + 1.25),
		"[E] Take Elevator to 2nd Floor (Boutique Guitars & Amps)",
		func(_actor: Node) -> void:
			AudioManager.play_door()
			slide_doors.call(ed_f1_l, ed_f1_r, func() -> void:
				_player.unstuck_to(origin + Vector3(elev_x, mez_y + 0.14, elev_z - 1.85), 180.0)
				_hud.show_notification("2nd Floor: Tim Henson TOD10, Mastery Vault & Amps!")
			)
	)
	_make_interact_box(
		"ShopElevatorDown",
		Vector3(1.5, 2.2, 1.4),
		origin + Vector3(elev_x, mez_y + 1.15, elev_z - 1.25),
		"[E] Take Elevator to 1st Floor (Main Showroom)",
		func(_actor: Node) -> void:
			AudioManager.play_door()
			slide_doors.call(ed_f2_l, ed_f2_r, func() -> void:
				_player.unstuck_to(origin + Vector3(elev_x, 0.24, elev_z + 1.85), 0.0)
				_hud.show_notification("1st Floor: Main Showroom & Checkout!")
			)
	)

	# Sleek floating staircase tucked flush along the EAST wall (x=+8.65) — clear of elevator & wide open lobby!
	var stair_x := 8.65
	var stair_w := 1.65
	var z_start := 6.30
	var z_end := mez_front_z
	var rise := mez_y - 0.12
	var run := z_start - z_end
	var slope_len := sqrt(run * run + rise * rise)
	var slope_ang := atan2(rise, run)
	var ramp := StaticBody3D.new()
	ramp.name = "ShopStairRamp"
	ramp.position = origin + Vector3(stair_x, 0.12 + rise * 0.5 - 0.06, (z_start + z_end) * 0.5)
	ramp.rotation.x = slope_ang
	var rcol := CollisionShape3D.new()
	var rsh := BoxShape3D.new()
	rsh.size = Vector3(stair_w, 0.16, slope_len + 0.15)
	rcol.shape = rsh
	ramp.add_child(rcol)
	add_child(ramp)
	var steps_n := 16
	for si in range(steps_n):
		var u := (float(si) + 0.5) / float(steps_n)
		_deco_box(Vector3(stair_w, 0.08, run / float(steps_n) + 0.04), origin + Vector3(stair_x, 0.12 + u * rise, lerpf(z_start, z_end, u)), slat_wood)
	# Single sleek inner glass/gold handrail (outer side hugs east wall cleanly)
	var rail_bar := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = Vector3(0.055, 0.055, slope_len)
	rail_bar.mesh = rbm
	rail_bar.material_override = shop_gold
	rail_bar.position = origin + Vector3(stair_x - stair_w * 0.5, 0.12 + rise * 0.5 + 0.92, (z_start + z_end) * 0.5)
	rail_bar.rotation.x = slope_ang
	add_child(rail_bar)
	var str_bar := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.08, 0.18, slope_len + 0.10)
	str_bar.mesh = sbm
	str_bar.material_override = shop_trim
	str_bar.position = origin + Vector3(stair_x, 0.12 + rise * 0.5 - 0.12, (z_start + z_end) * 0.5)
	str_bar.rotation.x = slope_ang
	add_child(str_bar)
	_add_sign(origin + Vector3(stair_x - 0.1, 2.45, 6.25), "↑ 2ND FLOOR GUITARS & AMPS", Color(0.98, 0.84, 0.42)).pixel_size = 0.0024

	# Upstairs lighting (optimized 2x2 non-shadowed fills for fast GPU perf)
	for lx in [-5.0, 5.0]:
		for lz in [-4.5, 0.0]:
			var ul := OmniLight3D.new()
			ul.position = origin + Vector3(lx, 6.95, lz)
			ul.light_color = Color(1.0, 0.93, 0.82)
			ul.light_energy = 1.05
			ul.omni_range = 14.0
			ul.shadow_enabled = false
			add_child(ul)
	_add_sign(origin + Vector3(-4.2, 6.82, -7.20), "2ND FLOOR · BOUTIQUE GUITARS & AMP GALLERY", Color(0.98, 0.84, 0.42)).pixel_size = 0.0028

	# 5 Interactive Boutique Amps along upper back wall!
	var amp_defs := [
		["clean_combo", "SoCal Clean Tube Combo", 220.0, 0.55, Color(0.18, 0.24, 0.34), -7.6],
		["brit_crunch", "British Crunch Stack", 196.0, 0.72, Color(0.46, 0.16, 0.14), -4.6],
		["modern_gain", "Modern High-Gain Half-Stack", 146.8, 0.88, Color(0.12, 0.14, 0.18), -1.6],
		["jazz_chorus", "Studio Jazz Chorus", 246.9, 0.42, Color(0.24, 0.34, 0.42), 5.4],
		["acoustic_pre", "Boutique Acoustic Preamp", 293.7, 0.38, Color(0.48, 0.32, 0.18), 8.2],
	]
	for ad in amp_defs:
		var aid := str(ad[0])
		var aname := str(ad[1])
		var afreq := float(ad[2])
		var abright := float(ad[3])
		var acol_m := _mat(ad[4] as Color, 0.52, 0.25)
		var ax := float(ad[5])
		_deco_box(Vector3(1.15, 0.24, 0.85), origin + Vector3(ax, mez_y + 0.12, -6.35), acol_m)
		var amp_m := _spawn_glb("res://assets/models/tube_amp.glb", origin + Vector3(ax, mez_y + 0.24, -6.35), Vector3.ZERO)
		if amp_m != null:
			add_child(amp_m)
		_add_sign(origin + Vector3(ax, mez_y + 1.48, -7.15), aname, Color(0.86, 0.94, 1.0)).pixel_size = 0.0024
		_make_interact_box(
			"Amp_" + aid,
			Vector3(1.25, 1.40, 1.15),
			origin + Vector3(ax, mez_y + 0.85, -6.20),
			"[E] Audition & Select %s" % aname,
			func(_actor: Node) -> void:
				GameState.selected_amp_id = aid
				GameState.save_game()
				AudioManager.play_guitar_pluck(afreq, abright)
				_hud.show_notification("Active amp set to %s!" % aname)
		)

	# Upstairs slat-wood feature walls + 12 extra wall-mounted guitars (West & East galleries!)
	_deco_box(Vector3(0.06, 2.7, 8.2), origin + Vector3(-9.72, mez_y + 1.65, -3.0), dark_slat)
	_deco_box(Vector3(0.06, 2.7, 8.2), origin + Vector3(9.72, mez_y + 1.65, -3.0), slat_wood)
	for wi in range(6):
		var gz := -6.1 + float(wi) * 1.32
		var wspec: Dictionary = _shop_catalog[(36 + wi) % _shop_catalog.size()]
		var wmnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(-9.68, mez_y + 2.125, gz), Vector3(0, 90, 0))
		if wmnt != null:
			add_child(wmnt)
		var wg := _spawn_glb(str(wspec["glb"]), origin + Vector3(-9.54, mez_y + 1.34, gz), Vector3(0, 90, 0))
		if wg != null:
			GuitarCatalog.apply_visual_spec(wg, wspec)
			add_child(wg)
		_add_guitar_tag(origin + Vector3(-9.48, mez_y + 1.00, gz), Vector3(0, 90, 0), wspec)
		_make_interact_box("Inspect2W_%d" % wi, Vector3(0.95, 1.50, 1.05), origin + Vector3(-9.20, mez_y + 1.6, gz), "[E] Inspect %s ($%d)" % [str(wspec["name"]), int(wspec["price"])], func(_actor: Node) -> void: _open_guitar_inspect(wspec))

		var espec: Dictionary = _shop_catalog[(40 + wi) % _shop_catalog.size()]
		var emnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(9.68, mez_y + 2.125, gz), Vector3(0, -90, 0))
		if emnt != null:
			add_child(emnt)
		var eg := _spawn_glb(str(espec["glb"]), origin + Vector3(9.54, mez_y + 1.34, gz), Vector3(0, -90, 0))
		if eg != null:
			GuitarCatalog.apply_visual_spec(eg, espec)
			add_child(eg)
		_add_guitar_tag(origin + Vector3(9.48, mez_y + 1.00, gz), Vector3(0, -90, 0), espec)
		_make_interact_box("Inspect2E_%d" % wi, Vector3(0.95, 1.50, 1.05), origin + Vector3(9.20, mez_y + 1.6, gz), "[E] Inspect %s ($%d)" % [str(espec["name"]), int(espec["price"])], func(_actor: Node) -> void: _open_guitar_inspect(espec))

	# Upstairs Center Boutique Floor Islands (all 10 exotic burl/flame guitars incl. Ibanez RG1070PBZ!)
	var bq_lbl := _add_sign(origin + Vector3(-4.5, mez_y + 2.38, -7.12), "BOUTIQUE & BURL COLLECTION (RG1070PBZ)", Color(0.45, 0.90, 1.0))
	bq_lbl.pixel_size = 0.0026
	_deco_box(Vector3(14.5, 0.02, 4.4), origin + Vector3(-0.2, mez_y + 0.01, -2.5), _mat(Color(0.22, 0.17, 0.21), 0.95, 0.0))
	var up_x := [-7.0, -5.5, -4.0, -2.5, -1.0, -7.0, -5.5, -4.0, -2.5, -1.0]
	var up_z := [-3.4, -3.4, -3.4, -3.4, -3.4, -1.2, -1.2, -1.2, -1.2, -1.2]
	for ui in range(mini(10, _shop_catalog.size() - 36)):
		var uspec: Dictionary = _shop_catalog[36 + ui]
		var ux: float = up_x[ui]
		var uz: float = up_z[ui]
		var ustand := _spawn_glb("res://assets/models/guitar_stand.glb", origin + Vector3(ux, mez_y, uz), Vector3.ZERO)
		if ustand != null:
			add_child(ustand)
			var ug := _spawn_glb(str(uspec["glb"]), _stand_pose().origin, Vector3(-12.0, 0.0, 0.0))
			if ug != null:
				GuitarCatalog.apply_visual_spec(ug, uspec)
				ustand.add_child(ug)
		_add_guitar_tag(origin + Vector3(ux, mez_y + 0.30, uz + 0.42), Vector3(-24.0, 0.0, 0.0), uspec)
		_make_interact_box(
			"InspectUp_" + str(uspec["id"]),
			Vector3(0.95, 1.40, 0.85),
			origin + Vector3(ux, mez_y + 0.72, uz + 0.25),
			"[E] Inspect %s ($%d)" % [str(uspec["name"]), int(uspec["price"])],
			func(_actor: Node) -> void:
				_open_guitar_inspect(uspec)
		)

	# Wall-Hung Signature & Mastery Camo Vault on the open 2nd-floor North velvet slat wall (Tim Henson TOD10 + 5 Camos)
	var vault_velvet := _mat(Color(0.08, 0.06, 0.13), 0.72, 0.15)
	_deco_box(Vector3(6.6, 2.75, 0.08), origin + Vector3(2.10, mez_y + 1.65, -7.24), vault_velvet)
	var vault_lbl := _add_sign(origin + Vector3(2.10, mez_y + 2.86, -7.12), "SIGNATURE & MASTERY VAULT  ·  TOD10 & DARK MATTER", Color(0.84, 0.42, 1.0))
	vault_lbl.pixel_size = 0.0025
	var vault_x := [-0.65, 0.45, 1.55, 2.65, 3.75, 4.85]
	for vi in range(mini(6, maxi(0, _shop_catalog.size() - 46))):
		var vspec: Dictionary = _shop_catalog[46 + vi]
		var vx: float = vault_x[vi]
		var mnt := _spawn_glb("res://assets/models/wall_mount.glb", origin + Vector3(vx, mez_y + 2.165, -7.16), Vector3.ZERO)
		if mnt != null:
			add_child(mnt)
		var vg := _spawn_glb(str(vspec["glb"]), origin + Vector3(vx, mez_y + 1.38, -7.02), Vector3.ZERO)
		if vg != null:
			GuitarCatalog.apply_visual_spec(vg, vspec)
			add_child(vg)
		_add_guitar_tag(origin + Vector3(vx, mez_y + 0.92, -6.96), Vector3(-10.0, 0.0, 0.0), vspec)
		_make_interact_box(
			"InspectVault_" + str(vspec["id"]),
			Vector3(1.10, 1.85, 1.15),
			origin + Vector3(vx, mez_y + 1.50, -6.65),
			"[E] Inspect %s ($%d)" % [str(vspec["name"]), int(vspec["price"])],
			func(_actor: Node) -> void:
				_open_guitar_inspect(vspec)
		)

	# Upstairs Audition Lounge bench + guitar audition stools EVERYWHERE (both Floor 1 & Floor 2!)
	_deco_box(Vector3(2.8, 0.44, 0.65), origin + Vector3(5.6, mez_y + 0.22, -2.5), counter_mat)
	for st_pos in [
		# Floor 1 audition stools around racks, amps, acoustics & showroom floor (clear of elevator doors!)
		Vector3(-6.4, 0.12, -2.5), Vector3(-3.8, 0.12, -0.5), Vector3(-1.2, 0.12, -0.5),
		Vector3(-5.2, 0.12, 4.6), Vector3(-5.2, 0.12, 6.0), Vector3(7.8, 0.12, -1.6),
		Vector3(7.8, 0.12, 0.8), Vector3(3.8, 0.12, -5.2),
		# Floor 2 audition stools throughout Boutique Gallery, Amp Wall & Lounge (clear of elevator!)
		Vector3(-6.2, mez_y, -4.7), Vector3(-3.2, mez_y, -4.7), Vector3(-0.2, mez_y, -4.7),
		Vector3(5.2, mez_y, -4.6), Vector3(7.8, mez_y, -4.6), Vector3(-4.6, mez_y, -0.4),
		Vector3(-2.6, mez_y, 0.1), Vector3(6.2, mez_y, -0.6),
	]:
		var stl := _spawn_glb("res://assets/models/lab_stool.glb", origin + st_pos, Vector3.ZERO)
		if stl != null:
			add_child(stl)
	for cz in [-2.6, -2.0, -1.4]:
		var gc := _spawn_glb("res://assets/models/guitar_case.glb", origin + Vector3(4.1, 0.12, cz), Vector3(0, 90, 0))
		if gc != null:
			add_child(gc)

	# Amp & Demo Corner (South-West Showroom)
	for az in [4.2, 5.2, 6.2]:
		var amp := _spawn_glb("res://assets/models/tube_amp.glb", origin + Vector3(-9.1, 0.12, az), Vector3(0, 90, 0))
		if amp != null:
			add_child(amp)
	_make_interact_box(
		"DemoAmpTrigger",
		Vector3(1.2, 1.2, 2.4),
		origin + Vector3(-8.5, 0.65, 5.2),
		"[E] Test Tube Amp Sound",
		func(_actor: Node) -> void:
			AudioManager.play_guitar_pluck(220.0)
			_hud.show_notification("Tested showroom tube amp clean tone!")
	)

	# Checkout, Custom Luthiery Workbench & Male Master Luthier Andrew NPC
	_static_box("CheckoutCounter", Vector3(1.1, 0.98, 5.4), origin + Vector3(5.2, 0.61, 2.0), counter_mat)
	_deco_box(Vector3(0.95, 0.03, 1.35), origin + Vector3(5.2, 1.11, 0.2), _mat(Color(0.10, 0.22, 0.34), 0.55, 0.0))
	var bench_sign := _add_sign(origin + Vector3(5.2, 1.48, 0.2), "CUSTOM 3D LUTHIERY BENCH", Color(0.55, 0.92, 0.98))
	bench_sign.rotation_degrees = Vector3(0, -90, 0)
	bench_sign.pixel_size = 0.0024

	_make_interact_box(
		"StoreCustomizerTrigger",
		Vector3(1.4, 1.5, 1.6),
		origin + Vector3(4.9, 1.05, 0.2),
		"[E] Open 3D Custom Guitar Workbench",
		func(_actor: Node) -> void:
			if GameState.mission1_stage < 2:
				_hud.show_notification("Speak with Andrew first to start browsing & custom building!")
				return
			_player.set_ui_locked(true)
			var mode := "buy_custom" if GameState.purchased_guitar_id.is_empty() else "modify_owned"
			var base_spec: Dictionary = GameState.purchased_guitar if mode == "modify_owned" else _shop_catalog[0]
			_hud.open_customizer(mode, base_spec)
	)

	# Explicit Checkout Hardshell Case Anchor & Pickup Trigger on South Countertop beside Andrew
	_checkout_case_anchor = Node3D.new()
	_checkout_case_anchor.name = "CheckoutCaseAnchor"
	_checkout_case_anchor.position = origin + Vector3(5.2, 1.13, 3.65)
	_checkout_case_anchor.rotation_degrees = Vector3(-90.0, -90.0, 0.0)
	add_child(_checkout_case_anchor)

	_checkout_pickup = _make_interact_box(
		"CheckoutCasePickup",
		Vector3(1.15, 1.25, 1.35),
		origin + Vector3(5.2, 1.35, 3.65),
		"[E] Pick Up Hardshell Case",
		func(_actor: Node) -> void:
			if _handling_item or GameState.guitar_location != GameState.GuitarLocation.CHECKOUT:
				return
			GameState.move_guitar(GameState.GuitarLocation.CARRY_CASE)
			AudioManager.play_click()
			_refresh_guitar_props(GameState.purchased_guitar, true)
			_hud.show_notification("Picked up your hardshell case! Carry it home to Apartment 4B.")
	)

	_andrew_char = StylizedCharacter.new()
	_andrew_char.name = "AndrewNPC"
	_andrew_char.position = origin + Vector3(6.3, 0.12, 2.4)
	_andrew_char.rotation_degrees = Vector3(0, -90, 0)
	add_child(_andrew_char)
	_andrew_char.setup(
		Color(0.84, 0.68, 0.56),
		Color(0.24, 0.16, 0.10),
		Color(0.56, 0.26, 0.12), # Master Luthier warm leather/brown jacket
		Color(0.90, 0.90, 0.88),
		Color(0.18, 0.24, 0.34),
		Color(0.14, 0.12, 0.11),
		_player,
		"res://assets/models/character_male_casual.glb",
		false,
		"apron"
	)

	_andrew_char.enable_roaming(origin + Vector3(6.8, 0.12, 2.4), 1.1, 0.60)
	_make_interact_box(
		"ShopkeeperTrigger",
		Vector3(1.4, 1.9, 1.6),
		origin + Vector3(5.8, 1.05, 2.4),
		"[E] Talk to Andrew (Master Luthier)",
		func(_actor: Node) -> void:
			if GameState.mission1_stage <= 1:
				GameState.mission1_stage = 2
				GameState.save_game()
				GameState.state_changed.emit()
				_open_dialogue("Andrew: Master Luthier", [
					"Welcome to Thermal Fret & Luthiery, %s! Browse all 36 guitars on our Electric Wall, Custom Alcove, Acoustic Gallery, and center racks." % GameState.player_name,
					"Inspect at least 3 guitars to compare finishes, bridges, scale lengths, and alloys, or step to my Custom 3D Luthiery Bench right here to build your own!",
					"Once you purchase, carry the hardshell case home to your apartment, unlatch it, and place your guitar onto its stand."
				], _andrew_char)
			elif GameState.mission1_stage == 2:
				_open_dialogue("Andrew: Master Luthier", [
					"You've inspected %d/3 guitars so far. Press [E] on any wall/rack guitar to inspect, or build one on the Custom 3D Workbench!" % mini(GameState.inspected_guitars.size(), 3)
				], _andrew_char)
			else:
				_open_dialogue("Andrew: Master Luthier", [
					"That %s is an awesome pick! Take your guitar home or visit Dr. Anita Penkova across University Ave at the Teaching Studio." % str(GameState.purchased_guitar.get("name", "guitar"))
				], _andrew_char)
	)


func _build_cafe_and_bookstore() -> void:
	var origin := Vector3(26.5, 0.0, -6.0)
	var stucco := _mat(Color(0.85, 0.77, 0.65), 0.85, 0.0)
	var brick_base := _mat(Color(0.45, 0.22, 0.18), 0.84, 0.0)
	var stone := _mat(Color(0.75, 0.71, 0.65), 0.82, 0.0)
	var espresso := _mat(Color(0.20, 0.14, 0.11), 0.55, 0.08)
	var awning_red := _mat(Color(0.58, 0.18, 0.16), 0.76, 0.0)
	var brass := _mat(Color(0.82, 0.66, 0.32), 0.32, 0.78)
	_static_box("CafeBuilding", Vector3(9.5, 4.4, 8.2), origin + Vector3(0, 2.2, 0), stucco)
	# Base brick bulkhead, cornice & stepped parapet
	_deco_box(Vector3(9.72, 0.88, 8.42), origin + Vector3(0, 0.44, 0), brick_base)
	_deco_box(Vector3(9.88, 0.24, 8.58), origin + Vector3(0, 4.38, 0), stone)
	_deco_box(Vector3(9.66, 0.52, 8.36), origin + Vector3(0, 4.74, 0), stucco)
	_deco_box(Vector3(9.92, 0.12, 8.62), origin + Vector3(0, 5.04, 0), brick_base)
	# Corner & mid pilasters
	for px in [-4.72, -1.6, 1.6, 4.72]:
		_deco_box(Vector3(0.30, 4.32, 0.24), origin + Vector3(px, 2.20, 4.14), stone)
	# Multi-pane warm café storefront windows + central entry door
	_add_framed_window(origin + Vector3(-2.6, 1.80, 4.15), Vector2(2.6, 1.95), 0.0, espresso, _warm_window_mat(), 2, 1, 0.16)
	_add_framed_window(origin + Vector3(2.6, 1.80, 4.15), Vector2(2.6, 1.95), 0.0, espresso, _warm_window_mat(), 2, 1, 0.16)
	_deco_box(Vector3(1.5, 2.35, 0.10), origin + Vector3(0.0, 1.25, 4.14), espresso)
	_deco_box(Vector3(1.0, 1.85, 0.12), origin + Vector3(0.0, 1.35, 4.15), _warm_window_mat())
	_add_awning(origin + Vector3(0, 2.95, 4.75), 9.0, 1.35, 0.12, awning_red, brass, 1.0, true)
	_deco_box(Vector3(9.06, 0.06, 0.06), origin + Vector3(0, 2.86, 5.44), brass)
	# Side window & rooftop vent/HVAC
	_add_framed_window(origin + Vector3(-4.78, 2.15, 1.0), Vector2(1.8, 1.5), -90.0, espresso, _warm_window_mat(), 1, 1, 0.14)
	_add_rooftop_hvac(origin + Vector3(-2.0, 4.46, -1.2))
	_deco_box(Vector3(0.45, 0.95, 0.45), origin + Vector3(2.6, 4.88, -1.5), _mat(Color(0.55, 0.57, 0.60), 0.45, 0.65))
	_add_sign(origin + Vector3(0, 3.72, 4.26), "TROJAN ROASTERS & BOOKS", Color(0.98, 0.90, 0.72))


func _build_teaching_studio() -> void:
	# Mission 2: Vivian Hall Teaching Studio on East side of Epstein Family Plaza!
	var origin := STUDIO_ORIGIN
	var wall_ext := PBRMaterials.get_material("brick", Color(0.92, 0.52, 0.44), 0.48, true, 0.94, 0.0, 0.78)
	var wall_int := PBRMaterials.get_preset("wall_int")
	var floor_mat := PBRMaterials.get_preset("hardwood")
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
	# University Teaching Studio exterior architecture (sandstone pilasters, cornice, mullions, canopy, skylight)
	var st_stone := _mat(Color(0.82, 0.78, 0.70), 0.80, 0.0)
	var st_steel := _mat(Color(0.18, 0.21, 0.26), 0.40, 0.65)
	_deco_box(Vector3(11.75, 0.26, 9.75), origin + Vector3(0, 3.88, 0), st_stone)
	_deco_box(Vector3(11.40, 0.56, 9.40), origin + Vector3(0, 4.24, 0), wall_ext)
	_deco_box(Vector3(11.70, 0.10, 9.70), origin + Vector3(0, 4.56, 0), st_stone)
	for px in [-5.42, -1.05, 1.05, 5.42]:
		_deco_box(Vector3(0.32, 3.72, 0.30), origin + Vector3(px, 1.92, -4.42), st_stone)
	for wx in [-3.12, 3.12]:
		_add_framed_window(origin + Vector3(wx, 1.95, -4.53), Vector2(3.0, 1.68), 180.0, st_steel, _tinted_window_mat(), 2, 1, 0.16)
		_deco_box(Vector3(3.18, 0.12, 0.22), origin + Vector3(wx, 1.07, -4.50), st_stone)
		_deco_box(Vector3(3.18, 0.12, 0.22), origin + Vector3(wx, 2.83, -4.50), st_stone)
	_add_awning(origin + Vector3(0, 2.68, -5.05), 2.8, 1.35, 0.10, st_steel, st_stone, -1.0, false)
	_add_rooftop_skylight(origin + Vector3(0, 3.92, 0.2), Vector2(4.2, 2.0))
	_add_rooftop_hvac(origin + Vector3(-3.3, 3.92, 1.8))

	_studio_door = SlidingDoor.new()
	_studio_door.name = "TeachingStudioDoor"
	_studio_door.position = origin + Vector3(-0.68, 0.12, -4.38)
	add_child(_studio_door)
	_studio_door.setup(1.36, 2.28, 0.07, Color(0.24, 0.20, 0.18), "Teaching Studio Door", -1.0)

	var sign := _add_sign(origin + Vector3(0, 3.25, -4.60), "VIVIAN HALL · TEACHING STUDIO (M2)", Color(0.98, 0.86, 0.44))
	sign.rotation_degrees = Vector3(0, 180, 0)

	# Concrete patio walkway connecting Biegler/Epstein Plaza promenade to Studio door
	_static_box("StudioWalk", Vector3(4.2, 0.11, 2.8), Vector3(origin.x, 0.055, origin.z - 5.2), PBRMaterials.get_preset("concrete"))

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

	# Framed Lab Posters on East/West walls + acoustic foam panels, marker tray & floor cable mat
	_deco_box(Vector3(0.04, 1.1, 0.85), origin + Vector3(-5.22, 2.05, 0.8), _mat(Color(0.16, 0.30, 0.48), 0.5, 0.0))
	_deco_box(Vector3(0.04, 1.1, 0.85), origin + Vector3(5.22, 2.05, -2.2), _mat(Color(0.56, 0.24, 0.20), 0.5, 0.0))
	_deco_box(Vector3(3.8, 0.08, 0.14), origin + Vector3(0.0, 1.16, 4.16), _mat(Color(0.68, 0.70, 0.74), 0.4, 0.6)) # whiteboard marker tray
	for ax in [-3.4, -2.4, 2.4, 3.4]:
		_deco_box(Vector3(0.65, 0.65, 0.06), origin + Vector3(ax, 2.15, 4.24), _mat(Color(0.20, 0.24, 0.30), 0.95, 0.0))
	_deco_box(Vector3(2.8, 0.014, 1.6), origin + Vector3(1.4, 0.13, 2.3), _mat(Color(0.14, 0.16, 0.20), 0.92, 0.0))
	_deco_box(Vector3(0.03, 0.92, 1.25), origin + Vector3(-5.22, 2.05, -2.8), _mat(Color(0.22, 0.42, 0.48), 0.5, 0.0))
	_deco_box(Vector3(1.45, 0.05, 0.55), origin + Vector3(4.2, 2.15, 3.9), _mat(Color(0.42, 0.30, 0.20), 0.6, 0.0)) # studio wall shelf

	# Dr. Anita Penkova NPC (Female Lead Professor: Tailored White Blazer, Cardinal Top, Wavy Brown Hair, Glasses)
	_penkova_char = StylizedCharacter.new()
	_penkova_char.name = "PenkovaNPC"
	_penkova_char.position = origin + Vector3(-1.8, 0.12, 2.3)
	_penkova_char.rotation_degrees = Vector3(0, 170, 0)
	add_child(_penkova_char)
	_penkova_char.setup(
		Color(0.92, 0.76, 0.65),
		Color(0.20, 0.13, 0.10),
		Color(0.94, 0.95, 0.97), # White lab blazer
		Color(0.52, 0.16, 0.22), # Cardinal inner blouse
		Color(0.16, 0.18, 0.24),
		Color(0.12, 0.12, 0.14),
		_player,
		"res://assets/models/character_female_suit.glb",
		true,
		"lab_coat"
	)

	_penkova_char.enable_roaming(origin + Vector3(-1.8, 0.12, 2.3), 1.1, 0.62)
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

	# Tuning Station Workbench + Purchased Guitar Cradle
	_static_box("TuningWorkbench", Vector3(2.2, 0.88, 1.0), origin + Vector3(1.4, 0.56, 2.3), _mat(Color(0.32, 0.24, 0.18), 0.5, 0.0))
	_studio_stand_anchor = Node3D.new()
	_studio_stand_anchor.position = origin + Vector3(1.80, 1.00, 2.3)
	_studio_stand_anchor.rotation_degrees = Vector3(0, 180, 0)
	add_child(_studio_stand_anchor)
	var st_stand := _spawn_glb("res://assets/models/guitar_stand.glb", Vector3.ZERO, Vector3.ZERO)
	if st_stand != null:
		_studio_stand_anchor.add_child(st_stand)

	_studio_pickup = _make_interact_box(
		"StudioCradleTrigger",
		Vector3(0.90, 1.45, 1.15),
		origin + Vector3(1.80, 1.35, 2.15),
		"[E] Set Guitar in Studio Cradle",
		func(_actor: Node) -> void:
			if _handling_item or GameState.mission1_stage < 4 or GameState.purchased_guitar.is_empty():
				return
			if GameState.guitar_location == GameState.GuitarLocation.STUDIO_BENCH:
				GameState.move_guitar(GameState.GuitarLocation.CARRY_GUITAR)
				_refresh_guitar_props(GameState.purchased_guitar, true)
				_hud.show_notification("Lifted %s from the studio cradle." % str(GameState.purchased_guitar.get("name", "guitar")))
			else:
				GameState.move_guitar(GameState.GuitarLocation.STUDIO_BENCH)
				_refresh_guitar_props(GameState.purchased_guitar, true)
				_hud.show_notification("Seated %s in the studio tuning cradle! Use the Workbench beside it [E]." % str(GameState.purchased_guitar.get("name", "guitar")))
	)

	_studio_setup = _make_interact_box(
		"TuningStationTrigger",
		Vector3(1.05, 1.45, 1.20),
		origin + Vector3(0.80, 1.15, 2.10),
		"[E] Use Guitar Tuning Station",
		func(_actor: Node) -> void:
			if GameState.mission1_stage < 4:
				_hud.show_notification("Buy your first guitar and place it at home first (Mission 1).")
				return
			if GameState.guitar_location != GameState.GuitarLocation.STUDIO_BENCH:
				GameState.move_guitar(GameState.GuitarLocation.STUDIO_BENCH)
				_refresh_guitar_props(GameState.purchased_guitar, true)
			if GameState.mission2_stage < 2:
				GameState.mission2_stage = 2
				GameState.save_game()
				GameState.state_changed.emit()
			var gear := GameState.instrument_gear()
			_player.set_ui_locked(true)
			_hud.open_tuner(GameState.purchased_guitar)
			_thermo.mission2_start(gear)
	)


func _build_upcoming_campus_buildings() -> void:
	var brick := PBRMaterials.get_material("brick", Color(0.92, 0.52, 0.44), 0.48, true, 0.94, 0.0, 0.78)
	var stone := PBRMaterials.get_material("concrete", Color(1.12, 1.10, 1.06), 0.42, true, 0.88, 0.0, 0.35)
	var slate := PBRMaterials.get_material("stucco", Color(0.68, 0.74, 0.82), 0.45, true, 0.85, 0.0, 0.35)

	# Olin Hall of Engineering (OHE): West side of Epstein Plaza, facing East (-90 deg)
	_build_lab_shell("thermal", Vector3(-15.0, 0, 18.2), Vector2(13.2, 11.5), slate, "OLIN HALL · CRYO & THERMAL (M3 to M5)", Color("#b6e9f2"), -90.0)

	# Ronald Tutor Hall (RTH): SW Quad on Bloom Walk (Materials Lab, M8 & M10)
	_build_lab_shell("materials", Vector3(-14.5, 0, 34.0), Vector2(12.4, 11.5), brick, "RONALD TUTOR · MATERIALS (M8 & M10)", Color("#d9e8b4"), 0.0)

	# Viterbi Acoustic Stage (SE along Bloom Walk, M6 + Rhythm Gig)
	_build_lab_shell("venue", Vector3(17.5, 0, 35.0), Vector2(13.0, 11.5), _mat(Color(.30, .28, .36), .86, 0.0), "ACOUSTIC STAGE (M6 & GIG)", Color("#f4ce91"), 0.0)

	# Shared Accessible Research Offices (Rooms 101 Katrina & 102 Stephanie) along Bloom Walk
	_build_research_offices()

	# USC Campus Entrance Arch & Compact Aerospace Wing (East end of Downey Way)
	var gate := Vector3(24.5, 0.0, 6.5)
	var lamp_glow := StandardMaterial3D.new()
	lamp_glow.albedo_color = Color(1.0, 0.90, 0.62)
	lamp_glow.emission_enabled = true
	lamp_glow.emission = Color(1.0, 0.80, 0.36)
	lamp_glow.emission_energy_multiplier = 2.0
	for pz in [-2.8, 2.8]:
		_static_box("CampusPillar" + ("N" if pz < 0 else "S"), Vector3(1.1, 4.5, 1.1), gate + Vector3(0, 2.25, pz), brick)
		_deco_box(Vector3(1.38, 0.65, 1.38), gate + Vector3(0, 0.33, pz), stone) # plinth
		_deco_box(Vector3(1.42, 0.24, 1.42), gate + Vector3(0, 4.56, pz), stone) # cap
		_deco_box(Vector3(0.46, 0.56, 0.46), gate + Vector3(0, 5.48, pz), lamp_glow) # campus lantern
		_deco_box(Vector3(0.60, 0.10, 0.60), gate + Vector3(0, 5.80, pz), _mat(Color(0.18, 0.16, 0.15), 0.4, 0.7))
	_static_box("CampusArch", Vector3(0.9, 0.9, 6.8), gate + Vector3(0, 4.75, 0), stone)
	_deco_box(Vector3(1.22, 0.20, 7.25), gate + Vector3(0, 5.26, 0), brick)
	_deco_box(Vector3(1.32, 0.14, 7.40), gate + Vector3(0, 4.26, 0), brick)
	_add_sign(gate + Vector3(-0.55, 4.75, 0), "USC VITERBI · AEROSPACE (M7 & M9) →", Color(0.98, 0.84, 0.38)).rotation_degrees = Vector3(0, -90, 0)
	_fountain_jets = USCEpsteinPlaza.build_plaza_and_halls(self, _get_water_shader(), _tinted_window_mat())
	_build_lab_shell("aero", Vector3(31.2, 0, 6.5), Vector2(9.5, 14.4), slate, "AEROSPACE WING (M7 & M9)", Color("#bfd5f2"), 90.0)
	for entry: Dictionary in GameState.THERMAL_STATIONS.values():
		_build_lab_cradle(entry)


func _build_research_offices() -> void:
	# Shared accessible suite on Bloom Walk between Tutor Hall (x=-8.3) and Acoustic Stage (x=11.0)
	var center := Vector3(-1.5, 0.0, 34.0) # x in [-7.5, 4.5], z in [29.8, 38.2]
	var brick := PBRMaterials.get_material("brick", Color(0.88, 0.48, 0.40), 0.50, true, 0.94, 0.0, 0.78)
	var wall_int := PBRMaterials.get_material("painted_wall", Color(0.93, 0.91, 0.87), 0.86, true, 0.88, 0.0, 0.25)
	var stone := PBRMaterials.get_material("concrete", Color(0.92, 0.90, 0.86), 0.45, true, 0.85, 0.0, 0.35)
	var floor_wood := PBRMaterials.get_material("hardwood", Color(0.56, 0.42, 0.28), 0.52, true, 0.62, 0.0, 0.22)
	var trim := _mat(Color(0.20, 0.18, 0.17), 0.48, 0.25)
	var cardinal := _mat(Color(0.58, 0.14, 0.14), 0.65, 0.05)

	# Floor slab flush with Bloom Walk (top = 0.12) and ceiling
	_static_box("OfficeFloor", Vector3(12.0, 0.12, 8.4), center + Vector3(0.0, 0.06, 0.0), floor_wood)
	_static_box("OfficeRoof", Vector3(12.5, 0.24, 8.9), center + Vector3(0.0, 3.45, 0.0), stone)
	_deco_box(Vector3(12.6, 0.16, 9.0), center + Vector3(0.0, 3.64, 0.0), cardinal)
	_static_box("OfficeBack", Vector3(12.0, 3.30, 0.22), center + Vector3(0.0, 1.77, 4.09), wall_int)
	_static_box("OfficeWest", Vector3(0.22, 3.30, 8.4), center + Vector3(-5.89, 1.77, 0.0), brick)
	_static_box("OfficeEast", Vector3(0.22, 3.30, 8.4), center + Vector3(5.89, 1.77, 0.0), brick)

	# North front facade facing Bloom Walk with wide open 2.8m entry corridor
	_static_box("OfficeFrontL", Vector3(4.6, 0.85, 0.22), center + Vector3(-3.7, 0.54, -4.09), brick)
	_static_box("OfficeFrontR", Vector3(4.6, 0.85, 0.22), center + Vector3(3.7, 0.54, -4.09), brick)
	_static_box("OfficeFrontLTop", Vector3(4.6, 0.72, 0.22), center + Vector3(-3.7, 3.06, -4.09), brick)
	_static_box("OfficeFrontRTop", Vector3(4.6, 0.72, 0.22), center + Vector3(3.7, 3.06, -4.09), brick)
	_deco_box(Vector3(4.4, 1.74, 0.04), center + Vector3(-3.7, 1.83, -4.09), _glass_mat())
	_deco_box(Vector3(4.4, 1.74, 0.04), center + Vector3(3.7, 1.83, -4.09), _glass_mat())
	_static_box("OfficeFrontLintel", Vector3(2.8, 0.72, 0.22), center + Vector3(0.0, 3.06, -4.09), brick)
	_deco_box(Vector3(12.2, 0.14, 0.40), center + Vector3(0.0, 2.74, -4.22), stone)
	_add_sign(center + Vector3(0.0, 3.22, -4.34), "RESEARCH OFFICES: KATRINA (101) & STEPHANIE (102)", Color(0.98, 0.90, 0.62)).rotation_degrees = Vector3(0, 180, 0)

	# Central hallway partition walls with wide 1.8m open archways into Room 101 (West) & Room 102 (East)
	for sx in [-1.45, 1.45]:
		_static_box("OfficeHallWallN" + str(sx), Vector3(0.18, 3.20, 2.3), center + Vector3(sx, 1.72, -2.85), wall_int)
		_static_box("OfficeHallWallS" + str(sx), Vector3(0.18, 3.20, 2.4), center + Vector3(sx, 1.72, 2.85), wall_int)
		_static_box("OfficeHallLintel" + str(sx), Vector3(0.18, 0.75, 3.4), center + Vector3(sx, 2.95, 0.0), wall_int)
	_add_sign(center + Vector3(-1.32, 2.55, 0.0), "101: KATRINA TANG\nCRYO LAB", Color(0.68, 0.90, 0.98)).rotation_degrees = Vector3(0, 90, 0)
	_add_sign(center + Vector3(1.32, 2.55, 0.0), "102: STEPHANIE ESCOTO-LARA\nTHERMAL & ORBITAL", Color(0.96, 0.74, 0.84)).rotation_degrees = Vector3(0, -90, 0)

	# Interior warm lighting across hallway & both offices
	for lp in [Vector3(0.0, 2.95, -0.5), Vector3(-3.6, 2.95, 0.2), Vector3(3.6, 2.95, 0.2)]:
		var ol := OmniLight3D.new()
		ol.position = center + lp
		ol.light_color = Color(1.0, 0.95, 0.86)
		ol.light_energy = 1.8
		ol.omni_range = 7.5
		add_child(ol)

	# Room 101 furnishings (Katrina: West office, desk, bookshelf, cryo chart poster)
	var desk_k := _spawn_glb("res://assets/models/study_desk.glb", center + Vector3(-4.2, 0.12, 2.3), Vector3(0, 180, 0))
	if desk_k != null:
		add_child(desk_k)
	_static_box("KatrinaDeskCol", Vector3(1.55, 0.82, 0.78), center + Vector3(-4.2, 0.52, 2.3), _invisible_mat())
	var shelf_k := _spawn_glb("res://assets/models/bookshelf.glb", center + Vector3(-5.35, 0.12, -1.6), Vector3(0, 90, 0))
	if shelf_k != null:
		add_child(shelf_k)
	var poster_k := StandardMaterial3D.new()
	poster_k.albedo_color = Color(0.16, 0.52, 0.68)
	poster_k.roughness = 0.55
	_deco_box(Vector3(0.04, 0.95, 1.35), center + Vector3(-5.74, 1.85, 1.2), poster_k)

	# Room 102 furnishings (Stephanie: East office, desk, bookshelf, orbital chart, spare stand)
	var desk_s := _spawn_glb("res://assets/models/study_desk.glb", center + Vector3(4.2, 0.12, 2.3), Vector3(0, 180, 0))
	if desk_s != null:
		add_child(desk_s)
	_static_box("StephanieDeskCol", Vector3(1.55, 0.82, 0.78), center + Vector3(4.2, 0.52, 2.3), _invisible_mat())
	var shelf_s := _spawn_glb("res://assets/models/bookshelf.glb", center + Vector3(5.35, 0.12, -1.6), Vector3(0, -90, 0))
	if shelf_s != null:
		add_child(shelf_s)
	var poster_s := StandardMaterial3D.new()
	poster_s.albedo_color = Color(0.66, 0.26, 0.44)
	poster_s.roughness = 0.55
	_deco_box(Vector3(0.04, 0.95, 1.35), center + Vector3(5.74, 1.85, 1.2), poster_s)
	var stand_s := _spawn_glb("res://assets/models/guitar_stand.glb", center + Vector3(5.05, 0.12, -0.15), Vector3(0, -90, 0))
	if stand_s != null:
		add_child(stand_s)

	# Katrina Tang NPC grounded cleanly in Room 101 (clearly visible from hallway & front window)
	var k_pos := center + Vector3(-2.6, 0.12, -0.8)
	_katrina_char = StylizedCharacter.new()
	_katrina_char.name = "KatrinaNPC"
	_katrina_char.position = k_pos
	_katrina_char.rotation_degrees = Vector3(0, 140, 0)
	add_child(_katrina_char)
	_katrina_char.setup(
		Color(0.95, 0.79, 0.66),
		Color(0.12, 0.16, 0.22),
		Color(0.22, 0.74, 0.96),
		Color(0.92, 0.94, 0.96),
		Color(0.16, 0.20, 0.28),
		Color(0.14, 0.14, 0.16),
		_player,
		"res://assets/models/character_female_casual.glb",
		false,
		"lab_coat"
	)
	_katrina_char.visible = true
	_katrina_char.enable_roaming(k_pos, 0.55, 0.45)
	var k_tag := _add_sign(k_pos + Vector3(0.0, 2.08, 0.0), "KATRINA · 101", Color(0.60, 0.92, 1.0))
	k_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	k_tag.pixel_size = 0.0022
	_make_interact_box(
		"KatrinaTrigger",
		Vector3(1.6, 1.9, 1.6),
		k_pos + Vector3(0, 0.95, 0),
		"[E] Speak with Katrina (Room 101: Cryo Specialist)",
		func(_actor: Node) -> void:
			_open_dialogue("Katrina Tang: Cryo Specialist", [
				"Welcome to Room 101! Finish Dr. Penkova's tuning lesson in Vivian Hall, then bring your guitar to Olin Hall's cryo cradles for M3 to M5.",
				"Pluck it cold. Once the air warms it, measure the outer strings and the neck to see which recovers first."
			], _katrina_char)
	)

	# Stephanie Escoto-Lara NPC grounded cleanly in Room 102 (directly across the corridor from Katrina!)
	var s_pos := center + Vector3(2.6, 0.12, -0.8)
	_stephanie_char = StylizedCharacter.new()
	_stephanie_char.name = "StephanieNPC"
	_stephanie_char.position = s_pos
	_stephanie_char.rotation_degrees = Vector3(0, -140, 0)
	add_child(_stephanie_char)
	_stephanie_char.setup(
		Color(0.95, 0.79, 0.66),
		Color(0.47, 0.21, 0.08),
		Color(0.94, 0.45, 0.71),
		Color(0.94, 0.94, 0.96),
		Color(0.18, 0.20, 0.28),
		Color(0.14, 0.14, 0.16),
		_player,
		"res://assets/models/character_female_casual.glb",
		false,
		"lab_coat"
	)
	_stephanie_char.visible = true
	_stephanie_char.enable_roaming(s_pos, 0.55, 0.45)
	var s_tag := _add_sign(s_pos + Vector3(0.0, 2.08, 0.0), "STEPHANIE · 102", Color(1.0, 0.72, 0.86))
	s_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s_tag.pixel_size = 0.0022
	_make_interact_box(
		"StephanieTrigger",
		Vector3(1.6, 1.9, 1.6),
		s_pos + Vector3(0, 0.95, 0),
		"[E] Speak with Stephanie (Room 102: Thermal & Orbital)",
		func(_actor: Node) -> void:
			_open_dialogue("Stephanie Escoto-Lara: Thermal & Orbital", [
				"Hi %s! I'm right across from Katrina in Room 102. We run M6 stage lights at the Acoustic Stage, plus M7 radiation and M9 orbital tests in the Aerospace wing." % GameState.player_name,
				"The stage lights do more than light up the guitar. Pluck a sound-check note, then tune during the warm-up before the encore."
			], _stephanie_char)
	)


func _build_lab_shell(key: String, center: Vector3, size: Vector2, mat: Material, label: String, accent: Color, facing_yaw_deg: float = 0.0) -> void:
	var width := size.x
	var depth := size.y
	var sideways := absf(facing_yaw_deg) > 45.0
	var turn := Basis(Vector3.UP, deg_to_rad(facing_yaw_deg))
	var slab := func(tag: String, dimensions: Vector3, offset: Vector3, material: Material) -> void:
		var dimensions_world := Vector3(dimensions.z, dimensions.y, dimensions.x) if sideways else dimensions
		_static_box(key + tag, dimensions_world, center + turn * offset, material)

	slab.call("Floor", Vector3(width, .12, depth), Vector3(0, .06, 0), _mat(Color(.21, .24, .27), .87, .0))
	slab.call("Roof", Vector3(width, .20, depth), Vector3(0, 3.48, 0), mat)
	slab.call("Back", Vector3(width, 3.35, .20), Vector3(0, 1.79, depth * .5 - .1), mat)
	for side in [-1, 1]:
		slab.call("Side", Vector3(.20, 3.35, depth), Vector3(side * (width * .5 - .10), 1.79, 0), mat)
		var front_width := (width - 3.7) * .5
		slab.call("Front", Vector3(front_width, 3.35, .20), Vector3(side * (width - front_width) * .5, 1.79, -depth * .5 + .10), mat)
	slab.call("Lintel", Vector3(3.70, .72, .20), Vector3(0, 3.02, -depth * .5 + .10), mat)
	# Architectural pavilion detailing: limestone plinth, corner pilasters, clerestory glass strip, stepped parapet, accent fascia & rooftop chiller
	var lab_stone := _mat(Color(0.76, 0.74, 0.70), 0.80, 0.0)
	var lab_steel := _mat(Color(0.16, 0.19, 0.24), 0.40, 0.70)
	var lab_accent := _mat(accent.lerp(Color.WHITE, 0.15), 0.45, 0.25)
	var deco := func(dimensions: Vector3, offset: Vector3, material: Material) -> void:
		var dw := Vector3(dimensions.z, dimensions.y, dimensions.x) if sideways else dimensions
		_deco_box(dw, center + turn * offset, material)
	deco.call(Vector3(width + 0.55, 0.22, depth + 0.55), Vector3(0, 3.60, 0), lab_stone)
	deco.call(Vector3(width + 0.24, 0.56, depth + 0.24), Vector3(0, 3.96, 0), mat)
	deco.call(Vector3(width + 0.42, 0.10, depth + 0.42), Vector3(0, 3.74, 0), lab_accent)
	deco.call(Vector3(width + 0.48, 0.10, depth + 0.48), Vector3(0, 4.26, 0), lab_stone)
	# Corner & entry frame pilasters + steel canopy overhang
	for side in [-1, 1]:
		deco.call(Vector3(0.32, 3.50, 0.32), Vector3(side * (width * 0.5 - 0.02), 1.78, -depth * 0.5 + 0.02), lab_stone)
		deco.call(Vector3(0.32, 3.50, 0.32), Vector3(side * (width * 0.5 - 0.02), 1.78, depth * 0.5 - 0.02), lab_stone)
		deco.call(Vector3(0.24, 2.95, 0.28), Vector3(side * 1.92, 1.50, -depth * 0.5 - 0.04), lab_steel)
		# Lower stone plinth on front wing walls (leaves doorway clear)
		var fw := (width - 3.7) * 0.5
		if fw > 0.3:
			deco.call(Vector3(fw + 0.06, 0.58, 0.28), Vector3(side * (width - fw) * 0.5, 0.30, -depth * 0.5 + 0.08), lab_stone)
			# Recessed clerestory observation strip on each front wing
			deco.call(Vector3(maxf(fw - 0.7, 0.6), 0.72, 0.08), Vector3(side * (width - fw) * 0.5, 2.25, -depth * 0.5 - 0.01), _tinted_window_mat())
			deco.call(Vector3(maxf(fw - 0.6, 0.7), 0.08, 0.16), Vector3(side * (width - fw) * 0.5, 1.88, -depth * 0.5 - 0.03), lab_stone)
	# Cantilevered laboratory entrance canopy with support posts
	deco.call(Vector3(4.35, 0.11, 1.35), Vector3(0, 2.74, -depth * 0.5 - 0.68), lab_steel)
	deco.call(Vector3(4.42, 0.07, 0.08), Vector3(0, 2.74, -depth * 0.5 - 1.36), lab_accent)
	for side in [-1, 1]:
		deco.call(Vector3(0.09, 2.66, 0.09), Vector3(side * 1.96, 1.36, -depth * 0.5 - 1.24), lab_steel)
	_add_rooftop_hvac(center + turn * Vector3(-width * 0.22, 3.60, depth * 0.16))
	_add_rooftop_skylight(center + turn * Vector3(width * 0.16, 3.60, -depth * 0.05), Vector2(2.6, 1.5))
	# Lightweight themed interior lab props along back/side walls so every test room feels distinct and spacious!
	var cab_m := _mat(Color(0.24, 0.28, 0.34), 0.55, 0.35)
	var bench_top := _mat(Color(0.76, 0.78, 0.80), 0.45, 0.15)
	var glow_cyan := _mat(Color(0.32, 0.88, 1.0), 0.25, 0.0)
	glow_cyan.emission_enabled = true
	glow_cyan.emission = Color(0.28, 0.82, 1.0)
	glow_cyan.emission_energy_multiplier = 1.2
	deco.call(Vector3(width * 0.56, 0.86, 0.68), Vector3(-width * 0.14, 0.52, depth * 0.5 - 0.62), cab_m)
	deco.call(Vector3(width * 0.58, 0.06, 0.74), Vector3(-width * 0.14, 0.96, depth * 0.5 - 0.62), bench_top)
	deco.call(Vector3(0.55, 1.85, 0.95), Vector3(width * 0.5 - 0.52, 1.04, depth * 0.22), cab_m) # storage locker
	# Color-coded floor safety perimeter lane
	deco.call(Vector3(width - 1.8, 0.014, 0.10), Vector3(0, 0.128, depth * 0.5 - 1.35), lab_accent)
	# Overhead linear lab ceiling light fixture
	deco.call(Vector3(width * 0.55, 0.08, 0.36), Vector3(0, 3.34, -0.4), _mat(Color(0.95, 0.97, 1.0), 0.2, 0.0))

	if key == "thermal":
		# Cryo chamber bay: 3 blue LN2 tanks + steel manifold pipe + glowing thermostat monitors
		var cryo_m := _mat(Color(0.18, 0.58, 0.82), 0.35, 0.55)
		var pipe_m := _mat(Color(0.76, 0.80, 0.84), 0.28, 0.85)
		for tx in [-0.75, 0.0, 0.75]:
			var cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.25
			cm.bottom_radius = 0.25
			cm.height = 1.65
			cyl.mesh = cm
			cyl.material_override = cryo_m
			cyl.position = center + turn * Vector3(-width * 0.36 + tx, 0.94, depth * 0.34)
			add_child(cyl)
		deco.call(Vector3(2.1, 0.08, 0.08), Vector3(-width * 0.36, 1.88, depth * 0.34), pipe_m)
		for mx in [-2.0, 1.8]:
			deco.call(Vector3(1.5, 0.90, 0.08), Vector3(mx, 2.05, depth * 0.5 - 0.24), cab_m)
			deco.call(Vector3(1.32, 0.70, 0.06), Vector3(mx, 2.05, depth * 0.5 - 0.28), glow_cyan)
	elif key == "venue":
		# Raised wood mini-stage, burgundy curtain wings, lighting truss bar & floor monitor wedges
		var stage_wood := _mat(Color(0.36, 0.24, 0.16), 0.55, 0.0)
		var curtain_m := _mat(Color(0.42, 0.10, 0.14), 0.90, 0.0)
		deco.call(Vector3(width - 2.0, 0.24, 3.2), Vector3(0, 0.22, depth * 0.5 - 1.8), stage_wood)
		for sx in [-1.0, 1.0]:
			deco.call(Vector3(1.4, 3.1, 0.25), Vector3(sx * (width * 0.5 - 1.05), 1.68, depth * 0.5 - 0.55), curtain_m)
		deco.call(Vector3(width - 2.6, 0.12, 0.12), Vector3(0, 2.95, depth * 0.5 - 2.9), lab_steel) # lighting truss
		for ax in [-3.4, -1.7, 0.0, 1.7, 3.4]:
			deco.call(Vector3(1.1, 1.75, 0.08), Vector3(ax, 1.92, depth * 0.5 - 0.26), _mat(Color(0.22, 0.18, 0.26), 0.92, 0.0))
			deco.call(Vector3(0.18, 0.18, 0.24), Vector3(ax, 2.82, depth * 0.5 - 2.9), _mat(Color(0.98, 0.80, 0.36), 0.3, 0.0))
		# Playable Concert Gig Microphone Stand on the raised stage!
		var mic_base := _mat(Color(0.12, 0.14, 0.18), 0.35, 0.85)
		var mic_glow := _mat(Color(0.84, 0.32, 1.0), 0.2, 0.0)
		mic_glow.emission_enabled = true
		mic_glow.emission = Color(0.84, 0.32, 1.0)
		mic_glow.emission_energy_multiplier = 2.0
		deco.call(Vector3(0.36, 0.05, 0.36), Vector3(0.0, 0.36, depth * 0.5 - 1.55), mic_base)
		deco.call(Vector3(0.04, 1.48, 0.04), Vector3(0.0, 1.12, depth * 0.5 - 1.55), mic_base)
		deco.call(Vector3(0.14, 0.14, 0.22), Vector3(0.0, 1.88, depth * 0.5 - 1.55), mic_glow)
		var gig_pos := center + turn * Vector3(0.0, 1.05, depth * 0.5 - 1.55)
		_make_interact_box(
			"PlayStageGig",
			Vector3(1.6, 2.1, 1.6),
			gig_pos,
			"[E] Play Live Stage Gig (Earn $$$)",
			func(_actor: Node) -> void:
				_hud.open_stage_gig()
		)
	elif key == "aero":
		# Cleanroom gold-foil vacuum chamber shroud + solar-array wall panel + orbital telemetry screens
		var gold_foil := _mat(Color(0.92, 0.72, 0.22), 0.28, 0.88)
		var shroud := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.62
		sm.bottom_radius = 0.62
		sm.height = 1.95
		shroud.mesh = sm
		shroud.material_override = gold_foil
		shroud.position = center + turn * Vector3(width * 0.28, 1.10, depth * 0.28)
		add_child(shroud)
		deco.call(Vector3(3.0, 1.35, 0.08), Vector3(-width * 0.24, 1.85, depth * 0.5 - 0.26), _tinted_window_mat())
		deco.call(Vector3(1.8, 0.85, 0.08), Vector3(0.2, 2.05, depth * 0.5 - 0.26), glow_cyan)
	elif key == "materials":
		# Metallic alloy sample rack (Nickel, Stainless, Titanium, Invar) + tensile frame prop
		var alloy_cols := [Color(0.84, 0.86, 0.90), Color(0.94, 0.96, 0.98), Color(0.68, 0.72, 0.78), Color(0.46, 0.50, 0.56)]
		for si in range(2):
			deco.call(Vector3(2.8, 0.10, 0.36), Vector3(-width * 0.18, 1.38 + float(si) * 0.58, depth * 0.5 - 0.42), lab_stone)
		for ai in range(4):
			deco.call(Vector3(0.14, 0.95, 0.14), Vector3(-width * 0.18 - 0.9 + float(ai) * 0.6, 1.82, depth * 0.5 - 0.40), _mat(alloy_cols[ai], 0.22, 0.90))
		# Tensile test frame upright portal on right back wall
		deco.call(Vector3(0.14, 2.0, 0.14), Vector3(width * 0.26 - 0.55, 1.12, depth * 0.5 - 0.65), lab_steel)
		deco.call(Vector3(0.14, 2.0, 0.14), Vector3(width * 0.26 + 0.55, 1.12, depth * 0.5 - 0.65), lab_steel)
		deco.call(Vector3(1.25, 0.18, 0.24), Vector3(width * 0.26, 2.12, depth * 0.5 - 0.65), lab_accent)
		# Final Mission 10: Zero-Tool Thermal Stability Lock Design Bench!
		var m10_glow := _mat(Color(0.32, 0.92, 0.78), 0.22, 0.2)
		m10_glow.emission_enabled = true
		m10_glow.emission = Color(0.28, 0.88, 0.74)
		m10_glow.emission_energy_multiplier = 1.6
		deco.call(Vector3(1.15, 0.08, 0.72), Vector3(-width * 0.18, 0.96, depth * 0.16), m10_glow)
		_make_interact_box(
			"Mission10_LockDesign",
			Vector3(1.5, 1.8, 1.5),
			center + turn * Vector3(-width * 0.18, 1.15, depth * 0.16),
			"[E] Mission 10: Design Zero-Tool Thermal Lock",
			func(_actor: Node) -> void:
				GameState.thermal_results["10"] = {"design": "Zero-Tool Cam-Lever + Spring Saddle", "max_drift_cents": 1.1, "score": 100}
				GameState.add_credits(250, "M10 Zero-Tool Thermal Lock Grant")
				_open_dialogue("Dr. Anita Penkova", [
					"Brilliant engineering, %s! Your Zero-Tool Cam-Lever Nut + Spring-Tension Saddle locks strings tool-free and holds +/-1.1 cents from -10 C to +45 C!" % GameState.player_name,
					"You have completed the full USC AME 310 String Theory campaign, combining mechanical wave physics, transient conduction, radiation, and passive thermal stability!"
				], _penkova_char)
		)
	var sign := _add_sign(center + turn * Vector3(0, 3.05, -depth * .5 - .08), label, accent)
	sign.rotation.y = deg_to_rad(facing_yaw_deg) + PI
	sign.pixel_size = .0039
	var light := OmniLight3D.new()
	light.position = center + Vector3(0, 2.94, 0)
	light.light_color = accent.lerp(Color.WHITE, .75)
	light.omni_range = 9
	light.light_energy = 1.0
	add_child(light)
	var half_xz := Vector2(depth * 0.5, width * 0.5) if sideways else Vector2(width * 0.5, depth * 0.5)
	_campus_lab_bounds[key] = {"center": center, "size": size, "half_xz": half_xz, "entry": center + turn * Vector3(0, .15, -depth * .5 - .30)}


func _build_lab_cradle(mission: Dictionary) -> void:
	var id := int(mission["id"])
	var pos: Vector3 = mission["pos"]
	var bldg := str(mission["building"])
	var west: bool = bldg == "aero"
	var east: bool = bldg == "thermal"
	var sideways: bool = west or east
	var table := Vector3(1.08, .86, 2.14) if sideways else Vector3(2.14, .86, 1.08)
	_static_box("ThermalTable%d" % id, table, pos + Vector3.UP * .43, _invisible_mat())
	var cradle := Node3D.new()
	cradle.position = pos + Vector3.UP * .90
	cradle.rotation_degrees.y = -90 if west else (90 if east else 180)
	add_child(cradle)
	_thermal_anchors[id] = cradle
	var station_colors := [Color("#65cde7"), Color("#ef9c58"), Color("#7ccbd8"),
		Color("#eea682"), Color("#9daff8"), Color("#a2d18a"), Color("#a8b7fc"), Color("#52e8c0")]
	var station_color: Color = station_colors[clampi(id - 3, 0, station_colors.size() - 1)]
	_furnish_lab_bench(cradle, station_color, id)
	var sign_off := Vector3(.38, 1.16, 0) if west else (Vector3(-.38, 1.16, 0) if east else Vector3(0, 1.16, .38))
	var nameplate := _add_sign(pos + sign_off, "M%d  %s" % [id, mission["title"]], Color("#b3e1eb"))
	nameplate.rotation_degrees.y = -90 if west else (90 if east else 180)
	nameplate.pixel_size = .0019
	var pt_off := Vector3(-.34, 1.02, 0) if west else (Vector3(.34, 1.02, 0) if east else Vector3(0, 1.02, -.34))
	var size := Vector3(.49, .79, 1.93) if sideways else Vector3(1.93, .79, .49)
	_make_interact_box("CampusMission%d" % id, size, pos + pt_off, "[E] Mount Guitar · M%d" % id,
		func(_actor: Node) -> void: _open_campus_mission(id))


func _furnish_lab_bench(cradle: Node3D, accent: Color, id: int) -> void:
	var metal := _mat(Color("#333e49"), .43, .52)
	var deck := _mat(Color("#283744"), .70, .12)
	var rubber := _mat(Color("#192630"), .92, .0)
	var indicator := _mat(accent, .35, .10)
	indicator.emission_enabled = true
	indicator.emission = accent
	indicator.emission_energy_multiplier = .45
	_lab_mesh(cradle, Vector3(2.14, .085, 1.08), Vector3(0, -.085, 0), metal)
	_lab_mesh(cradle, Vector3(1.74, .026, .68), Vector3(0, -.032, .045), deck)
	_lab_mesh(cradle, Vector3(2.07, .032, .025), Vector3(0, -.066, .549), indicator)
	for x in [-.83, .83]:
		for z in [-.40, .40]:
			_lab_mesh(cradle, Vector3(.078, .75, .078), Vector3(x, -.48, z), metal)
		_lab_mesh(cradle, Vector3(.096, .065, .78), Vector3(x, -.61, 0), metal)
	for x in [-.40, .40]:
		_lab_mesh(cradle, Vector3(.20, .065, .37), Vector3(x, .020, .045), rubber)
	_lab_mesh(cradle, Vector3(.57, .22, .19), Vector3(.58, .093, -.38), metal)
	_lab_mesh(cradle, Vector3(.49, .13, .012), Vector3(.58, .119, -.278), deck)
	var instrument := Label3D.new()
	var labels := ["THERMOCOUPLE", "HEAT FLUX", "AIRFLOW", "STAGE MONITOR", "VACUUM", "ALLOY TRIAL", "SADDLE TRAVEL", "ZERO-TOOL LOCK"]
	instrument.text = labels[clampi(id - 3, 0, labels.size() - 1)]
	instrument.font_size = 34
	instrument.pixel_size = .00085
	instrument.modulate = accent
	instrument.position = Vector3(.58, .119, -.269)
	cradle.add_child(instrument)
	if id in [3, 4, 5, 7]:
		_lab_mesh(cradle, Vector3(.028, .31, .03), Vector3(-.82, .15, -.31), metal)
		_lab_mesh(cradle, Vector3(.36, .026, .030), Vector3(-.66, .296, -.31), metal)
		_lab_mesh(cradle, Vector3(.072, .063, .087), Vector3(-.49, .266, -.30), indicator)
	elif id in [8, 9]:
		for i in range(3):
			_lab_mesh(cradle, Vector3(.24, .016, .061), Vector3(-.63 + .055 * i, .008 + .019 * i, -.36), indicator if i == 2 else rubber)


func _lab_mesh(parent: Node3D, size: Vector3, offset: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = offset
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


func _open_campus_mission(id: int) -> void:
	if _handling_item or _mounted_lab != 0:
		return
	if not GameState.thermal_lab_unlocked(id):
		_hud.show_notification("Finish Mission %d to unlock this guitar experiment." % (id - 1))
		return
	if GameState.guitar_location != GameState.GuitarLocation.CARRY_GUITAR or _guitar_prop == null:
		var location := "Teaching Studio cradle" if GameState.guitar_location == GameState.GuitarLocation.STUDIO_BENCH else "apartment stand"
		_hud.show_notification("Pick up your guitar from the %s and carry it here." % location)
		return
	_mounted_lab = id
	_player.set_ui_locked(true)
	var pose := Transform3D(Basis.from_euler(Vector3(-PI * .5, 0, -PI * .5)), Vector3(-.48, .080, 0))
	_move_instrument(_guitar_prop, _thermal_anchors[id], pose, .48, .10, func() -> void:
		var test_spec := GameState.purchased_guitar.duplicate(true)
		test_spec["gear"] = GameState.instrument_gear()
		_hud.open_thermal_lab(GameState.THERMAL_STATIONS[id], test_spec, _thermo.server_url)
	)



func _build_background_skyline() -> void:
	var b_colors := [Color(0.54, 0.58, 0.65), Color(0.68, 0.64, 0.58), Color(0.45, 0.50, 0.58)]
	var win_band := _tinted_window_mat()
	var cap_mat := _mat(Color(0.32, 0.35, 0.40), 0.78, 0.12)
	var specs := [
		# North & South skyline framing (Seeley G. Mudd & Seaver Science Center hugging compact perimeter)
		Vector3(-24, 0, -24), Vector3(-9, 0, -25), Vector3(7, 0, -26), Vector3(22, 0, -25), Vector3(36, 0, -22),
		Vector3(-20, 0, 46), Vector3(-4, 0, 47), Vector3(12, 0, 47), Vector3(28, 0, 46),
		# West & East outer city blocks + far horizon ring
		Vector3(-36, 0, -8), Vector3(-36, 0, 12), Vector3(-36, 0, 30),
		Vector3(44, 0, -10), Vector3(44, 0, 10), Vector3(44, 0, 28),
		Vector3(-42, 0, -34), Vector3(-16, 0, -38), Vector3(14, 0, -40), Vector3(40, 0, -34),
		Vector3(-38, 0, 58), Vector3(-8, 0, 60), Vector3(20, 0, 60), Vector3(42, 0, 56),
	]
	for i in range(specs.size()):
		var h := 11.0 + float((i * 3) % 7) * 2.4 + (4.0 if i >= 9 else 0.0)
		var p: Vector3 = specs[i]
		var col: Color = b_colors[i % b_colors.size()]
		var bm := _mat(col, 0.86, 0.0)
		var facing_z := 1.0 if p.z < 0.0 else -1.0
		var bw := 12.5 if i >= 9 else 11.0
		var bd := 10.0 if i >= 9 else 8.0
		# Main tower shaft
		_deco_box(Vector3(bw, h, bd), p + Vector3(0, h * 0.5, 0), bm)
		# Parapet cornice & setback upper mechanical penthouse
		_deco_box(Vector3(bw + 0.5, 0.38, bd + 0.5), p + Vector3(0, h + 0.15, 0), cap_mat)
		_deco_box(Vector3(bw * 0.62, 2.2, bd * 0.62), p + Vector3(0, h + 1.4, 0), _mat(col.darkened(0.12), 0.82, 0.05))
		_deco_box(Vector3(3.0, 1.3, 2.4), p + Vector3(-1.4, h + 3.0, 0), cap_mat)
		# Horizontal window ribbons facing inward toward the district
		var wy := 3.2
		while wy < h - 1.4:
			_deco_box(Vector3(bw - 1.4, 0.95, 0.14), p + Vector3(0, wy, facing_z * (bd * 0.5 + 0.02)), win_band)
			wy += 2.6


func _add_framed_window(center: Vector3, size_xy: Vector2, yaw_deg: float, frame_mat: Material, glass_mat: Material, mullions_x: int = 1, mullions_y: int = 1, sill_depth: float = 0.16) -> void:
	var root := Node3D.new()
	root.position = center
	root.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	add_child(root)
	var add_part := func(sz: Vector3, pos: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		root.add_child(mi)
	var w := size_xy.x
	var h := size_xy.y
	# Glass pane
	add_part.call(Vector3(w, h, 0.04), Vector3(0, 0, 0), glass_mat)
	# Outer perimeter frame
	add_part.call(Vector3(w + 0.16, 0.09, 0.12), Vector3(0, h * 0.5 + 0.02, 0.02), frame_mat) # header
	add_part.call(Vector3(w + 0.24, 0.10, sill_depth), Vector3(0, -h * 0.5 - 0.02, sill_depth * 0.35), frame_mat) # sill
	add_part.call(Vector3(0.09, h + 0.08, 0.10), Vector3(-w * 0.5 - 0.02, 0, 0.02), frame_mat)
	add_part.call(Vector3(0.09, h + 0.08, 0.10), Vector3(w * 0.5 + 0.02, 0, 0.02), frame_mat)
	# Mullions
	for ix in range(1, mullions_x + 1):
		var u := float(ix) / float(mullions_x + 1) - 0.5
		add_part.call(Vector3(0.05, h, 0.07), Vector3(u * w, 0, 0.02), frame_mat)
	for iy in range(1, mullions_y + 1):
		var v := float(iy) / float(mullions_y + 1) - 0.5
		add_part.call(Vector3(w, 0.05, 0.07), Vector3(0, v * h, 0.02), frame_mat)


func _add_awning(center: Vector3, width: float, depth: float, thickness: float, mat: Material, post_mat: Material, front_sign: float = 1.0, with_posts: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, thickness, depth)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = center
	mi.rotation_degrees = Vector3(10.0 * front_sign, 0.0, 0.0)
	add_child(mi)
	if with_posts:
		var ph := maxf(center.y - 0.16, 1.0)
		for sx in [-1.0, 1.0]:
			_deco_box(Vector3(0.08, ph, 0.08), Vector3(center.x + sx * (width * 0.46), ph * 0.5 + 0.11, center.z + front_sign * (depth * 0.42)), post_mat)


func _add_rooftop_hvac(pos: Vector3) -> void:
	var body := _mat(Color(0.62, 0.65, 0.68), 0.58, 0.45)
	var dark := _mat(Color(0.22, 0.25, 0.28), 0.55, 0.55)
	_deco_box(Vector3(1.5, 0.72, 1.15), pos + Vector3(0, 0.36, 0), body)
	_deco_box(Vector3(0.75, 0.12, 0.75), pos + Vector3(0.28, 0.74, 0), dark)
	_deco_box(Vector3(0.45, 0.42, 0.20), pos + Vector3(-0.45, 0.40, 0.58), dark)


func _add_rooftop_skylight(pos: Vector3, size_xz: Vector2) -> void:
	var frame := _mat(Color(0.24, 0.28, 0.34), 0.42, 0.65)
	_deco_box(Vector3(size_xz.x + 0.24, 0.24, size_xz.y + 0.24), pos + Vector3(0, 0.12, 0), frame)
	_deco_box(Vector3(size_xz.x, 0.10, size_xz.y), pos + Vector3(0, 0.25, 0), _tinted_window_mat())


func _warm_window_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.80, 0.52)
	m.roughness = 0.14
	m.metallic = 0.25
	m.emission_enabled = true
	m.emission = Color(0.98, 0.78, 0.42)
	m.emission_energy_multiplier = 0.42
	return m


func _tinted_window_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.24, 0.36, 0.50)
	m.roughness = 0.08
	m.metallic = 0.65
	return m


func _spawn_glb(res_path: String, pos: Vector3, rot_deg: Vector3) -> Node3D:
	var packed := load(res_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst != null:
		inst.position = pos
		inst.rotation_degrees = rot_deg
		if "guitar" in res_path or "lab_stool" in res_path or "wall_mount" in res_path or "tube_amp" in res_path:
			_optimize_prop(inst, 32.0)
		if GameState.realism_mode and ("palm_tree" in res_path or "street_tree" in res_path or "planter_shrub" in res_path):
			_apply_foliage_pbr(inst)
	return inst


func _optimize_prop(node: Node, vis_end: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var nlow := str(node.name).to_lower()
		# Cull tiny micro-hardware (22 frets, 6 strings, pegs, knobs, saddles) beyond 9m; full body/neck at 18m!
		if "fret" in nlow or "string" in nlow or "peg" in nlow or "tuner" in nlow or "knob" in nlow or "saddle" in nlow or "nut" in nlow or "pickup" in nlow or "bridge" in nlow or "inlay" in nlow or "dot" in nlow:
			gi.visibility_range_end = minf(vis_end, 7.5)
		else:
			gi.visibility_range_end = minf(vis_end, 16.5)
	for c in node.get_children():
		_optimize_prop(c, vis_end)


func _apply_foliage_pbr(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s_idx) as StandardMaterial3D
				if mat == null:
					continue
				var mname := str(mat.resource_name).to_lower()
				if mat.albedo_texture != null:
					# Preserve embedded botanical CC0 textures; ensure clean double-sided alpha-cutout leaves & low-cost culling
					if "leaf" in mname or "leaves" in mname or "canopy" in mname or "frond" in mname or "shrub" in mname:
						mat.cull_mode = BaseMaterial3D.CULL_DISABLED
						if mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
							mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
							mat.alpha_scissor_threshold = 0.38
					continue
				var kind := ""
				var uv_sc := 1.8
				if "leaf" in mname or "frond" in mname or "shrub" in mname:
					kind = "leaf"
					uv_sc = 2.4
				elif "bark" in mname:
					kind = "bark"
					uv_sc = 1.6
				elif "stone" in mname or "rim" in mname:
					kind = "concrete"
					uv_sc = 0.8
				if kind.is_empty():
					continue
				var key := "fol|%s|%.2f|%.2f|%.2f" % [kind, mat.albedo_color.r, mat.albedo_color.g, mat.albedo_color.b]
				if not _mat_cache.has(key):
					var dup := mat.duplicate() as StandardMaterial3D
					var pbr := _get_pbr_pair(kind)
					dup.albedo_texture = pbr["albedo"] as Texture2D
					dup.normal_enabled = true
					dup.normal_texture = pbr["normal"] as Texture2D
					dup.normal_scale = 0.85 if kind == "leaf" else 0.70
					dup.uv1_triplanar = true
					dup.uv1_scale = Vector3(uv_sc, uv_sc, uv_sc)
					dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					dup.roughness = 0.78 if kind == "leaf" else 0.90
					_mat_cache[key] = dup
				mi.set_surface_override_material(s_idx, _mat_cache[key] as Material)
	for c in node.get_children():
		_apply_foliage_pbr(c)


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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


func _add_guitar_tag(pos: Vector3, rot_deg: Vector3, spec: Dictionary) -> void:
	var gear: Dictionary = spec.get("gear", {})
	var bridge_tag := str(gear.get("bridge", "tom")).to_upper()
	if bridge_tag == "TOM":
		bridge_tag = "TOM"
	elif bridge_tag == "TELE_ASH":
		bridge_tag = "ASHTRAY"
	elif bridge_tag == "VINTAGE_TREM":
		bridge_tag = "TREM"
	elif bridge_tag == "FLOYD":
		bridge_tag = "FLOYD"
	elif str(spec.get("style", "")) == "acoustic":
		bridge_tag = "ACOUSTIC"
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.rotation_degrees = rot_deg
	lbl.text = "$%d · %s" % [int(spec.get("price", 0)), bridge_tag]
	lbl.modulate = Color(0.98, 0.90, 0.60)
	lbl.font_size = 24
	lbl.pixel_size = 0.0022
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.05, 0.06, 0.08, 0.92)
	lbl.visibility_range_end = 9.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(lbl)


func _setup_guide_beacon() -> void:
	_guide_beacon = Node3D.new()
	_guide_beacon.name = "WorldGuideBeacon"
	_guide_beacon.visible = false
	add_child(_guide_beacon)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.44
	tm.rings = 24
	tm.ring_segments = 12
	ring.mesh = tm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.32, 0.92, 1.0, 0.85)
	rmat.emission_enabled = true
	rmat.emission = Color(0.28, 0.88, 1.0)
	rmat.emission_energy_multiplier = 1.65
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	ring.name = "Ring"
	_guide_beacon.add_child(ring)

	var arrow := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.24, 0.28, 0.24)
	arrow.mesh = pm
	arrow.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	arrow.position = Vector3(0.0, 0.72, 0.0)
	arrow.material_override = rmat
	arrow.name = "Arrow"
	_guide_beacon.add_child(arrow)

	var glbl := Label3D.new()
	glbl.name = "GuideText"
	glbl.position = Vector3(0.0, 1.05, 0.0)
	glbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glbl.font_size = 28
	glbl.pixel_size = 0.0032
	glbl.modulate = Color(0.60, 0.96, 1.0)
	glbl.outline_size = 7
	glbl.outline_modulate = Color(0.02, 0.04, 0.08, 0.92)
	_guide_beacon.add_child(glbl)


func _building_for_pos(p: Vector3) -> String:
	if p.x >= -15.5 and p.x <= -6.5 and p.z >= -9.5 and p.z <= -1.5:
		return "apt"
	if p.x >= 0.5 and p.x <= 20.5 and p.z >= -16.5 and p.z <= -1.5:
		return "shop"
	if absf(p.x - STUDIO_ORIGIN.x) < 5.5 and absf(p.z - STUDIO_ORIGIN.z) < 4.5:
		return "studio"
	for key: String in _campus_lab_bounds:
		var lab: Dictionary = _campus_lab_bounds[key]
		var center: Vector3 = lab["center"]
		var half_xz: Vector2 = lab.get("half_xz", Vector2(lab["size"].x * 0.5, lab["size"].y * 0.5))
		if absf(p.x - center.x) < half_xz.x and absf(p.z - center.z) < half_xz.y:
			return key
	return ""


func _doorway_pos(bldg: String) -> Vector3:
	match bldg:
		"apt": return Vector3(-11.0, 0.16, -1.62)
		"shop": return Vector3(10.5, 0.16, -1.62)
		"studio": return STUDIO_ORIGIN + Vector3(0.0, 0.16, -4.38)
	if _campus_lab_bounds.has(bldg):
		return _campus_lab_bounds[bldg]["entry"]
	return Vector3.ZERO


func _update_world_guidance(delta: float) -> void:
	if _guide_beacon == null or _player == null or _hud == null:
		return
	if not GameState.show_hints or _hud.is_modal_open() or _pause_panel.visible or _handling_item:
		_guide_beacon.visible = false
		_hide_nav_trail()
		return

	var target_bldg := ""
	var target_pos := Vector3.ZERO
	var target_label := ""
	var loc := GameState.guitar_location

	if GameState.sandbox_mode:
		target_bldg = "shop" if GameState.purchased_guitar.is_empty() else "venue"
		target_pos = Vector3(10.5, 0.25, -2.5) if GameState.purchased_guitar.is_empty() else Vector3(17.5, 0.35, 39.2)
		target_label = "Browse Guitar Store [E]" if GameState.purchased_guitar.is_empty() else "Viterbi Stage Gig [E]"
	elif GameState.mission1_stage == 0:
		target_bldg = "shop"
		target_pos = Vector3(10.5, 0.25, -2.5)
		target_label = "Enter Guitar Store"
	elif GameState.mission1_stage == 1:
		target_bldg = "shop"
		target_pos = Vector3(16.8, 0.25, -6.6)
		target_label = "Talk to Andrew [E]"
	elif GameState.mission1_stage == 2:
		target_bldg = "shop"
		target_pos = Vector3(10.5, 0.35, -14.2)
		target_label = "Inspect & Buy Any Guitar [E]"
	elif GameState.mission2_stage >= 3:
		var goal := GameState.get_thermal_target()
		if not goal.is_empty():
			target_bldg = goal["building"]
			target_pos = goal["pos"]
			target_label = goal["label"]
	elif loc == GameState.GuitarLocation.CHECKOUT:
		target_bldg = "shop"
		target_pos = Vector3(15.7, 1.25, -5.35)
		target_label = "Pick Up Guitar Case [E]"
	elif loc == GameState.GuitarLocation.CARRY_CASE:
		target_bldg = "apt"
		target_pos = Vector3(-8.45, 0.25, -6.95)
		target_label = "Set Down Case [E]"
	elif loc == GameState.GuitarLocation.OPEN_CASE:
		target_bldg = "apt"
		target_pos = Vector3(-8.45, 0.25, -6.95)
		target_label = "Open Case [E]" if GameState.ownership_phase <= 2 else "Lift Guitar Out [E]"
	elif loc == GameState.GuitarLocation.CARRY_GUITAR and GameState.mission1_stage == 3:
		target_bldg = "apt"
		target_pos = Vector3(-7.55, 0.25, -7.05)
		target_label = "Place Guitar on Stand [E]"
	elif GameState.mission1_stage >= 4 and GameState.mission2_stage < 2:
		if loc == GameState.GuitarLocation.HOME_STAND and _building_for_pos(_player.global_position) == "apt":
			target_bldg = "apt"
			target_pos = Vector3(-7.55, 0.25, -7.05)
			target_label = "Pick Up Guitar for Studio [E]"
		else:
			target_bldg = "studio"
			target_pos = STUDIO_ORIGIN + Vector3(-1.8, 0.25, 2.3)
			target_label = "Meet Dr. Penkova [E]"
	elif GameState.mission2_stage == 2:
		target_bldg = "studio"
		if loc != GameState.GuitarLocation.STUDIO_BENCH:
			target_pos = STUDIO_ORIGIN + Vector3(1.80, 1.10, 2.3)
			target_label = "Set Guitar in Studio Cradle [E]"
		else:
			target_pos = STUDIO_ORIGIN + Vector3(0.80, 1.10, 2.1)
			target_label = "Tune at Workbench [E]"

	if target_bldg == "":
		_guide_beacon.visible = false
		_hide_nav_trail()
		return

	var player_bldg := _building_for_pos(_player.global_position)
	var final_pos := target_pos
	var final_lbl := target_label
	var at_doorway := false

	if player_bldg != "" and player_bldg != target_bldg:
		final_pos = _doorway_pos(player_bldg)
		final_lbl = "Exit through the lab opening" if _campus_lab_bounds.has(player_bldg) else "Exit Doorway [E]"
		at_doorway = true
	elif player_bldg != target_bldg:
		final_pos = _doorway_pos(target_bldg)
		var entries := {"shop": "Enter Guitar Store [E]", "apt": "Enter Apartment [E]",
			"studio": "Enter Teaching Studio [E]", "thermal": "Enter Thermal & Cryo Lab",
			"materials": "Enter Materials Science Lab", "venue": "Enter Performance Hall",
			"aero": "Enter Aerospace Wing"}
		final_lbl = entries.get(target_bldg, "Enter lab")
		at_doorway = true

	_guide_phase += delta * 2.8
	_guide_beacon.visible = true
	_guide_beacon.global_position = final_pos
	var s := 1.0 + 0.14 * sin(_guide_phase)
	var ring := _guide_beacon.get_node_or_null("Ring") as MeshInstance3D
	if ring != null:
		ring.scale = Vector3(s, 1.0, s)
	var arrow := _guide_beacon.get_node_or_null("Arrow") as MeshInstance3D
	if arrow != null:
		arrow.position.y = (1.15 if at_doorway else 0.72) + 0.10 * sin(_guide_phase * 1.4)
		arrow.rotation_degrees.y = rad_to_deg(_guide_phase)
	var glbl := _guide_beacon.get_node_or_null("GuideText") as Label3D
	if glbl != null:
		glbl.position.y = (1.55 if at_doorway else 1.12)
		glbl.text = final_lbl
	_update_nav_trail(_player.global_position, final_pos)


func _hide_nav_trail() -> void:
	for d in _nav_dots:
		if d != null:
			d.visible = false


func _update_nav_trail(from_pos: Vector3, to_pos: Vector3) -> void:
	if _nav_dots.is_empty():
		var dot_mat := StandardMaterial3D.new()
		dot_mat.albedo_color = AcademyTheme.CYAN
		dot_mat.emission_enabled = true
		dot_mat.emission = AcademyTheme.CYAN
		dot_mat.emission_energy_multiplier = 2.0
		dot_mat.roughness = 0.2
		dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for i in range(14):
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.18, 0.025, 0.48)
			mi.mesh = bm
			mi.material_override = dot_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			add_child(mi)
			_nav_dots.append(mi)

	var flat_from := Vector3(from_pos.x, 0.0, from_pos.z)
	var flat_to := Vector3(to_pos.x, 0.0, to_pos.z)
	var delta_v := flat_to - flat_from
	var total_dist := delta_v.length()
	if total_dist < 2.2:
		_hide_nav_trail()
		return
	var dir := delta_v / total_dist
	var yaw := atan2(dir.x, dir.z)
	var floor_y := maxf(0.15, from_pos.y + 0.04)
	var spacing := 1.45
	var offset_wave := fmod(_guide_phase * 0.65, spacing)
	for i in range(_nav_dots.size()):
		var d := _nav_dots[i]
		var step_dist := 1.6 + float(i) * spacing + offset_wave
		if step_dist >= total_dist - 0.9:
			d.visible = false
		else:
			d.visible = true
			d.global_position = Vector3(flat_from.x + dir.x * step_dist, floor_y, flat_from.z + dir.z * step_dist)
			d.rotation.y = yaw


func _get_water_shader() -> ShaderMaterial:
	if _water_shader_mat != null:
		return _water_shader_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.05, 0.22, 0.32);
uniform vec3 shallow_color : source_color = vec3(0.18, 0.44, 0.52);
uniform vec3 sky_color : source_color = vec3(0.68, 0.80, 0.90);
varying vec3 w_pos;
varying vec2 v_uv;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
	VERTEX.y += sin(w_pos.x * 5.2 + w_pos.z * 3.4 - TIME * 2.1) * 0.003
		+ cos(w_pos.z * 7.6 - w_pos.x * 4.8 + TIME * 1.6) * 0.002;
}

void fragment() {
	float t = TIME;
	float w1 = sin(w_pos.x * 6.4 + w_pos.z * 4.1 - t * 2.2);
	float w2 = cos(w_pos.x * 9.3 - w_pos.z * 7.7 + t * 1.7);
	float w3 = sin(w_pos.z * 12.1 + w_pos.x * 3.5 - t * 2.7);
	vec3 n = normalize(vec3(
		(w1 * 0.045 + w2 * 0.032),
		1.0,
		(w2 * 0.035 + w3 * 0.042)
	));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float edge_dist = min(min(v_uv.x, 1.0 - v_uv.x), min(v_uv.y, 1.0 - v_uv.y));
	float shallow = 1.0 - smoothstep(0.0, 0.22, edge_dist);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float glint = smoothstep(0.82, 0.98, w1 * 0.5 + w2 * 0.5);
	vec3 water_col = mix(deep_color, shallow_color, shallow * 0.80 + 0.10);
	ALBEDO = mix(water_col, sky_color, fresnel * 0.36) + vec3(0.75, 0.86, 0.92) * glint * 0.07;
	ROUGHNESS = 0.11;
	METALLIC = 0.08;
	SPECULAR = 0.55;
	ALPHA = mix(0.86, 0.70, shallow * 0.75);
}
"""
	_water_shader_mat = ShaderMaterial.new()
	_water_shader_mat.shader = sh
	return _water_shader_mat


func _get_pbr_pair(kind: String) -> Dictionary:
	if _pbr_cache.has(kind):
		return _pbr_cache[kind] as Dictionary
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var hmap := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rmap := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3102026 + kind.hash()
	for y in range(sz):
		for x in range(sz):
			var u := float(x) / float(sz)
			var v := float(y) / float(sz)
			var val := 0.96
			var h := 0.5
			var rgh := 0.82
			var n_macro := sin(u * TAU * 2.0 + sin(v * TAU * 2.0) * 1.1) * 0.5 + 0.5
			var n_mid := sin(u * TAU * 4.0 + cos(v * TAU * 3.0) * 1.3) * 0.5 + 0.5
			var n_soft := cos(u * TAU * 5.0 - v * TAU * 4.0) * 0.5 + 0.5
			var n_fine := (rng.randf() - 0.5) * 0.35
			if kind == "wood":
				var plank_row := int(y / 10)
				var plank_x := (x + (plank_row * 53) % 128) % 128
				var seam := (y % 10 == 0) or (plank_x == 0)
				var plank_tint := 0.92 + float((plank_row * 37 + int((x + (plank_row * 53) % 128) / 128) * 19) % 9) * 0.012
				var grain := sin(v * 64.0 + sin(u * 6.0 + float(plank_row) * 1.4) * 1.8) * 0.032 + n_fine * 0.02
				val = (0.78 if seam else clampf(plank_tint + grain, 0.84, 1.04))
				h = (0.34 if seam else clampf(0.56 + grain * 1.4, 0.38, 0.74))
				rgh = (0.82 if seam else clampf(0.56 - grain * 0.8, 0.44, 0.68))
			elif kind == "brick":
				var row := int(y / 12)
				var bx := (x + (row % 2) * 16) % 32
				var mortar := (y % 12 < 2) or (bx < 2)
				var b_id := row * 31 + int((x + (row % 2) * 16) / 32) * 17
				var brick_var := 0.88 + float(b_id % 11) * 0.014 + (n_macro - 0.5) * 0.05
				var clay := n_fine * 0.04 + (n_mid - 0.5) * 0.03
				val = (0.74 + n_fine * 0.02) if mortar else clampf(brick_var + clay, 0.80, 1.04)
				h = 0.24 if mortar else clampf(0.70 + clay * 0.8, 0.52, 0.86)
				rgh = 0.92 if mortar else clampf(0.76 - clay * 0.4, 0.68, 0.86)
			elif kind == "concrete":
				var joint := (x % 64 < 2) or (y % 64 < 2)
				var weather := (n_macro - 0.5) * 0.05 + (n_mid - 0.5) * 0.03 + (n_soft - 0.5) * 0.02
				var grit := n_fine * 0.04
				val = (0.78 if joint else clampf(0.96 + weather + grit, 0.88, 1.03))
				h = (0.28 if joint else clampf(0.55 + grit * 0.9 + weather * 0.4, 0.38, 0.72))
				rgh = (0.90 if joint else clampf(0.84 + grit * 0.2, 0.76, 0.92))
			elif kind == "asphalt":
				var agg := n_fine * 0.07 + (n_mid - 0.5) * 0.04 + (n_macro - 0.5) * 0.03
				val = clampf(0.95 + agg, 0.86, 1.04)
				h = clampf(0.50 + agg * 1.1, 0.32, 0.68)
				rgh = clampf(0.84 + n_fine * 0.05, 0.76, 0.92)
			elif kind == "leaf":
				var lx := fmod(u * 5.0 + v * 1.2, 1.0) - 0.5
				var ly := fmod(v * 5.0 - u * 1.1, 1.0) - 0.5
				var leaf_dist := sqrt(lx * lx * 2.0 + ly * ly)
				var rim := smoothstep(0.44, 0.20, leaf_dist)
				val = clampf(0.86 + rim * 0.16 + n_fine * 0.03 + (n_macro - 0.5) * 0.06, 0.78, 1.06)
				h = clampf(0.40 + rim * 0.30 + n_fine * 0.05, 0.25, 0.80)
				rgh = clampf(0.68 - rim * 0.10, 0.52, 0.78)
			elif kind == "bark":
				var ridge := sin(u * TAU * 10.0 + sin(v * TAU * 3.0) * 1.2) * 0.08
				val = clampf(0.92 + ridge + n_fine * 0.04, 0.78, 1.04)
				h = clampf(0.52 + ridge * 1.5 + n_fine * 0.06, 0.28, 0.78)
				rgh = 0.88
			elif kind == "fabric":
				var weave := sin((u + v) * TAU * 20.0) * 0.028 + cos((u - v) * TAU * 20.0) * 0.028
				val = clampf(0.95 + weave + n_fine * 0.03, 0.86, 1.04)
				h = clampf(0.52 + weave * 1.3, 0.35, 0.68)
				rgh = 0.90
			else:
				# Smooth, natural SoCal plaster / painted wall (zero harsh diagonal stripes!)
				var plaster := (n_macro - 0.5) * 0.05 + (n_mid - 0.5) * 0.03 + (n_soft - 0.5) * 0.02
				val = clampf(0.97 + plaster + n_fine * 0.025, 0.91, 1.03)
				h = clampf(0.52 + plaster * 1.2 + n_fine * 0.04, 0.36, 0.68)
				rgh = clampf(0.84 - plaster * 0.2, 0.76, 0.92)
			img.set_pixel(x, y, Color(val, val, val, 1.0))
			hmap.set_pixel(x, y, Color(h, h, h, 1.0))
			rmap.set_pixel(x, y, Color(rgh, rgh, rgh, 1.0))

	img.generate_mipmaps()
	rmap.generate_mipmaps()
	# Convert heightmap into gentle, cohesive tangent-space normal map
	var nmap := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var strength := 1.8 if kind in ["brick", "wood", "bark"] else 1.1
	for y in range(sz):
		for x in range(sz):
			var hl := hmap.get_pixel((x - 1 + sz) % sz, y).r
			var hr := hmap.get_pixel((x + 1) % sz, y).r
			var hu := hmap.get_pixel(x, (y - 1 + sz) % sz).r
			var hd := hmap.get_pixel(x, (y + 1) % sz).r
			var nvec := Vector3((hl - hr) * strength, (hu - hd) * strength, 1.0).normalized()
			nmap.set_pixel(x, y, Color(nvec.x * 0.5 + 0.5, nvec.y * 0.5 + 0.5, nvec.z * 0.5 + 0.5, 1.0))
	nmap.generate_mipmaps()

	var pair := {
		"albedo": ImageTexture.create_from_image(img),
		"normal": ImageTexture.create_from_image(nmap),
		"roughness": ImageTexture.create_from_image(rmap),
	}
	_pbr_cache[kind] = pair
	return pair


var _grass_mm_mat: ShaderMaterial = null
var _grass_blade_mesh: ArrayMesh = null

func _build_3d_grass_patch(patch_center: Vector3, patch_size: Vector2, count: int) -> void:
	if _grass_blade_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Tapered 2-segment curved 3D grass blade (root width 0.036 -> mid 0.022 -> tip 0.0)
		var v0 := Vector3(-0.018, 0.0, 0.0)
		var v1 := Vector3(0.018, 0.0, 0.0)
		var v2 := Vector3(-0.011, 0.09, 0.012)
		var v3 := Vector3(0.011, 0.09, 0.012)
		var v4 := Vector3(0.0, 0.19, 0.032)
		for tri in [[v0, v1, v3], [v0, v3, v2], [v2, v3, v4]]:
			for p in tri:
				st.set_uv(Vector2(0.5, p.y / 0.19))
				st.set_normal(Vector3(0.0, 0.25, 0.97).normalized())
				st.add_vertex(p)
		_grass_blade_mesh = st.commit()

	if _grass_mm_mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
varying float v_h;
void vertex() {
	v_h = UV.y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 2.2 + w.x * 1.3 + w.z * 1.1) * 0.045 * v_h * v_h;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.5;
}
void fragment() {
	vec3 root_c = vec3(0.11, 0.26, 0.10);
	vec3 tip_c = vec3(0.32, 0.56, 0.18);
	ALBEDO = mix(root_c, tip_c, clamp(v_h, 0.0, 1.0));
	ROUGHNESS = 0.78;
}
"""
		_grass_mm_mat = ShaderMaterial.new()
		_grass_mm_mat.shader = sh

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _grass_blade_mesh
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001 + int(patch_center.x * 13.0)
	for i in range(count):
		var px := rng.randf_range(-patch_size.x * 0.5, patch_size.x * 0.5)
		var pz := rng.randf_range(-patch_size.y * 0.5, patch_size.y * 0.5)
		var yaw := rng.randf_range(0.0, TAU)
		var sc := Vector3(rng.randf_range(0.85, 1.35), rng.randf_range(0.75, 1.45), 1.0)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.18, 0.18), yaw, 0.0)).scaled(sc)
		mm.set_instance_transform(i, Transform3D(basis, Vector3(px, 0.0, pz)))

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _grass_mm_mat
	mmi.position = patch_center
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 42.0
	add_child(mmi)


func _mat_typed(kind: String, color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var key := "typed|%s|%.3f|%.3f|%.3f|%.2f|%d" % [kind, color.r, color.g, color.b, roughness, int(GameState.realism_mode)]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if GameState.realism_mode:
		var pbr := _get_pbr_pair(kind)
		m.albedo_texture = pbr["albedo"] as Texture2D
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.normal_enabled = true
		m.normal_texture = pbr["normal"] as Texture2D
		m.normal_scale = 0.34
		if pbr.has("roughness"):
			m.roughness_texture = pbr["roughness"] as Texture2D
			m.roughness = clampf(roughness * 1.08, 0.55, 1.0)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.2, 1.2, 1.2)
	_mat_cache[key] = m
	return m


func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var key := "%.3f|%.3f|%.3f|%.2f|%.2f|%d" % [color.r, color.g, color.b, roughness, metallic, int(GameState.realism_mode)]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	var is_foliage_or_lawn := (color.g > color.r * 1.18 and color.g > color.b * 1.18)
	if GameState.realism_mode and roughness >= 0.42 and metallic < 0.4:
		var kind := "stucco"
		var uv_sc := 0.55
		if is_foliage_or_lawn:
			kind = "leaf"
			uv_sc = 1.15
		elif color.r > color.g * 1.65 and color.r < 0.72 and color.g < 0.42:
			kind = "brick"
			uv_sc = 0.65
		elif color.r >= 0.30 and color.r <= 0.75 and color.g >= 0.20 and color.g <= 0.56 and color.b < color.g * 0.85:
			kind = "wood"
			uv_sc = 0.72
		elif color.r < 0.30 and color.g < 0.32 and color.b < 0.36 and roughness >= 0.78:
			kind = "asphalt"
			uv_sc = 0.90
		elif absf(color.r - color.g) < 0.07 and absf(color.g - color.b) < 0.08 and color.r >= 0.50 and color.r <= 0.82:
			kind = "concrete"
			uv_sc = 0.45
		var pbr := _get_pbr_pair(kind)
		m.albedo_texture = pbr["albedo"] as Texture2D
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if kind in ["brick", "wood", "concrete"]:
			m.normal_enabled = true
			m.normal_texture = pbr["normal"] as Texture2D
			m.normal_scale = 0.38 if kind in ["brick", "wood"] else 0.24
		if pbr.has("roughness"):
			m.roughness_texture = pbr["roughness"] as Texture2D
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(uv_sc, uv_sc, uv_sc)
		m.roughness = clampf(roughness * 1.05, 0.48, 1.0)
	_mat_cache[key] = m
	return m


func _invisible_mat() -> Material:
	return null


func _glass_mat() -> StandardMaterial3D:
	if _glass_mat_cached != null:
		return _glass_mat_cached
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.68, 0.84, 0.94, 0.30)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.1
	_glass_mat_cached = m
	return m
