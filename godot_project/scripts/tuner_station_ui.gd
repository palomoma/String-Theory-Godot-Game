class_name TunerStationUI
extends PanelContainer

signal closed
signal lesson_completed
signal retune_requested(string_index: int, delta_cents: float)

var _selected_idx: int = 0
var _strings_data: Array = []
var _all_in_tune: bool = false
var _peg_angles: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

var _guitar_viewport: SubViewport
var _guitar_root: Node3D
var _peg_nodes: Array[Node3D] = []

var _string_btns: Array[Button] = []
var _note_lbl: Label
var _freq_lbl: Label
var _tension_lbl: Label
var _meta_lbl: Label
var _safeguard_lbl: Label
var _needle_bar: Control
var _current_cents: float = 0.0
var _complete_btn: Button
var _hint_lbl: Label


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -430
	offset_right = 430
	offset_top = -275
	offset_bottom = 275

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.09, 0.14, 0.96)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = Color(0.32, 0.72, 0.96, 0.9)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	add_theme_stylebox_override("panel", style)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 10)
	add_child(main_v)

	var hdr := HBoxContainer.new()
	main_v.add_child(hdr)
	var title := Label.new()
	title.text = "University Teaching Studio — Electronic Guitar Tuner"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Step Back [Esc]"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		closed.emit()
	)
	hdr.add_child(close_btn)

	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 16)
	main_v.add_child(hbox)

	# Left: 3D Guitar & Headstock Peg View
	var vpc := SubViewportContainer.new()
	vpc.custom_minimum_size = Vector2(280, 390)
	vpc.stretch = true
	hbox.add_child(vpc)

	_guitar_viewport = SubViewport.new()
	_guitar_viewport.own_world_3d = true
	_guitar_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vpc.add_child(_guitar_viewport)
	_setup_guitar_viewport()

	# Right: String Selector + Meter + Peg Controls
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	hbox.add_child(right)

	var str_row := HBoxContainer.new()
	str_row.add_theme_constant_override("separation", 6)
	right.add_child(str_row)
	var notes := ["E4", "B3", "G3", "D3", "A2", "E2"]
	for i in range(6):
		var idx := i
		var sb := Button.new()
		sb.text = "%d:%s" % [i + 1, notes[i]]
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 36)
		sb.pressed.connect(func() -> void: _select_string(idx))
		str_row.add_child(sb)
		_string_btns.append(sb)

	_note_lbl = Label.new()
	_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_lbl.add_theme_font_size_override("font_size", 24)
	_note_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	right.add_child(_note_lbl)

	_needle_bar = Control.new()
	_needle_bar.custom_minimum_size = Vector2(460, 48)
	_needle_bar.draw.connect(_draw_tuner_bar)
	right.add_child(_needle_bar)

	_freq_lbl = Label.new()
	_freq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_freq_lbl.add_theme_font_size_override("font_size", 15)
	_freq_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	right.add_child(_freq_lbl)

	_tension_lbl = Label.new()
	_tension_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tension_lbl.add_theme_font_size_override("font_size", 14)
	_tension_lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.92))
	right.add_child(_tension_lbl)

	_meta_lbl = Label.new()
	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.add_theme_font_size_override("font_size", 12)
	_meta_lbl.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86))
	right.add_child(_meta_lbl)

	# Pluck + Peg buttons
	var pluck_row := HBoxContainer.new()
	pluck_row.add_theme_constant_override("separation", 10)
	right.add_child(pluck_row)
	var b_pluck := Button.new()
	b_pluck.text = "Pluck String [Space]"
	b_pluck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_pluck.custom_minimum_size = Vector2(0, 38)
	b_pluck.pressed.connect(_pluck_current)
	pluck_row.add_child(b_pluck)

	var b_ref := Button.new()
	b_ref.text = "Reference Tone"
	b_ref.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_ref.custom_minimum_size = Vector2(0, 38)
	b_ref.pressed.connect(_pluck_reference)
	pluck_row.add_child(b_ref)

	var peg_row := HBoxContainer.new()
	peg_row.add_theme_constant_override("separation", 8)
	right.add_child(peg_row)
	for spec in [
		["<< Coarse -15¢", -15.0],
		["< Fine -1.5¢", -1.5],
		["Fine +1.5¢ >", 1.5],
		["Coarse +15¢ >>", 15.0],
	]:
		var b := Button.new()
		b.text = spec[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		var delta_c: float = spec[1]
		b.pressed.connect(func() -> void: _turn_peg(delta_c))
		peg_row.add_child(b)

	_safeguard_lbl = Label.new()
	_safeguard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_safeguard_lbl.add_theme_font_size_override("font_size", 12)
	_safeguard_lbl.add_theme_color_override("font_color", Color(0.98, 0.72, 0.42))
	right.add_child(_safeguard_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.text = "Tip: Higher tension F raises pitch f. Tune all 6 strings within +-3.0 cents."
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", Color(0.65, 0.85, 0.78))
	right.add_child(_hint_lbl)

	_complete_btn = Button.new()
	_complete_btn.text = "All 6 Strings In Tune — Complete Lesson!"
	_complete_btn.custom_minimum_size = Vector2(0, 42)
	_complete_btn.disabled = true
	_complete_btn.pressed.connect(func() -> void:
		AudioManager.play_purchase()
		lesson_completed.emit()
	)
	right.add_child(_complete_btn)


func _setup_guitar_viewport() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.11, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.88, 0.94)
	e.ambient_light_energy = 0.95
	env.environment = e
	_guitar_viewport.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, 35, 0)
	_guitar_viewport.add_child(light)

	var cam := Camera3D.new()
	cam.position = Vector3(0.02, 0.74, 0.56)
	_guitar_viewport.add_child(cam)
	cam.look_at(Vector3(0.0, 0.72, 0.0))

	_guitar_root = Node3D.new()
	_guitar_viewport.add_child(_guitar_root)


