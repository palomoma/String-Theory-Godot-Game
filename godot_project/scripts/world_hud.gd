class_name WorldHUD
extends CanvasLayer

signal dialogue_closed
signal modal_opened
signal pause_requested
signal guitar_purchased(spec: Dictionary)
signal custom_setup_applied(spec: Dictionary)
signal inspection_closed
signal tuner_closed
signal tuner_completed
signal thermal_completed(mission_id: int, record: Dictionary)
signal tuner_retune_requested(string_index: int, delta_cents: float)

var _prompt_pill: PanelContainer
var _prompt_key_chip: PanelContainer
var _prompt_key_label: Label
var _prompt_label: Label
var _tl_panel: PanelContainer
var _objective_label: Label
var _credits_label: Label
var _waypoint_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _thermo_panel: PanelContainer
var _thermo_label: Label
var _show_thermo: bool = false

var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_body: Label
var _dialogue_lines: Array[String] = []
var _dialogue_index: int = 0
var _dialogue_open: bool = false
var _dialogue_full_text: String = ""
var _dialogue_char_f: float = 0.0
var _dialogue_blip_cd: float = 0.0
var _dialogue_voice_hz: float = 360.0

# 3D Full-Framed Guitar Inspection Modal
var _inspect_panel: PanelContainer
var _inspect_vp: SubViewport
var _inspect_root: Node3D
var _inspect_cam: Camera3D
var _inspect_title: Label
var _inspect_specs: Label
var _inspect_buy_btn: Button
var _inspect_custom_btn: Button
var _inspect_demo_btn: Button
var _inspect_spec: Dictionary = {}
var _inspect_model: Node3D = null
var _inspect_open: bool = false
var _inspect_dragging: bool = false
var _inspect_travel: float = 0.0
var _inspect_vp_ctrl: SubViewportContainer
var _demo_gen: int = 0

const OPEN_STRING_HZ: Array[float] = [329.6276, 246.9417, 195.9977, 146.8324, 110.0, 82.4069]

var _tuner_ui: TunerStationUI
var _customizer_ui: GuitarCustomizerUI
var _rhythm_ui: RhythmGigUI
var _notebook_panel: PanelContainer
var _notebook_body: Label
var _notebook_eq: EquationCard
var _full_map_panel: PanelContainer
var _full_map_canvas: Control
var _help_panel: PanelContainer

var _minimap_panel: PanelContainer
var _minimap_canvas: Control
var _minimap_timer: float = 0.0
var _player_ref: Node3D = null
var _markers: Array[Dictionary] = []


