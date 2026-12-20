extends Control

var _name_edit: LineEdit
var _preview_root: Node3D
var _head_mat: StandardMaterial3D
var _hair_mat: StandardMaterial3D
var _jacket_mat: StandardMaterial3D
var _shirt_mat: StandardMaterial3D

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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.09, 0.14)
	add_child(bg)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 24)
	add_child(hbox)

	# Left: Customization Controls
	var left_pad := MarginContainer.new()
	left_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_pad.add_theme_constant_override("margin_left", 48)
	left_pad.add_theme_constant_override("margin_top", 40)
	left_pad.add_theme_constant_override("margin_bottom", 40)
	hbox.add_child(left_pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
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

	_add_swatch_row(vbox, "Skin Tone", SKIN_OPTIONS, func(c: Color) -> void:
		GameState.skin_color = c
		_head_mat.albedo_color = c
	)
	_add_swatch_row(vbox, "Hair Color", HAIR_OPTIONS, func(c: Color) -> void:
		GameState.hair_color = c
		_hair_mat.albedo_color = c
	)
	_add_swatch_row(vbox, "Jacket Style", JACKET_OPTIONS, func(c: Color) -> void:
		GameState.jacket_color = c
		_jacket_mat.albedo_color = c
	)
	_add_swatch_row(vbox, "Shirt Color", SHIRT_OPTIONS, func(c: Color) -> void:
		GameState.shirt_color = c
		_shirt_mat.albedo_color = c
	)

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

	# Right: 3D Live Character Preview
	var vpc := SubViewportContainer.new()
	vpc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vpc.stretch = true
	hbox.add_child(vpc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)

	_build_preview_scene(vp)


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
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.12, 0.18)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.80, 0.90)
	e.ambient_light_energy = 0.9
	env.environment = e
	vp.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 35, 0)
	vp.add_child(light)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.15, 2.55)
	vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.95, 0.0))

	_preview_root = Node3D.new()
	vp.add_child(_preview_root)

	_head_mat = _std_mat(GameState.skin_color)
	_hair_mat = _std_mat(GameState.hair_color)
	_jacket_mat = _std_mat(GameState.jacket_color)
	_shirt_mat = _std_mat(GameState.shirt_color)
	var jeans := _std_mat(Color(0.16, 0.20, 0.28))

	_add_part(Vector3(0.42, 0.78, 0.22), Vector3(0, 0.39, 0), jeans)
	_add_part(Vector3(0.50, 0.62, 0.26), Vector3(0, 1.09, 0), _jacket_mat)
	_add_part(Vector3(0.22, 0.54, 0.27), Vector3(0, 1.10, 0.01), _shirt_mat)
	_add_sphere(0.17, Vector3(0, 1.58, 0), _head_mat)
	_add_part(Vector3(0.36, 0.14, 0.36), Vector3(0, 1.71, -0.02), _hair_mat)


func _std_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	return m


func _add_part(sz: Vector3, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	_preview_root.add_child(mi)


func _add_sphere(r: float, pos: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	_preview_root.add_child(mi)


func _process(delta: float) -> void:
	if _preview_root != null:
		_preview_root.rotate_y(delta * 0.75)


func _on_begin() -> void:
	AudioManager.play_click()
	var n := _name_edit.text.strip_edges()
	GameState.player_name = n if not n.is_empty() else "Alex"
	GameState.reset_new_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
