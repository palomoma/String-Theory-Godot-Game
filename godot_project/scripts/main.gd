extends Node3D

var _player: PlayerController
var _hud: WorldHUD
var _thermo: ThermoClient

var _chamber_modes: Array[Dictionary] = [
	{"name": "Room 20°C", "env_temp": 20.0, "h": 12.0, "radiation": false},
	{"name": "Desert +45°C", "env_temp": 45.0, "h": 45.0, "radiation": false},
	{"name": "Cryo -10°C", "env_temp": -10.0, "h": 18.0, "radiation": false},
	{"name": "Vacuum +60°C Rad", "env_temp": 60.0, "h": 0.0, "radiation": true},
]
var _mode_idx: int = 1
var _poll_timer: float = 0.0
var _latest_thermo: Dictionary = {}
var _chamber_glow: StandardMaterial3D


func _ready() -> void:
	_setup_lighting()
	_build_ground_and_street()
	_build_apartment()
	_build_guitar_store()

	_player = PlayerController.new()
	_player.name = "Player"
	_player.position = Vector3(-6.5, 0.15, -3.0)
	add_child(_player)

	_hud = WorldHUD.new()
	_hud.name = "WorldHUD"
	add_child(_hud)
	_player.interact_prompt_changed.connect(_hud.set_prompt)
	_hud.dialogue_closed.connect(func() -> void: _player.set_dialogue_locked(false))

	_thermo = ThermoClient.new()
	_thermo.name = "ThermoClient"
	add_child(_thermo)
	_thermo.connection_changed.connect(_hud.set_connection_status)
	_thermo.state_updated.connect(_on_thermo_updated)
	_thermo.check_health()


func _process(delta: float) -> void:
	_poll_timer += delta
	if _poll_timer >= 0.75:
		_poll_timer = 0.0
		var mode: Dictionary = _chamber_modes[_mode_idx]
		if _thermo.connected:
			_thermo.step_chamber(float(mode["env_temp"]), float(mode["h"]), bool(mode["radiation"]), 2.0)
		else:
			_thermo.check_health()


func _unhandled_input(event: InputEvent) -> void:
	if _hud.is_dialogue_open():
		return
	if event.is_action_pressed("cycle_mode"):
		_mode_idx = (_mode_idx + 1) % _chamber_modes.size()
		_update_chamber_glow()
		if _thermo.connected and not _latest_thermo.is_empty():
			_hud.update_thermo(str(_chamber_modes[_mode_idx]["name"]), _latest_thermo)
	elif event.is_action_pressed("reset_lab"):
		var mode: Dictionary = _chamber_modes[_mode_idx]
		_thermo.reset_chamber(20.0, float(mode["env_temp"]), float(mode["h"]), bool(mode["radiation"]), "nickel_steel")


func _on_thermo_updated(data: Dictionary) -> void:
	_latest_thermo = data
	_hud.update_thermo(str(_chamber_modes[_mode_idx]["name"]), data)


func _update_chamber_glow() -> void:
	if _chamber_glow == null:
		return
	var colors := [Color(0.25, 0.78, 0.55), Color(0.96, 0.45, 0.18), Color(0.25, 0.72, 1.0), Color(0.76, 0.42, 1.0)]
	_chamber_glow.albedo_color = colors[_mode_idx]
	_chamber_glow.emission = colors[_mode_idx]


func _open_dialogue(speaker: String, lines: Array[String]) -> void:
	_player.set_dialogue_locked(true)
	_hud.open_dialogue(speaker, lines)


func _setup_lighting() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.46, 0.78)
	sky_mat.sky_horizon_color = Color(0.78, 0.85, 0.92)
	sky_mat.ground_bottom_color = Color(0.18, 0.20, 0.22)
	sky_mat.ground_horizon_color = Color(0.65, 0.68, 0.72)
	sky.sky_material = sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.75
	e.fog_enabled = true
	e.fog_light_color = Color(0.76, 0.83, 0.90)
	e.fog_density = 0.0045
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.96, 0.89)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)