func _ready() -> void:
	# Sleek precision reticle (tiny center dot with subtle dark halo ring)
	var cross := Control.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.anchor_left = 0.5
	cross.anchor_top = 0.5
	cross.anchor_right = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -10
	cross.offset_top = -10
	cross.offset_right = 10
	cross.offset_bottom = 10
	cross.draw.connect(func() -> void:
		var c := cross.size * 0.5
		cross.draw_arc(c, 5.5, 0.0, TAU, 24, Color(0.0, 0.0, 0.0, 0.35), 2.5, true)
		cross.draw_arc(c, 5.5, 0.0, TAU, 24, Color(0.92, 0.97, 1.0, 0.55), 1.0, true)
		cross.draw_circle(c, 2.0, Color(0.31, 0.85, 1.0, 0.95))
	)
	add_child(cross)

	# Floating AAA Interaction Prompt Pill ([E] + action label)
	var pill_style := AcademyTheme.glass_panel(
		Color(0.035, 0.056, 0.098, 0.92),
		Color(0.31, 0.85, 1.0, 0.62),
		1, 20, 14, 7, 0.55, 18
	)
	_prompt_pill = PanelContainer.new()
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_pill.anchor_left = 0.5
	_prompt_pill.anchor_right = 0.5
	_prompt_pill.anchor_top = 0.62
	_prompt_pill.anchor_bottom = 0.62
	_prompt_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_pill.grow_vertical = Control.GROW_DIRECTION_BOTH
	_prompt_pill.add_theme_stylebox_override("panel", pill_style)
	_prompt_pill.visible = false
	_prompt_pill.modulate.a = 0.0
	add_child(_prompt_pill)

	var pill_row := HBoxContainer.new()
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill_row.add_theme_constant_override("separation", 10)
	_prompt_pill.add_child(pill_row)

	_prompt_key_chip = PanelContainer.new()
	_prompt_key_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key_sb := AcademyTheme.chip_style(Color(0.12, 0.28, 0.42, 0.98), AcademyTheme.CYAN, 7, 8, 2)
	_prompt_key_chip.add_theme_stylebox_override("panel", key_sb)
	pill_row.add_child(_prompt_key_chip)

	_prompt_key_label = Label.new()
	_prompt_key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_key_label.text = "E"
	_prompt_key_label.add_theme_font_size_override("font_size", 14)
	_prompt_key_label.add_theme_color_override("font_color", AcademyTheme.CYAN)
	_prompt_key_chip.add_child(_prompt_key_label)

	_prompt_label = Label.new()
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.add_theme_font_size_override("font_size", 15)
	_prompt_label.add_theme_color_override("font_color", AcademyTheme.TEXT)
	pill_row.add_child(_prompt_label)

	# Sleek Top-Left Objective Card
	var panel_style := AcademyTheme.glass_panel(
		Color(0.038, 0.058, 0.098, 0.88),
		Color(0.26, 0.42, 0.60, 0.46),
		3, 14, 16, 12, 0.45, 16
	)
	panel_style.border_color = Color(0.26, 0.44, 0.64, 0.48)

	var obj_style := panel_style.duplicate() as StyleBoxFlat
	obj_style.border_color = AcademyTheme.CYAN
	obj_style.border_width_top = 1
	obj_style.border_width_right = 1
	obj_style.border_width_bottom = 1
	obj_style.border_width_left = 3

	_tl_panel = PanelContainer.new()
	_tl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tl_panel.position = Vector2(20, 20)
	_tl_panel.add_theme_stylebox_override("panel", obj_style)
	add_child(_tl_panel)

	var tl_box := VBoxContainer.new()
	tl_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_box.add_theme_constant_override("separation", 6)
	_tl_panel.add_child(tl_box)

	var eyebrow_row := HBoxContainer.new()
	eyebrow_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow_row.add_theme_constant_override("separation", 8)
	tl_box.add_child(eyebrow_row)

	var dot := ColorRect.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.custom_minimum_size = Vector2(7, 7)
	dot.color = AcademyTheme.CYAN
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	eyebrow_row.add_child(dot)

	var eyebrow := Label.new()
	eyebrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow.text = "ACTIVE OBJECTIVE"
	eyebrow.add_theme_font_size_override("font_size", 10)
	eyebrow.add_theme_color_override("font_color", AcademyTheme.CYAN)
	eyebrow_row.add_child(eyebrow)

	_objective_label = Label.new()
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_label.add_theme_font_size_override("font_size", 15)
	_objective_label.add_theme_color_override("font_color", AcademyTheme.TEXT)
	tl_box.add_child(_objective_label)

	var div_line := ColorRect.new()
	div_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div_line.custom_minimum_size = Vector2(0, 1)
	div_line.color = Color(0.32, 0.50, 0.70, 0.32)
	tl_box.add_child(div_line)

	var info_row := HBoxContainer.new()
	info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_row.add_theme_constant_override("separation", 14)
	tl_box.add_child(info_row)

	_credits_label = Label.new()
	_credits_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_label.add_theme_font_size_override("font_size", 12)
	_credits_label.add_theme_color_override("font_color", AcademyTheme.EMERALD)
	info_row.add_child(_credits_label)

	_waypoint_label = Label.new()
	_waypoint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_waypoint_label.add_theme_font_size_override("font_size", 12)
	_waypoint_label.add_theme_color_override("font_color", AcademyTheme.GOLD)
	info_row.add_child(_waypoint_label)

	var hint_row := HBoxContainer.new()
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_row.add_theme_constant_override("separation", 6)
	tl_box.add_child(hint_row)
	for pair in [["WASD", "Move"], ["E", "Use"], ["P", "Gig"], ["N", "Notes"], ["Tab", "Map"], ["H", "Help"], ["Esc", "Pause"]]:
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", AcademyTheme.chip_style(Color(0.09, 0.14, 0.22, 0.90), Color(0.30, 0.48, 0.68, 0.42), 5, 5, 1))
		hint_row.add_child(chip)
		var kl := Label.new()
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kl.text = pair[0]
		kl.add_theme_font_size_override("font_size", 10)
		kl.add_theme_color_override("font_color", AcademyTheme.TEXT)
		chip.add_child(kl)
		var act := Label.new()
		act.mouse_filter = Control.MOUSE_FILTER_IGNORE
		act.text = pair[1]
		act.add_theme_font_size_override("font_size", 10)
		act.add_theme_color_override("font_color", AcademyTheme.MUTED)
		hint_row.add_child(act)

	# Sleek Notification Toast Card (positioned cleanly clear of objective card & minimap)
	var toast_style := AcademyTheme.glass_panel(
		Color(0.036, 0.068, 0.088, 0.94),
		AcademyTheme.EMERALD,
		4, 14, 18, 8, 0.52, 18
	)
	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.21
	_toast_panel.anchor_bottom = 0.21
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_toast_panel.add_theme_stylebox_override("panel", toast_style)
	_toast_panel.visible = false
	_toast_panel.modulate.a = 0.0
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 14)
	_toast_label.add_theme_color_override("font_color", AcademyTheme.EMERALD)
	_toast_panel.add_child(_toast_label)

	var map_style := AcademyTheme.glass_panel(
		Color(0.032, 0.052, 0.092, 0.90),
		Color(0.31, 0.72, 0.92, 0.50),
		1, 16, 9, 9, 0.45, 16
	)
	_minimap_panel = PanelContainer.new()
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.anchor_left = 1.0
	_minimap_panel.anchor_right = 1.0
	_minimap_panel.offset_left = -194
	_minimap_panel.offset_right = -20
	_minimap_panel.offset_top = 20
	_minimap_panel.offset_bottom = 194
	_minimap_panel.add_theme_stylebox_override("panel", map_style)
	add_child(_minimap_panel)

	_minimap_canvas = Control.new()
	_minimap_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_canvas.custom_minimum_size = Vector2(154, 154)
	_minimap_canvas.draw.connect(_draw_minimap)
	_minimap_panel.add_child(_minimap_canvas)

	_thermo_panel = PanelContainer.new()
	_thermo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thermo_panel.anchor_left = 1.0
	_thermo_panel.anchor_right = 1.0
	_thermo_panel.offset_left = -325
	_thermo_panel.offset_right = -20
	_thermo_panel.offset_top = 204
	_thermo_panel.offset_bottom = 312
	_thermo_panel.add_theme_stylebox_override("panel", obj_style)
	_thermo_panel.visible = false
	add_child(_thermo_panel)

	_thermo_label = Label.new()
	_thermo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thermo_label.add_theme_font_size_override("font_size", 12)
	_thermo_label.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	_thermo_panel.add_child(_thermo_label)

	var dstyle := AcademyTheme.glass_panel(
		Color(0.036, 0.056, 0.096, 0.95),
		AcademyTheme.GOLD,
		1, 16, 22, 16, 0.62, 24
	)
	dstyle.border_width_top = 2
	dstyle.border_width_bottom = 1
	dstyle.border_width_left = 1
	dstyle.border_width_right = 1
	dstyle.border_color = AcademyTheme.GOLD

	_build_dialogue_panel(dstyle)
	_build_inspect_panel(dstyle)
	_build_notebook_panel(dstyle)
	_build_full_map_panel(dstyle)
	_build_help_panel(dstyle)

	_tuner_ui = TunerStationUI.new()
	_tuner_ui.theme = AcademyTheme.shared_theme()
	_tuner_ui.visible = false
	_tuner_ui.closed.connect(close_tuner)
	_tuner_ui.lesson_completed.connect(func() -> void:
		close_tuner()
		tuner_completed.emit()
	)
	_tuner_ui.thermal_completed.connect(func(id: int, record: Dictionary) -> void:
		thermal_completed.emit(id, record)
	)
	_tuner_ui.retune_requested.connect(func(i: int, dc: float) -> void:
		tuner_retune_requested.emit(i, dc)
	)
	add_child(_tuner_ui)

	_customizer_ui = GuitarCustomizerUI.new()
	_customizer_ui.theme = AcademyTheme.shared_theme()
	_customizer_ui.visible = false
	_customizer_ui.closed.connect(close_customizer)
	_customizer_ui.build_purchased.connect(func(spec: Dictionary) -> void:
		if GameState.purchase_guitar(spec):
			AudioManager.play_purchase()
			close_customizer()
			guitar_purchased.emit(spec)
	)
	_customizer_ui.build_applied.connect(func(spec: Dictionary) -> void:
		GameState.update_purchased_guitar_specs(spec)
		close_customizer()
		custom_setup_applied.emit(spec)
	)
	add_child(_customizer_ui)

	_rhythm_ui = RhythmGigUI.new()
	_rhythm_ui.visible = false
	_rhythm_ui.closed.connect(func() -> void:
		inspection_closed.emit()
	)
	add_child(_rhythm_ui)

	GameState.state_changed.connect(refresh_objective)
	GameState.notification_pushed.connect(show_notification)
	refresh_objective()


