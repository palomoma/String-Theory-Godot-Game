class_name TunerStationUI
extends PanelContainer

signal closed
signal lesson_completed
signal thermal_completed(mission_id: int, record: Dictionary)
signal retune_requested(string_index: int, delta_cents: float)

var _selected_idx: int = 0
var _strings_data: Array = []
var _all_in_tune: bool = false
var _floating_bridge: bool = false
var _nut_clamped: bool = false
var _has_bridge_fine: bool = false
var _turn_ratio: float = 1.0
var _peg_angles := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _fine_angles := PackedFloat32Array([0, 0, 0, 0, 0, 0])

# Guided lesson progression: 0=Pluck first string, 1=Observe scope & Predict, 2=Tune all 6
var _lesson_step: int = 0
var _prediction_answered: bool = false
var _prev_in_tune: Array[bool] = [false, false, false, false, false, false]
var _scope_highlight_timer: float = 0.0
var _active_highlight_timer: float = 0.0

# 3D Workbench Viewport & Raycasted Interaction
var _vpc: SubViewportContainer
var _guitar_viewport: SubViewport
var _guitar_cam: Camera3D
var _guitar_root: Node3D
var _guitar_orient: Node3D
var _guitar_inst: Node3D
var _peg_nodes: Array[Node3D] = []
var _peg_posts: Array[Node3D] = []
var _fine_nodes: Array[Node3D] = []
var _string_nodes: Array[Node3D] = []
var _string_saddles: Array[Node3D] = []
var _string_nuts: Array[Node3D] = []
var _bridge_pivot: Node3D = null
var _target_bridge_tilt: float = 0.0
var _vibration_mesh: MeshInstance3D
var _vibration: ImmediateMesh
var _vibrate_timers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

# Sideways playing orientation & smooth preset framing
const SIDEWAYS_ORIENT_DEG := Vector3(12.0, 14.0, 82.0)
const VIEW_CONTROLS := "Click strings to pluck  ·  Right-drag to orbit  ·  Wheel to zoom"
var _view_mode: String = "full"
var _cam_look: Vector3
var _cam_target_look: Vector3 = Vector3(-0.34, 0.0, 0.0)
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = 0.0
var _zoom_dist: float = 1.19
var _head_look_local: Vector3 = Vector3(-0.78, 0.12, 0.0)
var _bridge_look_local: Vector3 = Vector3(-0.14, 0.02, 0.0)
var _full_look_local: Vector3 = Vector3(-0.46, 0.06, 0.0)

var _dragging_peg: int = -1
var _fine_tools: bool = false
var _audible_string: int = -1
var _orbiting: bool = false
var _osc_phase: float = 0.0
var _pulse_time: float = 0.0
var _highlight_mat_amber: StandardMaterial3D
var _highlight_mat_cyan: StandardMaterial3D
var _orig_materials: Dictionary = {} # Node -> Array[Material]

# UI Controls
var _header_title: Label
var _close_btn: Button
var _thermal_lab: ThermalLabPanel
var _thermal_mode: bool = false
var _was_tuning: bool = false
var _mission_stage := ""
var _camera_buttons: Dictionary = {}
var _right_scroll: ScrollContainer
var _scope_refresh: float = 0.0
var _guidance_key: String = ""
var _has_vibration_surface: bool = false
var _thermal_spec: Dictionary
var _thermal_neck: Node3D
var _thermal_bridge: Node3D
var _shown_alloy := ""
var _journey: Label
var _objective_lbl: Label
var _dial_ctrl: Control
var _dial_angle: float = 0.0
var _dial_dragging: bool = false
var _pluck_button: Button

const MISSION_BRIEFS: Dictionary = {
	2: "Goal: Tune all 6 strings with f = (1/2L) sqrt(F/mu). What we do: Pluck each string and spin its peg CW or CCW until centered (+-3 cents).",
	3: "Goal: See how cold recovery shifts pitch. What we do: Pluck the chilled guitar, read the neck probe, and track E2 vs E4.",
	4: "Goal: Balance heat flow (Q = delta U) in a warm chamber. What we do: Expose the guitar to heat and record drift and retuning.",
	5: "Goal: Compare transient thermal lag between strings and neck. What we do: Run two heat legs and log peak pitch error.",
	6: "Goal: Handle live stage lighting heat before an encore. What we do: Sound-check under hot lights and retune before time runs out.",
	7: "Goal: Isolate radiative heat transfer in vacuum (T^4). What we do: Run matched shutter trials and compare energy readouts.",
	8: "Goal: Compare string alloys (Nickel vs Invar-36). What we do: Run matched thermal trials and compare peak pitch drift.",
	9: "Goal: Test passive orbital thermal stability. What we do: Evaluate candidate builds across four matched heating and cooling legs.",
	10: "Goal: Design a tool-free thermal stability lock. What we do: Tune flexure or compensation parts to keep pitch steady.",
}
var _coach_label: Label
var _guide_toggle_btn: Button
var _pred_box: PanelContainer
var _pred_feedback: Label
var _hover_lbl: Label
var _string_btns: Array[Button] = []
var _retune_buttons: Array[Button] = []
var _note_lbl: Label
var _freq_lbl: Label
var _bridge_lbl: Label
var _needle_bar: Control
var _scope_ctrl: Control
var _telemetry_lbl: Label
var _safeguard_lbl: Label
var _equation_card: EquationCard
var _complete_btn: Button
var _intro_overlay: PanelContainer
var _intro_title: Label
var _intro_sub: Label
var _intro_bullets: Label

