extends Control

var _name_edit: LineEdit
var _preview_char: StylizedCharacter
var _preview_vp: SubViewport
var _preview_cam: Camera3D
var _anim_mode: String = "Idle"
var _cam_zoom: String = "body" # body | face
var _dragging_rot: bool = false
var _auto_spin: bool = true

var _tab_btns: Dictionary = {}
var _tab_pages: Dictionary = {}
var _active_tab: String = "body"
var _refresh_callbacks: Array[Callable] = []

const MODEL_STYLES: Array[Dictionary] = [
	{"id": "character_male_casual", "label": "Casual (M)"},
	{"id": "character_female_casual", "label": "Casual (F)"},
	{"id": "character_male_suit", "label": "Blazer (M)"},
	{"id": "character_female_suit", "label": "Blazer (F)"},
]

const HAIR_STYLES: Array[Dictionary] = [
	{"id": "default", "label": "Classic"},
	{"id": "quiff", "label": "Quiff"},
	{"id": "curly", "label": "Curly"},
	{"id": "long", "label": "Long"},
	{"id": "ponytail", "label": "Ponytail"},
	{"id": "buzz", "label": "Buzz"},
]

const BEARD_STYLES: Array[Dictionary] = [
	{"id": "none", "label": "Clean"},
	{"id": "short", "label": "Short Beard"},
	{"id": "goatee", "label": "Goatee"},
]

const HEADWEAR_STYLES: Array[Dictionary] = [
	{"id": "none", "label": "None"},
	{"id": "beanie", "label": "Beanie"},
	{"id": "cap", "label": "Cap"},
	{"id": "headphones", "label": "Headphones"},
]

const SKIN_OPTIONS: Array[Color] = [
	Color(0.97, 0.84, 0.75),
	Color(0.93, 0.77, 0.65),
	Color(0.87, 0.70, 0.57),
	Color(0.79, 0.60, 0.45),
	Color(0.70, 0.50, 0.36),
	Color(0.58, 0.40, 0.28),
	Color(0.45, 0.30, 0.21),
	Color(0.32, 0.21, 0.15),
]

const EYE_OPTIONS: Array[Color] = [
	Color(0.22, 0.14, 0.09),
	Color(0.42, 0.28, 0.14),
	Color(0.20, 0.46, 0.28),
	Color(0.18, 0.44, 0.72),
	Color(0.38, 0.44, 0.50),
	Color(0.58, 0.42, 0.16),
]

const HAIR_OPTIONS: Array[Color] = [
	Color(0.10, 0.09, 0.09),
	Color(0.24, 0.15, 0.10),
	Color(0.45, 0.26, 0.14),
	Color(0.76, 0.60, 0.28),
	Color(0.88, 0.82, 0.62),
	Color(0.62, 0.18, 0.14),
	Color(0.16, 0.26, 0.52),
	Color(0.52, 0.18, 0.42),
]

const JACKET_OPTIONS: Array[Color] = [
	Color(0.18, 0.34, 0.54),
	Color(0.48, 0.16, 0.18),
	Color(0.16, 0.42, 0.32),
	Color(0.18, 0.20, 0.24),
	Color(0.52, 0.36, 0.20),
	Color(0.36, 0.24, 0.48),
	Color(0.72, 0.68, 0.60),
	Color(0.12, 0.12, 0.14),
]

const SHIRT_OPTIONS: Array[Color] = [
	Color(0.90, 0.92, 0.94),
	Color(0.16, 0.18, 0.22),
	Color(0.88, 0.74, 0.34),
	Color(0.28, 0.56, 0.80),
	Color(0.78, 0.28, 0.32),
	Color(0.26, 0.62, 0.46),
	Color(0.56, 0.38, 0.68),
	Color(0.86, 0.50, 0.26),
]

const PANTS_OPTIONS: Array[Color] = [
	Color(0.16, 0.20, 0.28),
	Color(0.12, 0.13, 0.15),
	Color(0.26, 0.38, 0.56),
	Color(0.38, 0.34, 0.28),
	Color(0.24, 0.26, 0.24),
	Color(0.54, 0.48, 0.40),
]

