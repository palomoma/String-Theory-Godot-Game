class_name WorldHUD
extends CanvasLayer

signal dialogue_closed
signal pause_requested
signal guitar_purchased(spec: Dictionary)
signal inspection_closed

var _prompt_label: Label
var _objective_label: Label
var _credits_label: Label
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

var _inspect_panel: PanelContainer
var _inspect_title: Label
var _inspect_specs: Label
var _inspect_buy_btn: Button
var _inspect_spec: Dictionary = {}
var _inspect_open: bool = false

var _minimap_panel: PanelContainer
var _minimap_canvas: Control
var _player_ref: Node3D = null
var _markers: Array[Dictionary] = []


func _ready() -> void:
	var cross := ColorRect.new()
	cross.color = Color(1.0, 1.0, 1.0, 0.88)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.size = Vector2(5, 5)
	cross.anchor_left = 0.5
	cross.anchor_top = 0.5
	cross.anchor_right = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -2.5
	cross.offset_top = -2.5
	cross.offset_right = 2.5
	cross.offset_bottom = 2.5
	add_child(cross)

	_prompt_label = Label.new()
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.anchor_left = 0.5
	_prompt_label.anchor_right = 0.5
	_prompt_label.anchor_top = 0.60
	_prompt_label.anchor_bottom = 0.60
	_prompt_label.offset_left = -280
	_prompt_label.offset_right = 280
	_prompt_label.offset_top = -20
	_prompt_label.offset_bottom = 20
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 18)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_prompt_label.add_theme_constant_override("outline_size", 4)
	add_child(_prompt_label)

	var panel_style := _panel_style(Color(0.06, 0.09, 0.14, 0.74))

	# Top-left exploration HUD (Objective + Currency + Controls hint)
	var tl_panel := PanelContainer.new()
	tl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_panel.position = Vector2(16, 16)
	tl_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(tl_panel)

	var tl_box := VBoxContainer.new()
	tl_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_panel.add_child(tl_box)

	_objective_label = Label.new()
	_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_label.add_theme_font_size_override("font_size", 14)
	_objective_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.99))
	tl_box.add_child(_objective_label)

	_credits_label = Label.new()
	_credits_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_label.add_theme_font_size_override("font_size", 13)
	_credits_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.65))
	tl_box.add_child(_credits_label)

	var hint_lbl := Label.new()
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_lbl.text = "WASD Move | Shift Sprint | E Interact | M Map | Esc Pause"
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.88))
	tl_box.add_child(hint_lbl)

	# Toast notification
	_toast_label = Label.new()
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.anchor_top = 0.14
	_toast_label.anchor_bottom = 0.14
	_toast_label.offset_left = -260
	_toast_label.offset_right = 260
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 16)
	_toast_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.72))
	_toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_toast_label.add_theme_constant_override("outline_size", 4)
	_toast_label.visible = false
	add_child(_toast_label)

	# Optional Minimap (top-right)
	_minimap_panel = PanelContainer.new()
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.anchor_left = 1.0
	_minimap_panel.anchor_right = 1.0
	_minimap_panel.offset_left = -186
	_minimap_panel.offset_right = -16
	_minimap_panel.offset_top = 16
	_minimap_panel.offset_bottom = 186
	_minimap_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_minimap_panel)

	_minimap_canvas = Control.new()
	_minimap_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_canvas.custom_minimum_size = Vector2(150, 150)
	_minimap_canvas.draw.connect(_draw_minimap)
	_minimap_panel.add_child(_minimap_canvas)

	# Experiment-only Scientific Telemetry (hidden during ordinary exploration)
	_thermo_panel = PanelContainer.new()
	_thermo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thermo_panel.anchor_left = 1.0
	_thermo_panel.anchor_right = 1.0
	_thermo_panel.offset_left = -320
	_thermo_panel.offset_right = -16
	_thermo_panel.offset_top = 196
	_thermo_panel.offset_bottom = 305
	_thermo_panel.add_theme_stylebox_override("panel", panel_style)
	_thermo_panel.visible = false
	add_child(_thermo_panel)

	_thermo_label = Label.new()
	_thermo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thermo_label.add_theme_font_size_override("font_size", 12)
	_thermo_label.add_theme_color_override("font_color", Color(0.80, 0.92, 1.0))
	_thermo_panel.add_child(_thermo_label)

	# Dialogue Panel
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_left = -380
	_dialogue_panel.offset_right = 380
	_dialogue_panel.offset_top = -175
	_dialogue_panel.offset_bottom = -22
	var dstyle := _panel_style(Color(0.05, 0.08, 0.13, 0.92))
	dstyle.border_width_top = 2
	dstyle.border_width_bottom = 2
	dstyle.border_width_left = 2
	dstyle.border_width_right = 2
	dstyle.border_color = Color(0.32, 0.68, 0.95, 0.9)
	_dialogue_panel.add_theme_stylebox_override("panel", dstyle)
	_dialogue_panel.visible = false
	add_child(_dialogue_panel)

	var dv := VBoxContainer.new()
	_dialogue_panel.add_child(dv)

	_dialogue_speaker = Label.new()
	_dialogue_speaker.add_theme_font_size_override("font_size", 16)
	_dialogue_speaker.add_theme_color_override("font_color", Color(0.45, 0.82, 1.0))
	dv.add_child(_dialogue_speaker)

	_dialogue_body = Label.new()
	_dialogue_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_body.add_theme_font_size_override("font_size", 15)
	_dialogue_body.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	dv.add_child(_dialogue_body)

	var dh := Label.new()
	dh.text = "[E / Space / Click] Continue  |  [Esc] Close"
	dh.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dh.add_theme_font_size_override("font_size", 12)
	dh.add_theme_color_override("font_color", Color(0.7, 0.78, 0.88))
	dv.add_child(dh)

	# Guitar Inspection & Purchase Modal
	_inspect_panel = PanelContainer.new()
	_inspect_panel.anchor_left = 0.5
	_inspect_panel.anchor_right = 0.5
	_inspect_panel.anchor_top = 0.5
	_inspect_panel.anchor_bottom = 0.5
	_inspect_panel.offset_left = -270
	_inspect_panel.offset_right = 270
	_inspect_panel.offset_top = -175
	_inspect_panel.offset_bottom = 175
	_inspect_panel.add_theme_stylebox_override("panel", dstyle)
	_inspect_panel.visible = false
	add_child(_inspect_panel)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 10)
	_inspect_panel.add_child(iv)

	_inspect_title = Label.new()
	_inspect_title.add_theme_font_size_override("font_size", 19)
	_inspect_title.add_theme_color_override("font_color", Color(0.98, 0.85, 0.48))
	iv.add_child(_inspect_title)

	_inspect_specs = Label.new()
	_inspect_specs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_specs.add_theme_font_size_override("font_size", 14)
	_inspect_specs.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	iv.add_child(_inspect_specs)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	iv.add_child(btn_row)

	_inspect_buy_btn = Button.new()
	_inspect_buy_btn.text = "Purchase Guitar"
	_inspect_buy_btn.custom_minimum_size = Vector2(180, 38)
	_inspect_buy_btn.pressed.connect(_on_buy_pressed)
	btn_row.add_child(_inspect_buy_btn)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.custom_minimum_size = Vector2(120, 38)
	close_btn.pressed.connect(close_inspection)
	btn_row.add_child(close_btn)

	GameState.state_changed.connect(refresh_objective)
	GameState.notification_pushed.connect(show_notification)
	refresh_objective()


