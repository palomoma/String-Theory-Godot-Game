class_name WorldHUD
extends CanvasLayer

signal dialogue_closed

var _prompt_label: Label
var _status_label: Label
var _thermo_label: Label
var _controls_label: Label
var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_body: Label
var _dialogue_lines: Array[String] = []
var _dialogue_index: int = 0
var _dialogue_open: bool = false


func _ready() -> void:
	# Crosshair dot
	var cross := ColorRect.new()
	cross.color = Color(1.0, 1.0, 1.0, 0.85)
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

	# Contextual [E] prompt
	_prompt_label = Label.new()
	_prompt_label.anchor_left = 0.5
	_prompt_label.anchor_right = 0.5
	_prompt_label.anchor_top = 0.62
	_prompt_label.anchor_bottom = 0.62
	_prompt_label.offset_left = -240
	_prompt_label.offset_right = 240
	_prompt_label.offset_top = -18
	_prompt_label.offset_bottom = 18
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 18)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_prompt_label.add_theme_constant_override("outline_size", 4)
	add_child(_prompt_label)

	# Top-left controls & connection status
	var tl_panel := PanelContainer.new()
	tl_panel.position = Vector2(16, 16)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.09, 0.14, 0.72)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	tl_panel.add_theme_stylebox_override("panel", style)
	add_child(tl_panel)

	var vbox := VBoxContainer.new()
	tl_panel.add_child(vbox)

	_status_label = Label.new()
	_status_label.text = "Python Thermo Engine: Checking..."
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.45))
	vbox.add_child(_status_label)

	_controls_label = Label.new()
	_controls_label.text = "WASD Move | Shift Sprint | Space Jump | E Interact | T Chamber Mode | R Reset | Esc Mouse"
	_controls_label.add_theme_font_size_override("font_size", 12)
	_controls_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	vbox.add_child(_controls_label)

	# Top-right live Python thermodynamic telemetry
	var tr_panel := PanelContainer.new()
	tr_panel.anchor_left = 1.0
	tr_panel.anchor_right = 1.0
	tr_panel.offset_left = -305
	tr_panel.offset_right = -16
	tr_panel.offset_top = 16
	tr_panel.offset_bottom = 135
	tr_panel.add_theme_stylebox_override("panel", style)
	add_child(tr_panel)

	_thermo_label = Label.new()
	_thermo_label.text = "Thermal Chamber\nWaiting for Python server..."
	_thermo_label.add_theme_font_size_override("font_size", 13)
	_thermo_label.add_theme_color_override("font_color", Color(0.80, 0.92, 1.0))
	tr_panel.add_child(_thermo_label)

	# Bottom dialogue panel
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_left = -380
	_dialogue_panel.offset_right = 380
	_dialogue_panel.offset_top = -170
	_dialogue_panel.offset_bottom = -24
	var dstyle := style.duplicate()
	dstyle.bg_color = Color(0.05, 0.08, 0.13, 0.90)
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

	var hint := Label.new()
	hint.text = "[E / Space / Click] Next  |  [Esc] Close"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.7, 0.78, 0.88))
	dv.add_child(hint)


func set_prompt(text: String) -> void:
	_prompt_label.text = "" if _dialogue_open else text


func set_connection_status(connected: bool, msg: String) -> void:
	_status_label.text = "Python Thermo Engine: %s" % ("ONLINE" if connected else "OFFLINE")
	_status_label.add_theme_color_override("font_color", Color(0.35, 0.92, 0.60) if connected else Color(0.96, 0.56, 0.42))
	if not connected:
		_thermo_label.text = "Thermal Chamber\n%s" % msg


func update_thermo(mode_name: String, data: Dictionary) -> void:
	var t_neck := float(data.get("neck", 20.0))
	var s_temps: Array = data.get("strings_temp", [])
	var e4 := float(s_temps[0]) if s_temps.size() > 0 else 20.0
	var e2 := float(s_temps[5]) if s_temps.size() > 5 else 20.0
	var drift := float(data.get("drift", 0.0))
	var heat := float(data.get("heat", 0.0))
	var sim_t := float(data.get("time", 0.0))
	var res := float(data.get("energy_residual", 0.0))
	_thermo_label.text = (
		"Thermal Chamber [%s]\n"
		+ "t = %.1f s  |  Drift = %.2f cents\n"
		+ "Neck: %.2f °C  |  E4: %.2f °C  |  E2: %.2f °C\n"
		+ "Heat: %.1f J  |  1st Law err: %.2e J"
	) % [mode_name, sim_t, drift, t_neck, e4, e2, heat, res]


func open_dialogue(speaker: String, lines: Array[String]) -> void:
	_dialogue_speaker.text = speaker
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_open = true
	_dialogue_panel.visible = true
	_prompt_label.text = ""
	_dialogue_body.text = _dialogue_lines[0] if _dialogue_lines.size() > 0 else ""


func is_dialogue_open() -> bool:
	return _dialogue_open


func close_dialogue() -> void:
	if not _dialogue_open:
		return
	_dialogue_open = false
	_dialogue_panel.visible = false
	dialogue_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _dialogue_open:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_dialogue()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") or event.is_action_pressed("jump") or (event is InputEventMouseButton and event.pressed):
		_dialogue_index += 1
		if _dialogue_index >= _dialogue_lines.size():
			close_dialogue()
		else:
			_dialogue_body.text = _dialogue_lines[_dialogue_index]
		get_viewport().set_input_as_handled()