func _build_ground_and_street() -> void:
	var grass := _mat(Color(0.26, 0.38, 0.24), 0.92, 0.0)
	var concrete := _mat(Color(0.68, 0.68, 0.66), 0.88, 0.0)
	var asphalt := _mat(Color(0.18, 0.19, 0.21), 0.90, 0.0)
	var stripe := _mat(Color(0.92, 0.82, 0.32), 0.80, 0.0)
	var dark_metal := _mat(Color(0.16, 0.18, 0.20), 0.45, 0.75)

	# Base lot ground
	_static_box("Ground", Vector3(60.0, 0.4, 48.0), Vector3(0.0, -0.2, 0.0), grass)
	# Sidewalk in front of both buildings
	_static_box("Sidewalk", Vector3(32.0, 0.14, 3.6), Vector3(0.0, 0.07, 1.0), concrete)
	# Curb edge
	_static_box("Curb", Vector3(32.0, 0.18, 0.25), Vector3(0.0, 0.09, 2.92), concrete)
	# Asphalt road
	_static_box("Road", Vector3(44.0, 0.06, 7.2), Vector3(0.0, 0.03, 6.65), asphalt)
	# Dashed yellow lane line
	for x in range(-18, 20, 4):
		_deco_box(Vector3(1.8, 0.02, 0.16), Vector3(float(x), 0.07, 6.65), stripe)

	# Streetlights & bench
	for lx in [-11.5, 0.0, 12.5]:
		_deco_box(Vector3(0.14, 4.4, 0.14), Vector3(lx, 2.2, 2.45), dark_metal)
		_deco_box(Vector3(0.65, 0.12, 0.22), Vector3(lx, 4.42, 2.7), dark_metal)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(lx, 4.2, 2.9)
		lamp.light_color = Color(1.0, 0.91, 0.74)
		lamp.light_energy = 1.6
		lamp.omni_range = 10.0
		add_child(lamp)

	# Small sidewalk bench between buildings
	var wood := _mat(Color(0.45, 0.28, 0.16), 0.68, 0.0)
	_static_box("BenchSeat", Vector3(1.7, 0.08, 0.48), Vector3(0.0, 0.48, 0.25), wood)
	_static_box("BenchBack", Vector3(1.7, 0.42, 0.08), Vector3(0.0, 0.72, 0.05), wood)
	for bx in [-0.72, 0.72]:
		_deco_box(Vector3(0.08, 0.46, 0.44), Vector3(bx, 0.23, 0.25), dark_metal)

	# Low planter boxes framing buildings
	for px in [-2.6, 2.2]:
		_static_box("Planter", Vector3(0.95, 0.48, 0.95), Vector3(px, 0.24, -0.35), concrete)
		_deco_box(Vector3(0.75, 0.52, 0.75), Vector3(px, 0.68, -0.35), grass)