const SHOE_OPTIONS: Array[Color] = [
	Color(0.10, 0.10, 0.12),
	Color(0.88, 0.89, 0.92),
	Color(0.42, 0.24, 0.14),
	Color(0.62, 0.16, 0.18),
	Color(0.18, 0.30, 0.52),
	Color(0.24, 0.25, 0.28),
]


func _ready() -> void:
	theme = AcademyTheme.shared_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Studio gradient backdrop
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color("#192536"), Color("#0b1018")])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.70, 0.45)
	gtex.fill_to = Vector2(0.05, 0.95)
	bg.texture = gtex
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	margin.add_child(hbox)

	# LEFT PANEL: Sleek Tabbed Character Studio
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(470, 0)
	var lp_st := StyleBoxFlat.new()
	lp_st.bg_color = Color(0.07, 0.10, 0.16, 0.92)
	lp_st.border_color = Color(0.22, 0.34, 0.50, 0.85)
	lp_st.set_border_width_all(1)
	lp_st.set_corner_radius_all(14)
	lp_st.content_margin_left = 20
	lp_st.content_margin_right = 20
	lp_st.content_margin_top = 18
	lp_st.content_margin_bottom = 18
	left_panel.add_theme_stylebox_override("panel", lp_st)
	hbox.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	left_panel.add_child(lv)

	# Header + Randomize
	var hdr := HBoxContainer.new()
	lv.add_child(hdr)
	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_col)
	var is_wardrobe := bool(GameState.get_meta("return_to_world", false))
	var eyebrow := Label.new()
	eyebrow.text = "APARTMENT 4B WARDROBE  ·  BUDGET: $%d" % GameState.credits if is_wardrobe else "CHARACTER STUDIO"
	eyebrow.add_theme_font_size_override("font_size", 11)
	eyebrow.add_theme_color_override("font_color", AcademyTheme.GOLD)
	title_col.add_child(eyebrow)
	var title := Label.new()
	title.text = "Outfits & Appearance" if is_wardrobe else "Create Yourself"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", AcademyTheme.TEXT)
	title_col.add_child(title)

	var rand_btn := Button.new()
	rand_btn.text = "Randomize"
	rand_btn.custom_minimum_size = Vector2(108, 36)
	rand_btn.pressed.connect(_on_randomize)
	hdr.add_child(rand_btn)

	# Name field
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	lv.add_child(name_row)
	var nl := Label.new()
	nl.text = "Name:"
	nl.add_theme_font_size_override("font_size", 14)
	nl.add_theme_color_override("font_color", Color("#b8cbe0"))
	name_row.add_child(nl)
	_name_edit = LineEdit.new()
	_name_edit.text = GameState.player_name
	_name_edit.placeholder_text = "Enter your name..."
	_name_edit.max_length = 22
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(0, 34)
	name_row.add_child(_name_edit)

	# Category Tabs
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	lv.add_child(tab_bar)
	for pair in [["body", "Body & Face"], ["hair", "Hair & Beard"], ["outfit", "Outfit"], ["gear", "Gear"]]:
		var tid := str(pair[0])
		var tb := Button.new()
		tb.text = str(pair[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 34)
		tb.pressed.connect(func() -> void:
			AudioManager.play_click()
			_switch_tab(tid)
		)
		tab_bar.add_child(tb)
		_tab_btns[tid] = tb

	# Scrollable tab body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(scroll)

	var pages_host := VBoxContainer.new()
	pages_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages_host)

	_build_body_tab(pages_host)
	_build_hair_tab(pages_host)
	_build_outfit_tab(pages_host)
	_build_gear_tab(pages_host)
	_switch_tab("body")

	# Sticky Bottom CTA Bar
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	lv.add_child(foot)

	var back_btn := Button.new()
	back_btn.text = "Return Home" if bool(GameState.get_meta("return_to_world", false)) else "Back"
	back_btn.custom_minimum_size = Vector2(115, 44)
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		if bool(GameState.get_meta("return_to_world", false)):
			GameState.set_meta("return_to_world", false)
			get_tree().change_scene_to_file("res://scenes/main.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	foot.add_child(back_btn)

	var start_btn := Button.new()
	start_btn.text = "Save Outfit & Return" if bool(GameState.get_meta("return_to_world", false)) else "Wake Up & Begin"
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.custom_minimum_size = Vector2(0, 44)
	var cta_st := StyleBoxFlat.new()
	cta_st.bg_color = Color("#1e5b47")
	cta_st.border_color = AcademyTheme.EMERALD
	cta_st.set_border_width_all(1)
	cta_st.set_corner_radius_all(8)
	start_btn.add_theme_stylebox_override("normal", cta_st)
	start_btn.pressed.connect(_on_begin)
	foot.add_child(start_btn)

	# RIGHT PANEL: 3D Turntable Stage
	var stage_panel := PanelContainer.new()
	stage_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sp_st := StyleBoxFlat.new()
	sp_st.bg_color = Color(0.05, 0.08, 0.13, 0.72)
	sp_st.border_color = Color(0.20, 0.30, 0.44, 0.75)
	sp_st.set_border_width_all(1)
	sp_st.set_corner_radius_all(14)
	stage_panel.add_theme_stylebox_override("panel", sp_st)
	hbox.add_child(stage_panel)

	var stage_overlay := Control.new()
	stage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_panel.add_child(stage_overlay)

	var vpc := SubViewportContainer.new()
	vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vpc.stretch = true
	stage_overlay.add_child(vpc)
	vpc.gui_input.connect(_on_stage_gui_input)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	vpc.add_child(vp)
	_build_preview_scene(vp)

	# Floating top-right drag hint
	var hint := Label.new()
	hint.text = "Drag character to rotate"
	hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint.offset_left = -220
	hint.offset_top = 14
	hint.offset_right = -18
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("#8ca5c2"))
	stage_overlay.add_child(hint)

	# Floating bottom stage controls (Camera Zoom + Pose)
	var ctrl_bar := HBoxContainer.new()
	ctrl_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ctrl_bar.offset_top = -54
	ctrl_bar.offset_bottom = -14
	ctrl_bar.offset_left = 18
	ctrl_bar.offset_right = -18
	ctrl_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl_bar.add_theme_constant_override("separation", 8)
	stage_overlay.add_child(ctrl_bar)

	for zp in [["body", "Full Body"], ["face", "Face Close-Up"]]:
		var zid := str(zp[0])
		var zb := Button.new()
		zb.text = str(zp[1])
		zb.custom_minimum_size = Vector2(118, 34)
		zb.pressed.connect(func() -> void:
			AudioManager.play_click()
			_set_camera_zoom(zid)
		)
		ctrl_bar.add_child(zb)

	var sep := VSeparator.new()
	ctrl_bar.add_child(sep)

	for anim_name in ["Idle", "Walk", "Talk"]:
		var ab := Button.new()
		ab.text = anim_name
		ab.custom_minimum_size = Vector2(74, 34)
		ab.pressed.connect(func() -> void:
			AudioManager.play_click()
			_anim_mode = anim_name
			if _preview_char != null:
				_preview_char.play_anim(anim_name)
		)
		ctrl_bar.add_child(ab)

	_refresh_all_selections()


