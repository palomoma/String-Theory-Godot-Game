extends Node

signal state_changed
signal notification_pushed(text: String)

enum GuitarLocation { NONE, CHECKOUT, CARRY_CASE, OPEN_CASE, CARRY_GUITAR, HOME_STAND, STUDIO_BENCH }

const SAVE_PATH := "user://savegame.json"

const THERMAL_STATIONS := {
	3: {"id": 3, "title": "Frozen Guitar Recovery", "building": "thermal", "pos": Vector3(-14.05, .12, 14.9)},
	4: {"id": 4, "title": "Heat Chamber Energy Audit", "building": "thermal", "pos": Vector3(-14.05, .12, 18.2)},
	5: {"id": 5, "title": "Rapid Thermal Transient", "building": "thermal", "pos": Vector3(-14.05, .12, 21.5)},
	6: {"id": 6, "title": "Live Concert Emergency", "building": "venue", "pos": Vector3(17.0, .12, 34.05)},
	7: {"id": 7, "title": "Radiation in a Vacuum", "building": "aero", "pos": Vector3(29.2, .12, 4.7)},
	8: {"id": 8, "title": "String Alloy A/B Test", "building": "materials", "pos": Vector3(-14.0, .12, 33.05)},
	9: {"id": 9, "title": "Passive Stability & Orbital Synthesis", "building": "aero", "pos": Vector3(29.2, .12, 9.1)},
	10: {"id": 10, "title": "Zero-Tool Thermal Lock Design", "building": "materials", "pos": Vector3(-14.0, .12, 35.8)},
}


# Settings
var mouse_sensitivity: float = 0.0024
var fov: float = 74.0
var head_bob_enabled: bool = true
var sway_intensity: float = 0.5
var invert_y: bool = false
var master_volume: float = 0.75
var graphics_quality: int = 1 # 0=Low, 1=Medium, 2=High
var show_minimap: bool = true
var show_hints: bool = true
var reduced_motion: bool = false
var high_contrast: bool = false
var ui_scale: float = 1.0
var hud_minimized: bool = false
var realism_mode: bool = true
var hyper_real: bool = false
var sandbox_mode: bool = false
var aerial_menu_preview: bool = false
var pending_wake_intro: bool = false
var spawn_in_bed: bool = false

# Character Profile
var player_name: String = "Alex"
var player_model_style: String = "character_male_casual"
var skin_color: Color = Color(0.87, 0.70, 0.57)
var hair_color: Color = Color(0.16, 0.12, 0.09)
var jacket_color: Color = Color(0.18, 0.34, 0.54)
var shirt_color: Color = Color(0.86, 0.88, 0.90)
var pants_color: Color = Color(0.16, 0.19, 0.25)
var shoes_color: Color = Color(0.10, 0.10, 0.12)
var eye_color: Color = Color(0.24, 0.16, 0.10)
var hair_style: String = "default"
var facial_hair: String = "none"
var headwear: String = "none"
var player_glasses: bool = false
var player_height: float = 1.0
var player_build: float = 1.0
var wearing_lab_coat: bool = false
var owned_clothing: Array[String] = ["basic_tee", "basic_jeans", "basic_sneakers", "lab_coat_free"]
var equipped_outfit_name: String = "Campus Casual"

# Economy & Mission Progression
var credits: int = 500
var has_active_save: bool = false
var intro_seen: bool = false
var mission1_stage: int = 0
# 0=Leave apartment, 1=Enter store & talk to Andrew, 2=Inspect 3 & buy, 3=Physical return home sequence, 4=Done
var guitar_location: int = GuitarLocation.NONE
var ownership_phase: int = 0
var mission2_stage: int = 0
# 0=Locked until M1 done, 1=Go to University Teaching Studio & meet Dr. Penkova, 2=Tuning station active, 3=M2 Complete!
var inspected_guitars: Array[String] = []
var purchased_guitar_id: String = ""
var purchased_guitar: Dictionary = {}
var selected_amp_id: String = "clean_combo"
var thermal_results: Dictionary = {}
var gigs_played: int = 0
var high_score_gig: int = 0


func _ready() -> void:
	load_game()


func reset_new_game() -> void:
	credits = 500
	sandbox_mode = false
	has_active_save = true
	intro_seen = false
	mission1_stage = 0
	guitar_location = GuitarLocation.NONE
	ownership_phase = 0
	mission2_stage = 0
	inspected_guitars.clear()
	purchased_guitar_id = ""
	purchased_guitar = {}
	thermal_results.clear()
	gigs_played = 0
	high_score_gig = 0
	save_game()
	state_changed.emit()