const MISSION_BULLETS: Dictionary = {
	2: {
		"title": "MISSION 2: GETTING IN TUNE",
		"sub": "Ideal Vibrating String & Mechanical Tension",
		"bullets": "• Frequency depends on tension F, speaking length L, and mass per length mu:\n  f = (1 / 2L) * sqrt(F / mu)\n• Tightening a peg increases string tension F and raises pitch f.\n• Pitch error is measured in cents (1200 cents = 1 octave; +-3 cents is concert ready).\n• Floating bridges share tension, so tuning one string shifts the others.\n• What you will do: Pluck each string, check the oscilloscope, and spin its tuning peg CW or CCW until all 6 strings are centered."
	},
	3: {
		"title": "MISSION 3: FROZEN GUITAR RECOVERY",
		"sub": "Thermal Contraction & Asymmetric Warm-Up",
		"bullets": "• Cooling contracts both metal strings and the wood neck, but at different rates.\n• Thin steel strings have tiny thermal mass, so they warm up in seconds.\n• Thick wood necks hold cold much longer, causing pitch to drift while recovering.\n• Formula: thermal strain = alpha * delta T.\n• What you will do: Pluck the chilled guitar, read the neck temperature probe, and compare E4, E2, and neck recovery."
	},
	4: {
		"title": "MISSION 4: HEAT CHAMBER ENERGY AUDIT",
		"sub": "First Law of Thermodynamics on a Guitar",
		"bullets": "• Heat added to the guitar changes its internal energy: Q = delta U (no shaft work).\n• Different materials absorb heat according to their mass and specific heat capacity.\n• Heating relaxes tension across metal strings, shifting pitch flat until equilibrium.\n• Floating and locking hardware react differently when retuned at elevated temperature.\n• What you will do: Expose your guitar to warm chamber air, track energy flow, and retune safely."
	},
	5: {
		"title": "MISSION 5: RAPID THERMAL TRANSIENT",
		"sub": "Convection, Thermal Time Constants & Overshoot",
		"bullets": "• Sudden airflow blasts drive rapid convective heat transfer (h * A * delta T).\n• Strings respond almost instantly while the wood neck lags far behind.\n• That mismatch creates a temporary peak pitch error before the guitar settles.\n• Comparing transient peak drift vs final settled drift reveals real thermal lag.\n• What you will do: Pluck a baseline note, send the cold guitar through the airflow cycle, and log its worst drift vs final note."
	},
	6: {
		"title": "MISSION 6: LIVE CONCERT EMERGENCY",
		"sub": "Stage Heat Loads Under Time Pressure",
		"bullets": "• Stage spotlights deliver continuous radiative and convective heating during a set.\n• Even a well-tuned guitar drifts noticeably between sound-check and the encore.\n• Knowing whether your guitar drifts sharp or flat lets you retune quickly.\n• Locking nuts require bridge fine tuners unless you release the clamp first.\n• What you will do: Pluck a sound-check note, watch stage heating push pitch off center, and retune before the deadline."
	},
	7: {
		"title": "MISSION 7: RADIATION IN A VACUUM",
		"sub": "Stefan-Boltzmann Heat Transfer (T^4)",
		"bullets": "• Without air, convection disappears and radiation dominates: Q_rad = epsilon * sigma * A * (T^4 - T_env^4).\n• Absolute temperature in Kelvin must always be used for radiation math.\n• Surface emissivity and shutter exposure directly govern how fast the strings heat up.\n• Matching two trials isolates the effect of shielding vs direct radiative load.\n• What you will do: Run matched open and closed shutter trials in vacuum and compare energy and pitch readouts."
	},
	8: {
		"title": "MISSION 8: STRING ALLOY A/B TEST",
		"sub": "Material Selection & Low-CTE Engineering",
		"bullets": "• Coefficient of thermal expansion (CTE, alpha) controls how much a wire stretches or shrinks with temperature.\n• Nickel-plated steel (~11.5 ppm/K) drifts noticeably across temperature swings.\n• Invar-36 (~1.2 ppm/K) cuts thermal string strain dramatically while keeping the same guitar geometry.\n• Holding every other component constant guarantees a fair scientific A/B test.\n• What you will do: Run the nickel-steel reference trial, fit the Invar-36 core set, and compare peak pitch error."
	},
	9: {
		"title": "MISSION 9: PASSIVE STABILITY & ORBITAL SYNTHESIS",
		"sub": "System-Level Thermal Engineering",
		"bullets": "• Combining low-CTE strings, stable neck materials, and bridge compensation minimizes net drift.\n• Extreme orbital hot and cold cycles expose weak links in a guitar build.\n• Every part trades off mass, stiffness, thermal expansion, and playability.\n• A valid engineering design must pass all four matched heating and cooling legs.\n• What you will do: Evaluate candidate hardware builds across all four orbital legs and inspect bridge response."
	},
	10: {
		"title": "MISSION 10: ZERO-TOOL THERMAL LOCK DESIGN",
		"sub": "Passive Compensation & Final Design Challenge",
		"bullets": "• Active retuning works, but passive mechanical compensation keeps pitch steady automatically.\n• Flexure stiffness and linkage gain can be tuned to cancel thermal strain.\n• Over-compensating swings drift the opposite direction, while under-compensating leaves drift.\n• Goal: minimize peak pitch error across a full hot and cold cycle without tools.\n• What you will do: Select compensation hardware, adjust flexure compliance with the slider, and verify stability."
	},
}


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -585
	offset_right = 585
	offset_top = -345
	offset_bottom = 345

	_highlight_mat_amber = StandardMaterial3D.new()
	_highlight_mat_amber.albedo_color = Color(1.0, 0.82, 0.25)
	_highlight_mat_amber.emission_enabled = true
	_highlight_mat_amber.emission = Color(1.0, 0.72, 0.15)
	_highlight_mat_amber.emission_energy_multiplier = 1.6

	_highlight_mat_cyan = StandardMaterial3D.new()
	_highlight_mat_cyan.albedo_color = Color(0.35, 0.90, 1.0)
	_highlight_mat_cyan.emission_enabled = true
	_highlight_mat_cyan.emission = Color(0.22, 0.78, 0.98)
	_highlight_mat_cyan.emission_energy_multiplier = 1.4

	var style := AcademyTheme.glass_panel(AcademyTheme.PANEL, AcademyTheme.GOLD, 1, 16, 20, 16, 0.65, 28)
	style.border_width_top = 2
	style.border_width_bottom = 1
	style.border_width_left = 1
	style.border_width_right = 1
	add_theme_stylebox_override("panel", style)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 8)
	add_child(main_v)

	# Header bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	main_v.add_child(hdr)
	_header_title = Label.new()
	_header_title.text = "M2 · Physical Guitar Tuner"
	_header_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_title.add_theme_font_size_override("font_size", 17)
	_header_title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	hdr.add_child(_header_title)

	_guide_toggle_btn = Button.new()
	_guide_toggle_btn.text = "Guidance: ON" if GameState.show_hints else "Guidance: OFF"
	_guide_toggle_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		GameState.show_hints = not GameState.show_hints
		GameState.save_game()
		GameState.state_changed.emit()
		_refresh_guidance_ui()
	)
	hdr.add_child(_guide_toggle_btn)

	_close_btn = Button.new()
	_close_btn.text = "Step Back [Esc]"
	_close_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		end_tuning_input()
		closed.emit()
	)
	hdr.add_child(_close_btn)

	_journey = Label.new()
	_journey.add_theme_font_size_override("font_size", 12)
	_journey.add_theme_color_override("font_color", AcademyTheme.CYAN)
	main_v.add_child(_journey)

	_objective_lbl = Label.new()
	_objective_lbl.text = str(MISSION_BRIEFS[2])
	_objective_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_lbl.add_theme_font_size_override("font_size", 11)
	_objective_lbl.add_theme_color_override("font_color", AcademyTheme.GOLD)
	main_v.add_child(_objective_lbl)

	# Guided Coach Banner
	var coach_bar := PanelContainer.new()
	var cstyle := StyleBoxFlat.new()
	cstyle.bg_color = AcademyTheme.CARD
	cstyle.corner_radius_top_left = 8
	cstyle.corner_radius_top_right = 8
	cstyle.corner_radius_bottom_left = 8
	cstyle.corner_radius_bottom_right = 8
	cstyle.content_margin_left = 12
	cstyle.content_margin_right = 12
	cstyle.content_margin_top = 7
	cstyle.content_margin_bottom = 7
	coach_bar.add_theme_stylebox_override("panel", cstyle)
	main_v.add_child(coach_bar)

	_coach_label = Label.new()
	# Reserve the same two lines through stage, pitch and guidance changes.
	_coach_label.custom_minimum_size.y = 42
	_coach_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach_label.max_lines_visible = 2
	_coach_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_coach_label.add_theme_font_size_override("font_size", 13)
	_coach_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	coach_bar.add_child(_coach_label)

	# Main 2-column Workbench Grid
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	main_v.add_child(cols)

	# LEFT COLUMN: Wide horizontal 3D Guitar Viewport + 3 Preset Camera Views
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size.x = 596
	left_col.add_theme_constant_override("separation", 6)
	cols.add_child(left_col)

	var cam_bar := HBoxContainer.new()
	cam_bar.add_theme_constant_override("separation", 6)
	left_col.add_child(cam_bar)
	var view_group := ButtonGroup.new()
	view_group.allow_unpress = true
	for preset in [["Full Guitar", "full"], ["Headstock Close-Up", "headstock"], ["Bridge Close-Up", "bridge"]]:
		var b := Button.new()
		b.text = preset[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mode := str(preset[1])
		b.toggle_mode = true
		b.button_group = view_group
		_camera_buttons[mode] = b
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			_set_camera_view(mode)
		)
		cam_bar.add_child(b)

	_vpc = SubViewportContainer.new()
	_vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vpc.stretch = true
	_vpc.gui_input.connect(_on_viewport_gui_input)
	left_col.add_child(_vpc)

	_guitar_viewport = SubViewport.new()
	_guitar_viewport.own_world_3d = true
	_guitar_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vpc.add_child(_guitar_viewport)
	_setup_guitar_viewport()

	_hover_lbl = Label.new()
	_hover_lbl.text = VIEW_CONTROLS
	# Hover copy must not resize the render surface beneath the pointer.
	_hover_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hover_lbl.custom_minimum_size.y = 20
	_vpc.mouse_exited.connect(func() -> void: _hover_lbl.text = VIEW_CONTROLS)
	_hover_lbl.add_theme_font_size_override("font_size", 11)
	_hover_lbl.add_theme_color_override("font_color", Color(0.75, 0.86, 0.96))
	left_col.add_child(_hover_lbl)

	# RIGHT COLUMN: Prediction + Tuner + Oscilloscope + Equation Card + Telemetry
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.18
	right.add_theme_constant_override("separation", 4)
	cols.add_child(right)
	_right_scroll = null

	_thermal_lab = ThermalLabPanel.new()
	_thermal_lab.reading_updated.connect(_on_thermal_reading)
	_thermal_lab.experiment_logged.connect(func(mission_id: int, record: Dictionary) -> void:
		thermal_completed.emit(mission_id, record)
		AudioManager.play_purchase()
	)
	right.add_child(_thermal_lab)

	# Prediction Card
	_pred_box = PanelContainer.new()
	_pred_box.add_theme_stylebox_override("panel", cstyle)
	right.add_child(_pred_box)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	_pred_box.add_child(pv)
	var pq := Label.new()
	pq.text = "Prediction Check: Holding length L and linear density mu constant, what happens to pitch f when you increase tension F?"
	pq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pq.add_theme_font_size_override("font_size", 12)
	pv.add_child(pq)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	pv.add_child(prow)
	for opt in [["f decreases", false], ["f stays same", false], ["f increases", true]]:
		var pb := Button.new()
		pb.text = opt[0]
		var is_right: bool = opt[1]
		pb.pressed.connect(func() -> void: _on_prediction_choice(is_right))
		prow.add_child(pb)
	_pred_feedback = Label.new()
	_pred_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pred_feedback.add_theme_font_size_override("font_size", 12)
	pv.add_child(_pred_feedback)

	# String Selector Row
	var str_row := HBoxContainer.new()
	str_row.add_theme_constant_override("separation", 5)
	left_col.add_child(str_row)
	for i in range(6):
		var idx := i
		var sb := Button.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 32)
		sb.pressed.connect(func() -> void: _select_string(idx))
		str_row.add_child(sb)
		_string_btns.append(sb)

	# Strobe / Needle Tuner
	_note_lbl = Label.new()
	_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_lbl.add_theme_font_size_override("font_size", 19)
	right.add_child(_note_lbl)

	_needle_bar = Control.new()
	_needle_bar.custom_minimum_size = Vector2(440, 34)
	_needle_bar.draw.connect(_draw_tuner_bar)
	right.add_child(_needle_bar)

	_freq_lbl = Label.new()
	_freq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_freq_lbl.add_theme_font_size_override("font_size", 13)
	_freq_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	right.add_child(_freq_lbl)

	# Live Acoustic Oscilloscope (Gold: actual f vs Cyan dashed: target f0)
	_scope_ctrl = Control.new()
	_scope_ctrl.custom_minimum_size = Vector2(440, 88)
	_scope_ctrl.draw.connect(_draw_oscilloscope)
	right.add_child(_scope_ctrl)

	_telemetry_lbl = Label.new()
	_telemetry_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telemetry_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_telemetry_lbl.add_theme_font_size_override("font_size", 12)
	_telemetry_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.95))
	right.add_child(_telemetry_lbl)

	_bridge_lbl = Label.new()
	_bridge_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bridge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bridge_lbl.add_theme_font_size_override("font_size", 11)
	_bridge_lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.44))
	right.add_child(_bridge_lbl)

	# Classic Lab-inspired CW / CCW Rotary Tuning Knob right above fine cent buttons
	var dial_row := HBoxContainer.new()
	dial_row.add_theme_constant_override("separation", 8)
	dial_row.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_child(dial_row)

	var b_ccw := Button.new()
	b_ccw.text = "CCW  (-5c)"
	b_ccw.custom_minimum_size = Vector2(104, 30)
	b_ccw.pressed.connect(func() -> void: _spin_dial(-5.0))
	dial_row.add_child(b_ccw)
	_retune_buttons.append(b_ccw)

	_dial_ctrl = Control.new()
	_dial_ctrl.custom_minimum_size = Vector2(44, 44)
	_dial_ctrl.tooltip_text = "Drag left (CCW) or right (CW) to spin the tuning knob smoothly."
	_dial_ctrl.mouse_default_cursor_shape = Control.CURSOR_HSIZE
	_dial_ctrl.draw.connect(_draw_rotary_dial)
	_dial_ctrl.gui_input.connect(_on_dial_input)
	dial_row.add_child(_dial_ctrl)

	var b_cw := Button.new()
	b_cw.text = "CW  (+5c)"
	b_cw.custom_minimum_size = Vector2(104, 30)
	b_cw.pressed.connect(func() -> void: _spin_dial(5.0))
	dial_row.add_child(b_cw)
	_retune_buttons.append(b_cw)

	# Accessibility & Pluck Controls (secondary to 3D dragging)
	var acc_row := HBoxContainer.new()
	acc_row.add_theme_constant_override("separation", 6)
	left_col.add_child(acc_row)
	var b_pluck := Button.new()
	_pluck_button = b_pluck
	b_pluck.text = "Pluck [Space]"
	b_pluck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_pluck.pressed.connect(_pluck_current)
	acc_row.add_child(b_pluck)
	var b_ref := Button.new()
	b_ref.text = "Reference Tone"
	b_ref.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_ref.pressed.connect(_pluck_reference)
	acc_row.add_child(b_ref)
	for spec in [["-10¢", -10.0], ["-1¢", -1.0], ["+1¢", 1.0], ["+10¢", 10.0]]:
		var b := Button.new()
		b.text = spec[0]
		var dc: float = spec[1]
		b.pressed.connect(func() -> void: _turn_peg(_selected_idx, dc))
		acc_row.add_child(b)
		_retune_buttons.append(b)

	_equation_card = EquationCard.new()
	_equation_card.configure_ideal_string()
	_equation_card.visible = false
	right.add_child(_equation_card)

	_safeguard_lbl = Label.new()
	_safeguard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_safeguard_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_safeguard_lbl.add_theme_font_size_override("font_size", 11)
	_safeguard_lbl.add_theme_color_override("font_color", Color(0.98, 0.72, 0.42))
	right.add_child(_safeguard_lbl)

	_complete_btn = Button.new()
	_complete_btn.text = "All 6 Strings In Tune: Complete Lesson!"
	_complete_btn.custom_minimum_size = Vector2(0, 38)
	_complete_btn.disabled = true
	_complete_btn.pressed.connect(func() -> void:
		if _all_in_tune:
			AudioManager.play_purchase()
			end_tuning_input()
			lesson_completed.emit()
	)
	right.add_child(_complete_btn)

	# Full-panel pre-mission learning briefing overlay (shown before each mission starts)
	_intro_overlay = PanelContainer.new()
	_intro_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var intro_style := AcademyTheme.glass_panel(Color(0.05, 0.06, 0.08, 0.98), AcademyTheme.GOLD, 2, 16, 42, 34, 0.72, 32)
	_intro_overlay.add_theme_stylebox_override("panel", intro_style)
	_intro_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_intro_overlay)

	var iv := VBoxContainer.new()
	iv.alignment = BoxContainer.ALIGNMENT_CENTER
	iv.add_theme_constant_override("separation", 16)
	_intro_overlay.add_child(iv)

	var badge := Label.new()
	badge.text = "PRE-MISSION BRIEFING  ·  USC AME 310"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 12)
	badge.add_theme_color_override("font_color", AcademyTheme.CYAN)
	iv.add_child(badge)

	_intro_title = Label.new()
	_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_title.add_theme_font_size_override("font_size", 28)
	_intro_title.add_theme_color_override("font_color", AcademyTheme.GOLD)
	iv.add_child(_intro_title)

	_intro_sub = Label.new()
	_intro_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_sub.add_theme_font_size_override("font_size", 15)
	_intro_sub.add_theme_color_override("font_color", AcademyTheme.MUTED)
	iv.add_child(_intro_sub)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", AcademyTheme.panel(AcademyTheme.CARD, AcademyTheme.EDGE, 1, 10, 26, 22))
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size = Vector2(780, 0)
	iv.add_child(card)

	_intro_bullets = Label.new()
	_intro_bullets.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_bullets.add_theme_font_size_override("font_size", 15)
	_intro_bullets.add_theme_color_override("font_color", AcademyTheme.TEXT)
	_intro_bullets.add_theme_constant_override("line_spacing", 8)
	card.add_child(_intro_bullets)

	var start_m_btn := Button.new()
	start_m_btn.text = "Start Mission"
	start_m_btn.custom_minimum_size = Vector2(240, 46)
	start_m_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	AcademyTheme.guide(start_m_btn, true)
	start_m_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		_intro_overlay.visible = false
	)
	iv.add_child(start_m_btn)
	_intro_overlay.visible = false

	_update_coach_text()