func _make_tab_page(parent: VBoxContainer, tid: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	parent.add_child(v)
	_tab_pages[tid] = v
	return v


func _switch_tab(tid: String) -> void:
	_active_tab = tid
	for k in _tab_pages:
		(_tab_pages[k] as Control).visible = (k == tid)
	for k in _tab_btns:
		var b := _tab_btns[k] as Button
		var st := StyleBoxFlat.new()
		var active: bool = (str(k) == tid)
		st.bg_color = Color("#1e3654") if active else Color(0.10, 0.14, 0.21, 0.90)
		st.border_color = AcademyTheme.CYAN if active else Color(0.22, 0.30, 0.42, 0.70)
		st.set_border_width_all(1)
		st.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	if tid in ["hair", "gear"]:
		_set_camera_zoom("face")
	elif tid == "outfit":
		_set_camera_zoom("body")


func _build_body_tab(parent: VBoxContainer) -> void:
	var v := _make_tab_page(parent, "body")
	_add_choice_grid(v, "Body Silhouette & Outfit Base", MODEL_STYLES, 2,
		func() -> String: return GameState.player_model_style,
		func(id: String) -> void:
			GameState.player_model_style = id
			_rebuild_preview_char()
	)
	_add_slider_row(v, "Height", 0.90, 1.12, GameState.player_height, func(val: float) -> void:
		GameState.player_height = val
		_sync_preview_profile()
	)
	_add_slider_row(v, "Build / Shoulders", 0.90, 1.15, GameState.player_build, func(val: float) -> void:
		GameState.player_build = val
		_sync_preview_profile()
	)
	_add_swatch_grid(v, "Skin Tone", SKIN_OPTIONS,
		func() -> Color: return GameState.skin_color,
		func(c: Color) -> void:
			GameState.skin_color = c
			_sync_preview_profile()
	)
	_add_swatch_grid(v, "Eye Color", EYE_OPTIONS,
		func() -> Color: return GameState.eye_color,
		func(c: Color) -> void:
			GameState.eye_color = c
			_sync_preview_profile()
	)


func _build_hair_tab(parent: VBoxContainer) -> void:
	var v := _make_tab_page(parent, "hair")
	_add_choice_grid(v, "Hairstyle", HAIR_STYLES, 3,
		func() -> String: return GameState.hair_style,
		func(id: String) -> void:
			GameState.hair_style = id
			_sync_preview_profile()
	)
	_add_swatch_grid(v, "Hair Color", HAIR_OPTIONS,
		func() -> Color: return GameState.hair_color,
		func(c: Color) -> void:
			GameState.hair_color = c
			_sync_preview_profile()
	)
	_add_choice_grid(v, "Facial Hair", BEARD_STYLES, 3,
		func() -> String: return GameState.facial_hair,
		func(id: String) -> void:
			GameState.facial_hair = id
			_sync_preview_profile()
	)


func _build_outfit_tab(parent: VBoxContainer) -> void:
	var v := _make_tab_page(parent, "outfit")
	_add_section_label(v, "Laboratory Clothing (Free for AME 310)")
	var lab_btn := CheckButton.new()
	lab_btn.text = "Equip AME 310 Lab Coat (FREE)"
	lab_btn.button_pressed = GameState.wearing_lab_coat
	lab_btn.toggled.connect(func(on: bool) -> void:
		AudioManager.play_click()
		GameState.wearing_lab_coat = on
		_rebuild_preview_char()
	)
	v.add_child(lab_btn)

	_add_section_label(v, "Outfit Presets (Budget: $%d)" % GameState.credits)
	var presets: Array[Dictionary] = [
		{"id": "basic_tee", "label": "Campus Casual (Free)", "cost": 0, "lab": false, "jacket": Color(0.18, 0.34, 0.54), "shirt": Color(0.90, 0.92, 0.94), "pants": Color(0.16, 0.20, 0.28)},
		{"id": "lab_coat_free", "label": "Lab Ready (Free)", "cost": 0, "lab": true, "jacket": Color(0.94, 0.94, 0.93), "shirt": Color(0.28, 0.56, 0.80), "pants": Color(0.16, 0.20, 0.28)},
		{"id": "studio_hoodie", "label": "Studio Hoodie ($45)", "cost": 45, "lab": false, "jacket": Color(0.16, 0.42, 0.32), "shirt": Color(0.16, 0.18, 0.22), "pants": Color(0.24, 0.26, 0.24)},
		{"id": "viterbi_blazer", "label": "Viterbi Cardinal ($95)", "cost": 95, "lab": false, "jacket": Color(0.58, 0.14, 0.14), "shirt": Color(0.94, 0.92, 0.88), "pants": Color(0.12, 0.13, 0.15)},
		{"id": "encore_black", "label": "Stage Encore ($120)", "cost": 120, "lab": false, "jacket": Color(0.12, 0.12, 0.14), "shirt": Color(0.48, 0.16, 0.18), "pants": Color(0.10, 0.10, 0.12)},
	]
	var pgrid := GridContainer.new()
	pgrid.columns = 2
	pgrid.add_theme_constant_override("h_separation", 8)
	pgrid.add_theme_constant_override("v_separation", 8)
	v.add_child(pgrid)
	for pr in presets:
		var pb := Button.new()
		var owned := GameState.owns_clothing(str(pr["id"]))
		pb.text = ("%s ✓" % str(pr["label"]).split(" (")[0]) if owned else str(pr["label"])
		pb.custom_minimum_size = Vector2(0, 34)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.pressed.connect(func() -> void:
			AudioManager.play_click()
			var cid := str(pr["id"])
			if not GameState.owns_clothing(cid):
				if not GameState.purchase_clothing(cid, int(pr["cost"]), str(pr["label"]).split(" (")[0]):
					return
				pb.text = "%s ✓" % str(pr["label"]).split(" (")[0]
			GameState.wearing_lab_coat = bool(pr["lab"])
			GameState.jacket_color = pr["jacket"]
			GameState.shirt_color = pr["shirt"]
			GameState.pants_color = pr["pants"]
			GameState.equipped_outfit_name = str(pr["label"]).split(" (")[0]
			lab_btn.button_pressed = GameState.wearing_lab_coat
			_rebuild_preview_char()
		)
		pgrid.add_child(pb)

	_add_swatch_grid(v, "Jacket / Outerwear", JACKET_OPTIONS,
		func() -> Color: return GameState.jacket_color,
		func(c: Color) -> void:
			GameState.jacket_color = c
			_sync_preview_profile()
	)
	_add_swatch_grid(v, "Shirt / Tee", SHIRT_OPTIONS,
		func() -> Color: return GameState.shirt_color,
		func(c: Color) -> void:
			GameState.shirt_color = c
			_sync_preview_profile()
	)
	_add_swatch_grid(v, "Pants / Jeans", PANTS_OPTIONS,
		func() -> Color: return GameState.pants_color,
		func(c: Color) -> void:
			GameState.pants_color = c
			_sync_preview_profile()
	)
	_add_swatch_grid(v, "Shoes", SHOE_OPTIONS,
		func() -> Color: return GameState.shoes_color,
		func(c: Color) -> void:
			GameState.shoes_color = c
			_sync_preview_profile()
	)


func _build_gear_tab(parent: VBoxContainer) -> void:
	var v := _make_tab_page(parent, "gear")
	_add_choice_grid(v, "Eyewear", [{"id": "off", "label": "No Glasses"}, {"id": "on", "label": "Glasses"}], 2,
		func() -> String: return "on" if GameState.player_glasses else "off",
		func(id: String) -> void:
			GameState.player_glasses = (id == "on")
			_sync_preview_profile()
	)
	_add_choice_grid(v, "Headwear & Audio", HEADWEAR_STYLES, 2,
		func() -> String: return GameState.headwear,
		func(id: String) -> void:
			GameState.headwear = id
			_sync_preview_profile()
	)


func _add_section_label(parent: VBoxContainer, txt: String) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color("#c6d6ea"))
	parent.add_child(l)