func enable_sandbox_mode() -> void:
	sandbox_mode = true
	has_active_save = true
	intro_seen = true
	credits = 999999
	mission1_stage = 4
	mission2_stage = 3
	guitar_location = GuitarLocation.HOME_STAND
	ownership_phase = 5
	for i in range(3, 11):
		if not thermal_results.has(str(i)):
			thermal_results[str(i)] = {"sandbox": true, "score": 100}
	if purchased_guitar.is_empty():
		for g in GuitarCatalog.build_shop_catalog():
			if str(g.get("id", "")) == "dm_rg1070":
				purchased_guitar = g.duplicate(true)
				purchased_guitar_id = "dm_rg1070"
				break
	notification_pushed.emit("SANDBOX MODE ACTIVE: Career save is safe (changes are not saved to disk).")
	state_changed.emit()


func exit_sandbox_mode() -> void:
	sandbox_mode = false
	thermal_results.clear()
	inspected_guitars.clear()
	purchased_guitar_id = ""
	purchased_guitar = {}
	load_game()
	notification_pushed.emit("Exited Sandbox Mode: restored your real career save.")
	state_changed.emit()


func get_objective_text() -> String:
	if sandbox_mode:
		return "SANDBOX (Career Save Safe) · $%d · All Labs & Guitars Unlocked" % credits
	if mission1_stage < 4:
		match mission1_stage:
			0:
				return "M1: Leave your apartment and head to Thermal Fret & Luthiery."
			1:
				return "M1: Enter Thermal Fret & Luthiery and speak with Andrew."
			2:
				return "M1: Pick any guitar to buy or customize ($%d)." % credits
			3:
				var gname := str(purchased_guitar.get("name", "guitar"))
				match guitar_location:
					GuitarLocation.CHECKOUT:
						return "M1: Pick up your %s case from Andrew's checkout counter [E]." % gname
					GuitarLocation.CARRY_CASE:
						return "M1: Carry your guitar case home and set it beside the stand [E]."
					GuitarLocation.OPEN_CASE:
						return "M1: Lift your %s out of the open case [E]." % gname
					_:
						return "M1: Place your %s onto its apartment stand [E]." % gname

	if mission2_stage in [1, 2] and guitar_location == GuitarLocation.HOME_STAND:
		return "M2: Pick up your %s at home [E] and carry it to the Teaching Studio." % str(purchased_guitar.get("name", "guitar"))
	if mission2_stage in [1, 2] and guitar_location == GuitarLocation.CARRY_GUITAR:
		return "M2: Bring your %s to the Teaching Studio tuning cradle [E]." % str(purchased_guitar.get("name", "guitar"))
	if mission2_stage == 1:
		return "M2: Speak with Dr. Anita Penkova inside the University Teaching Studio [E]."
	if mission2_stage == 2:
		return "M2: Use the Teaching Studio Tuning Cradle [E] to tune all 6 strings."
	if mission2_stage >= 3:
		var mission := next_thermal_mission()
		if mission == 0:
			return "Campus thermal campaign complete. Revisit any bench or open your Research Notebook [N]."
		var station: Dictionary = THERMAL_STATIONS[mission]
		if guitar_location == GuitarLocation.HOME_STAND:
			return "M%d · Pick up your guitar from the apartment stand." % mission
		if guitar_location == GuitarLocation.STUDIO_BENCH:
			return "M%d · Lift your guitar from the Teaching Studio cradle." % mission
		return "M%d · %s: bring your guitar to the marked lab cradle." % [mission, station["title"]]
	return "Explore the University District ($%d)." % credits


func get_active_waypoint() -> Dictionary:
	if mission1_stage in [0, 1, 2]:
		return {"label": "Guitar Store", "pos": Vector3(10.5, 0.0, -9.0)}
	if mission1_stage == 3 and guitar_location == GuitarLocation.CHECKOUT:
		return {"label": "Store Checkout", "pos": Vector3(15.2, 0.0, -9.0)}
	if mission1_stage == 3 or (mission2_stage in [1, 2] and guitar_location == GuitarLocation.HOME_STAND):
		return {"label": "Apartment", "pos": Vector3(-11.0, 0.0, -5.5)}
	if mission2_stage in [1, 2]:
		return {"label": "Vivian Hall · Teaching Studio (M2)", "pos": Vector3(16.0, 0.0, 20.8)}
	var next := next_thermal_mission()
	if next > 0:
		return get_thermal_target()
	return {}


