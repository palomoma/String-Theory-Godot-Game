class_name TunerStationUI
extends PanelContainer

signal closed
signal lesson_completed
signal retune_requested(string_index: int, delta_cents: float)

var _selected_idx: int = 0
var _strings_data: Array = []
var _all_in_tune: bool = false
var _floating_bridge: bool = false
var _peg_angles: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

# Guided lesson progression: 0=Pluck initial, 1=Predict, 2=Tune all 6
var _lesson_step: int = 0
var _prediction_answered: bool = false
var _tuned_any_peg: bool = false

# 3D Workbench Viewport & Raycasted Interaction
var _vpc: SubViewportContainer
var _guitar_viewport: SubViewport
var _guitar_cam: Camera3D
var _guitar_root: Node3D
var _guitar_inst: Node3D
var _peg_nodes: Array[Node3D] = []
var _peg_posts: Array[Node3D] = []
var _bridge_pivot: Node3D = null
var _target_bridge_tilt: float = 0.0
var _string_nodes: Array[Node3D] = []
var _string_base_x: Array[float] = []
var _vibrate_timers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

var _view_mode: String = "headstock" # "full" or "headstock"
var _cam_target_pos: Vector3 = Vector3(0.0, 0.86, 0.48)
var _cam_target_look: Vector3 = Vector3(0.0, 0.84, 0.0)
var _orbit_yaw: float = -12.0
var _orbit_pitch: float = 4.0
var _zoom_dist: float = 0.46

var _dragging_peg: int = -1
var _orbiting: bool = false
var _hover_label_text: String = ""
var _osc_phase: float = 0.0
var _active_highlight_timer: float = 0.0

