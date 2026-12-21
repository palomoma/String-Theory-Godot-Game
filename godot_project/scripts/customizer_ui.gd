class_name GuitarCustomizerUI
extends PanelContainer

signal closed
signal build_purchased(spec: Dictionary)
signal build_applied(spec: Dictionary)

const CATEGORIES: Array[Dictionary] = [
	{"id": "body_finish", "label": "Body & Finish"},
	{"id": "neck_tuners", "label": "Neck & Tuners"},
	{"id": "bridge_nut", "label": "Bridge & Nut"},
	{"id": "strings", "label": "Strings"},
]

const OPTION_NOTES: Dictionary = {
	"body": {
		"lp": "24.75\" shorter scale: slightly lower string tension and softer feel at standard pitch.",
		"strat": "25.50\" scale: higher tension and brighter snap; classic double-cut ergonomics.",
		"tele": "25.50\" scale: crisp attack and firm tension feel on a classic slab body.",
		"superstrat": "25.50\" contoured scale: fast upper-fret access built for modern trem/locking rigs.",
		"flyingv": "24.75\" lightweight body: shorter scale length for easier bends and strong mids.",
	},
	"neck": {
		"mahogany": "CTE 5.0 ppm/K. Classic warm wood; expands slightly more in heat than composite necks.",
		"maple": "CTE 4.2 ppm/K. Bright, stiff hardwood with moderate thermal expansion.",
		"roasted": "CTE 3.1 ppm/K. Kiln-treated for lower moisture shift and improved thermal stability.",
		"carbon": "CTE 1.4 ppm/K. Ultra-stiff aerospace composite; resists neck warping in heat and cold.",
	},
	"tuners": {
		"standard_tuners": "14:1 gear ratio. Reliable die-cast posts; normal turn sensitivity during tuning.",
		"locking_tuners": "18:1 locking ratio. Clamps string tail for fewer wraps and finer pitch control.",
	},
	"bridge": {
		"tom": "Fixed Tune-O-Matic. Adjusting one string leaves the other five strings isolated.",
		"hardtail": "Fixed string-through bridge. Isolated tuning and direct energy transfer into the body.",
		"trem": "Floating 2-point tremolo. Adjusting one string tilts the bridge and shifts the others.",
		"floyd": "Floating Floyd Rose with fine tuners. Cross-coupled tension; pair with a locking nut.",
		"evertune": "Evertune constant-tension spring saddle! Zone 2 mechanically cancels small thermal & bending pitch drift.",
	},
	"nut": {
		"open_nut": "Standard slotted nut. Tune directly at headstock pegs; slight friction under tension swings.",
		"roller_nut": "LSR roller bearings cut nut friction by ~75% so strings return smoothly after bends.",
		"locking_nut": "Locks strings at the nut. When clamped, use Floyd fine tuners or release the clamp to tune.",
	},
	"str_mat": {
		"nickel_steel": "CTE 11.5 ppm/K. Familiar electric tone; noticeably drifts under big temperature swings.",
		"stainless": "CTE 14.5 ppm/K. Bright and crisp, but highest thermal expansion & pitch drift of the set.",
		"titanium": "CTE 8.6 ppm/K. Lower drift than steel with balanced sustain and corrosion resistance.",
		"invar": "CTE 2.0 ppm/K. Aerospace nickel-iron alloy; minimal thermal pitch drift in heat or cold.",
	},
	"gauge": {
		"9-42": "Lighter mass (μ): lower tension F for the same pitch; responds faster to ambient heat/cold.",
		"10-46": "Balanced standard gauge: moderate tension F and steady feel across standard tuning.",
		"11-52": "Heavier mass (μ): higher tension F required; heats and cools slightly more slowly.",
	},
}

var _mode: String = "modify_owned" # "buy_custom" or "modify_owned"
var _spec: Dictionary = {}
var _active_category: String = "body_finish"
var _active_cam_preset: String = "full"