func _setup_guitar_viewport() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.10, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.89, 0.95)
	e.ambient_light_energy = 1.0
	env.environment = e
	_guitar_viewport.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-28, 28, 0)
	_guitar_viewport.add_child(light)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(20, -145, 0)
	rim.light_energy = 0.55
	_guitar_viewport.add_child(rim)

	_guitar_cam = Camera3D.new()
	_guitar_cam.fov = 40.0
	_guitar_viewport.add_child(_guitar_cam)

	_guitar_root = Node3D.new()
	_guitar_viewport.add_child(_guitar_root)

	_guitar_orient = Node3D.new()
	_guitar_root.add_child(_guitar_orient)

	var vib_mat := StandardMaterial3D.new()
	vib_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vib_mat.albedo_color = Color(0.82, 0.90, 0.96)
	_vibration = ImmediateMesh.new()
	_vibration_mesh = MeshInstance3D.new()
	_vibration_mesh.mesh = _vibration
	_vibration_mesh.material_override = vib_mat
	_guitar_orient.add_child(_vibration_mesh)


func _compute_sideways_anchors() -> void:
	if _guitar_inst == null:
		return
	var q_target := Quaternion.from_euler(Vector3(
		deg_to_rad(SIDEWAYS_ORIENT_DEG.x),
		deg_to_rad(SIDEWAYS_ORIENT_DEG.y),
		deg_to_rad(SIDEWAYS_ORIENT_DEG.z)
	))
	var b_pos := Vector3(0.0, 0.175, 0.0)
	if _bridge_pivot != null:
		b_pos = _bridge_pivot.position
	elif _string_saddles.size() >= 3 and _string_saddles[2] != null:
		b_pos = _string_saddles[2].position

	var h_pos := Vector3(0.0, 0.88, 0.0)
	var hs := _guitar_inst.find_child("Headstock", true, false) as MeshInstance3D
	if hs != null:
		h_pos = hs.position + hs.get_aabb().get_center()
	elif _peg_nodes.size() >= 3 and _peg_nodes[2] != null:
		h_pos = _peg_nodes[2].position

	_bridge_look_local = q_target * b_pos
	_head_look_local = q_target * h_pos
	_full_look_local = _bridge_look_local.lerp(_head_look_local, 0.46)