func _add_choice_grid(parent: VBoxContainer, label: String, items: Array[Dictionary], cols: int, getter: Callable, setter: Callable) -> void:
	_add_section_label(parent, label)
	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	var btns: Array[Dictionary] = []
	for item in items:
		var id := str(item["id"])
		var b := Button.new()
		b.text = str(item["label"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			setter.call(id)
			_refresh_all_selections()
		)
		grid.add_child(b)
		btns.append({"id": id, "btn": b})
	_refresh_callbacks.append(func() -> void:
		var cur := str(getter.call())
		for entry in btns:
			var b := entry["btn"] as Button
			var active := (str(entry["id"]) == cur)
			var st := StyleBoxFlat.new()
			st.bg_color = Color("#243b55") if active else Color(0.11, 0.15, 0.22)
			st.border_color = AcademyTheme.GOLD if active else Color(0.24, 0.32, 0.44)
			st.set_border_width_all(2 if active else 1)
			st.set_corner_radius_all(8)
			b.add_theme_stylebox_override("normal", st)
			b.add_theme_stylebox_override("hover", st)
	)


func _add_swatch_grid(parent: VBoxContainer, label: String, colors: Array[Color], getter: Callable, setter: Callable) -> void:
	_add_section_label(parent, label)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	parent.add_child(flow)
	var btns: Array[Dictionary] = []
	for c in colors:
		var b := Button.new()
		b.custom_minimum_size = Vector2(40, 32)
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			setter.call(c)
			_refresh_all_selections()
		)
		flow.add_child(b)
		btns.append({"col": c, "btn": b})
	_refresh_callbacks.append(func() -> void:
		var cur: Color = getter.call()
		for entry in btns:
			var col: Color = entry["col"]
			var b := entry["btn"] as Button
			var active := cur.is_equal_approx(col)
			var st := StyleBoxFlat.new()
			st.bg_color = col
			st.border_color = AcademyTheme.GOLD if active else Color(0.22, 0.28, 0.36)
			st.set_border_width_all(3 if active else 1)
			st.set_corner_radius_all(10)
			b.add_theme_stylebox_override("normal", st)
			b.add_theme_stylebox_override("hover", st)
	)