func _build_dialogue_panel(dstyle: StyleBoxFlat) -> void:
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_left = -430
	_dialogue_panel.offset_right = 430
	_dialogue_panel.offset_top = -196
	_dialogue_panel.offset_bottom = -22
	_dialogue_panel.add_theme_stylebox_override("panel", dstyle)
	_dialogue_panel.visible = false
	add_child(_dialogue_panel)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	_dialogue_panel.add_child(dv)

	var speaker_row := HBoxContainer.new()
	speaker_row.add_theme_constant_override("separation", 10)
	dv.add_child(speaker_row)

	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", AcademyTheme.chip_style(Color(0.11, 0.22, 0.34, 0.95), AcademyTheme.CYAN, 8, 12, 4))
	speaker_row.add_child(badge)

	_dialogue_speaker = Label.new()
	_dialogue_speaker.add_theme_font_size_override("font_size", 14)
	_dialogue_speaker.add_theme_color_override("font_color", AcademyTheme.CYAN)
	badge.add_child(_dialogue_speaker)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.96, 0.80, 0.43, 0.32)
	dv.add_child(sep)

	_dialogue_body = Label.new()
	_dialogue_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue_body.add_theme_font_size_override("font_size", 15)
	_dialogue_body.add_theme_color_override("font_color", AcademyTheme.TEXT)
	dv.add_child(_dialogue_body)

	var dh_row := HBoxContainer.new()
	dh_row.alignment = BoxContainer.ALIGNMENT_END
	dh_row.add_theme_constant_override("separation", 8)
	dv.add_child(dh_row)
	for pair in [["E / Click", "Continue"], ["Esc", "Close"]]:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", AcademyTheme.chip_style(Color(0.09, 0.14, 0.22, 0.90), Color(0.32, 0.50, 0.70, 0.48), 5, 7, 2))
		dh_row.add_child(chip)
		var kl := Label.new()
		kl.text = pair[0]
		kl.add_theme_font_size_override("font_size", 11)
		kl.add_theme_color_override("font_color", AcademyTheme.GOLD)
		chip.add_child(kl)
		var act := Label.new()
		act.text = pair[1]
		act.add_theme_font_size_override("font_size", 11)
		act.add_theme_color_override("font_color", AcademyTheme.MUTED)
		dh_row.add_child(act)


