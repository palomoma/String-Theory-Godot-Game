extends Node

signal state_changed
signal notification_pushed(text: String)

const SAVE_PATH := "user://savegame.json"

# Settings
var mouse_sensitivity: float = 0.0024
var fov: float = 74.0
var head_bob_enabled: bool = true
var master_volume: float = 0.75
var graphics_quality: int = 1 # 0=Low, 1=Medium, 2=High
var show_minimap: bool = true
var show_hints: bool = true
var hud_minimized: bool = false

# Character Profile
var player_name: String = "Alex"
var player_model_style: String = "character_male_casual"
var skin_color: Color = Color(0.87, 0.70, 0.57)
var hair_color: Color = Color(0.16, 0.12, 0.09)
var jacket_color: Color = Color(0.18, 0.34, 0.54)
var shirt_color: Color = Color(0.86, 0.88, 0.90)

# Economy & Mission Progression
var credits: int = 500
var has_active_save: bool = false
var intro_seen: bool = false
var mission1_stage: int = 0
# 0=Leave apartment, 1=Enter store & talk to Andrew, 2=Inspect 3 & buy, 3=Physical return home sequence, 4=Done
var ownership_phase: int = 0
# 0=None, 1=Carrying case, 2=Case set at home (closed), 3=Case open at home, 4=Carrying guitar in hands, 5=Placed on stand
var mission2_stage: int = 0
# 0=Locked until M1 done, 1=Go to University Teaching Studio & meet Dr. Penkova, 2=Tuning station active, 3=M2 Complete!
var inspected_guitars: Array[String] = []
var purchased_guitar_id: String = ""
var purchased_guitar: Dictionary = {}


func _ready() -> void:
	load_game()


func reset_new_game() -> void:
	credits = 500
	has_active_save = true
	intro_seen = false
	mission1_stage = 0
	ownership_phase = 0
	mission2_stage = 0
	inspected_guitars.clear()
	purchased_guitar_id = ""
	purchased_guitar = {}
	save_game()
	state_changed.emit()


func get_objective_text() -> String:
	if mission1_stage < 4:
		match mission1_stage:
			0:
				return "M1: Leave your apartment and head to Thermal Fret & Luthiery."
			1:
				return "M1: Enter Thermal Fret & Luthiery and speak with Andrew."
			2:
				var count := mini(inspected_guitars.size(), 3)
				if count < 3:
					return "M1: Inspect at least 3 guitars (%d/3) and buy one ($%d)." % [count, credits]
				return "M1: Purchase a guitar from the display wall ($%d)." % credits
			3:
				var gname := str(purchased_guitar.get("name", "guitar"))
				match ownership_phase:
					1:
						return "M1: Carry your %s case home to your apartment and set it near the stand [E]." % gname
					2:
						return "M1: Open your guitar case [E] in the apartment."
					3:
						return "M1: Lift your %s out of the open case [E]." % gname
					4:
						return "M1: Place your %s onto its apartment stand [E]." % gname
					_:
						return "M1: Return to your apartment and place your %s on the stand." % gname

	if mission2_stage == 1:
		return "M2: Walk to the University Teaching Studio (South Side) and meet Dr. Penkova."
	if mission2_stage == 2:
		return "M2: Use the Teaching Studio Tuning Station [E] to tune all 6 strings."
	if mission2_stage >= 3:
		return "M2 Complete! Explore the district or open Virtual Lab (M3+ upcoming)."
	return "Explore the University District ($%d)." % credits


func get_active_waypoint() -> Dictionary:
	if mission1_stage in [0, 1, 2]:
		return {"label": "Guitar Store", "pos": Vector3(6.0, 0.0, -5.0)}
	if mission1_stage == 3:
		return {"label": "Apartment", "pos": Vector3(-11.0, 0.0, -5.0)}
	if mission2_stage in [1, 2]:
		return {"label": "Teaching Studio", "pos": Vector3(12.0, 0.0, 20.0)}
	return {}