func setup_minimap(player: Node3D, markers: Array[Dictionary]) -> void:
	_player_ref = player
	_markers = markers


func set_experiment_visible(vis: bool) -> void:
	_show_thermo = vis
	_thermo_panel.visible = vis


func refresh_objective() -> void:
	_objective_label.text = GameState.get_objective_text()
	_credits_label.text = "%s  |  Budget: $%d" % [GameState.player_name, GameState.credits]
	_minimap_panel.visible = GameState.show_minimap


func show_notification(text: String) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_timer = 3.5


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false
	if GameState.show_minimap and _player_ref != null:
		_minimap_canvas.queue_redraw()


func _draw_minimap() -> void:
	var c := _minimap_canvas
	var sz := c.size
	var center := sz * 0.5
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.11, 0.16, 0.85))
	var scale := 2.4
	var ppos := _player_ref.global_position

	for m in _markers:
		var mpos: Vector3 = m["pos"]
		var rel := Vector2(mpos.x - ppos.x, mpos.z - ppos.z) * scale
		var pt := center + rel
		pt.x = clampf(pt.x, 8.0, sz.x - 8.0)
		pt.y = clampf(pt.y, 8.0, sz.y - 8.0)
		c.draw_circle(pt, 5.0, m["color"])

	var yaw := _player_ref.rotation.y
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(fwd.y, -fwd.x)
	var tri := PackedVector2Array([center + fwd * 8.0, center - fwd * 5.0 + right * 5.0, center - fwd * 5.0 - right * 5.0])
	c.draw_colored_polygon(tri, Color(1.0, 1.0, 1.0))