func _build_inspect_panel(dstyle: StyleBoxFlat) -> void:
	_inspect_panel = PanelContainer.new()
	_inspect_panel.theme = AcademyTheme.shared_theme()
	_inspect_panel.anchor_left = 0.5
	_inspect_panel.anchor_right = 0.5
	_inspect_panel.anchor_top = 0.5
	_inspect_panel.anchor_bottom = 0.5
	_inspect_panel.offset_left = -410
	_inspect_panel.offset_right = 410
	_inspect_panel.offset_top = -255
	_inspect_panel.offset_bottom = 255
	_inspect_panel.add_theme_stylebox_override("panel", dstyle)
	_inspect_panel.visible = false
	add_child(_inspect_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	_inspect_panel.add_child(hbox)

	# Full-framed 3D Guitar Preview (uncropped, drag to orbit, click string to pluck!)
	_inspect_vp_ctrl = SubViewportContainer.new()
	_inspect_vp_ctrl.custom_minimum_size = Vector2(300, 460)
	_inspect_vp_ctrl.stretch = true
	_inspect_vp_ctrl.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_inspect_travel = 0.0
				_inspect_dragging = true
			elif _inspect_dragging:
				_inspect_dragging = false
				if _inspect_travel < 6.0:
					_inspect_pluck_at(ev.position)
		elif ev is InputEventMouseMotion and _inspect_dragging and _inspect_root != null:
			_inspect_travel += ev.relative.length()
			_inspect_root.rotate_y(ev.relative.x * 0.015)
	)
	hbox.add_child(_inspect_vp_ctrl)

	_inspect_vp = SubViewport.new()
	_inspect_vp.own_world_3d = true
	_inspect_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_inspect_vp_ctrl.add_child(_inspect_vp)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.10, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.88, 0.94)
	e.ambient_light_energy = 1.0
	env.environment = e
	_inspect_vp.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-30, 30, 0)
	_inspect_vp.add_child(dl)
	_inspect_cam = Camera3D.new()
	_inspect_cam.fov = 42.0
	_inspect_cam.position = Vector3(0.0, 0.56, 1.55)
	_inspect_vp.add_child(_inspect_cam)
	_inspect_cam.look_at(Vector3(0.0, 0.54, 0.0))
	_inspect_root = Node3D.new()
	_inspect_vp.add_child(_inspect_root)

	var iv := VBoxContainer.new()
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iv.add_theme_constant_override("separation", 10)
	hbox.add_child(iv)

	_inspect_title = Label.new()
	_inspect_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_title.add_theme_font_size_override("font_size", 21)
	_inspect_title.add_theme_color_override("font_color", Color(0.98, 0.85, 0.48))
	iv.add_child(_inspect_title)

	_inspect_specs = Label.new()
	_inspect_specs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_specs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspect_specs.add_theme_font_size_override("font_size", 14)
	_inspect_specs.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	iv.add_child(_inspect_specs)

	var rot_hint := Label.new()
	rot_hint.text = "Drag guitar to orbit | Click any 3D string to pluck open note | Play Open Strings to hear all 6."
	rot_hint.add_theme_font_size_override("font_size", 12)
	rot_hint.add_theme_color_override("font_color", Color(0.65, 0.78, 0.90))
	iv.add_child(rot_hint)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	iv.add_child(btn_row)

	_inspect_demo_btn = Button.new()
	_inspect_demo_btn.text = "Play Open Strings"
	_inspect_demo_btn.custom_minimum_size = Vector2(145, 38)
	_inspect_demo_btn.pressed.connect(_demo_open_strings)
	btn_row.add_child(_inspect_demo_btn)

	_inspect_buy_btn = Button.new()
	_inspect_buy_btn.text = "Purchase Guitar"
	_inspect_buy_btn.custom_minimum_size = Vector2(165, 38)
	_inspect_buy_btn.pressed.connect(_on_buy_pressed)
	btn_row.add_child(_inspect_buy_btn)

	_inspect_custom_btn = Button.new()
	_inspect_custom_btn.text = "Customize..."
	_inspect_custom_btn.custom_minimum_size = Vector2(115, 38)
	_inspect_custom_btn.pressed.connect(func() -> void:
		var spec_copy := _inspect_spec.duplicate(true)
		_inspect_open = false
		_inspect_panel.visible = false
		var mode := "buy_custom" if GameState.purchased_guitar_id.is_empty() else "modify_owned"
		if mode == "modify_owned" and not GameState.purchased_guitar.is_empty():
			spec_copy = GameState.purchased_guitar.duplicate(true)
		open_customizer(mode, spec_copy)
	)
	btn_row.add_child(_inspect_custom_btn)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.custom_minimum_size = Vector2(105, 38)
	close_btn.pressed.connect(close_inspection)
	btn_row.add_child(close_btn)


func _build_notebook_panel(dstyle: StyleBoxFlat) -> void:
	_notebook_panel = PanelContainer.new()
	_notebook_panel.anchor_left = 0.5
	_notebook_panel.anchor_right = 0.5
	_notebook_panel.anchor_top = 0.5
	_notebook_panel.anchor_bottom = 0.5
	_notebook_panel.offset_left = -360
	_notebook_panel.offset_right = 360
	_notebook_panel.offset_top = -255
	_notebook_panel.offset_bottom = 255
	_notebook_panel.add_theme_stylebox_override("panel", dstyle)
	_notebook_panel.visible = false
	add_child(_notebook_panel)

	var outer := VBoxContainer.new()
	_notebook_panel.add_child(outer)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 10)

	var hdr := HBoxContainer.new()
	outer.add_child(hdr)
	var nt := Label.new()
	nt.text = "Research Notebook & Mission Log  [N / Esc to Close]"
	nt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nt.add_theme_font_size_override("font_size", 18)
	nt.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	hdr.add_child(nt)
	var nb_close := Button.new()
	nb_close.text = "Close"
	nb_close.pressed.connect(func() -> void:
		_notebook_panel.visible = false
		inspection_closed.emit()
	)
	hdr.add_child(nb_close)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(nv)

	_notebook_body = Label.new()
	_notebook_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notebook_body.add_theme_font_size_override("font_size", 13)
	_notebook_body.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98))
	nv.add_child(_notebook_body)

	_notebook_eq = EquationCard.new()
	_notebook_eq.configure_ideal_string()
	nv.add_child(_notebook_eq)