func _set_camera_view(mode: String) -> void:
	_view_mode = mode
	for preset in _camera_buttons:
		_camera_buttons[preset].set_pressed_no_signal(preset == mode)
	_orbit_yaw = 0.0
	_orbit_pitch = 0.0
	match mode:
		"headstock":
			_cam_target_look = _head_look_local
			_zoom_dist = 0.40
		"bridge":
			_cam_target_look = _bridge_look_local
			_zoom_dist = 0.36
		_:
			_cam_target_look = _full_look_local
			_zoom_dist = 1.19
	_update_camera_guides()


func load_purchased_guitar(spec_or_path: Variant) -> void:
	end_tuning_input()
	_thermal_lab.dismount()
	_thermal_mode = false
	_was_tuning = false
	_mission_stage = ""
	if _right_scroll != null:
		_right_scroll.scroll_vertical = 0
	_hover_lbl.text = VIEW_CONTROLS
	_guidance_key = ""
	_scope_refresh = 0.0
	_header_title.text = "M2 · Physical Guitar Tuner"
	if _objective_lbl != null:
		_objective_lbl.text = str(MISSION_BRIEFS[2])
	_show_mission_intro(2)
	_close_btn.text = "Step Back [Esc]"
	_complete_btn.visible = true
	for c in _guitar_orient.get_children():
		if c != _vibration_mesh:
			_guitar_orient.remove_child(c)
			c.queue_free()
	_peg_nodes.clear()
	_peg_posts.clear()
	_fine_nodes.clear()
	_string_nodes.clear()
	_string_saddles.clear()
	_string_nuts.clear()
	_orig_materials.clear()
	_strings_data.clear()
	_all_in_tune = false
	_thermal_neck = null
	_thermal_bridge = null
	_bridge_pivot = null
	_target_bridge_tilt = 0.0
	_peg_angles.fill(0.0)
	_fine_angles.fill(0.0)
	_vibrate_timers = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	_prev_in_tune = [false, false, false, false, false, false]
	_selected_idx = 0
	_lesson_step = 0
	_prediction_answered = false
	_scope_highlight_timer = 0.0
	_pred_feedback.text = ""
	_pred_box.visible = true
	for b in _pred_box.find_children("*", "Button", true, false):
		(b as Button).disabled = false
	_equation_card.visible = false
	_complete_btn.disabled = true

	var spec: Dictionary = spec_or_path if typeof(spec_or_path) == TYPE_DICTIONARY else {"glb": str(spec_or_path)}
	var gear: Dictionary = spec.get("gear", {})
	_has_bridge_fine = str(gear.get("bridge", "tom")) == "floyd"
	_nut_clamped = _has_bridge_fine and str(gear.get("nut", "open_nut")) == "locking_nut" and bool(gear.get("nut_locked", true))
	var tuners := GuitarCatalog.find_item(GuitarCatalog.TUNERS, str(gear.get("tuners", "standard_tuners")))
	_turn_ratio = 14.0 / (18.0 if str(tuners.get("id", "")) == "locking_tuners" else 14.0)

	var glb_path := str(spec.get("glb", "res://assets/models/guitar_lp.glb"))
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return
	_guitar_inst = packed.instantiate() as Node3D
	if _guitar_inst == null:
		return
	GuitarCatalog.apply_visual_spec(_guitar_inst, spec)
	_guitar_orient.add_child(_guitar_inst)

	_guitar_orient.rotation_degrees = SIDEWAYS_ORIENT_DEG
	_guitar_root.rotation_degrees = Vector3.ZERO

	_bridge_pivot = _guitar_inst.find_child("BridgePivot", true, false) as Node3D

	for i in range(6):
		var peg := _guitar_inst.find_child("PegBtn_%d" % i, true, false) as Node3D
		if peg == null:
			peg = _mount_acoustic_key(i)
		_peg_nodes.append(peg)
		if peg != null:
			var side_sign := 1.0 if peg.position.x > 0.0 else -1.0
			_attach_hitbox(peg, Vector3(0.036, 0.030, 0.030), "peg", i, Vector3(side_sign * 0.010, 0.0, 0.0))
			_cache_original_materials(peg)
		_peg_posts.append(_guitar_inst.find_child("PegPost_%d" % i, true, false) as Node3D)

		var fine := _guitar_inst.find_child("FinePivot_%d" % i, true, false) as Node3D
		_fine_nodes.append(fine)
		if _has_bridge_fine and fine != null:
			_attach_hitbox(fine, Vector3(0.014, 0.018, 0.018), "fine", i)
			_cache_original_materials(fine)

		var s_node := _guitar_inst.find_child("String_%d" % i, true, false) as Node3D
		_string_nodes.append(s_node)
		if s_node != null:
			_cache_original_materials(s_node)
			_attach_hitbox(s_node, Vector3(0.008, 0.66, 0.017), "string", i)
		var saddle := _guitar_inst.find_child("StringSaddle_%d" % i, true, false) as Node3D
		var nut := _guitar_inst.find_child("StringNut_%d" % i, true, false) as Node3D
		if saddle == null and s_node is MeshInstance3D:
			var box: AABB = s_node.get_aabb()
			saddle = _string_endpoint(s_node, box.position.y)
			nut = _string_endpoint(s_node, box.end.y)
		_string_saddles.append(saddle)
		_string_nuts.append(nut)

	_compute_sideways_anchors()
	_set_camera_view("headstock")
	if _guitar_cam != null:
		_cam_look = _cam_target_look
		_guitar_cam.position = _cam_look + Vector3(0.0, 0.02, _zoom_dist)
		_guitar_cam.look_at(_cam_look)
	_refresh_guidance_ui()


func _show_mission_intro(mission_id: int) -> void:
	if _intro_overlay == null:
		return
	var info: Dictionary = MISSION_BULLETS.get(mission_id, MISSION_BULLETS[2])
	_intro_title.text = str(info["title"])
	_intro_sub.text = str(info["sub"])
	_intro_bullets.text = str(info["bullets"])
	_intro_overlay.visible = true


func _spin_dial(dc: float) -> void:
	_dial_angle += dc * 0.09
	if _dial_ctrl != null:
		_dial_ctrl.queue_redraw()
	_turn_peg(_selected_idx, dc)


func _on_dial_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dial_dragging = event.pressed
	elif event is InputEventMouseMotion and _dial_dragging:
		var dc := clampf(event.relative.x * 0.65, -18.0, 18.0)
		if absf(dc) > 0.05:
			_spin_dial(dc)


func _draw_rotary_dial() -> void:
	var c := _dial_ctrl.size * 0.5
	var r := minf(c.x, c.y) - 3.0
	_dial_ctrl.draw_circle(c, r, Color(0.11, 0.13, 0.17))
	_dial_ctrl.draw_arc(c, r, 0.0, TAU, 28, AcademyTheme.GOLD if _dial_dragging else AcademyTheme.EDGE, 2.0)
	_dial_ctrl.draw_arc(c, r - 4.0, 0.0, TAU, 24, Color(0.20, 0.24, 0.30), 1.0)
	var tip := c + Vector2(sin(_dial_angle), -cos(_dial_angle)) * (r - 5.0)
	_dial_ctrl.draw_line(c, tip, AcademyTheme.GOLD, 2.6)
	_dial_ctrl.draw_circle(c, 3.0, AcademyTheme.CYAN)


func _mount_acoustic_key(index: int) -> Node3D:
	var key := _guitar_inst.find_child("Peg_%d" % index, true, false) as MeshInstance3D
	if key == null:
		return null
	var pivot := Node3D.new()
	var center := key.to_global(key.get_aabb().get_center())
	_guitar_inst.add_child(pivot)
	pivot.global_position = center
	key.reparent(pivot, true)
	return pivot


func _string_endpoint(wire: MeshInstance3D, local_y: float) -> Node3D:
	var datum := Node3D.new()
	wire.add_child(datum)
	datum.position.y = local_y
	return datum