# UI Controls
var _coach_label: Label
var _pred_box: PanelContainer
var _pred_feedback: Label
var _hover_lbl: Label
var _string_btns: Array[Button] = []
var _note_lbl: Label
var _freq_lbl: Label
var _bridge_lbl: Label
var _needle_bar: Control
var _scope_ctrl: Control
var _telemetry_lbl: Label
var _safeguard_lbl: Label
var _equation_card: EquationCard
var _complete_btn: Button


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -575
	offset_right = 575
	offset_top = -340
	offset_bottom = 340

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.13, 0.97)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = Color(0.32, 0.72, 0.96, 0.9)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	add_theme_stylebox_override("panel", style)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 8)
	add_child(main_v)

	# Header bar
	var hdr := HBoxContainer.new()
	main_v.add_child(hdr)
	var title := Label.new()
	title.text = "M2 WORKBENCH — PHYSICAL GUITAR TUNER & ACOUSTIC OSCILLOSCOPE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Step Back [Esc]"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		closed.emit()
	)
	hdr.add_child(close_btn)

	# Guided Coach Banner (Legacy NEXT STEP bar)
	var coach_bar := PanelContainer.new()
	var cstyle := StyleBoxFlat.new()
	cstyle.bg_color = Color(0.10, 0.16, 0.25, 0.95)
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
	_coach_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach_label.add_theme_font_size_override("font_size", 13)
	_coach_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	coach_bar.add_child(_coach_label)

	# Main 2-column Workbench Grid
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	main_v.add_child(cols)

	# LEFT COLUMN: Interactive 3D Guitar + Camera View Controls + Hover Prompt
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(365, 0)
	left_col.add_theme_constant_override("separation", 6)
	cols.add_child(left_col)

	var cam_bar := HBoxContainer.new()
	cam_bar.add_theme_constant_override("separation", 6)
	left_col.add_child(cam_bar)
	var b_full := Button.new()
	b_full.text = "Full Guitar"
	b_full.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_full.pressed.connect(func() -> void: _set_camera_view("full"))
	cam_bar.add_child(b_full)
	var b_head := Button.new()
	b_head.text = "Zoom Headstock"
	b_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_head.pressed.connect(func() -> void: _set_camera_view("headstock"))
	cam_bar.add_child(b_head)

	_vpc = SubViewportContainer.new()
	_vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vpc.stretch = true
	_vpc.gui_input.connect(_on_viewport_gui_input)
	left_col.add_child(_vpc)

	_guitar_viewport = SubViewport.new()
	_guitar_viewport.own_world_3d = true
	_guitar_viewport.physics_object_picking = true
	_guitar_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vpc.add_child(_guitar_viewport)
	_setup_guitar_viewport()

	_hover_lbl = Label.new()
	_hover_lbl.text = "Drag a 3D tuning peg to tune (Shift = fine) | Click a string to pluck | Right-drag to rotate | Scroll to zoom"
	_hover_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hover_lbl.add_theme_font_size_override("font_size", 11)
	_hover_lbl.add_theme_color_override("font_color", Color(0.75, 0.86, 0.96))
	left_col.add_child(_hover_lbl)

	# RIGHT COLUMN: Prediction + Tuner + Oscilloscope + Equation Card + Telemetry
	var right_scroll := ScrollContainer.new()
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(right_scroll)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 7)
	right_scroll.add_child(right)

	# Step 2 Interactive Prediction Card
	_pred_box = PanelContainer.new()
	_pred_box.add_theme_stylebox_override("panel", cstyle)
	right.add_child(_pred_box)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	_pred_box.add_child(pv)
	var pq := Label.new()
	pq.text = "Prediction Check: Holding vibrating length L and linear density mu constant, what happens to pitch f when you tighten a peg (increase tension F)?"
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
	right.add_child(str_row)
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
	_note_lbl.add_theme_font_size_override("font_size", 20)
	right.add_child(_note_lbl)

	_needle_bar = Control.new()
	_needle_bar.custom_minimum_size = Vector2(460, 36)
	_needle_bar.draw.connect(_draw_tuner_bar)
	right.add_child(_needle_bar)

	_freq_lbl = Label.new()
	_freq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_freq_lbl.add_theme_font_size_override("font_size", 13)
	_freq_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	right.add_child(_freq_lbl)

	# Live Acoustic Oscilloscope (Gold: actual f vs Cyan dashed: target f0)
	_scope_ctrl = Control.new()
	_scope_ctrl.custom_minimum_size = Vector2(460, 88)
	_scope_ctrl.draw.connect(_draw_oscilloscope)
	right.add_child(_scope_ctrl)

	# Mechanical Telemetry
	_telemetry_lbl = Label.new()
	_telemetry_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telemetry_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_telemetry_lbl.add_theme_font_size_override("font_size", 12)
	_telemetry_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.95))
	right.add_child(_telemetry_lbl)

	_bridge_lbl = Label.new()
	_bridge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bridge_lbl.add_theme_font_size_override("font_size", 11)
	_bridge_lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.44))
	right.add_child(_bridge_lbl)

	# Accessibility & Pluck Controls (secondary to 3D dragging)
	var acc_row := HBoxContainer.new()
	acc_row.add_theme_constant_override("separation", 6)
	right.add_child(acc_row)
	var b_pluck := Button.new()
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

	# LaTeX MathText Equation Card (unlocked after prediction / tuning starts)
	_equation_card = EquationCard.new()
	_equation_card.configure_ideal_string()
	_equation_card.visible = false
	right.add_child(_equation_card)

	_safeguard_lbl = Label.new()
	_safeguard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_safeguard_lbl.add_theme_font_size_override("font_size", 11)
	_safeguard_lbl.add_theme_color_override("font_color", Color(0.98, 0.72, 0.42))
	right.add_child(_safeguard_lbl)

	_complete_btn = Button.new()
	_complete_btn.text = "All 6 Strings In Tune — Complete Lesson!"
	_complete_btn.custom_minimum_size = Vector2(0, 38)
	_complete_btn.disabled = true
	_complete_btn.pressed.connect(func() -> void:
		AudioManager.play_purchase()
		lesson_completed.emit()
	)
	right.add_child(_complete_btn)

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
	light.rotation_degrees = Vector3(-30, 32, 0)
	_guitar_viewport.add_child(light)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(20, -145, 0)
	rim.light_energy = 0.55
	_guitar_viewport.add_child(rim)

	_guitar_cam = Camera3D.new()
	_guitar_cam.fov = 44.0
	_guitar_viewport.add_child(_guitar_cam)

	_guitar_root = Node3D.new()
	_guitar_viewport.add_child(_guitar_root)
	_set_camera_view("headstock")


func _set_camera_view(mode: String) -> void:
	_view_mode = mode
	if mode == "full":
		_cam_target_look = Vector3(0.0, 0.52, 0.0)
		_zoom_dist = 1.48
	else:
		_cam_target_look = Vector3(0.0, 0.86, 0.0)
		_zoom_dist = 0.44