# 3D Preview
var _vpc: SubViewportContainer
var _vp: SubViewport
var _cam: Camera3D
var _root: Node3D
var _guitar_inst: Node3D
var _current_glb: String = ""
var _yaw: float = 0.25
var _pitch: float = 0.0
var _zoom_dist: float = 1.45
var _look_y: float = 0.52
var _dragging: bool = false

# UI Controls
var _title_lbl: Label
var _budget_pill: Label
var _cat_buttons: Dictionary = {}
var _cat_pages: Dictionary = {}
var _cam_buttons: Dictionary = {}
var _pickers: Dictionary = {}
var _nut_clamp_chk: CheckButton
var _nut_clamp_note: Label
var _summary_name_lbl: Label
var _summary_grid_lbl: Label
var _summary_physics_lbl: Label
var _price_lbl: Label
var _price_sub_lbl: Label
var _action_btn: Button
var _hint_lbl: Label


func _ready() -> void:
	theme = AcademyTheme.shared_theme()
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.08, 0.13, 0.98), AcademyTheme.GOLD, 2, 12, 14, 10))

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	add_child(outer)

	# 1. PINNED HEADER
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	outer.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.text = "LUTHIERY 3D CUSTOMIZATION WORKBENCH"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", AcademyTheme.GOLD)
	hdr.add_child(_title_lbl)

	_budget_pill = Label.new()
	_budget_pill.add_theme_font_size_override("font_size", 13)
	_budget_pill.add_theme_color_override("font_color", AcademyTheme.CYAN)
	hdr.add_child(_budget_pill)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.custom_minimum_size = Vector2(96, 30)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		closed.emit()
	)
	hdr.add_child(close_btn)

	# 2. MAIN TWO-COLUMN BODY (Fills remaining height cleanly)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	outer.add_child(cols)

	# LEFT COLUMN: Pinned 3D Preview + Camera Presets
	var left_card := PanelContainer.new()
	left_card.custom_minimum_size = Vector2(340, 0)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_stretch_ratio = 0.40
	left_card.add_theme_stylebox_override("panel", _panel_style(Color(0.07, 0.10, 0.16, 0.96), Color("#2b3e58"), 1, 10, 10, 10))
	cols.add_child(left_card)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left_card.add_child(left)

	var cam_row := HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 6)
	left.add_child(cam_row)
	for preset in [
		["full", "Full Guitar", 1.45, 0.52],
		["body", "Body / Bridge", 0.72, 0.34],
		["headstock", "Headstock", 0.50, 0.86],
	]:
		var b := Button.new()
		b.text = str(preset[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 28)
		b.add_theme_font_size_override("font_size", 12)
		var pid := str(preset[0])
		var zd := float(preset[2])
		var ly := float(preset[3])
		b.pressed.connect(func() -> void:
			AudioManager.play_click()
			_set_cam_preset(pid, zd, ly)
		)
		cam_row.add_child(b)
		_cam_buttons[pid] = b

	_vpc = SubViewportContainer.new()
	_vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vpc.stretch = true
	_vpc.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_dragging = mb.pressed
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				_zoom_dist = clampf(_zoom_dist - 0.08, 0.36, 1.85)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				_zoom_dist = clampf(_zoom_dist + 0.08, 0.36, 1.85)
		elif ev is InputEventMouseMotion and _dragging:
			var mm := ev as InputEventMouseMotion
			_yaw += mm.relative.x * 0.015
			_pitch = clampf(_pitch + mm.relative.y * 0.01, -0.55, 0.55)
	)
	left.add_child(_vpc)

	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vpc.add_child(_vp)
	_setup_vp()

	var preview_foot := HBoxContainer.new()
	preview_foot.add_theme_constant_override("separation", 8)
	left.add_child(preview_foot)

	_hint_lbl = Label.new()
	_hint_lbl.text = "Drag to orbit · Scroll to zoom"
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.add_theme_font_size_override("font_size", 11)
	_hint_lbl.add_theme_color_override("font_color", Color("#93a8c2"))
	preview_foot.add_child(_hint_lbl)

	var strum_btn := Button.new()
	strum_btn.text = "Strum Preview"
	strum_btn.custom_minimum_size = Vector2(118, 28)
	strum_btn.add_theme_font_size_override("font_size", 12)
	strum_btn.pressed.connect(func() -> void:
		AudioManager.play_guitar_pluck(float(_spec.get("freq", 220.0)))
	)
	preview_foot.add_child(strum_btn)

	# RIGHT COLUMN: Pinned Category Tabs + Scrollable Options ONLY + Pinned Summary & Action Bar
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.60
	right_col.add_theme_constant_override("separation", 8)
	cols.add_child(right_col)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	right_col.add_child(tab_row)
	for cat in CATEGORIES:
		var cid := str(cat["id"])
		var tb := Button.new()
		tb.text = str(cat["label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 32)
		tb.add_theme_font_size_override("font_size", 13)
		tb.pressed.connect(func() -> void:
			AudioManager.play_click()
			_switch_category(cid)
		)
		tab_row.add_child(tb)
		_cat_buttons[cid] = tb

	# ONLY the options area scrolls on smaller windows!
	var opt_panel := PanelContainer.new()
	opt_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	opt_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.11, 0.18, 0.96), Color("#2b3e58"), 1, 10, 10, 8))
	right_col.add_child(opt_panel)

	var opt_scroll := ScrollContainer.new()
	opt_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	opt_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	opt_panel.add_child(opt_scroll)

	var pages_host := VBoxContainer.new()
	pages_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_host.add_theme_constant_override("separation", 6)
	opt_scroll.add_child(pages_host)

	# Build 4 Category Pages
	var p_body := _make_cat_page(pages_host, "body_finish")
	_add_picker(p_body, "body", "Body & Scale Length", GuitarCatalog.BODIES, false, "Engineering")
	_add_picker(p_body, "finish", "Body Finish", GuitarCatalog.FINISHES, true, "Cosmetic")
	_add_picker(p_body, "pickguard", "Pickguard", GuitarCatalog.PICKGUARDS, true, "Cosmetic")
	_add_picker(p_body, "fretboard", "Fretboard Wood", GuitarCatalog.FRETBOARDS, true, "Cosmetic")
	_add_picker(p_body, "hardware", "Hardware Plating", GuitarCatalog.HARDWARE, true, "Cosmetic")
	_add_picker(p_body, "pickups", "Pickup Set", GuitarCatalog.PICKUPS, true, "Cosmetic")

	var p_neck := _make_cat_page(pages_host, "neck_tuners")
	_add_picker(p_neck, "neck", "Neck Material (CTE)", GuitarCatalog.NECKS, false, "Engineering")
	_add_picker(p_neck, "tuners", "Tuning Machines", GuitarCatalog.TUNERS, false, "Engineering")

	var p_bridge := _make_cat_page(pages_host, "bridge_nut")
	_add_picker(p_bridge, "bridge", "Bridge System", GuitarCatalog.BRIDGES, false, "Engineering")
	_add_picker(p_bridge, "nut", "Nut Friction Type", GuitarCatalog.NUTS, false, "Engineering")

	var clamp_card := PanelContainer.new()
	clamp_card.name = "NutClampCard"
	clamp_card.add_theme_stylebox_override("panel", _panel_style(Color(0.11, 0.16, 0.25, 0.96), Color("#3c5577"), 1, 8, 10, 7))
	p_bridge.add_child(clamp_card)
	var clamp_v := VBoxContainer.new()
	clamp_v.add_theme_constant_override("separation", 3)
	clamp_card.add_child(clamp_v)
	_nut_clamp_chk = CheckButton.new()
	_nut_clamp_chk.text = "Locking Nut Clamped"
	_nut_clamp_chk.add_theme_font_size_override("font_size", 13)
	_nut_clamp_chk.toggled.connect(func(pressed: bool) -> void:
		AudioManager.play_click()
		_spec["gear"]["nut_locked"] = pressed
		_sync_preview()
	)
	clamp_v.add_child(_nut_clamp_chk)
	_nut_clamp_note = Label.new()
	_nut_clamp_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nut_clamp_note.add_theme_font_size_override("font_size", 11)
	_nut_clamp_note.add_theme_color_override("font_color", Color("#b8cbe0"))
	clamp_v.add_child(_nut_clamp_note)

	var p_str := _make_cat_page(pages_host, "strings")
	_add_picker(p_str, "str_mat", "String Alloy (CTE)", GuitarCatalog.STRINGS, false, "Engineering")
	_add_picker(p_str, "gauge", "String Gauge", GuitarCatalog.GAUGES, false, "Engineering")

	# 3. PINNED LIVE BUILD SUMMARY (Always visible!)
	var sum_card := PanelContainer.new()
	sum_card.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.13, 0.21, 0.98), AcademyTheme.CYAN, 1, 10, 12, 8))
	right_col.add_child(sum_card)
	var sum_v := VBoxContainer.new()
	sum_v.add_theme_constant_override("separation", 3)
	sum_card.add_child(sum_v)

	_summary_name_lbl = Label.new()
	_summary_name_lbl.add_theme_font_size_override("font_size", 13)
	_summary_name_lbl.add_theme_color_override("font_color", AcademyTheme.GOLD)
	sum_v.add_child(_summary_name_lbl)

	_summary_grid_lbl = Label.new()
	_summary_grid_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_grid_lbl.add_theme_font_size_override("font_size", 12)
	_summary_grid_lbl.add_theme_color_override("font_color", AcademyTheme.TEXT)
	sum_v.add_child(_summary_grid_lbl)

	_summary_physics_lbl = Label.new()
	_summary_physics_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_physics_lbl.add_theme_font_size_override("font_size", 11)
	_summary_physics_lbl.add_theme_color_override("font_color", Color("#93c5df"))
	sum_v.add_child(_summary_physics_lbl)

	# 4. PINNED FOOTER: TOTAL PRICE + GLOWING PURCHASE / APPLY ACTION (Always visible!)
	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.10, 0.16, 0.99), Color("#384c68"), 1, 10, 12, 8))
	right_col.add_child(footer)
	var foot_h := HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 12)
	footer.add_child(foot_h)

	var price_v := VBoxContainer.new()
	price_v.add_theme_constant_override("separation", 1)
	foot_h.add_child(price_v)

	_price_lbl = Label.new()
	_price_lbl.add_theme_font_size_override("font_size", 18)
	_price_lbl.add_theme_color_override("font_color", AcademyTheme.GOLD)
	price_v.add_child(_price_lbl)

	_price_sub_lbl = Label.new()
	_price_sub_lbl.add_theme_font_size_override("font_size", 11)
	_price_sub_lbl.add_theme_color_override("font_color", Color("#9db2ca"))
	price_v.add_child(_price_sub_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_h.add_child(spacer)

	_action_btn = Button.new()
	_action_btn.custom_minimum_size = Vector2(260, 42)
	_action_btn.add_theme_font_size_override("font_size", 14)
	_action_btn.pressed.connect(_on_commit_pressed)
	foot_h.add_child(_action_btn)

	_fit_to_viewport()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_fit_to_viewport)
	_switch_category("body_finish")
	_set_cam_preset("full", 1.45, 0.52)