func instrument_gear() -> Dictionary:
	var owned: Dictionary = purchased_guitar.get("gear", {})
	var gear := owned.duplicate(true)
	# Old showroom saves labeled the acoustic body as an LP internally.
	if str(purchased_guitar.get("glb", "")).ends_with("/guitar_acoustic.glb"):
		gear["body"] = "acoustic"
	return gear


func next_thermal_mission() -> int:
	if mission2_stage < 3:
		return 0
	for id in range(3, 11):
		if not thermal_results.has(str(id)):
			return id
	return 0


func thermal_lab_unlocked(id: int) -> bool:
	return mission2_stage >= 3 and (next_thermal_mission() == id or thermal_results.has(str(id)))


func get_thermal_target() -> Dictionary:
	var id := next_thermal_mission()
	if id == 0:
		return {}
	if guitar_location == GuitarLocation.HOME_STAND:
		return {"label": "Pick Up Guitar [E]", "pos": Vector3(-7.55, .25, -7.05), "building": "apt"}
	if guitar_location == GuitarLocation.STUDIO_BENCH:
		return {"label": "Lift Guitar from Studio Cradle [E]", "pos": Vector3(17.8, 1.1, 23.1), "building": "studio"}
	var station: Dictionary = THERMAL_STATIONS[id]
	var target: Vector3 = station["pos"]
	target.y += .95
	return {"label": "M%d · %s [E]" % [id, station["title"]], "pos": target, "building": station["building"]}


func log_thermal_experiment(id: int, result: Dictionary) -> void:
	if not thermal_lab_unlocked(id) or result.is_empty():
		return
	var key := str(id)
	var first := not thermal_results.has(key)
	if first:
		credits += 75
	thermal_results[key] = result.duplicate(true)
	save_game()
	state_changed.emit()
	notification_pushed.emit("M%d results saved to Research Notebook [N]%s" % [id, " · +$75" if first else ""])


func record_guitar_inspected(guitar_id: String) -> void:
	if not inspected_guitars.has(guitar_id):
		inspected_guitars.append(guitar_id)
		if mission1_stage == 2 and inspected_guitars.size() <= 3:
			notification_pushed.emit("Inspected guitar %d/3" % inspected_guitars.size())
		save_game()
		state_changed.emit()


func purchase_guitar(spec: Dictionary) -> bool:
	var price := int(spec.get("price", 0))
	if not sandbox_mode and (price > credits or not purchased_guitar_id.is_empty()):
		return false
	if not sandbox_mode:
		credits -= price
	purchased_guitar_id = str(spec.get("id", ""))
	purchased_guitar = spec.duplicate(true)
	if sandbox_mode:
		mission1_stage = 4
		guitar_location = GuitarLocation.CARRY_GUITAR
		ownership_phase = 4
		notification_pushed.emit("Bought & holding %s (Sandbox Mode)!" % str(spec.get("name", "Guitar")))
	else:
		mission1_stage = 3
		guitar_location = GuitarLocation.CHECKOUT
		ownership_phase = 1
		notification_pushed.emit("Purchased %s! Pick up your case at Andrew's checkout counter [E]." % str(spec.get("name", "Guitar")))
	save_game()
	state_changed.emit()
	return true


func move_guitar(loc: int) -> void:
	guitar_location = loc
	match loc:
		GuitarLocation.NONE: ownership_phase = 0
		GuitarLocation.CHECKOUT: ownership_phase = 1
		GuitarLocation.CARRY_CASE: ownership_phase = 1
		GuitarLocation.OPEN_CASE: ownership_phase = 3
		GuitarLocation.CARRY_GUITAR: ownership_phase = 4
		GuitarLocation.HOME_STAND, GuitarLocation.STUDIO_BENCH: ownership_phase = 5
	save_game()
	state_changed.emit()


func update_purchased_guitar_specs(spec: Dictionary) -> void:
	purchased_guitar_id = str(spec.get("id", purchased_guitar_id))
	purchased_guitar = spec.duplicate(true)
	save_game()
	state_changed.emit()


func complete_mission1() -> void:
	if mission1_stage < 4:
		mission1_stage = 4
		guitar_location = GuitarLocation.HOME_STAND
		ownership_phase = 5
		if mission2_stage == 0:
			mission2_stage = 1
		notification_pushed.emit("Mission 1 Complete! Dr. Penkova invited you to the Teaching Studio.")
		save_game()
		state_changed.emit()