func open_thermal_lab(mission: Dictionary, spec: Dictionary, server_url: String) -> void:
	load_purchased_guitar(spec)
	_thermal_mode = true
	_thermal_spec = spec.duplicate(true)
	_shown_alloy = str(spec.get("gear", {}).get("str_mat", "nickel_steel"))
	var mid := int(mission.get("id", 0))
	_header_title.text = "M%d · %s" % [mid, str(mission.get("title", "Thermal Lab"))]
	if _objective_lbl != null and MISSION_BRIEFS.has(mid):
		_objective_lbl.text = str(MISSION_BRIEFS[mid])
	_show_mission_intro(mid)
	_close_btn.text = "Leave bench [Esc]"
	_pred_box.hide()
	_complete_btn.hide()
	_note_lbl.text = "Waiting for the guitar rig…"
	_freq_lbl.text = ""
	_bridge_lbl.text = ""
	_telemetry_lbl.text = ""
	_safeguard_lbl.text = ""
	if _guitar_inst != null:
		_thermal_neck = _guitar_inst.find_child("Neck", true, false) as Node3D
		_thermal_bridge = _guitar_inst.find_child("Bridge", true, false) as Node3D
		if _thermal_neck != null:
			_cache_original_materials(_thermal_neck)
			# Pick up the thermocouple area along the exposed neck edge, clear of string hitboxes.
			var bounds := (_thermal_neck as MeshInstance3D).get_aabb() if _thermal_neck is MeshInstance3D else AABB(Vector3(-.024, -.15, -.01), Vector3(.048, .30, .02))
			var edge := bounds.get_center() + Vector3(bounds.size.x * .6, 0, bounds.size.z * .55)
			_attach_hitbox(_thermal_neck, Vector3(.016, bounds.size.y * .72, .035), "neck", 0, edge)
		if _thermal_bridge != null:
			_cache_original_materials(_thermal_bridge)
			if int(mission["id"]) == 9:
				var bridge_center := (_thermal_bridge as MeshInstance3D).get_aabb().get_center() if _thermal_bridge is MeshInstance3D else Vector3.ZERO
				_attach_hitbox(_thermal_bridge, Vector3(.088, .038, .028), "bridge", 0, bridge_center + Vector3(0, -.012, .012))
		var nut := _guitar_inst.find_child("NutRoot", true, false) as Node3D
		if nut == null:
			nut = _guitar_inst.find_child("Nut", true, false) as Node3D
		if nut != null and int(mission["id"]) in [4, 6]:
			var nbox := (nut as MeshInstance3D).get_aabb() if nut is MeshInstance3D else AABB(Vector3(-0.024, -0.004, -0.006), Vector3(0.048, 0.008, 0.012))
			_attach_hitbox(nut, Vector3(.05, .016, .025), "nut", 0, nbox.get_center() + Vector3(0, 0, .011))
	_thermal_lab.mount(int(mission["id"]), spec.get("gear", {}), server_url)
	_refresh_guidance_ui()


func close_session() -> void:
	end_tuning_input()
	if _thermal_mode:
		_thermal_lab.dismount()
		_thermal_mode = false


func _on_thermal_reading(data: Dictionary) -> void:
	_nut_clamped = bool(data["nut_clamped"])
	_has_bridge_fine = bool(data["fine_tuners"])
	var id := str(data["alloy_id"])
	if int(data["mission"]) == 8 and str(data["stage"]) == "prepare" and not str(data["part"]).is_empty():
		id = str(data["part"])
	if id != _shown_alloy and _guitar_inst != null:
		_shown_alloy = id
		_guidance_key = ""
		var gear: Dictionary = _thermal_spec["gear"]
		gear["str_mat"] = id
		GuitarCatalog.apply_visual_spec(_guitar_inst, _thermal_spec)
		for node in _string_nodes:
			if node != null:
				_cache_original_materials(node)
	var stage := str(data["stage"])
	if stage != _mission_stage:
		_mission_stage = stage
		if _right_scroll != null:
			_right_scroll.scroll_vertical = 0
	var can_tune := bool(data["can_tune"])
	if _was_tuning and not can_tune:
		end_tuning_input()
	_was_tuning = can_tune
	apply_server_state(data)
	_suggest_thermal_string()


func _cache_original_materials(node: Node) -> void:
	for mi in _find_meshes(node):
		var arr: Array[Material] = []
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				arr.append(mi.get_surface_override_material(s))
		_orig_materials[mi] = arr


func _find_meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for c in node.get_children():
		out.append_array(_find_meshes(c))
	return out


func _set_node_highlight(node: Node3D, mat: Material) -> void:
	if node == null:
		return
	for mi in _find_meshes(node):
		if mi.mesh == null:
			continue
		if mat != null:
			for s in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s, mat)
		elif _orig_materials.has(mi):
			var arr: Array = _orig_materials[mi]
			for s in range(mini(arr.size(), mi.mesh.get_surface_count())):
				mi.set_surface_override_material(s, arr[s])


func end_tuning_input() -> void:
	var released_peg := _dragging_peg >= 0
	_dragging_peg = -1
	_orbiting = false
	_audible_string = -1
	AudioManager.stop_tuning_tone()
	if released_peg and _thermal_mode:
		_suggest_thermal_string()


func _suggest_thermal_string() -> void:
	if not GameState.show_hints or not _thermal_lab.reading.get("can_tune", false):
		return
	if _dragging_peg >= 0 or _strings_data.size() != 6 or not _strings_data[_selected_idx]["in_tune"]:
		return
	for offset in range(1, 6):
		var index := (_selected_idx + offset) % 6
		if not _strings_data[index]["in_tune"]:
			_selected_idx = index
			_refresh_view()
			return