func _refresh_notebook() -> void:
	var g_name := str(GameState.purchased_guitar.get("name", "None yet"))
	var g_neck := str(GameState.purchased_guitar.get("neck", "None"))
	var g_str := str(GameState.purchased_guitar.get("strings", "None"))
	var m1_str := "Completed" if GameState.mission1_stage >= 4 else "In Progress"
	var m2_str := "Completed (+100$ Research Stipend)" if GameState.mission2_stage >= 3 else ("In Progress" if GameState.mission2_stage >= 1 else "Locked (Finish M1 first)")
	_notebook_body.text = (
		"Engineer: %s   |   Purchased Guitar: %s\n" % [GameState.player_name, g_name]
		+ "Specs: %s   |   %s\n\n" % [g_neck, g_str]
		+ "Mission 1 (Your First Guitar): %s\n" % m1_str
		+ "Mission 2 (Getting in Tune: Ideal Vibrating String): %s\n\n" % m2_str
		+ "Key Takeaway: Increasing tension F increases frequency f as sqrt(F) when L and mu are fixed. "
		+ "The campus labs track how unequal warming changes length and tension.
"
	)
	if GameState.mission2_stage >= 3:
		for id in range(3, 10):
			var station: Dictionary = GameState.THERMAL_STATIONS[id]
			var result: Dictionary = GameState.thermal_results.get(str(id), {})
			var title := "
M%d · %s" % [id, station["title"]]
			if result.is_empty():
				_notebook_body.text += title + (" · Available
" if GameState.thermal_lab_unlocked(id) else " · Locked
")
				continue
			_notebook_body.text += title + "\nPeak %.1f¢ · Final %.1f¢ · Heat %.1f J\n%s\n" % [
				float(result.get("peak", 0.0)), float(result.get("end", 0.0)),
				float(result.get("heat", 0.0)), str(result.get("lesson", "Completed"))
			]
			if result.has("flight_peak"):
				_notebook_body.text += "Flight %.1f¢ peak · %.1f%% less drift · Bench distinction %s · Flight distinction %s\n" % [
					float(result.get("flight_peak", 0.0)), float(result.get("change_pct", 0.0)),
					"earned" if bool(result.get("bench_distinction", false)) else "open",
					"earned" if bool(result.get("flight_distinction", false)) else "open"
				]
			elif id == 8 and result.has("change_pct"):
				_notebook_body.text += "Reference peak %.1f¢ · Change %+.1f%% lower\n" % [
					float(result.get("reference_peak", 0.0)), float(result.get("change_pct", 0.0))
				]


func _build_full_map_panel(dstyle: StyleBoxFlat) -> void:
	_full_map_panel = PanelContainer.new()
	_full_map_panel.anchor_left = 0.5
	_full_map_panel.anchor_right = 0.5
	_full_map_panel.anchor_top = 0.5
	_full_map_panel.anchor_bottom = 0.5
	_full_map_panel.offset_left = -340
	_full_map_panel.offset_right = 340
	_full_map_panel.offset_top = -240
	_full_map_panel.offset_bottom = 240
	_full_map_panel.add_theme_stylebox_override("panel", dstyle)
	_full_map_panel.visible = false
	add_child(_full_map_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	_full_map_panel.add_child(mv)

	var title := Label.new()
	title.text = "University District Map  [Tab / Esc to Close]"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	mv.add_child(title)

	_full_map_canvas = Control.new()
	_full_map_canvas.custom_minimum_size = Vector2(640, 380)
	_full_map_canvas.draw.connect(_draw_full_map)
	mv.add_child(_full_map_canvas)

	var leg := Label.new()
	leg.text = "Green: Apartment | Gold: Guitar Store | Cyan: Teaching Studio (M2) | Gray: Upcoming Labs"
	leg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	leg.add_theme_font_size_override("font_size", 12)
	mv.add_child(leg)


func _build_help_panel(dstyle: StyleBoxFlat) -> void:
	_help_panel = PanelContainer.new()
	_help_panel.anchor_left = 0.5
	_help_panel.anchor_right = 0.5
	_help_panel.anchor_top = 0.5
	_help_panel.anchor_bottom = 0.5
	_help_panel.offset_left = -280
	_help_panel.offset_right = 280
	_help_panel.offset_top = -185
	_help_panel.offset_bottom = 185
	_help_panel.add_theme_stylebox_override("panel", dstyle)
	_help_panel.visible = false
	add_child(_help_panel)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 8)
	_help_panel.add_child(hv)

	var ht := Label.new()
	ht.text = "Controls & Quick Guide  [H / Esc to Close]"
	ht.add_theme_font_size_override("font_size", 18)
	ht.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	hv.add_child(ht)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = (
		"Movement: W / A / S / D  (Hold Shift to Sprint, Space to Jump)\n"
		+ "Camera: Move Mouse  (Left Click to capture, Esc for Pause Menu)\n"
		+ "Interact: E  (Open doors, talk to NPCs, inspect guitars, use workbench)\n"
		+ "Tools: N Research Notebook | G Guidance On/Off | M Minimap | Tab Full Map | F1 Hide HUD\n\n"
		+ "Stuck? Open Pause [Esc] and click 'Return to Apartment'."
	)
	body.add_theme_font_size_override("font_size", 14)
	hv.add_child(body)


func setup_minimap(player: Node3D, markers: Array[Dictionary]) -> void:
	_player_ref = player
	_markers = markers


func set_experiment_visible(vis: bool) -> void:
	_show_thermo = vis
	_thermo_panel.visible = vis and not GameState.hud_minimized


func refresh_objective() -> void:
	_objective_label.text = GameState.get_objective_text()
	_credits_label.text = "%s  |  Budget: $%d" % [GameState.player_name, GameState.credits]
	_minimap_panel.visible = GameState.show_minimap and not GameState.hud_minimized
	_tl_panel.visible = not GameState.hud_minimized
	_thermo_panel.visible = _show_thermo and not GameState.hud_minimized


func show_notification(text: String) -> void:
	_toast_label.text = text
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = 3.5
	if text.contains("Penkova") or text.contains("Katrina") or text.contains("Stephanie") or text.contains("Andrew"):
		AudioManager.play_voice_blip(420.0 if not text.contains("Andrew") else 240.0)


func _process(delta: float) -> void:
	if _dialogue_open and _dialogue_full_text.length() > 0 and int(_dialogue_char_f) < _dialogue_full_text.length():
		_dialogue_char_f = minf(float(_dialogue_full_text.length()), _dialogue_char_f + delta * 46.0)
		_dialogue_body.text = _dialogue_full_text.substr(0, int(_dialogue_char_f))
		_dialogue_blip_cd -= delta
		if _dialogue_blip_cd <= 0.0:
			_dialogue_blip_cd = 0.068
			AudioManager.play_voice_blip(_dialogue_voice_hz)
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer < 0.65:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.65, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast_panel.modulate.a = 0.0
	_toast_panel.visible = _toast_timer > 0.0 and not is_modal_open()
	var want_prompt := not _prompt_label.text.is_empty() and not is_modal_open()
	if want_prompt:
		_prompt_pill.visible = true
		_prompt_pill.modulate.a = minf(1.0, _prompt_pill.modulate.a + delta * 9.0)
	else:
		_prompt_pill.modulate.a = maxf(0.0, _prompt_pill.modulate.a - delta * 12.0)
		if _prompt_pill.modulate.a <= 0.01:
			_prompt_pill.visible = false
	if _player_ref != null:
		var wp := GameState.get_active_waypoint()
		if not wp.is_empty():
			var d := Vector2(wp["pos"].x - _player_ref.global_position.x, wp["pos"].z - _player_ref.global_position.z).length()
			_waypoint_label.text = ("Target: %s (%.0f m)" % [str(wp["label"]), d]) if GameState.show_hints else "Guidance: OFF [G]"
		else:
			_waypoint_label.text = ""
	if GameState.show_minimap and _player_ref != null:
		_minimap_timer += delta
		if _minimap_timer >= 0.08:
			_minimap_timer = 0.0
			_minimap_canvas.queue_redraw()
	if _full_map_panel.visible and _player_ref != null:
		_full_map_canvas.queue_redraw()


func _draw_minimap() -> void:
	var c := _minimap_canvas
	var sz := c.size
	var center := sz * 0.5
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.08, 0.13, 0.92))
	# Concentric radar rings & crosshairs
	c.draw_arc(center, sz.x * 0.24, 0.0, TAU, 36, Color(0.31, 0.72, 0.92, 0.14), 1.0, true)
	c.draw_arc(center, sz.x * 0.44, 0.0, TAU, 48, Color(0.31, 0.72, 0.92, 0.22), 1.0, true)
	c.draw_line(Vector2(center.x, 8), Vector2(center.x, sz.y - 8), Color(0.31, 0.72, 0.92, 0.10), 1.0)
	c.draw_line(Vector2(8, center.y), Vector2(sz.x - 8, center.y), Color(0.31, 0.72, 0.92, 0.10), 1.0)
	var scale := 2.2
	var ppos := _player_ref.global_position

	for m in _markers:
		var mpos: Vector3 = m["pos"]
		var rel := Vector2(mpos.x - ppos.x, mpos.z - ppos.z) * scale
		var pt := center + rel
		pt.x = clampf(pt.x, 9.0, sz.x - 9.0)
		pt.y = clampf(pt.y, 9.0, sz.y - 9.0)
		var mc: Color = m["color"]
		c.draw_circle(pt, 7.5, Color(mc.r, mc.g, mc.b, 0.24))
		c.draw_circle(pt, 4.5, mc)

	var yaw := _player_ref.rotation.y
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(fwd.y, -fwd.x)
	# Subtle player FOV cone
	var cone := PackedVector2Array([center, center + (fwd + right * 0.55) * 28.0, center + (fwd - right * 0.55) * 28.0])
	c.draw_colored_polygon(cone, Color(0.31, 0.85, 1.0, 0.14))
	var tri := PackedVector2Array([center + fwd * 8.0, center - fwd * 5.0 + right * 5.0, center - fwd * 5.0 - right * 5.0])
	c.draw_colored_polygon(tri, Color(0.96, 0.98, 1.0))
	c.draw_string(ThemeDB.fallback_font, Vector2(center.x - 4, 15), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color(0.31, 0.85, 1.0, 0.78))