func _build_apartment() -> void:
	var origin := Vector3(-6.5, 0.0, -4.5)
	var wall_ext := _mat(Color(0.74, 0.71, 0.65), 0.85, 0.0)
	var wall_int := _mat(Color(0.86, 0.84, 0.79), 0.88, 0.0)
	var floor_wood := _mat(Color(0.48, 0.34, 0.22), 0.58, 0.0)
	var roof_mat := _mat(Color(0.28, 0.26, 0.25), 0.85, 0.0)
	var frame_mat := _mat(Color(0.22, 0.20, 0.19), 0.55, 0.2)

	# Floor & ceiling (7m x 7m)
	_static_box("AptFloor", Vector3(7.0, 0.12, 7.0), origin + Vector3(0, 0.06, 0), floor_wood)
	_static_box("AptCeiling", Vector3(7.4, 0.24, 7.4), origin + Vector3(0, 3.22, 0), roof_mat)

	# Back, West, East walls
	_static_box("AptBack", Vector3(7.0, 3.1, 0.24), origin + Vector3(0, 1.65, -3.38), wall_int)
	_static_box("AptWest", Vector3(0.24, 3.1, 7.0), origin + Vector3(-3.38, 1.65, 0), wall_ext)
	_static_box("AptEast", Vector3(0.24, 3.1, 7.0), origin + Vector3(3.38, 1.65, 0), wall_ext)

	# Front wall with doorway opening (1.15 m wide at center x=0) and window on right
	_static_box("AptFrontL", Vector3(2.92, 3.1, 0.24), origin + Vector3(-2.04, 1.65, 3.38), wall_ext)
	_static_box("AptFrontHeader", Vector3(1.16, 0.90, 0.24), origin + Vector3(0.0, 2.75, 3.38), wall_ext)
	_static_box("AptFrontMid", Vector3(0.95, 3.1, 0.24), origin + Vector3(1.05, 1.65, 3.38), wall_ext)
	_static_box("AptFrontWinLow", Vector3(1.4, 0.95, 0.24), origin + Vector3(2.22, 0.58, 3.38), wall_ext)
	_static_box("AptFrontWinTop", Vector3(1.4, 0.65, 0.24), origin + Vector3(2.22, 2.88, 3.38), wall_ext)
	_static_box("AptFrontR", Vector3(0.60, 3.1, 0.24), origin + Vector3(3.20, 1.65, 3.38), wall_ext)
	_deco_box(Vector3(1.4, 1.5, 0.04), origin + Vector3(2.22, 1.80, 3.38), _glass_mat())

	# Working apartment front door
	var apt_door := HingedDoor.new()
	apt_door.name = "ApartmentDoor"
	apt_door.position = origin + Vector3(-0.58, 0.12, 3.38)
	add_child(apt_door)
	apt_door.setup(1.14, 2.18, 0.07, Color(0.36, 0.24, 0.16), "Apartment Door", -1.0)

	# Doorstep connecting to sidewalk
	_static_box("AptStep", Vector3(1.6, 0.14, 0.65), origin + Vector3(0, 0.07, 3.82), _mat(Color(0.64, 0.64, 0.62), 0.88, 0.0))

	# Sign above door
	_add_sign(origin + Vector3(0, 2.82, 3.55), "APT 4B — HOME LAB", Color(0.95, 0.95, 0.92))

	# Interior warm light
	var apt_light := OmniLight3D.new()
	apt_light.position = origin + Vector3(0, 2.75, 0)
	apt_light.light_color = Color(1.0, 0.93, 0.80)
	apt_light.light_energy = 1.8
	apt_light.omni_range = 8.5
	add_child(apt_light)

	# Bed (back-left)
	_static_box("BedFrame", Vector3(1.45, 0.42, 2.05), origin + Vector3(-2.35, 0.33, -2.0), frame_mat)
	_deco_box(Vector3(1.38, 0.20, 1.98), origin + Vector3(-2.35, 0.56, -2.0), _mat(Color(0.26, 0.42, 0.58), 0.9, 0.0))
	_deco_box(Vector3(0.55, 0.12, 0.38), origin + Vector3(-2.35, 0.72, -2.72), _mat(Color(0.92, 0.91, 0.88), 0.95, 0.0))

	# Desk + monitor + interactive Thermal Test Bench (back-right)
	_static_box("Desk", Vector3(1.9, 0.78, 0.85), origin + Vector3(1.6, 0.51, -2.65), _mat(Color(0.32, 0.24, 0.18), 0.55, 0.0))
	_deco_box(Vector3(0.72, 0.42, 0.05), origin + Vector3(1.25, 1.24, -2.85), _mat(Color(0.08, 0.10, 0.14), 0.3, 0.5))

	_chamber_glow = _mat(Color(0.96, 0.45, 0.18), 0.25, 0.1)
	_chamber_glow.emission_enabled = true
	_chamber_glow.emission = Color(0.96, 0.45, 0.18)
	_chamber_glow.emission_energy_multiplier = 1.4
	_deco_box(Vector3(0.64, 0.34, 0.02), origin + Vector3(1.25, 1.24, -2.81), _chamber_glow)

	var bench_interact := _make_interact_box(
		"ThermalBenchTrigger",
		Vector3(1.9, 0.95, 0.95),
		origin + Vector3(1.6, 0.95, -2.65),
		"[E] Inspect Thermal Bench  |  [T] Mode  |  [R] Reset",
		func(_actor: Node) -> void:
			var mode: Dictionary = _chamber_modes[_mode_idx]
			if _thermo.connected and not _latest_thermo.is_empty():
				var t_n := float(_latest_thermo.get("neck", 20.0))
				var drift := float(_latest_thermo.get("drift", 0.0))
				var res := float(_latest_thermo.get("energy_residual", 0.0))
				_open_dialogue("Thermal Test Bench (Python V18 Engine)", [
					"Active protocol: %s (T_env = %.0f °C, h = %.0f W/m²K, radiation = %s)." % [mode["name"], mode["env_temp"], mode["h"], str(mode["radiation"])],
					"Live telemetry: Neck %.2f °C | Max pitch drift %.2f cents | 1st Law residual %.2e J." % [t_n, drift, res],
					"Press [T] to switch chamber environments or [R] to reset the rig to 20 °C."
				])
			else:
				_open_dialogue("Thermal Test Bench (Offline)", [
					"The Python thermodynamic server is not running yet.",
					"Run start_python_server.ps1 in PowerShell to stream live transient heat-transfer & pitch-drift calculations into Godot."
				])
	)
	bench_interact.name = "ThermalBenchInteract"

	# Starter guitar standing in the apartment
	var home_guitar := GuitarBuilder.build_guitar("lp", Color(0.55, 0.14, 0.12), Color(0.36, 0.21, 0.14), Color(0.11, 0.11, 0.13))
	home_guitar.position = origin + Vector3(2.35, 0.48, -2.42)
	home_guitar.rotation_degrees = Vector3(-12.0, -24.0, 0.0)
	add_child(home_guitar)