func complete_mission2() -> void:
	if mission2_stage < 3:
		mission2_stage = 3
		credits += 100
		notification_pushed.emit("Mission 2 Complete: Getting in Tune! (+$100 Research Stipend)")
		save_game()
		state_changed.emit()


func add_credits(amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	credits += amount
	var msg := "+$%d earned!" % amount if reason.is_empty() else "+$%d: %s" % [amount, reason]
	notification_pushed.emit(msg)
	save_game()
	state_changed.emit()


func record_gig(score: int, payout: int, song_name: String) -> void:
	gigs_played += 1
	var is_pb := score > high_score_gig
	if is_pb:
		high_score_gig = score
	credits += maxi(payout, 0)
	var tag := " (NEW PB!)" if is_pb else ""
	notification_pushed.emit("Gig Complete: %s%s  +$%d" % [song_name, tag, maxi(payout, 0)])
	save_game()
	state_changed.emit()


func owns_clothing(item_id: String) -> bool:
	if sandbox_mode or item_id in ["basic_tee", "basic_jeans", "basic_sneakers", "lab_coat_free"]:
		return true
	return item_id in owned_clothing


func purchase_clothing(item_id: String, price: int, label: String) -> bool:
	if owns_clothing(item_id):
		return true
	if credits < price:
		notification_pushed.emit("Need $%d for %s (have $%d)." % [price, label, credits])
		return false
	credits -= price
	owned_clothing.append(item_id)
	notification_pushed.emit("Unlocked %s (-$%d)." % [label, price])
	save_game()
	state_changed.emit()
	return true


func save_game() -> void:
	# Never overwrite the player's real career save while in Sandbox Mode!
	if sandbox_mode:
		return
	var payload := {
		"settings": {
			"mouse_sensitivity": mouse_sensitivity,
			"fov": fov,
			"head_bob_enabled": head_bob_enabled,
			"sway_intensity": sway_intensity,
			"invert_y": invert_y,
			"master_volume": master_volume,
			"graphics_quality": graphics_quality,
			"show_minimap": show_minimap,
			"show_hints": show_hints,
			"reduced_motion": reduced_motion,
			"high_contrast": high_contrast,
			"ui_scale": ui_scale,
			"realism_mode": realism_mode,
			"realism_v2": true,
			"hyper_real": hyper_real,
		},
		"character": {
			"name": player_name,
			"model_style": player_model_style,
			"skin": skin_color.to_html(false),
			"hair": hair_color.to_html(false),
			"jacket": jacket_color.to_html(false),
			"shirt": shirt_color.to_html(false),
			"pants": pants_color.to_html(false),
			"shoes": shoes_color.to_html(false),
			"eyes": eye_color.to_html(false),
			"hair_style": hair_style,
			"facial_hair": facial_hair,
			"headwear": headwear,
			"glasses": player_glasses,
			"height": player_height,
			"build": player_build,
			"wearing_lab_coat": wearing_lab_coat,
			"owned_clothing": owned_clothing,
			"equipped_outfit_name": equipped_outfit_name,
		},
		"progress": {
			"has_active_save": has_active_save,
			"intro_seen": intro_seen,
			"credits": credits,
			"mission1_stage": mission1_stage,
			"guitar_location": guitar_location,
			"ownership_phase": ownership_phase,
			"mission2_stage": mission2_stage,
			"thermal_results": thermal_results,
			"inspected_guitars": inspected_guitars,
			"purchased_guitar_id": purchased_guitar_id,
			"purchased_guitar": purchased_guitar,
			"selected_amp_id": selected_amp_id,
			"gigs_played": gigs_played,
			"high_score_gig": high_score_gig,
			"sandbox_mode": sandbox_mode,
		},
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	if d.has("settings") and typeof(d["settings"]) == TYPE_DICTIONARY:
		var s: Dictionary = d["settings"]
		mouse_sensitivity = float(s.get("mouse_sensitivity", mouse_sensitivity))
		fov = float(s.get("fov", fov))
		head_bob_enabled = bool(s.get("head_bob_enabled", head_bob_enabled))
		sway_intensity = clampf(float(s.get("sway_intensity", sway_intensity)), 0.0, 1.0)
		invert_y = bool(s.get("invert_y", invert_y))
		master_volume = float(s.get("master_volume", master_volume))
		graphics_quality = int(s.get("graphics_quality", graphics_quality))
		show_minimap = bool(s.get("show_minimap", show_minimap))
		show_hints = bool(s.get("show_hints", show_hints))
		reduced_motion = bool(s.get("reduced_motion", reduced_motion))
		high_contrast = bool(s.get("high_contrast", high_contrast))
		ui_scale = clampf(float(s.get("ui_scale", ui_scale)), 0.85, 1.25)
		if bool(s.get("realism_v2", false)):
			realism_mode = bool(s.get("realism_mode", true))
		else:
			# Upgrade older saves automatically so players see realistic PBR textures by default
			realism_mode = true
		hyper_real = bool(s.get("hyper_real", false))
	if d.has("character") and typeof(d["character"]) == TYPE_DICTIONARY:
		var c: Dictionary = d["character"]
		player_name = str(c.get("name", player_name))
		player_model_style = str(c.get("model_style", player_model_style))
		skin_color = Color.html(str(c.get("skin", skin_color.to_html(false))))
		hair_color = Color.html(str(c.get("hair", hair_color.to_html(false))))
		jacket_color = Color.html(str(c.get("jacket", jacket_color.to_html(false))))
		shirt_color = Color.html(str(c.get("shirt", shirt_color.to_html(false))))
		pants_color = Color.html(str(c.get("pants", pants_color.to_html(false))))
		shoes_color = Color.html(str(c.get("shoes", shoes_color.to_html(false))))
		eye_color = Color.html(str(c.get("eyes", eye_color.to_html(false))))
		hair_style = str(c.get("hair_style", "default"))
		facial_hair = str(c.get("facial_hair", "none"))
		headwear = str(c.get("headwear", "none"))
		player_glasses = bool(c.get("glasses", false))
		player_height = clampf(float(c.get("height", 1.0)), 0.90, 1.12)
		player_build = clampf(float(c.get("build", 1.0)), 0.90, 1.15)
		wearing_lab_coat = bool(c.get("wearing_lab_coat", false))
		equipped_outfit_name = str(c.get("equipped_outfit_name", "Campus Casual"))
		owned_clothing.clear()
		for item in c.get("owned_clothing", ["basic_tee", "basic_jeans", "basic_sneakers", "lab_coat_free"]):
			owned_clothing.append(str(item))
		for base_id in ["basic_tee", "basic_jeans", "basic_sneakers", "lab_coat_free"]:
			if base_id not in owned_clothing:
				owned_clothing.append(base_id)
	if d.has("progress") and typeof(d["progress"]) == TYPE_DICTIONARY:
		var p: Dictionary = d["progress"]
		has_active_save = bool(p.get("has_active_save", false))
		intro_seen = bool(p.get("intro_seen", false))
		credits = int(p.get("credits", 500))
		mission1_stage = int(p.get("mission1_stage", 0))
		ownership_phase = int(p.get("ownership_phase", 5 if mission1_stage >= 4 else (1 if mission1_stage == 3 else 0)))
		mission2_stage = int(p.get("mission2_stage", 0))
		var saved_results: Variant = p.get("thermal_results", {})
		thermal_results = saved_results if saved_results is Dictionary else {}
		if mission1_stage >= 4 and mission2_stage == 0:
			mission2_stage = 1
		inspected_guitars.clear()
		for item in p.get("inspected_guitars", []):
			inspected_guitars.append(str(item))
		purchased_guitar_id = str(p.get("purchased_guitar_id", ""))
		selected_amp_id = str(p.get("selected_amp_id", "clean_combo"))
		gigs_played = int(p.get("gigs_played", 0))
		high_score_gig = int(p.get("high_score_gig", 0))
		sandbox_mode = bool(p.get("sandbox_mode", false))
		if typeof(p.get("purchased_guitar")) == TYPE_DICTIONARY:
			purchased_guitar = p["purchased_guitar"]
		if p.has("guitar_location"):
			guitar_location = int(p.get("guitar_location", GuitarLocation.NONE))
		else:
			# Map older e8d0186 / ab00df2 saves cleanly to GuitarLocation so guidance resumes accurately
			if purchased_guitar_id.is_empty() or purchased_guitar.is_empty():
				guitar_location = GuitarLocation.NONE
			elif mission1_stage >= 4:
				guitar_location = GuitarLocation.HOME_STAND
			else:
				match ownership_phase:
					1, 2: guitar_location = GuitarLocation.CARRY_CASE
					3: guitar_location = GuitarLocation.OPEN_CASE
					4: guitar_location = GuitarLocation.CARRY_GUITAR
					5: guitar_location = GuitarLocation.HOME_STAND
					_: guitar_location = GuitarLocation.CHECKOUT