func _add_slider_row(parent: VBoxContainer, label: String, min_v: float, max_v: float, cur_v: float, setter: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(130, 0)
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color("#c6d6ea"))
	row.add_child(l)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = 0.01
	sl.value = cur_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sl)
	var vl := Label.new()
	vl.text = "%.0f%%" % (cur_v * 100.0)
	vl.custom_minimum_size = Vector2(46, 0)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.add_theme_font_size_override("font_size", 12)
	vl.add_theme_color_override("font_color", AcademyTheme.CYAN)
	row.add_child(vl)
	sl.value_changed.connect(func(v: float) -> void:
		vl.text = "%.0f%%" % (v * 100.0)
		setter.call(v)
	)


func _refresh_all_selections() -> void:
	for cb in _refresh_callbacks:
		cb.call()


func _on_randomize() -> void:
	AudioManager.play_click()
	GameState.player_model_style = str(MODEL_STYLES[randi() % MODEL_STYLES.size()]["id"])
	GameState.hair_style = str(HAIR_STYLES[randi() % HAIR_STYLES.size()]["id"])
	GameState.facial_hair = str(BEARD_STYLES[randi() % BEARD_STYLES.size()]["id"]) if not GameState.player_model_style.contains("female") else "none"
	GameState.headwear = str(HEADWEAR_STYLES[randi() % HEADWEAR_STYLES.size()]["id"])
	GameState.player_glasses = (randi() % 3 == 0)
	GameState.skin_color = SKIN_OPTIONS[randi() % SKIN_OPTIONS.size()]
	GameState.eye_color = EYE_OPTIONS[randi() % EYE_OPTIONS.size()]
	GameState.hair_color = HAIR_OPTIONS[randi() % HAIR_OPTIONS.size()]
	GameState.jacket_color = JACKET_OPTIONS[randi() % JACKET_OPTIONS.size()]
	GameState.shirt_color = SHIRT_OPTIONS[randi() % SHIRT_OPTIONS.size()]
	GameState.pants_color = PANTS_OPTIONS[randi() % PANTS_OPTIONS.size()]
	GameState.shoes_color = SHOE_OPTIONS[randi() % SHOE_OPTIONS.size()]
	_rebuild_preview_char()
	_refresh_all_selections()