func set_prompt(text: String) -> void:
	_prompt_label.text = "" if (_dialogue_open or _inspect_open) else text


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
	_dialogue_speaker.text = speaker
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_open = true
	_dialogue_panel.visible = true
	_prompt_label.text = ""
	_dialogue_body.text = _dialogue_lines[0] if _dialogue_lines.size() > 0 else ""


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
	_inspect_title.text = "%s — $%d" % [str(spec.get("name", "Guitar")), int(spec.get("price", 0))]
	_inspect_specs.text = (
		"Scale Length: %s\n" % str(spec.get("scale", "24.75\""))
		+ "Neck Material: %s\n" % str(spec.get("neck", "Mahogany"))
		+ "Bridge: %s\n" % str(spec.get("bridge", "Fixed"))
		+ "Factory Strings: %s\n\n" % str(spec.get("strings", "Nickel-Plated Steel (11.5 ppm/K)"))
		+ "%s" % str(spec.get("notes", ""))
	)
	var can_buy := GameState.mission1_stage >= 2 and GameState.purchased_guitar_id.is_empty() and GameState.credits >= int(spec.get("price", 0))
	_inspect_buy_btn.visible = GameState.mission1_stage >= 2 and GameState.purchased_guitar_id.is_empty()
	_inspect_buy_btn.disabled = not can_buy
	if GameState.mission1_stage < 2:
		_inspect_buy_btn.text = "Speak to Andrew First"
	elif not GameState.purchased_guitar_id.is_empty():
		_inspect_buy_btn.text = "Already Purchased"
	else:
		_inspect_buy_btn.text = "Buy for $%d" % int(spec.get("price", 0))


func close_inspection() -> void:
	if not _inspect_open:
		return
	_inspect_open = false
	_inspect_panel.visible = false
	inspection_closed.emit()


func _on_buy_pressed() -> void:
	if GameState.purchase_guitar(_inspect_spec):
		AudioManager.play_purchase()
		close_inspection()
		guitar_purchased.emit(_inspect_spec)


func is_modal_open() -> bool:
	return _dialogue_open or _inspect_open


func _unhandled_input(event: InputEvent) -> void:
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
			AudioManager.play_click()
			_dialogue_index += 1
			if _dialogue_index >= _dialogue_lines.size():
				close_dialogue()
			else:
				_dialogue_body.text = _dialogue_lines[_dialogue_index]
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and event.keycode == KEY_M:
		GameState.show_minimap = not GameState.show_minimap
		_minimap_panel.visible = GameState.show_minimap
		GameState.save_game()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		pause_requested.emit()
		get_viewport().set_input_as_handled()


func _panel_style(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = 8
	s.corner_radius_top_right = 8
	s.corner_radius_bottom_left = 8
	s.corner_radius_bottom_right = 8
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s