func _draw_full_map() -> void:
	var c := _full_map_canvas
	var sz := c.size
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.09, 0.12, 0.17))
	var to_px := func(wx: float, wz: float) -> Vector2:
		return Vector2((wx + 30.0) / 70.0 * sz.x, (wz + 16.0) / 48.0 * sz.y)

	var av_tl: Vector2 = to_px.call(-30.0, 3.0)
	var av_br: Vector2 = to_px.call(40.0, 11.0)
	c.draw_rect(Rect2(av_tl, av_br - av_tl), Color(0.22, 0.24, 0.28))

	for m in _markers:
		var p: Vector2 = to_px.call(m["pos"].x, m["pos"].z)
		c.draw_circle(p, 9.0, m["color"])
		c.draw_string(ThemeDB.fallback_font, p + Vector2(-38, 22), str(m.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.94, 0.98))

	var pp: Vector2 = to_px.call(_player_ref.global_position.x, _player_ref.global_position.z)
	c.draw_circle(pp, 7.0, Color(1.0, 1.0, 1.0))


func set_prompt(text: String) -> void:
	var clean := "" if is_modal_open() else text.strip_edges()
	if clean.is_empty():
		_prompt_label.text = ""
		_prompt_key_chip.visible = false
		return
	if clean.begins_with("["):
		var close_idx := clean.find("]")
		if close_idx > 1 and close_idx <= 8:
			_prompt_key_label.text = clean.substr(1, close_idx - 1)
			_prompt_key_chip.visible = true
			_prompt_label.text = clean.substr(close_idx + 1).strip_edges()
			return
	_prompt_key_chip.visible = false
	_prompt_label.text = clean