func _sync_preview_profile() -> void:
	if _preview_char != null:
		_preview_char.apply_custom_profile(
			GameState.hair_style,
			GameState.facial_hair,
			GameState.headwear,
			GameState.player_glasses,
			GameState.skin_color,
			GameState.hair_color,
			GameState.jacket_color,
			GameState.shirt_color,
			GameState.pants_color,
			GameState.shoes_color,
			GameState.eye_color,
			GameState.player_height,
			GameState.player_build
		)


func _set_camera_zoom(mode: String) -> void:
	_cam_zoom = mode
	if _preview_cam == null:
		return
	var target_pos := Vector3(0.0, 1.62 * GameState.player_height, 1.05) if mode == "face" else Vector3(0.0, 1.05, 2.70)
	var tw := create_tween()
	tw.tween_property(_preview_cam, "position", target_pos, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_stage_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging_rot = event.pressed
		if event.pressed:
			_auto_spin = false
	elif event is InputEventMouseMotion and _dragging_rot and _preview_char != null:
		_preview_char.rotate_y(event.relative.x * 0.012)


func _build_preview_scene(vp: SubViewport) -> void:
	_preview_vp = vp
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.09, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.82, 0.94)
	e.ambient_light_energy = 0.72
	env.environment = e
	vp.add_child(env)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-32, 35, 0)
	key_light.light_energy = 1.25
	vp.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-18, -145, 0)
	rim_light.light_color = Color(0.45, 0.82, 1.0)
	rim_light.light_energy = 0.85
	vp.add_child(rim_light)

	# Circular studio turntable pedestal
	var ped := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.62
	cm.bottom_radius = 0.68
	cm.height = 0.08
	ped.mesh = cm
	ped.position = Vector3(0.0, -0.04, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.11, 0.15, 0.22)
	pmat.roughness = 0.35
	pmat.metallic = 0.45
	ped.material_override = pmat
	vp.add_child(ped)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.60
	rm.outer_radius = 0.64
	ring.mesh = rm
	ring.position = Vector3(0.0, 0.005, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = AcademyTheme.GOLD
	rmat.emission_enabled = true
	rmat.emission = AcademyTheme.GOLD
	rmat.emission_energy_multiplier = 1.4
	ring.material_override = rmat
	vp.add_child(ring)

	_preview_cam = Camera3D.new()
	_preview_cam.position = Vector3(0.0, 1.05, 2.70)
	vp.add_child(_preview_cam)
	_preview_cam.look_at(Vector3(0.0, 0.96, 0.0))

	_rebuild_preview_char()


func _rebuild_preview_char() -> void:
	if _preview_vp == null:
		return
	var yaw := 0.25
	if _preview_char != null:
		yaw = _preview_char.rotation.y
		_preview_char.queue_free()
	_preview_char = StylizedCharacter.new()
	_preview_char.rotation.y = yaw
	_preview_vp.add_child(_preview_char)
	_preview_char.setup(
		GameState.skin_color,
		GameState.hair_color,
		Color(0.94, 0.94, 0.93) if GameState.wearing_lab_coat else GameState.jacket_color,
		GameState.shirt_color,
		GameState.pants_color,
		GameState.shoes_color,
		null,
		"res://assets/models/%s.glb" % GameState.player_model_style,
		GameState.player_glasses,
		"lab_coat" if GameState.wearing_lab_coat else ""
	)
	_sync_preview_profile()
	_preview_char.play_anim(_anim_mode)


func _process(delta: float) -> void:
	if _preview_char != null and _auto_spin and not _dragging_rot and not GameState.reduced_motion:
		_preview_char.rotate_y(delta * 0.36)


func _on_begin() -> void:
	AudioManager.play_click()
	var n := _name_edit.text.strip_edges()
	GameState.player_name = n if not n.is_empty() else "Alex"
	if bool(GameState.get_meta("return_to_world", false)):
		GameState.set_meta("return_to_world", false)
		GameState.save_game()
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return
	GameState.reset_new_game()
	GameState.spawn_in_bed = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")
