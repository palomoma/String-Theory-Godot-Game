extends Control

var _continue_btn: Button
var _status_lbl: Label
var _engine_pill: Label
var _http: HTTPRequest
var _settings_panel: PanelContainer
var _confirm_dialog: ConfirmationDialog
var _sens_slider: HSlider
var _sens_val: Label
var _fov_slider: HSlider
var _fov_val: Label
var _vol_slider: HSlider
var _vol_val: Label
var _bob_check: CheckButton
var _hints_check: CheckButton
var _gfx_opt: OptionButton

# Live 3D Hero Guitar Showcase
var _hero_root: Node3D
var _hero_yaw: float = 0.35
var _hero_auto_spin: float = 0.32
var _hero_dragging: bool = false
var _hero_freq: float = 196.0
var _wave_layer: Control
var _wave_phase: float = 0.0


func _ready() -> void:
	theme = AcademyTheme.shared_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# 1. Live 3D Aerial View of the Town (Epstein Plaza, Guitar Store & Apartment 4B)
	var bg_svc := SubViewportContainer.new()
	bg_svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_svc.stretch = true
	bg_svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_svc)

	var bg_vp := SubViewport.new()
	bg_vp.own_world_3d = true
	bg_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	bg_vp.msaa_3d = Viewport.MSAA_2X
	bg_svc.add_child(bg_vp)

	GameState.aerial_menu_preview = true
	var town_scene := load("res://scenes/main.tscn") as PackedScene
	if town_scene != null:
		var town_inst := town_scene.instantiate()
		bg_vp.add_child(town_inst)
	GameState.aerial_menu_preview = false

	# Subtle translucent slate scrim so menu typography pops cleanly over the aerial town
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.color = Color(0.05, 0.08, 0.14, 0.42)
	add_child(scrim)

	# 2. Subtle animated acoustic/thermal wave ribbon across lower backdrop
	_wave_layer = Control.new()
	_wave_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wave_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_layer.draw.connect(_draw_waves)
	add_child(_wave_layer)

	# 3. Full-width responsive margin container
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	margin.add_child(root_v)

	# Top Bar: Eyebrow + live Python Thermo Engine status pill
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	root_v.add_child(top_bar)

	var eyebrow := Label.new()
	eyebrow.text = "USC AME 310  ·  THERMODYNAMICS ADVENTURE"
	eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eyebrow.add_theme_font_size_override("font_size", 12)
	eyebrow.add_theme_color_override("font_color", AcademyTheme.CYAN)
	top_bar.add_child(eyebrow)

	var pill_panel := PanelContainer.new()
	pill_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.10, 0.16, 0.88), Color("#2c415c"), 1, 14, 12, 4))
	top_bar.add_child(pill_panel)
	_engine_pill = Label.new()
	_engine_pill.text = "● Python Thermo Engine: Checking…"
	_engine_pill.add_theme_font_size_override("font_size", 12)
	_engine_pill.add_theme_color_override("font_color", Color("#9ab3cf"))
	pill_panel.add_child(_engine_pill)

	# Center Split-Screen: Left Title & Controls | Right Live 3D Guitar Showcase
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 28)
	root_v.add_child(split)

	# LEFT COLUMN
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.46
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 10)
	split.add_child(left_col)

	var title := Label.new()
	title.text = "STRING THEORY"
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", AcademyTheme.GOLD)
	left_col.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "THERMAL FRONTIERS"
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color("#dce7f5"))
	left_col.add_child(subtitle)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(220, 3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.color = AcademyTheme.CYAN
	left_col.add_child(rule)

	var tagline := Label.new()
	tagline.text = "Buy, customize, tune, and stress-test real guitar physics in an interactive Southern California campus."
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.add_theme_font_size_override("font_size", 14)
	tagline.add_theme_color_override("font_color", Color("#9bb2cc"))
	left_col.add_child(tagline)

	# Active Save Profile Card
	if GameState.has_active_save:
		var prof_card := PanelContainer.new()
		prof_card.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.12, 0.20, 0.90), Color("#304968"), 1, 10, 14, 10))
		left_col.add_child(prof_card)
		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 2)
		prof_card.add_child(pv)
		var p_top := Label.new()
		p_top.text = "%s  ·  $%d Budget" % [GameState.player_name, GameState.credits]
		p_top.add_theme_font_size_override("font_size", 14)
		p_top.add_theme_color_override("font_color", AcademyTheme.GOLD)
		pv.add_child(p_top)
		var p_sub := Label.new()
		var g_name := str(GameState.purchased_guitar.get("name", "No guitar purchased yet"))
		var stage_txt := "Mission 1" if GameState.mission1_stage < 4 else ("Mission 2" if GameState.mission2_stage < 3 else "Thermal Labs Unlocked")
		p_sub.text = "%s  ·  %s" % [stage_txt, g_name]
		p_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_sub.add_theme_font_size_override("font_size", 12)
		p_sub.add_theme_color_override("font_color", Color("#a8bed6"))
		pv.add_child(p_sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	left_col.add_child(gap)

	# Primary & Secondary Buttons
	_continue_btn = _menu_btn("Continue Career", _on_continue, 48)
	_continue_btn.disabled = not GameState.has_active_save
	if GameState.has_active_save:
		_continue_btn.text = "Continue as %s" % GameState.player_name
		left_col.add_child(_continue_btn)
		AcademyTheme.guide(_continue_btn, true)
		var new_btn := _menu_btn("New Game", _on_new_game, 42)
		left_col.add_child(new_btn)
	else:
		var new_btn := _menu_btn("New Game", _on_new_game, 48)
		left_col.add_child(new_btn)
		AcademyTheme.guide(new_btn, true)
		left_col.add_child(_continue_btn)

	var row_btns := HBoxContainer.new()
	row_btns.add_theme_constant_override("separation", 10)
	left_col.add_child(row_btns)
	var sandbox_btn := _menu_btn("Sandbox Mode (All Unlocked)", _on_sandbox, 40)
	sandbox_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sandbox_btn.add_theme_font_size_override("font_size", 13)
	sandbox_btn.add_theme_color_override("font_color", AcademyTheme.EMERALD)
	left_col.add_child(sandbox_btn)
	if not OS.has_feature("web"):
		var lab_btn := _menu_btn("Virtual Lab (Python)", _on_virtual_lab, 40)
		lab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab_btn.add_theme_font_size_override("font_size", 14)
		row_btns.add_child(lab_btn)
	var set_btn := _menu_btn("Settings", _on_open_settings, 40)
	set_btn.custom_minimum_size = Vector2(124, 40)
	set_btn.add_theme_font_size_override("font_size", 14)
	row_btns.add_child(set_btn)

	if not OS.has_feature("web"):
		var classic_btn := _menu_btn("Classic Lab (HTML / WebGL)", _on_classic_lab, 38)
		classic_btn.add_theme_font_size_override("font_size", 13)
		classic_btn.add_theme_color_override("font_color", AcademyTheme.LAVENDER)
		left_col.add_child(classic_btn)

		var quit_btn := _menu_btn("Quit Game", _on_quit, 36)
		quit_btn.add_theme_font_size_override("font_size", 13)
		quit_btn.modulate = Color(0.86, 0.90, 0.96, 0.85)
		left_col.add_child(quit_btn)

	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", Color("#7cb8df"))
	left_col.add_child(_status_lbl)

	# RIGHT COLUMN: Live 3D Hero Guitar Showcase
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.54
	right_col.add_theme_constant_override("separation", 8)
	split.add_child(right_col)

	var stage_card := PanelContainer.new()
	stage_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_card.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.08, 0.14, 0.72), Color("#2c4666"), 1, 14, 8, 8))
	right_col.add_child(stage_card)

	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vpc.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_hero_dragging = mb.pressed
		elif ev is InputEventMouseMotion and _hero_dragging:
			_hero_yaw += (ev as InputEventMouseMotion).relative.x * 0.015
	)
	stage_card.add_child(vpc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)

	var show_spec := _setup_hero_3d(vp)

	var stage_foot := HBoxContainer.new()
	stage_foot.add_theme_constant_override("separation", 10)
	right_col.add_child(stage_foot)

	var hero_lbl := Label.new()
	hero_lbl.text = "%s  ·  Drag guitar to spin" % str(show_spec.get("name", "Showcase Electric"))
	hero_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_lbl.add_theme_font_size_override("font_size", 12)
	hero_lbl.add_theme_color_override("font_color", Color("#9ab4d0"))
	stage_foot.add_child(hero_lbl)

	var strum_btn := Button.new()
	strum_btn.text = "Strum"
	strum_btn.custom_minimum_size = Vector2(92, 28)
	strum_btn.add_theme_font_size_override("font_size", 12)
	strum_btn.pressed.connect(func() -> void:
		AudioManager.play_guitar_pluck(_hero_freq)
	)
	stage_foot.add_child(strum_btn)

	# Bottom Controls Bar
	var foot_lbl := Label.new()
	foot_lbl.text = "WASD Move   ·   Shift Sprint   ·   E Interact   ·   G Guidance   ·   N Research Notebook   ·   Tab Map   ·   Esc Pause"
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.add_theme_font_size_override("font_size", 11)
	foot_lbl.add_theme_color_override("font_color", Color("#768ea8"))
	root_v.add_child(foot_lbl)

	# Dialogs & Settings
	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.title = "Overwrite Existing Career?"
	_confirm_dialog.dialog_text = "Starting a New Game will replace your saved progress for %s. Continue?" % GameState.player_name
	_confirm_dialog.confirmed.connect(func() -> void:
		GameState.pending_wake_intro = true
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	)
	add_child(_confirm_dialog)

	_build_settings_panel()

	# Live Python server health check
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	add_child(_http)
	_http.request_completed.connect(_on_health_reply)
	_http.request(ThermoClient.default_server_url() + "/health")