func update_thermo(mode_name: String, data: Dictionary) -> void:
	if not _show_thermo:
		return
	var t_neck := float(data.get("neck", 20.0))
	var s_temps: Array = data.get("strings_temp", [])
	var e4 := float(s_temps[0]) if s_temps.size() > 0 else 20.0
	var e2 := float(s_temps[5]) if s_temps.size() > 5 else 20.0
	var drift := float(data.get("drift", 0.0))
	var heat := float(data.get("heat", 0.0))
	var sim_t := float(data.get("time", 0.0))
	var res := float(data.get("energy_residual", 0.0))
	var res_str := String.num_scientific(res)
	_thermo_label.text = (
		"Experiment Bench [%s]\n" % mode_name
		+ "t = %.1f s  |  Drift = %.2f cents\n" % [sim_t, drift]
		+ "Neck: %.2f C  |  E4: %.2f C  |  E2: %.2f C\n" % [t_neck, e4, e2]
		+ "Heat: %.1f J  |  1st Law err: %s J" % [heat, res_str]
	)


func open_dialogue(speaker: String, lines: Array[String]) -> void:
	_dialogue_speaker.text = speaker.to_upper()
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_open = true
	_dialogue_panel.visible = true
	_prompt_label.text = ""
	_prompt_pill.visible = false
	var s_low := speaker.to_lower()
	_dialogue_voice_hz = 235.0 if ("andrew" in s_low) else (430.0 if ("penkova" in s_low or "katrina" in s_low or "stephanie" in s_low) else 330.0)
	_dialogue_full_text = _dialogue_lines[0] if _dialogue_lines.size() > 0 else ""
	_dialogue_char_f = 0.0
	_dialogue_blip_cd = 0.0
	_dialogue_body.text = ""


func close_dialogue() -> void:
	if not _dialogue_open:
		return
	_dialogue_open = false
	_dialogue_panel.visible = false
	dialogue_closed.emit()


func open_guitar_inspection(spec: Dictionary) -> void:
	_inspect_spec = spec
	_inspect_open = true
	_inspect_panel.visible = true
	_prompt_label.text = ""
	_inspect_model = null
	for c in _inspect_root.get_children():
		c.queue_free()
	var packed := load(str(spec.get("glb", "res://assets/models/guitar_lp.glb"))) as PackedScene
	if packed != null:
		var inst := packed.instantiate() as Node3D
		if inst != null:
			GuitarCatalog.apply_visual_spec(inst, spec)
			_inspect_root.rotation_degrees = Vector3(0.0, 18.0, 0.0)
			_inspect_root.add_child(inst)
			_inspect_model = inst

	_inspect_title.text = "%s: $%d" % [str(spec.get("name", "Guitar")), int(spec.get("price", 0))]
	var bridge_id := str(spec.get("gear", {}).get("bridge", "tom"))
	var bridge_note := ""
	if bridge_id == "evertune":
		bridge_note = "\n[Evertune System] Constant-tension mechanical spring saddle cancels small thermal & bending drift (Zone 2 lock)."
	elif bridge_id == "floyd":
		bridge_note = "\n[Floyd Rose] Double-locking floating bridge. Balance tension carefully: changing one string shifts the others!"
	elif bridge_id == "trem":
		bridge_note = "\n[Floating Tremolo] Spring-balanced bridge couples string tensions together."
	_inspect_specs.text = (
		"Scale Length: %s\n" % str(spec.get("scale", "24.75\""))
		+ "Neck Material: %s\n" % str(spec.get("neck", "Mahogany"))
		+ "Bridge: %s%s\n" % [str(spec.get("bridge", "Fixed")), bridge_note]
		+ "Factory Strings: %s\n\n" % str(spec.get("strings", "Nickel-Plated Steel (11.5 ppm/K)"))
		+ "%s" % str(spec.get("notes", ""))
	)
	var can_buy := (GameState.sandbox_mode or (GameState.mission1_stage >= 2 and GameState.purchased_guitar_id.is_empty())) and GameState.credits >= int(spec.get("price", 0))
	_inspect_buy_btn.visible = GameState.sandbox_mode or (GameState.mission1_stage >= 2 and GameState.purchased_guitar_id.is_empty())
	_inspect_buy_btn.disabled = not can_buy
	AcademyTheme.guide(_inspect_buy_btn, can_buy)
	_inspect_custom_btn.visible = (str(spec.get("style", "")) != "acoustic") and (GameState.sandbox_mode or GameState.mission1_stage >= 2)
	_inspect_custom_btn.text = "Customize & Buy..." if GameState.purchased_guitar_id.is_empty() else "Customize Owned..."
	if not GameState.sandbox_mode and GameState.mission1_stage < 2:
		_inspect_buy_btn.text = "Speak to Andrew First"
	elif not GameState.sandbox_mode and not GameState.purchased_guitar_id.is_empty():
		_inspect_buy_btn.text = "Already Purchased"
	else:
		_inspect_buy_btn.text = "Buy for $%d" % int(spec.get("price", 0))


func open_customizer(mode: String, spec: Dictionary) -> void:
	_prompt_label.text = ""
	_customizer_ui.open_for_spec(mode, spec)


func close_customizer() -> void:
	if not _customizer_ui.visible:
		return
	_customizer_ui.visible = false
	inspection_closed.emit()