func load_purchased_guitar(glb_path: String) -> void:
	for c in _guitar_root.get_children():
		c.queue_free()
	_peg_nodes.clear()
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return
	inst.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	_guitar_root.add_child(inst)
	for i in range(6):
		var peg := inst.find_child("PegBtn_%d" % i, true, false) as Node3D
		_peg_nodes.append(peg)


func apply_server_state(data: Dictionary) -> void:
	if data.has("strings"):
		_strings_data = data["strings"]
	_all_in_tune = bool(data.get("all_in_tune", false))
	_safeguard_lbl.text = str(data.get("safeguard_note", ""))
	_hint_lbl.visible = GameState.show_hints
	_refresh_view()


func set_offline_message(msg: String) -> void:
	_safeguard_lbl.text = msg


func _select_string(idx: int) -> void:
	_selected_idx = clampi(idx, 0, 5)
	_refresh_view()
	_pluck_current()


func _pluck_current() -> void:
	if _selected_idx >= _strings_data.size():
		return
	var s: Dictionary = _strings_data[_selected_idx]
	AudioManager.play_guitar_pluck(float(s.get("freq", 220.0)))


func _pluck_reference() -> void:
	if _selected_idx >= _strings_data.size():
		return
	var s: Dictionary = _strings_data[_selected_idx]
	AudioManager.play_guitar_pluck(float(s.get("f0", 220.0)))


func _turn_peg(delta_cents: float) -> void:
	AudioManager.play_click()
	_peg_angles[_selected_idx] += delta_cents * 0.04
	if _selected_idx < _peg_nodes.size() and _peg_nodes[_selected_idx] != null:
		_peg_nodes[_selected_idx].rotation.z = _peg_angles[_selected_idx]
	retune_requested.emit(_selected_idx, delta_cents)


func _refresh_view() -> void:
	for i in range(_string_btns.size()):
		if i < _strings_data.size():
			var row: Dictionary = _strings_data[i]
			var in_tune := bool(row.get("in_tune", false))
			var prefix := "* " if i == _selected_idx else ""
			var suffix := " [OK]" if in_tune else ""
			_string_btns[i].text = "%s%s%s" % [prefix, str(row.get("note", "")), suffix]
			_string_btns[i].modulate = Color(0.45, 0.95, 0.62) if in_tune else (Color(1.0, 0.90, 0.50) if i == _selected_idx else Color(0.86, 0.88, 0.92))

	if _selected_idx < _strings_data.size():
		var s: Dictionary = _strings_data[_selected_idx]
		var cents := float(s.get("cents", 0.0))
		_current_cents = cents
		var status := "IN TUNE" if bool(s.get("in_tune", false)) else ("SHARP +" if cents > 0 else "FLAT ")
		_note_lbl.text = "%s  —  %s%.1f cents" % [str(s.get("note", "")), status if not bool(s.get("in_tune", false)) else "", cents]
		_freq_lbl.text = "Measured f = %.2f Hz   |   Target f0 = %.2f Hz" % [float(s.get("freq", 0.0)), float(s.get("f0", 0.0))]
		_tension_lbl.text = "String Tension F = %.2f N" % float(s.get("tension", 0.0))
		_meta_lbl.text = "Scale Length L = %.4f m   |   Linear Density mu = %.6f kg/m   |   Limit: +-500 cents" % [float(s.get("L0", 0.628)), float(s.get("mu0", 0.001))]
	_complete_btn.disabled = not _all_in_tune
	_needle_bar.queue_redraw()


func _draw_tuner_bar() -> void:
	var sz := _needle_bar.size
	var mid_x := sz.x * 0.5
	_needle_bar.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.11, 0.17))
	# +-3 cent green target band
	var band_w := sz.x * 0.06
	_needle_bar.draw_rect(Rect2(Vector2(mid_x - band_w * 0.5, 4), Vector2(band_w, sz.y - 8)), Color(0.18, 0.65, 0.36, 0.45))
	_needle_bar.draw_line(Vector2(mid_x, 0), Vector2(mid_x, sz.y), Color(0.85, 0.92, 1.0, 0.6), 2.0)

	# Needle position mapped +-50 cents cleanly (clamped at bar edges)
	var norm := clampf(_current_cents / 50.0, -1.0, 1.0)
	var nx := mid_x + norm * (sz.x * 0.44)
	var col := Color(0.35, 0.95, 0.58) if absf(_current_cents) <= 3.0 else Color(0.98, 0.62, 0.32)
	_needle_bar.draw_rect(Rect2(Vector2(nx - 4.0, 4.0), Vector2(8.0, sz.y - 8.0)), col)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			closed.emit()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_SPACE:
			_pluck_current()
			get_viewport().set_input_as_handled()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_6:
			_select_string(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_LEFT:
			_turn_peg(-1.5)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT:
			_turn_peg(1.5)
			get_viewport().set_input_as_handled()