func _panel_style(bg: Color, border: Color, bw: int, rad: int, pad_x: int, pad_y: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _fit_to_viewport() -> void:
	var vp_size := Vector2(1280, 720)
	if get_viewport() != null:
		vp_size = get_viewport().get_visible_rect().size
	var w := clampf(vp_size.x - 36.0, 760.0, 1180.0)
	var h := clampf(vp_size.y - 32.0, 500.0, 676.0)
	offset_left = -w * 0.5
	offset_right = w * 0.5
	offset_top = -h * 0.5
	offset_bottom = h * 0.5


func _make_cat_page(parent: VBoxContainer, cat_id: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(v)
	_cat_pages[cat_id] = v
	return v


func _switch_category(cat_id: String) -> void:
	_active_category = cat_id
	for cid in _cat_pages.keys():
		(_cat_pages[cid] as Control).visible = (cid == cat_id)
	for cid in _cat_buttons.keys():
		var b := _cat_buttons[cid] as Button
		if cid == cat_id:
			b.add_theme_stylebox_override("normal", _panel_style(Color("#1d314a"), AcademyTheme.CYAN, 2, 8, 10, 5))
			b.add_theme_color_override("font_color", AcademyTheme.GOLD)
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_color_override("font_color")


func _set_cam_preset(pid: String, zd: float, ly: float) -> void:
	_active_cam_preset = pid
	_zoom_dist = zd
	_look_y = ly
	for id in _cam_buttons.keys():
		var b := _cam_buttons[id] as Button
		if id == pid:
			b.add_theme_stylebox_override("normal", _panel_style(Color("#1d314a"), AcademyTheme.CYAN, 2, 8, 8, 4))
			b.add_theme_color_override("font_color", AcademyTheme.CYAN)
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_color_override("font_color")


func _setup_vp() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.10, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.90, 0.92, 0.97)
	e.ambient_light_energy = 1.05
	env.environment = e
	_vp.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-28, 30, 0)
	dl.light_energy = 1.15
	_vp.add_child(dl)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(20, -145, 0)
	rim.light_energy = 0.55
	_vp.add_child(rim)
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_vp.add_child(_cam)
	_root = Node3D.new()
	_vp.add_child(_root)