func _inspect_pluck_at(cursor: Vector2) -> void:
	if _inspect_model == null or _inspect_vp_ctrl == null:
		return
	var scale_to_vp := Vector2(_inspect_vp.size) / _inspect_vp_ctrl.size
	var mouse := cursor * scale_to_vp
	var picked := -1
	var best_d := 12.0
	for i in range(6):
		var sad := _inspect_model.find_child("StringSaddle_%d" % i, true, false) as Node3D
		var nut := _inspect_model.find_child("StringNut_%d" % i, true, false) as Node3D
		var sn := _inspect_model.find_child("String_%d" % i, true, false) as Node3D
		if sn == null:
			continue
		var a := _inspect_cam.unproject_position(sad.global_position if sad != null else sn.to_global(Vector3(0, -0.32, 0)))
		var b := _inspect_cam.unproject_position(nut.global_position if nut != null else sn.to_global(Vector3(0, 0.32, 0)))
		var d := mouse.distance_to(Geometry2D.get_closest_point_to_segment(mouse, a, b))
		if d < best_d:
			best_d = d
			picked = i
	if picked >= 0:
		_play_open_string(picked)


func _demo_open_strings() -> void:
	_demo_gen += 1
	var gen := _demo_gen
	for i in range(5, -1, -1):
		if not _inspect_open or gen != _demo_gen:
			return
		_play_open_string(i)
		await get_tree().create_timer(0.36).timeout


func _play_open_string(idx: int) -> void:
	var pk := str(_inspect_spec.get("visual", {}).get("pickups", "hh_covered"))
	var bright := pk in ["sss", "hss"] or str(_inspect_spec.get("style", "")) in ["strat", "tele"]
	AudioManager.play_guitar_pluck(OPEN_STRING_HZ[clampi(idx, 0, 5)], 0.68 if bright else 0.38)


func close_inspection() -> void:
	if not _inspect_open:
		return
	_demo_gen += 1
	_inspect_open = false
	_inspect_panel.visible = false
	inspection_closed.emit()


func open_tuner(spec_or_path: Variant) -> void:
	_tuner_ui.load_purchased_guitar(spec_or_path)
	_tuner_ui.visible = true
	_prompt_label.text = ""


func open_thermal_lab(mission: Dictionary, spec: Dictionary, server_url: String) -> void:
	_tuner_ui.visible = true
	_tuner_ui.open_thermal_lab(mission, spec, server_url)
	_prompt_label.text = ""


func update_tuner_state(data: Dictionary) -> void:
	_tuner_ui.apply_server_state(data)


func set_tuner_offline(msg: String) -> void:
	_tuner_ui.set_offline_message(msg)


func close_tuner() -> void:
	if not _tuner_ui.visible:
		return
	_tuner_ui.close_session()
	_tuner_ui.visible = false
	tuner_closed.emit()


func _on_buy_pressed() -> void:
	if GameState.purchase_guitar(_inspect_spec):
		AudioManager.play_purchase()
		close_inspection()
		guitar_purchased.emit(_inspect_spec)


func open_stage_gig() -> void:
	_prompt_label.text = ""
	_prompt_pill.visible = false
	_rhythm_ui.open_stage()
	modal_opened.emit()


func close_stage_gig() -> void:
	if _rhythm_ui.visible:
		_rhythm_ui.close_stage()


func is_modal_open() -> bool:
	return _dialogue_open or _inspect_open or _tuner_ui.visible or _customizer_ui.visible or _rhythm_ui.visible or _full_map_panel.visible or _help_panel.visible or _notebook_panel.visible


func _unhandled_input(event: InputEvent) -> void:
	if _tuner_ui.visible or _customizer_ui.visible or _rhythm_ui.visible:
		return

	if _notebook_panel.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_N or event.keycode == KEY_ESCAPE):
			_notebook_panel.visible = false
			inspection_closed.emit()
			get_viewport().set_input_as_handled()
		return

	if _full_map_panel.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_TAB or event.keycode == KEY_ESCAPE):
			_full_map_panel.visible = false
			inspection_closed.emit()
			get_viewport().set_input_as_handled()
		return

	if _help_panel.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_H or event.keycode == KEY_ESCAPE):
			_help_panel.visible = false
			inspection_closed.emit()
			get_viewport().set_input_as_handled()
		return

	if _inspect_open:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			close_inspection()
			get_viewport().set_input_as_handled()
		return

	if _dialogue_open:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			close_dialogue()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact") or event.is_action_pressed("jump") or (event is InputEventMouseButton and event.pressed):
			if int(_dialogue_char_f) < _dialogue_full_text.length():
				_dialogue_char_f = float(_dialogue_full_text.length())
				_dialogue_body.text = _dialogue_full_text
				get_viewport().set_input_as_handled()
				return
			AudioManager.play_click()
			_dialogue_index += 1
			if _dialogue_index >= _dialogue_lines.size():
				close_dialogue()
			else:
				_dialogue_full_text = _dialogue_lines[_dialogue_index]
				_dialogue_char_f = 0.0
				_dialogue_blip_cd = 0.0
				_dialogue_body.text = ""
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_G:
			GameState.show_hints = not GameState.show_hints
			GameState.save_game()
			GameState.state_changed.emit()
			show_notification("Guidance %s" % ("ON" if GameState.show_hints else "OFF"))
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_M:
			GameState.show_minimap = not GameState.show_minimap
			refresh_objective()
			GameState.save_game()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_P:
			open_stage_gig()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_N:
			_refresh_notebook()
			_notebook_panel.visible = true
			modal_opened.emit()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_TAB:
			_full_map_panel.visible = true
			modal_opened.emit()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_H:
			_help_panel.visible = true
			modal_opened.emit()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F1:
			GameState.hud_minimized = not GameState.hud_minimized
			refresh_objective()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			pause_requested.emit()
			get_viewport().set_input_as_handled()


func _panel_style(bg: Color) -> StyleBoxFlat:
	return AcademyTheme.glass_panel(bg, AcademyTheme.EDGE, 1, 14, 14, 10, 0.50, 16)