func _setup_hero_3d(vp: SubViewport) -> Dictionary:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.90, 0.98)
	e.ambient_light_energy = 0.95
	env.environment = e
	vp.add_child(env)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-24, 34, 0)
	key.light_energy = 1.25
	key.light_color = Color(1.0, 0.95, 0.86)
	vp.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(18, -142, 0)
	rim.light_energy = 0.85
	rim.light_color = Color(0.45, 0.82, 1.0)
	vp.add_child(rim)

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.position = Vector3(0.0, 0.62, 1.72)
	vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.48, 0.0))

	# Glowing subtle turntable ring pedestal
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.37
	tm.rings = 32
	tm.ring_segments = 12
	ring.mesh = tm
	ring.position = Vector3(0.0, 0.02, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = AcademyTheme.CYAN
	rmat.emission_enabled = true
	rmat.emission = AcademyTheme.CYAN
	rmat.emission_energy_multiplier = 0.9
	ring.material_override = rmat
	vp.add_child(ring)

	_hero_root = Node3D.new()
	_hero_root.position = Vector3(0.0, 0.05, 0.0)
	vp.add_child(_hero_root)

	var spec: Dictionary = GameState.purchased_guitar.duplicate(true)
	if spec.is_empty():
		spec = GuitarCatalog.build_shop_catalog()[0].duplicate(true)
	_hero_freq = float(spec.get("freq", 196.0))
	var glb := str(spec.get("glb", "res://assets/models/guitar_lp.glb"))
	var packed := load(glb) as PackedScene
	if packed != null:
		var inst := packed.instantiate() as Node3D
		if inst != null:
			GuitarCatalog.apply_visual_spec(inst, spec)
			inst.rotation_degrees = Vector3(-6.0, 0.0, -10.0)
			_hero_root.add_child(inst)
	return spec


func _process(delta: float) -> void:
	_wave_phase += delta * 1.4
	if _wave_layer != null:
		_wave_layer.queue_redraw()
	if _hero_root != null:
		if not _hero_dragging:
			_hero_yaw += delta * _hero_auto_spin
		_hero_root.rotation.y = lerpf(_hero_root.rotation.y, _hero_yaw, clampf(10.0 * delta, 0.0, 1.0))


func _draw_waves() -> void:
	var sz := _wave_layer.size
	if sz.x < 100.0 or sz.y < 100.0:
		return
	var base_y := sz.y * 0.80
	var pts_gold := PackedVector2Array()
	var pts_cyan := PackedVector2Array()
	var count := 96
	for i in range(count + 1):
		var u := float(i) / float(count)
		var x := u * sz.x
		var env := sin(u * PI)
		pts_gold.append(Vector2(x, base_y + sin(u * 14.0 + _wave_phase) * 26.0 * env))
		pts_cyan.append(Vector2(x, base_y + sin(u * 10.5 - _wave_phase * 0.85) * 18.0 * env))
	_wave_layer.draw_polyline(pts_cyan, Color(0.43, 0.77, 0.87, 0.16), 2.2, true)
	_wave_layer.draw_polyline(pts_gold, Color(0.90, 0.74, 0.45, 0.18), 2.0, true)


func _on_health_reply(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		_engine_pill.text = "● Python Thermo Engine: ONLINE"
		_engine_pill.add_theme_color_override("font_color", Color("#5ee39a"))
	else:
		_engine_pill.text = "○ Python Engine: Offline (use Play_String_Theory.bat)"
		_engine_pill.add_theme_color_override("font_color", Color("#f2b866"))


func _panel_style(bg: Color, border: Color, _bw: int, rad: int, px: int, py: int) -> StyleBoxFlat:
	return AcademyTheme.glass_panel(bg, border, 1, rad, px, py, 0.55, 18)


func _menu_btn(text: String, cb: Callable, min_h: int = 44) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func() -> void:
		AudioManager.play_click()
		cb.call()
	)
	return b


func _build_settings_panel() -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.anchor_left = 0.5
	_settings_panel.anchor_right = 0.5
	_settings_panel.anchor_top = 0.5
	_settings_panel.anchor_bottom = 0.5
	_settings_panel.offset_left = -255
	_settings_panel.offset_right = 255
	_settings_panel.offset_top = -250
	_settings_panel.offset_bottom = 250
	_settings_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.09, 0.15, 0.98), AcademyTheme.GOLD, 2, 12, 24, 20))
	_settings_panel.visible = false
	add_child(_settings_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	_settings_panel.add_child(sv)

	var st := Label.new()
	st.text = "SETTINGS"
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_font_size_override("font_size", 20)
	st.add_theme_color_override("font_color", AcademyTheme.GOLD)
	sv.add_child(st)

	var s_res := _add_slider_row(sv, "Mouse Sensitivity", 0.0008, 0.0060, 0.0002, GameState.mouse_sensitivity, func(v: float) -> String: return "%.4f" % v)
	_sens_slider = s_res[0]
	_sens_val = s_res[1]

	var f_res := _add_slider_row(sv, "Field of View", 60.0, 100.0, 1.0, GameState.fov, func(v: float) -> String: return "%.0f°" % v)
	_fov_slider = f_res[0]
	_fov_val = f_res[1]

	var v_res := _add_slider_row(sv, "Master Volume", 0.0, 1.0, 0.05, GameState.master_volume, func(v: float) -> String: return "%.0f%%" % (v * 100.0))
	_vol_slider = v_res[0]
	_vol_val = v_res[1]

	var gfx_lbl := Label.new()
	gfx_lbl.text = "Graphics Preset (Integrated GPU friendly)"
	gfx_lbl.add_theme_font_size_override("font_size", 13)
	sv.add_child(gfx_lbl)
	_gfx_opt = OptionButton.new()
	_gfx_opt.add_item("Low (Max Battery / FPS)", 0)
	_gfx_opt.add_item("Medium (Balanced)", 1)
	_gfx_opt.add_item("High (Sharp Shadows & MSAA)", 2)
	_gfx_opt.selected = clampi(GameState.graphics_quality, 0, 2)
	sv.add_child(_gfx_opt)

	_bob_check = CheckButton.new()
	_bob_check.text = "Head Bob"
	_bob_check.button_pressed = GameState.head_bob_enabled
	sv.add_child(_bob_check)

	var real_chk := CheckButton.new()
	real_chk.text = "Realism Mode (PBR Micro-Textures)"
	real_chk.button_pressed = GameState.realism_mode
	real_chk.toggled.connect(func(on: bool) -> void:
		GameState.realism_mode = on
		GameState.save_game()
	)
	sv.add_child(real_chk)

	var hyper_chk := CheckButton.new()
	hyper_chk.text = "Experimental: Hyper-Real (Astra Glow + Filmic, GPU Heavy)"
	hyper_chk.button_pressed = GameState.hyper_real
	hyper_chk.toggled.connect(func(on: bool) -> void:
		GameState.hyper_real = on
		GameState.save_game()
	)
	sv.add_child(hyper_chk)

	_hints_check = CheckButton.new()
	_hints_check.text = "Navigation Guidance & Educational Hints"
	_hints_check.button_pressed = GameState.show_hints
	sv.add_child(_hints_check)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	sv.add_child(btn_row)
	var cancel_btn := _menu_btn("Cancel", func() -> void: _settings_panel.visible = false, 40)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(cancel_btn)
	var save_btn := _menu_btn("Save & Close", _on_save_settings, 40)
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(save_btn)
	AcademyTheme.guide(save_btn, true)


func _add_slider_row(parent: VBoxContainer, label_txt: String, mn: float, mx: float, stp: float, val: float, fmt: Callable) -> Array:
	var hdr := HBoxContainer.new()
	parent.add_child(hdr)
	var l := Label.new()
	l.text = label_txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 13)
	hdr.add_child(l)
	var v_lbl := Label.new()
	v_lbl.text = fmt.call(val)
	v_lbl.add_theme_font_size_override("font_size", 13)
	v_lbl.add_theme_color_override("font_color", AcademyTheme.CYAN)
	hdr.add_child(v_lbl)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = stp
	sl.value = val
	sl.value_changed.connect(func(nv: float) -> void: v_lbl.text = fmt.call(nv))
	parent.add_child(sl)
	return [sl, v_lbl]


