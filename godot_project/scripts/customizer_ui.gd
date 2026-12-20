class_name GuitarCustomizerUI
extends PanelContainer

signal closed
signal build_purchased(spec: Dictionary)
signal build_applied(spec: Dictionary)

var _mode: String = "modify_owned" # "buy_custom" or "modify_owned"
var _spec: Dictionary = {}
var _base_price: int = 320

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

# UI Labels & Option Buttons
var _title_lbl: Label
var _telem_lbl: Label
var _nut_clamp_chk: CheckButton
var _action_btn: Button
var _pickers: Dictionary = {}


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -560
	offset_right = 560
	offset_top = -335
	offset_bottom = 335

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
	style.border_color = Color(0.95, 0.76, 0.34, 0.9)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	_title_lbl = Label.new()
	_title_lbl.text = "LUTHIERY 3D CUSTOMIZATION WORKBENCH"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	hdr.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_click()
		closed.emit()
	)
	hdr.add_child(close_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	vbox.add_child(cols)

	# LEFT COLUMN: 3D Rotating Guitar Preview
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(360, 0)
	left.add_theme_constant_override("separation", 6)
	cols.add_child(left)

	var cam_row := HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 6)
	left.add_child(cam_row)
	for vbtn in [["Full", 1.45, 0.52], ["Body", 0.72, 0.34], ["Headstock", 0.50, 0.86]]:
		var b := Button.new()
		b.text = str(vbtn[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var zd := float(vbtn[1])
		var ly := float(vbtn[2])
		b.pressed.connect(func() -> void:
			_zoom_dist = zd
			_look_y = ly
		)
		cam_row.add_child(b)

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

	var strum_btn := Button.new()
	strum_btn.text = "Strum Acoustic Preview"
	strum_btn.pressed.connect(func() -> void:
		AudioManager.play_guitar_pluck(float(_spec.get("freq", 220.0)))
	)
	left.add_child(strum_btn)

	# RIGHT COLUMN: Scrollable Cosmetic + Engineering Component Selectors
	var right_scroll := ScrollContainer.new()
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(right_scroll)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 7)
	right_scroll.add_child(right)

	var cos_hdr := Label.new()
	cos_hdr.text = "COSMETIC FINISH & TRIM (No Physics Effect)"
	cos_hdr.add_theme_font_size_override("font_size", 13)
	cos_hdr.add_theme_color_override("font_color", Color(0.56, 0.90, 0.72))
	right.add_child(cos_hdr)

	_add_picker(right, "finish", "Body Finish", GuitarCatalog.FINISHES, true)
	_add_picker(right, "pickguard", "Pickguard", GuitarCatalog.PICKGUARDS, true)
	_add_picker(right, "fretboard", "Fretboard Wood", GuitarCatalog.FRETBOARDS, true)
	_add_picker(right, "hardware", "Hardware Plating", GuitarCatalog.HARDWARE, true)
	_add_picker(right, "pickups", "Pickup Set", GuitarCatalog.PICKUPS, true)

	var eng_hdr := Label.new()
	eng_hdr.text = "ENGINEERING & THERMO-ELASTIC HARDWARE (Updates Python Physics)"
	eng_hdr.add_theme_font_size_override("font_size", 13)
	eng_hdr.add_theme_color_override("font_color", Color(0.45, 0.84, 0.98))
	right.add_child(eng_hdr)

	_add_picker(right, "body", "Body & Scale Length", GuitarCatalog.BODIES, false)
	_add_picker(right, "neck", "Neck Material (CTE)", GuitarCatalog.NECKS, false)
	_add_picker(right, "bridge", "Bridge System", GuitarCatalog.BRIDGES, false)
	_add_picker(right, "nut", "Nut Friction Type", GuitarCatalog.NUTS, false)
	_add_picker(right, "tuners", "Tuning Machines", GuitarCatalog.TUNERS, false)
	_add_picker(right, "str_mat", "String Alloy (CTE)", GuitarCatalog.STRINGS, false)
	_add_picker(right, "gauge", "String Gauge", GuitarCatalog.GAUGES, false)

	_nut_clamp_chk = CheckButton.new()
	_nut_clamp_chk.text = "Locking Nut Clamped (Locks headstock; use Bridge fine tuners)"
	_nut_clamp_chk.toggled.connect(func(pressed: bool) -> void:
		AudioManager.play_click()
		_spec["gear"]["nut_locked"] = pressed
		_sync_preview()
	)
	right.add_child(_nut_clamp_chk)

	_telem_lbl = Label.new()
	_telem_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_telem_lbl.add_theme_font_size_override("font_size", 12)
	_telem_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.97))
	right.add_child(_telem_lbl)

	_action_btn = Button.new()
	_action_btn.custom_minimum_size = Vector2(0, 42)
	_action_btn.pressed.connect(_on_commit_pressed)
	right.add_child(_action_btn)