func record_guitar_inspected(guitar_id: String) -> void:
	if not inspected_guitars.has(guitar_id):
		inspected_guitars.append(guitar_id)
		if mission1_stage == 2 and inspected_guitars.size() <= 3:
			notification_pushed.emit("Inspected guitar %d/3" % inspected_guitars.size())
		save_game()
		state_changed.emit()


func purchase_guitar(spec: Dictionary) -> bool:
	var price := int(spec.get("price", 0))
	if price > credits or not purchased_guitar_id.is_empty():
		return false
	credits -= price
	purchased_guitar_id = str(spec.get("id", ""))
	purchased_guitar = spec.duplicate(true)
	mission1_stage = 3
	ownership_phase = 1
	notification_pushed.emit("Purchased %s! Carrying hardshell case—head back to your apartment." % str(spec.get("name", "Guitar")))
	save_game()
	state_changed.emit()
	return true


func update_purchased_guitar_specs(spec: Dictionary) -> void:
	purchased_guitar_id = str(spec.get("id", purchased_guitar_id))
	purchased_guitar = spec.duplicate(true)
	save_game()
	state_changed.emit()


func complete_mission1() -> void:
	if mission1_stage < 4:
		mission1_stage = 4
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


func save_game() -> void:
	var payload := {
		"settings": {
			"mouse_sensitivity": mouse_sensitivity,
			"fov": fov,
			"head_bob_enabled": head_bob_enabled,
			"master_volume": master_volume,
			"graphics_quality": graphics_quality,
			"show_minimap": show_minimap,
			"show_hints": show_hints,
		},
		"character": {
			"name": player_name,
			"model_style": player_model_style,
			"skin": skin_color.to_html(false),
			"hair": hair_color.to_html(false),
			"jacket": jacket_color.to_html(false),
			"shirt": shirt_color.to_html(false),
		},
		"progress": {
			"has_active_save": has_active_save,
			"intro_seen": intro_seen,
			"credits": credits,
			"mission1_stage": mission1_stage,
			"ownership_phase": ownership_phase,
			"mission2_stage": mission2_stage,
			"inspected_guitars": inspected_guitars,
			"purchased_guitar_id": purchased_guitar_id,
			"purchased_guitar": purchased_guitar,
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
		master_volume = float(s.get("master_volume", master_volume))
		graphics_quality = int(s.get("graphics_quality", graphics_quality))
		show_minimap = bool(s.get("show_minimap", show_minimap))
		show_hints = bool(s.get("show_hints", show_hints))
	if d.has("character") and typeof(d["character"]) == TYPE_DICTIONARY:
		var c: Dictionary = d["character"]
		player_name = str(c.get("name", player_name))
		player_model_style = str(c.get("model_style", player_model_style))
		skin_color = Color.html(str(c.get("skin", skin_color.to_html(false))))
		hair_color = Color.html(str(c.get("hair", hair_color.to_html(false))))
		jacket_color = Color.html(str(c.get("jacket", jacket_color.to_html(false))))
		shirt_color = Color.html(str(c.get("shirt", shirt_color.to_html(false))))
	if d.has("progress") and typeof(d["progress"]) == TYPE_DICTIONARY:
		var p: Dictionary = d["progress"]
		has_active_save = bool(p.get("has_active_save", false))
		intro_seen = bool(p.get("intro_seen", false))
		credits = int(p.get("credits", 500))
		mission1_stage = int(p.get("mission1_stage", 0))
		ownership_phase = int(p.get("ownership_phase", 5 if mission1_stage >= 4 else (1 if mission1_stage == 3 else 0)))
		mission2_stage = int(p.get("mission2_stage", 0))
		if mission1_stage >= 4 and mission2_stage == 0:
			mission2_stage = 1
		inspected_guitars.clear()
		for item in p.get("inspected_guitars", []):
			inspected_guitars.append(str(item))
		purchased_guitar_id = str(p.get("purchased_guitar_id", ""))
		if typeof(p.get("purchased_guitar")) == TYPE_DICTIONARY:
			purchased_guitar = p["purchased_guitar"]