func _attach_hitbox(parent_node: Node3D, box_size: Vector3, kind: String, idx: int, local_offset: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.position = local_offset
	sb.set_meta("tuner_kind", kind)
	sb.set_meta("tuner_idx", idx)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = box_size
	col.shape = sh
	sb.add_child(col)
	parent_node.add_child(sb)


func _process(delta: float) -> void:
	if not visible:
		return

	_pulse_time += delta * 4.5

	# Steady framing during peg drag; smooth orbit/preset transition otherwise
	if _dragging_peg < 0:
		if _guitar_root != null:
			_guitar_root.rotation_degrees.y = lerpf(_guitar_root.rotation_degrees.y, _orbit_yaw, clampf(12.0 * delta, 0.0, 1.0))
			_guitar_root.rotation_degrees.x = lerpf(_guitar_root.rotation_degrees.x, _orbit_pitch, clampf(12.0 * delta, 0.0, 1.0))
		if _guitar_cam != null:
			var weight := 1.0 - exp(-12.0 * delta)
			_cam_look = _cam_look.lerp(_cam_target_look, weight)
			var target_pos := _cam_target_look + Vector3(0.0, 0.02, _zoom_dist)
			_guitar_cam.position = _guitar_cam.position.lerp(target_pos, weight)
			_guitar_cam.look_at(_cam_look)

	if _bridge_pivot != null:
		_bridge_pivot.rotation.x = lerpf(_bridge_pivot.rotation.x, _target_bridge_tilt, clampf(8.0 * delta, 0.0, 1.0))

	# Draw standing wave along plucked 3D string between saddle & nut datums
	if _has_vibration_surface:
		_vibration.clear_surfaces()
	_has_vibration_surface = false
	var vibrating := false
	for i in range(_string_nodes.size()):
		var wire := _string_nodes[i] as MeshInstance3D
		if wire == null or i >= _string_saddles.size() or _string_saddles[i] == null or _string_nuts[i] == null:
			continue
		_vibrate_timers[i] = maxf(0.0, _vibrate_timers[i] - delta)
		wire.visible = _vibrate_timers[i] <= 0.0
		if wire.visible:
			continue
		if not vibrating:
			_vibration.surface_begin(Mesh.PRIMITIVE_LINES)
			vibrating = true
		var a := _guitar_orient.to_local(_string_saddles[i].global_position)
		var b := _guitar_orient.to_local(_string_nuts[i].global_position)
		var offset := Vector3.RIGHT * sin(Time.get_ticks_msec() * 0.055 + i) * 0.0028 * (_vibrate_timers[i] / 1.1)
		var prev := a
		for pt in range(1, 21):
			var u := float(pt) / 20.0
			var nxt := a.lerp(b, u) + offset * sin(PI * u)
			_vibration.surface_add_vertex(prev)
			_vibration.surface_add_vertex(nxt)
			prev = nxt
	if vibrating:
		_vibration.surface_end()
		_has_vibration_surface = true

	if _scope_highlight_timer > 0.0:
		_scope_highlight_timer = maxf(0.0, _scope_highlight_timer - delta)
	if _active_highlight_timer > 0.0:
		_active_highlight_timer -= delta
		if _active_highlight_timer <= 0.0 and _selected_idx < _strings_data.size():
			_refresh_equation_card()

	_osc_phase += delta * 2.5
	_scope_refresh += delta
	if _scope_refresh >= 1.0 / 30.0:
		_scope_refresh = fmod(_scope_refresh, 1.0 / 30.0)
		_scope_ctrl.queue_redraw()


func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if Input.is_key_pressed(KEY_CTRL):
				_turn_peg(_selected_idx, 1.5 if not Input.is_key_pressed(KEY_SHIFT) else 0.35)
			else:
				_zoom_dist = clampf(_zoom_dist - 0.08, 0.28, 1.85)
			_vpc.accept_event()
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if Input.is_key_pressed(KEY_CTRL):
				_turn_peg(_selected_idx, -1.5 if not Input.is_key_pressed(KEY_SHIFT) else -0.35)
			else:
				_zoom_dist = clampf(_zoom_dist + 0.08, 0.28, 1.85)
			_vpc.accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if _dragging_peg < 0:
				_orbiting = mb.pressed
			return

		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and not _orbiting:
			_vpc.accept_event()
			var hit := _raycast_guitar(mb.position)
			if not hit.is_empty():
				var kind := str(hit["kind"])
				var idx := int(hit["idx"])
				if _thermal_mode and kind in ["neck", "bridge", "nut"]:
					_thermal_lab.touch(kind)
					return
				if kind in ["peg", "fine"]:
					if _thermal_mode and not bool(_thermal_lab.reading.get("can_tune", false)):
						return
					_selected_idx = idx
					_fine_tools = (kind == "fine")
					if _nut_clamped and not _fine_tools:
						_safeguard_lbl.text = "Locking nut clamped! Click 'Bridge Close-Up' and drag the highlighted Floyd fine tuners." if _has_bridge_fine else "Nut clamped! Unclamp the nut at the Apartment Workbench before tuning headstock pegs."
						_refresh_guidance_ui()
					elif idx < _strings_data.size():
						_dragging_peg = idx
						_audible_string = idx
						AudioManager.start_tuning_tone(float(_strings_data[idx]["freq"]))
						_vibrate_timers[idx] = 0.85
					_refresh_view()
					return
				elif kind == "string":
					_select_string(idx)
					return

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging_peg >= 0:
			var fine := 0.22 if Input.is_key_pressed(KEY_SHIFT) else 1.0
			var pixels := mm.relative.x - mm.relative.y
			# Apply mouse travel, including large events on low frame rates. Python still clamps the pitch.
			var delta_c := clampf(pixels * (0.28 if _fine_tools else 0.55 * _turn_ratio) * fine, -60.0, 60.0)
			if absf(delta_c) > 0.01:
				_turn_peg(_dragging_peg, delta_c)
			return
		if _orbiting:
			_orbit_yaw = clampf(_orbit_yaw + mm.relative.x * 0.40, -60.0, 60.0)
			_orbit_pitch = clampf(_orbit_pitch + mm.relative.y * 0.30, -35.0, 35.0)
			return
		var hover := _raycast_guitar(mm.position)
		if not hover.is_empty():
			var h_idx := int(hover["idx"])
			var n := str(_strings_data[h_idx]["note"]) if h_idx < _strings_data.size() else ""
			if hover["kind"] in ["peg", "fine"]:
				var part_name := "Floyd fine tuner" if hover["kind"] == "fine" else "tuning peg"
				_hover_lbl.text = "%s %s: Click & drag right/up to tighten (Shift = fine)" % [n, part_name]
			elif hover["kind"] in ["neck", "bridge", "nut"]:
				_hover_lbl.text = {
					"neck": "Touch the neck probe to record neck temperature",
					"bridge": "Fit the selected passive saddle at the bridge",
					"nut": "Release the locking nut for headstock tuning",
				}[hover["kind"]]
			else:
				_hover_lbl.text = "String %s: Click to pluck & measure frequency" % n
		else:
			_hover_lbl.text = VIEW_CONTROLS


func _raycast_guitar(vp_mouse: Vector2) -> Dictionary:
	if _guitar_cam == null or _guitar_viewport == null:
		return {}
	var sz := _vpc.size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return {}
	var scaled := Vector2(
		vp_mouse.x * (_guitar_viewport.size.x / sz.x),
		vp_mouse.y * (_guitar_viewport.size.y / sz.y)
	)
	var from := _guitar_cam.project_ray_origin(scaled)
	var to := from + _guitar_cam.project_ray_normal(scaled) * 6.0
	var space := _guitar_viewport.find_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var res := space.intersect_ray(q)
	if res.is_empty():
		return {}
	var col: Object = res.get("collider")
	if col != null and col.has_meta("tuner_kind"):
		var kind := str(col.get_meta("tuner_kind"))
		var index := int(col.get_meta("tuner_idx"))
		if kind == "string":
			index = _nearest_projected_string(scaled, index)
		return {"kind": kind, "idx": index}
	return {}


func _nearest_projected_string(cursor: Vector2, fallback: int) -> int:
	# At a shallow viewing angle the physical hitboxes overlap. Choose the closest
	# projected speaking length after the ray confirms we hit the string bank.
	var nearest := fallback
	var distance := INF
	for i in range(_string_saddles.size()):
		var saddle := _string_saddles[i]
		var nut := _string_nuts[i]
		if saddle == null or nut == null:
			continue
		var start := _guitar_cam.unproject_position(saddle.global_position)
		var finish := _guitar_cam.unproject_position(nut.global_position)
		var test := cursor.distance_squared_to(Geometry2D.get_closest_point_to_segment(cursor, start, finish))
		if test < distance:
			distance = test
			nearest = i
	return nearest


func apply_server_state(data: Dictionary) -> void:
	if data.has("strings"):
		_strings_data = data["strings"]
	_all_in_tune = bool(data.get("all_in_tune", false))
	_floating_bridge = bool(data.get("floating_bridge", false))
	if _thermal_mode and data.has("bridge_float_m"):
		_target_bridge_tilt = clampf(float(data["bridge_float_m"]) * 75.0, -.14, .14)
	elif _floating_bridge and not _strings_data.is_empty():
		var sum_c := 0.0
		for row in _strings_data:
			sum_c += float((row as Dictionary).get("cents", 0.0))
		_target_bridge_tilt = clampf((sum_c / float(_strings_data.size())) * 0.0012, -0.14, 0.14)
	else:
		_target_bridge_tilt = 0.0

	if _audible_string >= 0 and _audible_string < _strings_data.size():
		AudioManager.update_tuning_tone(float(_strings_data[_audible_string]["freq"]))

	_safeguard_lbl.text = str(data.get("safeguard_note", ""))

	# Suggest next out-of-tune string automatically once selected string enters +-3 cents
	if _lesson_step >= 2 and _selected_idx < _strings_data.size():
		var now_ok := bool(_strings_data[_selected_idx].get("in_tune", false))
		if now_ok and not _prev_in_tune[_selected_idx]:
			AudioManager.play_click()
			if not _all_in_tune:
				for j in range(6):
					if j < _strings_data.size() and not bool(_strings_data[j].get("in_tune", false)):
						_selected_idx = j
						break
		for k in range(mini(6, _strings_data.size())):
			_prev_in_tune[k] = bool(_strings_data[k].get("in_tune", false))

	_refresh_view()


func set_offline_message(msg: String) -> void:
	_safeguard_lbl.text = msg


func _on_prediction_choice(correct: bool) -> void:
	AudioManager.play_click()
	_prediction_answered = true
	if correct:
		_pred_feedback.text = "Correct! Tightening increases tension F, so f = (1/2L) * sqrt(F/mu) increases. Adjust the highlighted hardware!"
		_pred_feedback.add_theme_color_override("font_color", Color(0.45, 0.94, 0.62))
	else:
		_pred_feedback.text = "Tightening raises tension F, pulling wave speed sqrt(F/mu) higher so pitch f rises! Watch the waveform as you tune."
		_pred_feedback.add_theme_color_override("font_color", Color(0.98, 0.78, 0.42))
	for b in _pred_box.find_children("*", "Button", true, false):
		(b as Button).disabled = true
	_lesson_step = maxi(_lesson_step, 2)
	_equation_card.visible = true
	_refresh_guidance_ui()


func _select_string(idx: int) -> void:
	_selected_idx = clampi(idx, 0, 5)
	_pluck_current()
	_refresh_view()


func _pluck_current() -> void:
	if _selected_idx >= _strings_data.size():
		return
	var s: Dictionary = _strings_data[_selected_idx]
	_vibrate_timers[_selected_idx] = 1.1
	AudioManager.play_guitar_pluck(float(s.get("freq", 220.0)), 0.56)
	if _thermal_mode:
		_thermal_lab.pluck(_selected_idx)
		_scope_highlight_timer = 1.2
		return
	if _lesson_step == 0:
		_lesson_step = 1
		_scope_highlight_timer = 2.6
		_refresh_guidance_ui()


func _pluck_reference() -> void:
	if _selected_idx >= _strings_data.size():
		return
	var s: Dictionary = _strings_data[_selected_idx]
	AudioManager.play_guitar_pluck(float(s.get("f0", 220.0)), 0.56)


func _turn_peg(idx: int, delta_cents: float) -> void:
	if _thermal_mode and not _thermal_lab.reading.get("can_tune", false):
		return
	_selected_idx = clampi(idx, 0, 5)
	if _selected_idx < _strings_data.size():
		var c_now := float(_strings_data[_selected_idx].get("cents", 0.0))
		if (c_now >= 499.99 and delta_cents > 0.0) or (c_now <= -499.99 and delta_cents < 0.0):
			return
	var use_fine := _fine_tools if _dragging_peg >= 0 else (_nut_clamped and _has_bridge_fine)
	if _nut_clamped and not use_fine:
		_safeguard_lbl.text = "Locking nut clamped! Switch to Bridge Close-Up and use Floyd fine tuners."
		return

	var step_rad := delta_cents * 0.05
	if use_fine and _selected_idx < _fine_nodes.size() and _fine_nodes[_selected_idx] != null:
		_fine_angles[_selected_idx] += step_rad
		_fine_nodes[_selected_idx].rotate_object_local(Vector3.BACK, step_rad)
	elif _selected_idx < _peg_nodes.size() and _peg_nodes[_selected_idx] != null:
		_peg_angles[_selected_idx] += step_rad
		_peg_nodes[_selected_idx].rotate_object_local(Vector3.RIGHT, step_rad)
		if _selected_idx < _peg_posts.size() and _peg_posts[_selected_idx] != null:
			_peg_posts[_selected_idx].rotate_object_local(Vector3.UP, step_rad * 0.12)

	if _dragging_peg >= 0:
		_vibrate_timers[_selected_idx] = 0.72
	_active_highlight_timer = 1.2
	if not _equation_card.visible and _prediction_answered:
		_equation_card.visible = true
	_refresh_guidance_ui()
	if _thermal_mode:
		_thermal_lab.retune(_selected_idx, delta_cents)
	else:
		retune_requested.emit(_selected_idx, delta_cents)


func _refresh_guidance_ui() -> void:
	if _guide_toggle_btn != null:
		_guide_toggle_btn.text = "Guidance: ON" if GameState.show_hints else "Guidance: OFF"

	var reading: Dictionary = _thermal_lab.reading if _thermal_mode else {}
	_update_action_guides(reading)
	_update_camera_guides()
	var key := str([GameState.show_hints, _selected_idx, _lesson_step, _prediction_answered,
		_all_in_tune, _nut_clamped, reading.get("stage", ""), reading.get("samples", []),
		reading.get("probe_taken", false), reading.get("mission", 0)])
	var update_meshes := key != _guidance_key
	_guidance_key = key
	if update_meshes:
		for i in range(6):
			if i < _string_nodes.size():
				_set_node_highlight(_string_nodes[i], null)
			if i < _peg_nodes.size():
				_set_node_highlight(_peg_nodes[i], null)
			if i < _fine_nodes.size():
				_set_node_highlight(_fine_nodes[i], null)
		_set_node_highlight(_thermal_neck, null)
		_set_node_highlight(_thermal_bridge, null)

	if _thermal_mode:
		_refresh_thermal_guidance(update_meshes)
		return

	if not GameState.show_hints:
		_coach_label.text = "Guidance hidden (click 'Guidance: OFF' to re-enable). Click strings to pluck; drag pegs or fine tuners to tune."
		return

	if _all_in_tune:
		_coach_label.text = "STEP 4: All 6 strings are tuned within +-3.0 cents! Click 'All 6 Strings In Tune: Complete Lesson!' below."
		return

	if _lesson_step == 0:
		_coach_label.text = "STEP 1: Click the highlighted E4 string on the guitar (or press Space) to pluck it and hear its pitch."
		if _selected_idx < _string_nodes.size():
			if update_meshes:
				_set_node_highlight(_string_nodes[_selected_idx], _highlight_mat_cyan)
		return

	if not _prediction_answered:
		_coach_label.text = "STEP 2: Compare the gold measured wave with the cyan target wave on the oscilloscope, then answer the Prediction Check below."
		if _selected_idx < _string_nodes.size():
			if update_meshes:
				_set_node_highlight(_string_nodes[_selected_idx], _highlight_mat_cyan)
		return

	# Step 3: Highlight active string & matching peg (or Floyd fine tuner) + exact drag direction
	if _selected_idx < _strings_data.size():
		var s: Dictionary = _strings_data[_selected_idx]
		var note := str(s.get("note", "E4"))
		var cents := float(s.get("cents", 0.0))
		var use_fine := _nut_clamped and _has_bridge_fine
		var hw_name := "%s Floyd fine tuner" % note if use_fine else "%s tuning peg" % note
		if absf(cents) <= 3.0:
			_coach_label.text = "STEP 3: %s is IN TUNE! Select any remaining flat/sharp string to continue." % note
		elif cents < 0.0:
			_coach_label.text = "STEP 3: %s is FLAT (%.1f¢). Drag the highlighted %s RIGHT or UP to tighten F and raise pitch." % [note, cents, hw_name]
		else:
			_coach_label.text = "STEP 3: %s is SHARP (+%.1f¢). Drag the highlighted %s LEFT or DOWN to loosen F and lower pitch." % [note, cents, hw_name]

		if update_meshes:
			_set_node_highlight(_string_nodes[_selected_idx], _highlight_mat_cyan)
		if use_fine and _selected_idx < _fine_nodes.size():
			if update_meshes:
				_set_node_highlight(_fine_nodes[_selected_idx], _highlight_mat_amber)
		elif not _nut_clamped and _selected_idx < _peg_nodes.size():
			if update_meshes:
				_set_node_highlight(_peg_nodes[_selected_idx], _highlight_mat_amber)


func _update_action_guides(reading: Dictionary) -> void:
	var stage := str(reading.get("stage", ""))
	var tunable := not _strings_data.is_empty() and (not _thermal_mode or bool(reading.get("can_tune", false)))
	for button in _retune_buttons:
		button.disabled = not tunable or (_nut_clamped and not _has_bridge_fine)
	var samples: Array = reading.get("samples", [])
	var needs_sample := (not _thermal_mode and _lesson_step == 0) or (stage == "inspect" and samples.is_empty())
	AcademyTheme.guide(_pluck_button, needs_sample and not _strings_data.is_empty())
	AcademyTheme.guide(_complete_btn, not _thermal_mode and _all_in_tune)
	AcademyTheme.guide(_close_btn, stage == "complete")
	for i in range(_string_btns.size()):
		var awaiting_sample: bool = stage == "review" and i in reading.get("requested_samples", []) and i not in samples
		AcademyTheme.guide(_string_btns[i], awaiting_sample or (needs_sample and i == _selected_idx and not _strings_data.is_empty()))
	for node in _pred_box.find_children("*", "Button", true, false):
		AcademyTheme.guide(node as Button, not _thermal_mode and _lesson_step > 0 and not _prediction_answered)
	if _thermal_mode:
		_journey.text = {
			"inspect": "1 / 4   Record a baseline",
			"running": "2 / 4   Run the exposure",
			"prepare": "2 / 4   Set up the comparison",
			"revise": "2 / 4   Revise the saddle",
			"tune": "2 / 4   Retune at temperature",
			"failed": "2 / 4   Retry the sound check",
			"review": "3 / 4   Sample and explain",
			"complete": "4 / 4   Notebook entry saved",
		}.get(stage, "Connecting to the guitar rig…")
		_thermal_lab.refresh_action_guides()
	else:
		_journey.text = ["1 / 4   Pluck a string", "2 / 4   Predict the pitch", "3 / 4   Tune the guitar", "4 / 4   Lesson complete"][3 if _all_in_tune else mini(2, _lesson_step)]


func _update_camera_guides() -> void:
	var ready_to_tune := _was_tuning if _thermal_mode else _prediction_answered and not _all_in_tune
	var suggested := "bridge" if _nut_clamped and _has_bridge_fine else "headstock"
	for mode in _camera_buttons:
		AcademyTheme.guide(_camera_buttons[mode], ready_to_tune and mode == suggested and mode != _view_mode)


func _refresh_thermal_guidance(update_meshes: bool) -> void:
	var data := _thermal_lab.reading
	var stage := str(data.get("stage", ""))
	if not GameState.show_hints or stage == "":
		_coach_label.text = "Guitar thermal workbench"
		return
	match stage:
		"inspect":
			var ready := bool(data["can_start"])
			_coach_label.text = "Baseline saved. Use the glowing exposure button when ready." if ready else "Pluck the glowing E4 string on the guitar to record your baseline."
			if not ready and update_meshes and not _string_nodes.is_empty():
				_set_node_highlight(_string_nodes[0], _highlight_mat_cyan)
		"review":
			if data["can_answer"]:
				_coach_label.text = "Measurements recorded. Choose the explanation that matches your results."
			else:
				var samples: Array = data["samples"]
				var missing: Array = Array(data["requested_samples"]).filter(func(i: int) -> bool: return i not in samples)
				if not missing.is_empty():
					_coach_label.text = "Pluck the glowing strings to record their frequencies for the review."
				else:
					_coach_label.text = "Touch the glowing neck to record its temperature."
			for index: int in data["requested_samples"]:
				if index < _string_nodes.size() and index not in data["samples"]:
					if update_meshes:
						_set_node_highlight(_string_nodes[index], _highlight_mat_cyan)
			if data["probe_required"] and not data["probe_taken"]:
				if update_meshes:
					_set_node_highlight(_thermal_neck, _highlight_mat_amber)
		"tune", "running":
			_coach_label.text = "Pluck a string to listen while the guitar responds. Watch string and neck temperatures."
			if bool(data["can_tune"]):
				if _nut_clamped and not _has_bridge_fine:
					_coach_label.text = "Release the locking nut before turning the headstock pegs."
				else:
					var view := "Bridge Close-Up" if _nut_clamped and _has_bridge_fine else "Headstock Close-Up"
					_coach_label.text = "Use %s to find the glowing tuner. Drag right or up to raise pitch. Aim for ±4¢ on each string." % view
				if _selected_idx < _peg_nodes.size():
					if _nut_clamped and _has_bridge_fine:
						if update_meshes:
							_set_node_highlight(_fine_nodes[_selected_idx], _highlight_mat_amber)
					else:
						if update_meshes:
							_set_node_highlight(_peg_nodes[_selected_idx], _highlight_mat_amber)
		"prepare", "revise":
			match int(data["mission"]):
				7:
					_coach_label.text = "Repeat at h = 0 with the radiant shutter open. The guitar and chamber temperatures start the same."
				8:
					_coach_label.text = "Choose a string set and click a string on the guitar to fit it."
					if _string_nodes.size() > 5:
						if update_meshes:
							_set_node_highlight(_string_nodes[5], _highlight_mat_amber)
				9:
					_coach_label.text = "Choose and adjust a passive mechanism, then click the bridge to fit it."
					if update_meshes:
						_set_node_highlight(_thermal_bridge, _highlight_mat_amber)
		"failed":
			_coach_label.text = "The encore timer expired. Reset the trial for another attempt."
		"complete":
			_coach_label.text = "Experiment logged. Leave the bench to return to campus."



func _update_coach_text() -> void:
	_refresh_guidance_ui()


func _refresh_view() -> void:
	var tuned_count := 0
	for i in range(_string_btns.size()):
		if i < _strings_data.size():
			var row: Dictionary = _strings_data[i]
			var in_tune := bool(row.get("in_tune", false))
			if in_tune:
				tuned_count += 1
			var prefix := "* " if i == _selected_idx else ""
			var suffix := " [OK]" if in_tune else ""
			_string_btns[i].text = "%s%s%s" % [prefix, str(row.get("note", "")), suffix]
			_string_btns[i].modulate = Color(0.45, 0.95, 0.62) if in_tune else (Color(1.0, 0.90, 0.45) if i == _selected_idx else Color(0.86, 0.88, 0.92))

	if _selected_idx < _strings_data.size():
		var s: Dictionary = _strings_data[_selected_idx]
		var cents := float(s.get("cents", 0.0))
		var status := "In tune" if bool(s.get("in_tune", false)) else ("Sharp" if cents > 0 else "Flat")
		_note_lbl.text = "%s  ·  %+.1f¢  ·  %s  ·  %d/6 tuned" % [s["note"], cents, status, tuned_count]
		_freq_lbl.text = "Measured f = %.2f Hz   |   Target f0 = %.2f Hz" % [float(s.get("freq", 0.0)), float(s.get("f0", 0.0))]
		_telemetry_lbl.text = "Tension F = %.2f N   |   Length L = %.4f m   |   Linear Density mu = %.5f kg/m   |   Safeguard: +-500 cents" % [
			float(s.get("tension", 0.0)), float(s.get("L0", 0.628)), float(s.get("mu0", 0.001))
		]
		if _thermal_mode and _nut_clamped and not _has_bridge_fine:
			_bridge_lbl.text = "Locking nut: release it before adjusting the headstock."
		elif _nut_clamped and _has_bridge_fine:
			_bridge_lbl.text = "Floyd Locking Nut Clamped + Floating Tremolo: Tune via Bridge Fine Tuners (strings couple smoothly)."
		elif _floating_bridge:
			_bridge_lbl.text = "Floating Tremolo Bridge Active: tightening one string slightly tilts the bridge and shifts neighboring strings."
		else:
			_bridge_lbl.text = ""
		_refresh_equation_card()
	_complete_btn.disabled = not _all_in_tune
	_refresh_guidance_ui()
	_needle_bar.queue_redraw()


func _refresh_equation_card() -> void:
	if _selected_idx >= _strings_data.size():
		return
	var s: Dictionary = _strings_data[_selected_idx]
	_equation_card.set_highlighted_values(
		float(s.get("freq", 0.0)),
		float(s.get("tension", 0.0)),
		float(s.get("L0", 0.628)),
		float(s.get("mu0", 0.001)),
		_active_highlight_timer > 0.0
	)


func _draw_tuner_bar() -> void:
	var sz := _needle_bar.size
	var mid_x := sz.x * 0.5
	var cents := float(_strings_data[_selected_idx].get("cents", 0.0)) if _selected_idx < _strings_data.size() else 0.0
	_needle_bar.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.11, 0.17))
	var band_w := sz.x * 0.06
	_needle_bar.draw_rect(Rect2(Vector2(mid_x - band_w * 0.5, 3), Vector2(band_w, sz.y - 6)), Color(0.18, 0.65, 0.36, 0.45))
	_needle_bar.draw_line(Vector2(mid_x, 0), Vector2(mid_x, sz.y), Color(0.85, 0.92, 1.0, 0.6), 2.0)
	var span := 500.0 if absf(cents) > 50.0 else 50.0
	var norm := clampf(cents / span, -1.0, 1.0)
	var nx := mid_x + norm * (sz.x * 0.44)
	var col := Color(0.35, 0.95, 0.58) if absf(cents) <= 3.0 else Color(0.98, 0.62, 0.32)
	_needle_bar.draw_rect(Rect2(Vector2(nx - 4.0, 3.0), Vector2(8.0, sz.y - 6.0)), col)


