extends Control

var _name_edit: LineEdit
var _preview_char: StylizedCharacter
var _preview_vp: SubViewport
var _anim_mode: String = "Idle"

const MODEL_STYLES: Array[Dictionary] = [
	{"id": "character_male_casual", "label": "Casual (M)"},
	{"id": "character_female_casual", "label": "Casual (F)"},
	{"id": "character_female_suit", "label": "Blazer (F)"},
	{"id": "character_male_suit", "label": "Blazer (M)"},
]

const SKIN_OPTIONS: Array[Color] = [
	Color(0.95, 0.80, 0.69),
	Color(0.87, 0.70, 0.57),
	Color(0.72, 0.53, 0.39),
	Color(0.49, 0.33, 0.24),
]
const HAIR_OPTIONS: Array[Color] = [
	Color(0.14, 0.11, 0.09),
	Color(0.42, 0.26, 0.14),
	Color(0.78, 0.62, 0.30),
	Color(0.62, 0.18, 0.14),
]
const JACKET_OPTIONS: Array[Color] = [
	Color(0.18, 0.34, 0.54),
	Color(0.48, 0.16, 0.18),
	Color(0.16, 0.42, 0.32),
	Color(0.20, 0.22, 0.26),
]
const SHIRT_OPTIONS: Array[Color] = [
	Color(0.88, 0.90, 0.92),
	Color(0.20, 0.22, 0.26),
	Color(0.88, 0.74, 0.34),
	Color(0.32, 0.58, 0.80),
]


func _ready() -> void:
	theme = AcademyTheme.shared_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.09, 0.14)
	add_child(bg)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 24)
	add_child(hbox)

	var left_pad := MarginContainer.new()
	left_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_pad.add_theme_constant_override("margin_left", 48)
	left_pad.add_theme_constant_override("margin_top", 38)
	left_pad.add_theme_constant_override("margin_bottom", 38)
	hbox.add_child(left_pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 11)
	left_pad.add_child(vbox)

	var title := Label.new()
	title.text = "Create Your Engineering Student"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.42))
	vbox.add_child(title)

	var nl := Label.new()
	nl.text = "Student Name"
	vbox.add_child(nl)

	_name_edit = LineEdit.new()
	_name_edit.text = GameState.player_name
	_name_edit.max_length = 22
	_name_edit.custom_minimum_size = Vector2(280, 36)
	vbox.add_child(_name_edit)

	var style_lbl := Label.new()
	style_lbl.text = "Character Silhouette / Outfit"
	vbox.add_child(style_lbl)
	var style_row := HBoxContainer.new()
	style_row.add_theme_constant_override("separation", 8)
	vbox.add_child(style_row)
	for st_info in MODEL_STYLES:
		var sb := Button.new()
		sb.text = str(st_info["label"])
		var mid := str(st_info["id"])
		sb.pressed.connect(func() -> void:
			AudioManager.play_click()
			GameState.player_model_style = mid
			_rebuild_preview_char()
		)
		style_row.add_child(sb)

	_add_swatch_row(vbox, "Skin Tone", SKIN_OPTIONS, func(c: Color) -> void:
		GameState.skin_color = c
		_sync_preview_colors()
	)
	_add_swatch_row(vbox, "Hair Color", HAIR_OPTIONS, func(c: Color) -> void:
		GameState.hair_color = c
		_sync_preview_colors()
	)
	_add_swatch_row(vbox, "Jacket Style", JACKET_OPTIONS, func(c: Color) -> void:
		GameState.jacket_color = c
		_sync_preview_colors()
	)
	_add_swatch_row(vbox, "Shirt Color", SHIRT_OPTIONS, func(c: Color) -> void:
		GameState.shirt_color = c
		_sync_preview_colors()
	)

	var anim_row := HBoxContainer.new()
	anim_row.add_theme_constant_override("separation", 10)
	vbox.add_child(anim_row)
	for anim_name in ["Idle", "Walk", "Talk"]:
		var ab := Button.new()
		ab.text = "Pose: %s" % anim_name
		ab.pressed.connect(func() -> void:
			AudioManager.play_click()
			_anim_mode = anim_name
			if _preview_char != null:
				_preview_char.play_anim(anim_name)
		)
		anim_row.add_child(ab)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var start_btn := Button.new()
	start_btn.text = "Begin Adventure"
	start_btn.custom_minimum_size = Vector2(200, 46)
	start_btn.pressed.connect(_on_begin)
	btn_row.add_child(start_btn)

	var back_btn := Button.new()
	back_btn.text = "Back"
	back_btn.custom_minimum_size = Vector2(110, 46)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_row.add_child(back_btn)

	var vpc := SubViewportContainer.new()
	vpc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vpc.stretch = true
	hbox.add_child(vpc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)

	_build_preview_scene(vp)


func _sync_preview_colors() -> void:
	if _preview_char != null:
		_preview_char.apply_colors(
			GameState.skin_color,
			GameState.hair_color,
			GameState.jacket_color,
			GameState.shirt_color
		)


func _add_swatch_row(parent: VBoxContainer, label: String, colors: Array[Color], cb: Callable) -> void:
	var l := Label.new()
	l.text = label
	parent.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	for c in colors:
		var b := Button.new()
		b.custom_minimum_size = Vector2(44, 32)
		var st := StyleBoxFlat.new()
		st.bg_color = c
		st.corner_radius_top_left = 6
		st.corner_radius_top_right = 6
		st.corner_radius_bottom_left = 6
		st.corner_radius_bottom_right = 6
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			cb.call(c)
		)
		row.add_child(b)


func _build_preview_scene(vp: SubViewport) -> void:
	_preview_vp = vp
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.12, 0.18)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.80, 0.85, 0.94)
	e.ambient_light_energy = 0.95
	env.environment = e
	vp.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-32, 35, 0)
	vp.add_child(light)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.08, 2.75)
	vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.92, 0.0))

	_rebuild_preview_char()


func _rebuild_preview_char() -> void:
	if _preview_vp == null:
		return
	var yaw := 0.0
	if _preview_char != null:
		yaw = _preview_char.rotation.y
		_preview_char.queue_free()
	_preview_char = StylizedCharacter.new()
	_preview_char.rotation.y = yaw
	_preview_vp.add_child(_preview_char)
	_preview_char.setup(
		GameState.skin_color,
		GameState.hair_color,
		GameState.jacket_color,
		GameState.shirt_color,
		Color(0.16, 0.19, 0.25),
		Color(0.10, 0.10, 0.12),
		null,
		"res://assets/models/%s.glb" % GameState.player_model_style,
		false
	)
	_preview_char.play_anim(_anim_mode)


func _process(delta: float) -> void:
	if _preview_char != null:
		_preview_char.rotate_y(delta * 0.55)


func _on_begin() -> void:
	AudioManager.play_click()
	var n := _name_edit.text.strip_edges()
	GameState.player_name = n if not n.is_empty() else "Alex"
	GameState.reset_new_game()
	GameState.spawn_in_bed = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")