func _add_picker(parent: VBoxContainer, key: String, label_txt: String, items: Array[Dictionary], is_visual: bool, badge_txt: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_style(Color(0.11, 0.15, 0.23, 0.96), Color("#2c3f5a"), 1, 8, 10, 6))
	parent.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 3)
	card.add_child(cv)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	cv.add_child(top)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", AcademyTheme.TEXT)
	top.add_child(lbl)

	var delta_lbl := Label.new()
	delta_lbl.add_theme_font_size_override("font_size", 12)
	delta_lbl.add_theme_color_override("font_color", AcademyTheme.GOLD if badge_txt == "Engineering" else Color("#7dd3a7"))
	top.add_child(delta_lbl)

	var tag_lbl := Label.new()
	tag_lbl.text = badge_txt.to_upper()
	tag_lbl.add_theme_font_size_override("font_size", 10)
	tag_lbl.add_theme_color_override("font_color", AcademyTheme.CYAN if badge_txt == "Engineering" else Color("#6ec997"))
	top.add_child(tag_lbl)

	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.custom_minimum_size = Vector2(0, 29)
	ob.add_theme_font_size_override("font_size", 12)
	for i in range(items.size()):
		var item := items[i]
		var cost := int(item.get("cost", 0))
		var txt := str(item["name"]) + (" (+$%d)" % cost if cost > 0 else " (Included)")
		ob.add_item(txt, i)
		ob.set_item_metadata(i, str(item["id"]))
	ob.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_click()
		var id := str(ob.get_item_metadata(idx))
		if is_visual:
			_spec["visual"][key] = id
		else:
			_spec["gear"][key] = id
			if key == "nut" and id == "locking_nut":
				_spec["gear"]["nut_locked"] = (str(_spec["gear"].get("bridge", "tom")) == "floyd")
			elif key == "bridge" and id == "floyd" and str(_spec["gear"].get("nut", "open_nut")) == "locking_nut":
				_spec["gear"]["nut_locked"] = true
		_sync_preview()
	)
	cv.add_child(ob)

	var note_lbl := Label.new()
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.add_theme_font_size_override("font_size", 11)
	note_lbl.add_theme_color_override("font_color", Color("#a9bfd6"))
	cv.add_child(note_lbl)

	_pickers[key] = {"ob": ob, "items": items, "visual": is_visual, "delta": delta_lbl, "note": note_lbl}