func _draw_oscilloscope() -> void:
	var sz := _scope_ctrl.size
	_scope_ctrl.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.04, 0.08, 0.13))
	for gx in [0.25, 0.5, 0.75]:
		_scope_ctrl.draw_line(Vector2(sz.x * gx, 0), Vector2(sz.x * gx, sz.y), Color(0.16, 0.24, 0.34), 1.0)
	_scope_ctrl.draw_line(Vector2(0, sz.y * 0.5), Vector2(sz.x, sz.y * 0.5), Color(0.20, 0.30, 0.42), 1.0)

	var f0 := float(_strings_data[_selected_idx].get("f0", 220.0)) if _selected_idx < _strings_data.size() else 220.0
	var freq := float(_strings_data[_selected_idx].get("freq", f0)) if _selected_idx < _strings_data.size() else f0
	var ratio := freq / maxf(f0, 1.0)

	var steps := 90
	var mid_y := sz.y * 0.5
	var amp := sz.y * 0.34
	var pts_target := PackedVector2Array()
	var pts_actual := PackedVector2Array()
	for i in range(steps + 1):
		var u := float(i) / float(steps)
		var x := u * sz.x
		var y_t := mid_y - sin(u * TAU * 3.0 + _osc_phase) * amp
		var y_a := mid_y - sin(u * TAU * 3.0 * ratio + _osc_phase) * amp
		pts_target.append(Vector2(x, y_t))
		pts_actual.append(Vector2(x, y_a))

	for i in range(0, pts_target.size() - 1, 2):
		_scope_ctrl.draw_line(pts_target[i], pts_target[i + 1], Color(0.22, 0.78, 0.96, 0.70), 1.8)
	_scope_ctrl.draw_polyline(pts_actual, Color(0.98, 0.80, 0.35), 2.2)

	# Post-pluck callout highlight on Oscilloscope
	if _scope_highlight_timer > 0.0 and GameState.show_hints:
		var glow := 0.55 + 0.45 * sin(_pulse_time * 1.5)
		_scope_ctrl.draw_rect(Rect2(Vector2(1, 1), sz - Vector2(2, 2)), Color(0.35, 0.90, 1.0, glow), false, 2.5)
		_scope_ctrl.draw_string(ThemeDB.fallback_font, Vector2(10, 16), "Gold = Measured (%.1f Hz)  |  Cyan = Target (%.1f Hz)" % [freq, f0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.98, 1.0, glow))


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if _dragging_peg >= 0:
				_pluck_current()
			end_tuning_input()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			end_tuning_input()
			closed.emit()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_SPACE:
			_pluck_current()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_G:
			GameState.show_hints = not GameState.show_hints
			GameState.save_game()
			GameState.state_changed.emit()
			_refresh_guidance_ui()
			get_viewport().set_input_as_handled()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_6:
			_select_string(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_LEFT:
			_turn_peg(_selected_idx, -1.5 if not Input.is_key_pressed(KEY_SHIFT) else -0.3)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT:
			_turn_peg(_selected_idx, 1.5 if not Input.is_key_pressed(KEY_SHIFT) else 0.3)
			get_viewport().set_input_as_handled()