func load_purchased_guitar(spec_or_path: Variant) -> void:
	for c in _guitar_root.get_children():
		c.queue_free()
	_peg_nodes.clear()
	_peg_posts.clear()
	_bridge_pivot = null
	_target_bridge_tilt = 0.0
	_string_nodes.clear()
	_string_base_x.clear()
	_lesson_step = 0
	_prediction_answered = false
	_tuned_any_peg = false
	_pred_feedback.text = ""
	_pred_box.visible = true
	_equation_card.visible = false
	_set_camera_view("full")
	_update_coach_text()

	var glb_path := str(spec_or_path) if typeof(spec_or_path) == TYPE_STRING else str((spec_or_path as Dictionary).get("glb", "res://assets/models/guitar_lp.glb"))
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return
	_guitar_inst = packed.instantiate() as Node3D
	if _guitar_inst == null:
		return
	if typeof(spec_or_path) == TYPE_DICTIONARY:
		GuitarCatalog.apply_visual_spec(_guitar_inst, spec_or_path as Dictionary)
	_guitar_root.add_child(_guitar_inst)

	_bridge_pivot = _guitar_inst.find_child("BridgePivot", true, false) as Node3D

	# Attach lightweight collision hitboxes directly onto each PegBtn_i and String_i!
	for i in range(6):
		var peg := _guitar_inst.find_child("PegBtn_%d" % i, true, false) as Node3D
		_peg_nodes.append(peg)
		if peg != null:
			var side_sign := 1.0 if peg.position.x > 0.0 else -1.0
			_attach_hitbox(peg, Vector3(0.036, 0.030, 0.030), "peg", i, Vector3(side_sign * 0.010, 0.0, 0.0))
		_peg_posts.append(_guitar_inst.find_child("PegPost_%d" % i, true, false) as Node3D)

		var s_node := _guitar_inst.find_child("String_%d" % i, true, false) as Node3D
		_string_nodes.append(s_node)
		_string_base_x.append(s_node.position.x if s_node != null else 0.0)
		if s_node != null:
			_attach_hitbox(s_node, Vector3(0.011, 0.66, 0.020), "string", i)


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

	# Smooth camera framing & guitar orbit
	if _guitar_root != null:
		_guitar_root.rotation_degrees.y = lerpf(_guitar_root.rotation_degrees.y, _orbit_yaw, clampf(14.0 * delta, 0.0, 1.0))
		_guitar_root.rotation_degrees.x = lerpf(_guitar_root.rotation_degrees.x, _orbit_pitch, clampf(14.0 * delta, 0.0, 1.0))
	if _guitar_cam != null:
		var target_pos := _cam_target_look + Vector3(0.0, 0.02, _zoom_dist)
		_guitar_cam.position = _guitar_cam.position.lerp(target_pos, clampf(10.0 * delta, 0.0, 1.0))
		_guitar_cam.look_at(_cam_target_look)
	if _bridge_pivot != null:
		_bridge_pivot.rotation.x = lerpf(_bridge_pivot.rotation.x, _target_bridge_tilt, clampf(8.0 * delta, 0.0, 1.0))

	# Visible 3D string vibration!
	for i in range(mini(_string_nodes.size(), 6)):
		if _vibrate_timers[i] > 0.0:
			_vibrate_timers[i] = maxf(0.0, _vibrate_timers[i] - delta)
			var sn := _string_nodes[i]
			if sn != null:
				var amp := 0.0028 * (_vibrate_timers[i] / 1.1)
				sn.position.x = _string_base_x[i] + sin(Time.get_ticks_msec() * 0.085 + i) * amp
		elif i < _string_nodes.size() and _string_nodes[i] != null:
			_string_nodes[i].position.x = _string_base_x[i]

	if _active_highlight_timer > 0.0:
		_active_highlight_timer -= delta
		if _active_highlight_timer <= 0.0 and _selected_idx < _strings_data.size():
			_refresh_equation_card()

	_osc_phase += delta * 2.5
	_scope_ctrl.queue_redraw()