func open_for_spec(mode: String, source_spec: Dictionary) -> void:
	_fit_to_viewport()
	_mode = mode
	if source_spec.is_empty():
		_spec = GuitarCatalog.build_shop_catalog()[0].duplicate(true)
		_spec["id"] = "custom_build"
		_spec["name"] = "Custom Luthiery Build"
		_spec["price"] = 340
	else:
		_spec = source_spec.duplicate(true)
	if not _spec.has("visual"):
		_spec["visual"] = {"finish": "cherry_sunburst", "pickguard": "cream", "fretboard": "rosewood", "hardware": "chrome", "pickups": "hh_covered"}
	if not _spec.has("gear"):
		_spec["gear"] = {"body": "lp", "neck": "mahogany", "bridge": "tom", "nut": "open_nut", "tuners": "standard_tuners", "str_mat": "nickel_steel", "gauge": "10-46"}
	if not _spec["gear"].has("nut_locked"):
		_spec["gear"]["nut_locked"] = (str(_spec["gear"].get("nut", "open_nut")) == "locking_nut")
	if str(_spec.get("style", "")) == "tele" and str(_spec["gear"].get("body", "")) == "lp":
		_spec["visual"]["_tele_mesh"] = true

	_title_lbl.text = "CUSTOM LUTHIERY SHOP — BUILD TO ORDER" if _mode == "buy_custom" else "GUITAR WORKBENCH — COSMETIC & ENGINEERING SETUP"
	_yaw = 0.25
	_pitch = 0.0
	_set_cam_preset("full", 1.45, 0.52)
	_switch_category("body_finish")
	_sync_pickers_from_spec()
	_sync_preview()
	visible = true