func _build_guitar_store() -> void:
	var origin := Vector3(6.5, 0.0, -4.5)
	var wall_ext := _mat(Color(0.46, 0.31, 0.26), 0.86, 0.0) # warm brick tone
	var wall_int := _mat(Color(0.82, 0.78, 0.72), 0.84, 0.0)
	var floor_wood := _mat(Color(0.40, 0.26, 0.17), 0.50, 0.0)
	var roof_mat := _mat(Color(0.20, 0.21, 0.24), 0.84, 0.0)
	var counter_mat := _mat(Color(0.28, 0.20, 0.14), 0.48, 0.0)

	# Floor & ceiling (8m x 7m)
	_static_box("ShopFloor", Vector3(8.0, 0.12, 7.0), origin + Vector3(0, 0.06, 0), floor_wood)
	_static_box("ShopCeiling", Vector3(8.4, 0.28, 7.4), origin + Vector3(0, 3.62, 0), roof_mat)

	# Back, West, East walls
	_static_box("ShopBack", Vector3(8.0, 3.5, 0.24), origin + Vector3(0, 1.85, -3.38), wall_int)
	_static_box("ShopWest", Vector3(0.24, 3.5, 7.0), origin + Vector3(-3.88, 1.85, 0), wall_ext)
	_static_box("ShopEast", Vector3(0.24, 3.5, 7.0), origin + Vector3(3.88, 1.85, 0), wall_ext)

	# Storefront wall with wide glass windows & center doorway
	_static_box("ShopFrontLBase", Vector3(3.35, 0.82, 0.24), origin + Vector3(-2.32, 0.53, 3.38), wall_ext)
	_static_box("ShopFrontLTop", Vector3(3.35, 0.82, 0.24), origin + Vector3(-2.32, 3.19, 3.38), wall_ext)
	_deco_box(Vector3(3.1, 1.96, 0.05), origin + Vector3(-2.32, 1.92, 3.38), _glass_mat())

	_static_box("ShopFrontHeader", Vector3(1.30, 1.25, 0.24), origin + Vector3(0.0, 2.98, 3.38), wall_ext)

	_static_box("ShopFrontRBase", Vector3(3.35, 0.82, 0.24), origin + Vector3(2.32, 0.53, 3.38), wall_ext)
	_static_box("ShopFrontRTop", Vector3(3.35, 0.82, 0.24), origin + Vector3(2.32, 3.19, 3.38), wall_ext)
	_deco_box(Vector3(3.1, 1.96, 0.05), origin + Vector3(2.32, 1.92, 3.38), _glass_mat())

	# Working guitar shop door
	var shop_door := HingedDoor.new()
	shop_door.name = "GuitarStoreDoor"
	shop_door.position = origin + Vector3(-0.64, 0.12, 3.38)
	add_child(shop_door)
	shop_door.setup(1.26, 2.26, 0.07, Color(0.20, 0.30, 0.38), "Guitar Store Door", -1.0)

	# Doorstep
	_static_box("ShopStep", Vector3(1.8, 0.14, 0.65), origin + Vector3(0, 0.07, 3.82), _mat(Color(0.62, 0.62, 0.60), 0.88, 0.0))

	# Storefront sign
	_deco_box(Vector3(5.6, 0.72, 0.18), origin + Vector3(0, 3.32, 3.55), _mat(Color(0.08, 0.12, 0.18), 0.4, 0.2))
	_add_sign(origin + Vector3(0, 3.32, 3.68), "THERMAL FRET & LUTHIERY", Color(0.98, 0.82, 0.42))

	# Warm retail lighting
	for lx in [-1.8, 1.8]:
		var sl := OmniLight3D.new()
		sl.position = origin + Vector3(lx, 3.1, 0.2)
		sl.light_color = Color(1.0, 0.94, 0.82)
		sl.light_energy = 1.9
		sl.omni_range = 9.0
		add_child(sl)

	# Counter on the right side
	_static_box("ShopCounter", Vector3(2.6, 0.96, 0.76), origin + Vector3(2.0, 0.60, -1.2), counter_mat)

	# Shopkeeper NPC behind counter
	var npc_root := Node3D.new()
	npc_root.name = "ShopkeeperNPC"
	npc_root.position = origin + Vector3(2.0, 0.12, -2.1)
	add_child(npc_root)

	var shirt := _mat(Color(0.20, 0.42, 0.56), 0.8, 0.0)
	var pants := _mat(Color(0.18, 0.19, 0.22), 0.85, 0.0)
	var skin := _mat(Color(0.84, 0.68, 0.56), 0.7, 0.0)
	_deco_box(Vector3(0.40, 0.78, 0.22), origin + Vector3(2.0, 0.51, -2.1), pants)
	_deco_box(Vector3(0.48, 0.64, 0.26), origin + Vector3(2.0, 1.22, -2.1), shirt)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.15
	sph.height = 0.30
	head.mesh = sph
	head.material_override = skin
	head.position = origin + Vector3(2.0, 1.72, -2.1)
	add_child(head)

	_make_interact_box(
		"ShopkeeperTrigger",
		Vector3(1.1, 1.85, 1.2),
		origin + Vector3(2.0, 1.05, -1.8),
		"[E] Talk to Andrew (Master Luthier)",
		func(_actor: Node) -> void:
			_open_dialogue("Andrew — Master Luthier", [
				"Welcome to Thermal Fret & Luthiery! Every guitar on that wall reacts differently to heat and cold.",
				"Standard nickel-plated steel expands around 11.5 ppm/K, while Invar-36 drops down to just 2.0 ppm/K.",
				"Head back to your apartment's Thermal Test Bench—or run the standalone Python lab—to see how transient heat transfer shifts pitch!",
				"More alloys, locking hardware, and full AME 310 orbital missions are on the way in the next milestone."
			])
	)

	# Wall display rack with 4 accurate-proportion procedural guitars
	var rack_specs := [
		{"x": -2.4, "style": "lp", "name": "Les Paul Prophecy (24.75\" scale)", "body": Color(0.56, 0.12, 0.10), "neck": Color(0.36, 0.20, 0.13), "fb": Color(0.11, 0.11, 0.13), "note": "Mahogany neck (5.0 ppm/K), Tune-O-Matic fixed bridge."},
		{"x": -1.2, "style": "strat", "name": "Stratocaster (25.5\" scale)", "body": Color(0.18, 0.44, 0.72), "neck": Color(0.84, 0.71, 0.50), "fb": Color(0.28, 0.16, 0.11), "note": "Hard rock maple neck (4.2 ppm/K), floating 2-point tremolo."},
		{"x": 0.0, "style": "superstrat", "name": "Modern Superstrat (25.5\" scale)", "body": Color(0.12, 0.54, 0.40), "neck": Color(0.61, 0.42, 0.24), "fb": Color(0.11, 0.11, 0.13), "note": "Roasted maple neck (3.1 ppm/K), ideal for high-drift heat chambers."},
		{"x": 1.2, "style": "flyingv", "name": "Flying V (24.75\" scale)", "body": Color(0.84, 0.68, 0.30), "neck": Color(0.16, 0.18, 0.21), "fb": Color(0.11, 0.11, 0.13), "note": "Carbon-fiber composite neck (1.4 ppm/K), ultra-fast thermal equilibrium."},
	]
	for spec in rack_specs:
		var g := GuitarBuilder.build_guitar(str(spec["style"]), spec["body"], spec["neck"], spec["fb"])
		g.position = origin + Vector3(float(spec["x"]), 1.55, -3.14)
		add_child(g)
		var gname := str(spec["name"])
		var gnote := str(spec["note"])
		_make_interact_box(
			"GuitarInspect_" + str(spec["style"]),
			Vector3(0.75, 1.3, 0.65),
			origin + Vector3(float(spec["x"]), 1.75, -2.95),
			"[E] Inspect %s" % gname,
			func(_actor: Node) -> void:
				_open_dialogue(gname, [gnote])
		)


func _make_interact_box(node_name: String, size: Vector3, pos: Vector3, prompt: String, callback: Callable) -> StaticBody3D:
	var owner_node := Interactable.new()
	owner_node.name = node_name
	owner_node.prompt_text = prompt
	add_child(owner_node)
	owner_node.interacted.connect(callback)

	var body := StaticBody3D.new()
	body.position = pos
	body.set_meta("interact_owner", owner_node)
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body


func _static_box(node_name: String, size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	add_child(body)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	return body


func _deco_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _add_sign(pos: Vector3, text: String, color: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.text = text
	lbl.modulate = color
	lbl.font_size = 42
	lbl.pixel_size = 0.005
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0, 0, 0, 0.85)
	add_child(lbl)
	return lbl


func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _glass_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.68, 0.84, 0.94, 0.30)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.1
	return m