func _on_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if Input.is_key_pressed(KEY_CTRL):
				_turn_peg(_selected_idx, 1.5 if not Input.is_key_pressed(KEY_SHIFT) else 0.35)
			else:
				_zoom_dist = clampf(_zoom_dist - 0.08, 0.28, 1.85)
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if Input.is_key_pressed(KEY_CTRL):
				_turn_peg(_selected_idx, -1.5 if not Input.is_key_pressed(KEY_SHIFT) else -0.35)
			else:
				_zoom_dist = clampf(_zoom_dist + 0.08, 0.28, 1.85)
			return

		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = mb.pressed
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit := _raycast_guitar(mb.position)
				if not hit.is_empty():
					var kind := str(hit["kind"])
					var idx := int(hit["idx"])
					if kind == "peg":
						_selected_idx = idx
						_dragging_peg = idx
						_refresh_view()
						return
					elif kind == "string":
						_select_string(idx)
						return
				_orbiting = true
			else:
				if _dragging_peg >= 0:
					_pluck_current()
				_dragging_peg = -1
				_orbiting = false

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging_peg >= 0:
			var fine := 0.20 if Input.is_key_pressed(KEY_SHIFT) else 1.0
			var delta_c := clampf((mm.relative.x - mm.relative.y) * 0.22 * fine, -4.0, 4.0)
			if absf(delta_c) > 0.01:
				_turn_peg(_dragging_peg, delta_c)
			return
		if _orbiting:
			_orbit_yaw = clampf(_orbit_yaw + mm.relative.x * 0.45, -75.0, 75.0)
			_orbit_pitch = clampf(_orbit_pitch + mm.relative.y * 0.35, -35.0, 35.0)
			return
		var hover := _raycast_guitar(mm.position)
		if not hover.is_empty():
			var h_idx := int(hover["idx"])
			var n := str(_strings_data[h_idx]["note"]) if h_idx < _strings_data.size() else ""
			if hover["kind"] == "peg":
				_hover_lbl.text = "Peg %s: Click & drag to turn (Shift = fine) | Scroll to zoom" % n
			else:
				_hover_lbl.text = "String %s: Click to pluck & observe vibration" % n
		else:
			_hover_lbl.text = "Drag a 3D tuning peg to tune | Click a string to pluck | Drag body to rotate | Scroll to zoom"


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
	var to := from + _guitar_cam.project_ray_normal(scaled) * 5.0
	var space := _guitar_viewport.find_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var res := space.intersect_ray(q)
	if res.is_empty():
		return {}
	var col: Object = res.get("collider")
	if col != null and col.has_meta("tuner_kind"):
		return {"kind": col.get_meta("tuner_kind"), "idx": col.get_meta("tuner_idx")}
	return {}


func apply_server_state(data: Dictionary) -> void:
	if data.has("strings"):
		_strings_data = data["strings"]
	_all_in_tune = bool(data.get("all_in_tune", false))
	_floating_bridge = bool(data.get("floating_bridge", false))
	if _floating_bridge and not _strings_data.is_empty():
		var sum_c := 0.0
		for row in _strings_data:
			sum_c += float((row as Dictionary).get("cents", 0.0))
		var avg_c := sum_c / float(_strings_data.size())
		_target_bridge_tilt = clampf(avg_c * 0.0012, -0.14, 0.14)
	else:
		_target_bridge_tilt = 0.0
	_safeguard_lbl.text = str(data.get("safeguard_note", ""))
	_refresh_view()


func set_offline_message(msg: String) -> void:
	_safeguard_lbl.text = msg


func _on_prediction_choice(correct: bool) -> void:
	AudioManager.play_click()
	_prediction_answered = true
	if correct:
		_pred_feedback.text = "Correct! Tightening increases tension F, so f = (1/2L) * sqrt(F/mu) increases. Now zoom to the headstock and tune all 6 strings!"
		_pred_feedback.add_theme_color_override("font_color", Color(0.45, 0.94, 0.62))
	else:
		_pred_feedback.text = "Not quite—tightening raises tension F, which pulls the wave speed sqrt(F/mu) up and raises pitch f! Try turning a peg to observe it."
		_pred_feedback.add_theme_color_override("font_color", Color(0.98, 0.78, 0.42))
	_lesson_step = maxi(_lesson_step, 2)
	_equation_card.visible = true
	_set_camera_view("headstock")
	_update_coach_text()


func _select_string(idx: int) -> void:
	_selected_idx = clampi(idx, 0, 5)
	_pluck_current()
	_refresh_view()


