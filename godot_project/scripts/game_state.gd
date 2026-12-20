extends Node

signal state_changed
signal notification_pushed(text: String)

const SAVE_PATH := "user://savegame.json"

# Settings
var mouse_sensitivity: float = 0.0024
var fov: float = 74.0
var head_bob_enabled: bool = true
var master_volume: float = 0.75

# Character Profile
var player_name: String = "Alex"
var skin_color: Color = Color(0.87, 0.70, 0.57)
var hair_color: Color = Color(0.16, 0.12, 0.09)
var jacket_color: Color = Color(0.18, 0.34, 0.54)
var shirt_color: Color = Color(0.86, 0.88, 0.90)

# Economy & Mission 1 State
var credits: int = 500
var has_active_save: bool = false
var intro_seen: bool = false
var mission1_stage: int = 0
# 0 = Leave apartment & go to guitar store
# 1 = Talk to Andrew inside guitar store
# 2 = Inspect at least 3 guitars & purchase one
# 3 = Return home to apartment to finish Mission 1
# 4 = Mission 1 Complete!
var inspected_guitars: Array[String] = []
var purchased_guitar_id: String = ""
var purchased_guitar: Dictionary = {}
var show_minimap: bool = true


func _ready() -> void:
	load_game()


func reset_new_game() -> void:
	credits = 500
	has_active_save = true
	intro_seen = false
	mission1_stage = 0
	inspected_guitars.clear()
	purchased_guitar_id = ""
	purchased_guitar = {}
	save_game()
	state_changed.emit()


func get_objective_text() -> String:
	match mission1_stage:
		0:
			return "Mission 1: Leave your apartment and head to Thermal Fret & Luthiery."
		1:
			return "Mission 1: Enter the guitar store and speak with Andrew."
		2:
			var count := mini(inspected_guitars.size(), 3)
			if count < 3:
				return "Mission 1: Inspect at least 3 guitars (%d/3) and buy your first guitar." % count
			return "Mission 1: Purchase a guitar from the display or counter ($%d)." % credits
		3:
			return "Mission 1: Return to your apartment and place your new %s on the stand." % purchased_guitar.get("name", "guitar")
		_:
			return "Mission 1 Complete! Free roam unlocked ($%d)." % credits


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
	notification_pushed.emit("Purchased %s! Head back to your apartment." % str(spec.get("name", "Guitar")))
	save_game()
	state_changed.emit()
	return true


func complete_mission1() -> void:
	if mission1_stage < 4:
		mission1_stage = 4
		notification_pushed.emit("Mission 1 Complete: Your First Guitar!")
		save_game()
		state_changed.emit()


func save_game() -> void:
	var payload := {
		"settings": {
			"mouse_sensitivity": mouse_sensitivity,
			"fov": fov,
			"head_bob_enabled": head_bob_enabled,
			"master_volume": master_volume,
			"show_minimap": show_minimap,
		},
		"character": {
			"name": player_name,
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
		show_minimap = bool(s.get("show_minimap", show_minimap))
	if d.has("character") and typeof(d["character"]) == TYPE_DICTIONARY:
		var c: Dictionary = d["character"]
		player_name = str(c.get("name", player_name))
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
		inspected_guitars.clear()
		for item in p.get("inspected_guitars", []):
			inspected_guitars.append(str(item))
		purchased_guitar_id = str(p.get("purchased_guitar_id", ""))
		if typeof(p.get("purchased_guitar")) == TYPE_DICTIONARY:
			purchased_guitar = p["purchased_guitar"]