func _on_new_game() -> void:
	if GameState.has_active_save:
		_confirm_dialog.popup_centered()
	else:
		GameState.pending_wake_intro = true
		get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_sandbox() -> void:
	GameState.enable_sandbox_mode()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_classic_lab() -> void:
	var rel := ProjectSettings.globalize_path("res://../legacy/String_Theory_Classic_Lab_Floyd_Rose.html")
	var abs_path := ProjectSettings.globalize_path(rel).simplify_path()
	if not FileAccess.file_exists(abs_path):
		abs_path = "C:/Users/andre/New folder/String_Theory_Classic_Lab_Floyd_Rose.html"
	if FileAccess.file_exists(abs_path):
		OS.shell_open("file:///" + abs_path.replace("\\", "/"))
		_status_lbl.text = "Opened Classic Lab (HTML / WebGL) in your browser."
	else:
		_status_lbl.text = "Classic Lab HTML file not found."


func _on_continue() -> void:
	if GameState.sandbox_mode:
		GameState.exit_sandbox_mode()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_virtual_lab() -> void:
	var root_dir := ProjectSettings.globalize_path("res://").path_join("..")
	var py_exe := root_dir.path_join(".venv/Scripts/python.exe").simplify_path()
	var lab_py := root_dir.path_join("python_lab/standalone_lab.py").simplify_path()
	if not FileAccess.file_exists(py_exe) or not FileAccess.file_exists(lab_py):
		_status_lbl.text = "Standalone lab not found at python_lab/standalone_lab.py"
		return
	var pid := OS.create_process(py_exe, PackedStringArray([lab_py]))
	if pid > 0:
		_status_lbl.text = "Launched standalone Python Virtual Laboratory."
	else:
		_status_lbl.text = "Failed to start standalone Python Virtual Laboratory."


func _on_open_settings() -> void:
	_settings_panel.visible = true


func _on_save_settings() -> void:
	GameState.mouse_sensitivity = float(_sens_slider.value)
	GameState.fov = float(_fov_slider.value)
	GameState.master_volume = float(_vol_slider.value)
	GameState.graphics_quality = _gfx_opt.selected
	GameState.head_bob_enabled = _bob_check.button_pressed
	GameState.show_hints = _hints_check.button_pressed
	GameState.save_game()
	_settings_panel.visible = false


func _on_quit() -> void:
	get_tree().quit()