func _pluck_current() -> void:
	if _selected_idx >= _strings_data.size():
		return
	var s: Dictionary = _strings_data[_selected_idx]
	_vibrate_timers[_selected_idx] = 1.1
	AudioManager.play_guitar_pluck(float(s.get("freq", 220.0)))
	if _lesson_step == 0:
		_lesson_step = 1
		_update_coach_text()


func _pluck_reference() -> void:
	if _selected_idx >= _strings_data.size():
		return
	var s: Dictionary = _strings_data[_selected_idx]
	AudioManager.play_guitar_pluck(float(s.get("f0", 220.0)))


func _turn_peg(idx: int, delta_cents: float) -> void:
	_selected_idx = clampi(idx, 0, 5)
	var step_rad := delta_cents * 0.05
	_peg_angles[_selected_idx] += step_rad
	if _selected_idx < _peg_nodes.size() and _peg_nodes[_selected_idx] != null:
		_peg_nodes[_selected_idx].rotate_object_local(Vector3.RIGHT, step_rad)
	if _selected_idx < _peg_posts.size() and _peg_posts[_selected_idx] != null:
		_peg_posts[_selected_idx].rotate_object_local(Vector3.UP, step_rad * 0.12)
	_tuned_any_peg = true
	_active_highlight_timer = 1.2
	if not _equation_card.visible and _prediction_answered:
		_equation_card.visible = true
	_update_coach_text()
	retune_requested.emit(_selected_idx, delta_cents)


func _update_coach_text() -> void:
	if _all_in_tune:
		_coach_label.text = "STEP 4: All 6 strings are within +-3.0 cents! Inspect the equation below, then click 'Complete Lesson!'."
	elif _lesson_step == 0:
		_coach_label.text = "STEP 1: Inspect your guitar in 3D and click any string (or press Space) to pluck it and observe its starting pitch."
	elif not _prediction_answered:
		_coach_label.text = "STEP 2: Answer Dr. Penkova's prediction check below before adjusting the tuning pegs."
	else:
		_coach_label.text = "STEP 3: Click & drag any 3D tuning peg on the headstock (Shift = fine) to bring all 6 strings into the green +-3.0 cent zone."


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
			_string_btns[i].modulate = Color(0.45, 0.95, 0.62) if in_tune else (Color(1.0, 0.90, 0.50) if i == _selected_idx else Color(0.86, 0.88, 0.92))

	if _selected_idx < _strings_data.size():
		var s: Dictionary = _strings_data[_selected_idx]
		var cents := float(s.get("cents", 0.0))
		var status := "IN TUNE" if bool(s.get("in_tune", false)) else ("SHARP +" if cents > 0 else "FLAT ")
		_note_lbl.text = "%s (%d/6 In Tune)  —  %s%.1f cents" % [str(s.get("note", "")), tuned_count, status if not bool(s.get("in_tune", false)) else "", cents]
		_freq_lbl.text = "Measured f = %.2f Hz   |   Target f0 = %.2f Hz" % [float(s.get("freq", 0.0)), float(s.get("f0", 0.0))]
		_telemetry_lbl.text = "Tension F = %.2f N   |   Length L = %.4f m   |   Linear Density mu = %.5f kg/m   |   Safeguard: +-500 cents" % [
			float(s.get("tension", 0.0)), float(s.get("L0", 0.628)), float(s.get("mu0", 0.001))
		]
		_bridge_lbl.text = "Floating Tremolo Bridge Active: tightening one string slightly pulls the bridge and shifts neighboring strings!" if _floating_bridge else ""
		_refresh_equation_card()
	_complete_btn.disabled = not _all_in_tune
	_update_coach_text()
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
	# Grid lines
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

	# Target reference waveform (dashed cyan look)
	for i in range(0, pts_target.size() - 1, 2):
		_scope_ctrl.draw_line(pts_target[i], pts_target[i + 1], Color(0.22, 0.78, 0.96, 0.65), 1.8)
	# Actual waveform (gold)
	_scope_ctrl.draw_polyline(pts_actual, Color(0.98, 0.80, 0.35), 2.2)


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
			_turn_peg(_selected_idx, -1.5 if not Input.is_key_pressed(KEY_SHIFT) else -0.3)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT:
			_turn_peg(_selected_idx, 1.5 if not Input.is_key_pressed(KEY_SHIFT) else 0.3)
			get_viewport().set_input_as_handled()