func get_current_spec() -> Dictionary:
	return _spec.duplicate(true)


func _sync_pickers_from_spec() -> void:
	for key in _pickers.keys():
		var info: Dictionary = _pickers[key]
		var ob: OptionButton = info["ob"]
		var is_v: bool = info["visual"]
		var cur_id := str(_spec["visual"].get(key, "")) if is_v else str(_spec["gear"].get(key, ""))
		for i in range(ob.item_count):
			if str(ob.get_item_metadata(i)) == cur_id:
				ob.select(i)
				break


func _compute_custom_price() -> int:
	var body_id := str(_spec["gear"].get("body", "lp"))
	var body := GuitarCatalog.find_item(GuitarCatalog.BODIES, body_id)
	var price := 320 + int(body.get("cost", 0))
	for k in _pickers.keys():
		if k == "body":
			continue
		var info: Dictionary = _pickers[k]
		var items: Array[Dictionary] = info["items"]
		var id := str(_spec["visual"].get(k, "")) if info["visual"] else str(_spec["gear"].get(k, ""))
		price += int(GuitarCatalog.find_item(items, id).get("cost", 0))
	return price


func _note_for_option(key: String, id: String, is_visual: bool) -> String:
	if is_visual:
		return "Cosmetic only — updates the 3D guitar look without altering tension or thermal drift."
	if OPTION_NOTES.has(key):
		var m: Dictionary = OPTION_NOTES[key]
		if m.has(id):
			return str(m[id])
	return "Engineering part — sent directly to the Python thermodynamics engine."