func _setup_vp() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.10, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.88, 0.90, 0.96)
	e.ambient_light_energy = 1.0
	env.environment = e
	_vp.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-28, 30, 0)
	_vp.add_child(dl)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(20, -145, 0)
	rim.light_energy = 0.5
	_vp.add_child(rim)
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_vp.add_child(_cam)
	_root = Node3D.new()
	_vp.add_child(_root)


func _add_picker(parent: VBoxContainer, key: String, label_txt: String, items: Array[Dictionary], is_visual: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(175, 0)
	lbl.add_theme_font_size_override("font_size", 12)
	row.add_child(lbl)

	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(items.size()):
		var item := items[i]
		var cost := int(item.get("cost", 0))
		var txt := str(item["name"]) + (" (+$%d)" % cost if cost > 0 else "")
		ob.add_item(txt, i)
		ob.set_item_metadata(i, str(item["id"]))
	ob.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_click()
		var id := str(ob.get_item_metadata(idx))
		if is_visual:
			_spec["visual"][key] = id
		else:
			_spec["gear"][key] = id
		_sync_preview()
	)
	row.add_child(ob)
	_pickers[key] = {"ob": ob, "items": items, "visual": is_visual}


func open_for_spec(mode: String, source_spec: Dictionary) -> void:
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
	if str(_spec.get("style", "")) == "tele" and str(_spec["gear"].get("body", "")) == "lp":
		_spec["visual"]["_tele_mesh"] = true

	_title_lbl.text = "CUSTOM LUTHIERY SHOP — BUILD TO ORDER" if _mode == "buy_custom" else "GUITAR WORKBENCH — COSMETIC & ENGINEERING SETUP"
	_yaw = 0.25
	_pitch = 0.0
	_zoom_dist = 1.45
	_look_y = 0.52
	_sync_pickers_from_spec()
	_sync_preview()
	visible = true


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

	var fin := GuitarCatalog.find_item(GuitarCatalog.FINISHES, str(_spec["visual"].get("finish", "cherry_sunburst")))
	var pg := GuitarCatalog.find_item(GuitarCatalog.PICKGUARDS, str(_spec["visual"].get("pickguard", "cream")))
	var fb := GuitarCatalog.find_item(GuitarCatalog.FRETBOARDS, str(_spec["visual"].get("fretboard", "rosewood")))
	var hw := GuitarCatalog.find_item(GuitarCatalog.HARDWARE, str(_spec["visual"].get("hardware", "chrome")))
	var pk := GuitarCatalog.find_item(GuitarCatalog.PICKUPS, str(_spec["visual"].get("pickups", "hh_covered")))
	var nk := GuitarCatalog.find_item(GuitarCatalog.NECKS, str(_spec["gear"].get("neck", "mahogany")))
	var br := GuitarCatalog.find_item(GuitarCatalog.BRIDGES, str(_spec["gear"].get("bridge", "tom")))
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
	_nut_clamp_chk.visible = is_lock_nut
	if is_lock_nut:
		_nut_clamp_chk.set_pressed_no_signal(bool(_spec["gear"].get("nut_locked", true)))
	if not _spec["gear"].has("nut_locked"):
		_spec["gear"]["nut_locked"] = true

	var bridge_mode := "Floating (cross-coupled)" if bool(br.get("floating", false)) else "Fixed (isolated)"
	_telem_lbl.text = "Physics Active: Scale %s  |  Neck %s  |  Strings %s (%s)\nBridge: %s  |  Nut: %s\n(Cosmetic finishes/pickguards do not alter tension or thermal physics.)" % [
		_spec["scale"], _spec["neck"], st["name"], gg["id"], bridge_mode,
		GuitarCatalog.find_item(GuitarCatalog.NUTS, str(_spec["gear"].get("nut", "open_nut")))["name"]
	]

	if _mode == "buy_custom":
		var can_buy := GameState.credits >= total_price and GameState.purchased_guitar_id.is_empty()
		if not GameState.purchased_guitar_id.is_empty():
			_action_btn.text = "Already Purchased — Use 'Apply Setup' Mode"
			_action_btn.disabled = true
		elif GameState.credits < total_price:
			_action_btn.text = "Insufficient Funds ($%d needed, $%d available)" % [total_price, GameState.credits]
			_action_btn.disabled = true
		else:
			_action_btn.text = "Purchase Custom Build ($%d)" % total_price
			_action_btn.disabled = false
	else:
		_action_btn.text = "Apply & Save Custom Setup to Guitar"
		_action_btn.disabled = false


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