func _sync_preview() -> void:
	var body_id := str(_spec["gear"].get("body", "lp"))
	var body := GuitarCatalog.find_item(GuitarCatalog.BODIES, body_id)
	var glb := str(body.get("glb", "res://assets/models/guitar_lp.glb"))
	_spec["glb"] = glb
	_spec["style"] = str(body.get("style", body_id))
	_spec["scale"] = str(body.get("scale", "24.75\" (0.629 m)"))
	_spec["freq"] = float(body.get("freq", 220.0))

	if glb != _current_glb or _guitar_inst == null:
		_current_glb = glb
		for c in _root.get_children():
			c.queue_free()
		var packed := load(glb) as PackedScene
		if packed != null:
			_guitar_inst = packed.instantiate() as Node3D
			_root.add_child(_guitar_inst)

	if _guitar_inst != null:
		GuitarCatalog.apply_visual_spec(_guitar_inst, _spec)

	# Update each picker's price delta badge & concise explanation
	for k in _pickers.keys():
		var info: Dictionary = _pickers[k]
		var items: Array[Dictionary] = info["items"]
		var is_v: bool = info["visual"]
		var sel_id := str(_spec["visual"].get(k, "")) if is_v else str(_spec["gear"].get(k, ""))
		var item := GuitarCatalog.find_item(items, sel_id)
		var cost := int(item.get("cost", 0))
		(info["delta"] as Label).text = "+$%d" % cost if cost > 0 else "Included"
		(info["note"] as Label).text = _note_for_option(k, sel_id, is_v)

	var fin := GuitarCatalog.find_item(GuitarCatalog.FINISHES, str(_spec["visual"].get("finish", "cherry_sunburst")))
	var pg := GuitarCatalog.find_item(GuitarCatalog.PICKGUARDS, str(_spec["visual"].get("pickguard", "cream")))
	var fb := GuitarCatalog.find_item(GuitarCatalog.FRETBOARDS, str(_spec["visual"].get("fretboard", "rosewood")))
	var hw := GuitarCatalog.find_item(GuitarCatalog.HARDWARE, str(_spec["visual"].get("hardware", "chrome")))
	var pk := GuitarCatalog.find_item(GuitarCatalog.PICKUPS, str(_spec["visual"].get("pickups", "hh_covered")))
	var nk := GuitarCatalog.find_item(GuitarCatalog.NECKS, str(_spec["gear"].get("neck", "mahogany")))
	var br := GuitarCatalog.find_item(GuitarCatalog.BRIDGES, str(_spec["gear"].get("bridge", "tom")))
	var nu := GuitarCatalog.find_item(GuitarCatalog.NUTS, str(_spec["gear"].get("nut", "open_nut")))
	var tu := GuitarCatalog.find_item(GuitarCatalog.TUNERS, str(_spec["gear"].get("tuners", "standard_tuners")))
	var st := GuitarCatalog.find_item(GuitarCatalog.STRINGS, str(_spec["gear"].get("str_mat", "nickel_steel")))
	var gg := GuitarCatalog.find_item(GuitarCatalog.GAUGES, str(_spec["gear"].get("gauge", "10-46")))

	_spec["neck"] = str(nk["name"])
	_spec["bridge"] = str(br["name"])
	_spec["strings"] = "%s · %s" % [str(st["name"]), str(gg["id"])]
	_spec["notes"] = "Finish: %s | Fretboard: %s | Pickguard: %s | Hardware: %s | Pickups: %s" % [
		str(fin["name"]), str(fb["name"]), str(pg["name"]), str(hw["name"]), str(pk["name"])
	]

	var total_price := _compute_custom_price()
	_spec["price"] = total_price
	_spec["name"] = "Custom %s (%s)" % [str(body["id"]).to_upper(), str(fin["name"])]

	var is_lock_nut := str(_spec["gear"].get("nut", "open_nut")) == "locking_nut"
	var has_fine := str(_spec["gear"].get("bridge", "tom")) == "floyd"
	var nut_locked := bool(_spec["gear"].get("nut_locked", true))
	var clamp_card := _cat_pages["bridge_nut"].get_node_or_null("NutClampCard") as Control
	if clamp_card != null:
		clamp_card.visible = is_lock_nut
	if is_lock_nut:
		_nut_clamp_chk.set_pressed_no_signal(nut_locked)
		if nut_locked and has_fine:
			_nut_clamp_note.text = "Clamped with Floyd fine tuners: headstock pegs are locked; tune smoothly using the bridge fine tuners."
		elif nut_locked and not has_fine:
			_nut_clamp_note.text = "Clamped without fine tuners: release the nut clamp here (or in the tuning lab) before turning headstock pegs."
		else:
			_nut_clamp_note.text = "Nut clamp released: headstock pegs are unlocked for full-range tuning."

	# Update pinned Build Summary
	var bridge_mode := "Floating (cross-coupled)" if bool(br.get("floating", false)) else "Fixed (isolated)"
	var nut_status := str(nu["name"]) + (" [Clamped]" if is_lock_nut and nut_locked else (" [Unclamped]" if is_lock_nut else ""))
	_summary_name_lbl.text = "LIVE BUILD: %s" % str(_spec["name"])
	_summary_grid_lbl.text = "Scale: %s  ·  Neck: %s  ·  Tuners: %s\nBridge: %s  ·  Nut: %s\nStrings: %s (%s)" % [
		_spec["scale"], nk["name"], tu["name"], bridge_mode, nut_status, st["name"], gg["id"]
	]
	if is_lock_nut and nut_locked:
		_summary_physics_lbl.text = "Python note: Locked nut -> tune via Floyd fine tuners." if has_fine else "Python note: Release nut clamp to adjust headstock pegs."
	elif bool(br.get("floating", false)):
		_summary_physics_lbl.text = "Python note: Floating bridge cross-couples tension across all 6 strings."
	else:
		_summary_physics_lbl.text = "Python note: Fixed bridge keeps each string isolated. Cosmetic parts do not alter physics."

	# Update pinned Price & Action Button
	_budget_pill.text = "Budget: $%d" % GameState.credits
	if _mode == "buy_custom":
		_price_lbl.text = "Total: $%d" % total_price
		if not GameState.purchased_guitar_id.is_empty():
			_price_sub_lbl.text = "Already own a guitar — switch to Workbench edit mode"
			_action_btn.text = "Already Purchased"
			_action_btn.disabled = true
		elif GameState.credits < total_price:
			var short := total_price - GameState.credits
			_price_sub_lbl.text = "Short by $%d ($%d available)" % [short, GameState.credits]
			_action_btn.text = "Insufficient Funds ($%d)" % total_price
			_action_btn.disabled = true
		else:
			_price_sub_lbl.text = "Remaining after purchase: $%d" % (GameState.credits - total_price)
			_action_btn.text = "Purchase Build ($%d)" % total_price
			_action_btn.disabled = false
	else:
		_price_lbl.text = "Build Value: $%d" % total_price
		_price_sub_lbl.text = "Editing owned guitar — setup change is free"
		_action_btn.text = "Apply & Save Setup"
		_action_btn.disabled = false
	AcademyTheme.guide(_action_btn, not _action_btn.disabled)


func _process(delta: float) -> void:
	if not visible:
		return
	if _root != null:
		_root.rotation.y = lerpf(_root.rotation.y, _yaw, clampf(12.0 * delta, 0.0, 1.0))
		_root.rotation.x = lerpf(_root.rotation.x, _pitch, clampf(12.0 * delta, 0.0, 1.0))
	if _cam != null:
		_cam.position = _cam.position.lerp(Vector3(0.0, _look_y + 0.02, _zoom_dist), clampf(10.0 * delta, 0.0, 1.0))
		_cam.look_at(Vector3(0.0, _look_y, 0.0))


func _on_commit_pressed() -> void:
	AudioManager.play_purchase()
	if _mode == "buy_custom":
		build_purchased.emit(_spec.duplicate(true))
	else:
		build_applied.emit(_spec.duplicate(true))


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		closed.emit()
		get_viewport().set_input_as_handled()
